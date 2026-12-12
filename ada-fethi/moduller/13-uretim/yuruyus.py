"""Author a periodic stride in Blender. Resample by stride phase in Godot."""
import bpy
import json
import os
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.frame_start, scene.frame_end, scene.render.fps = 0, 39, 60
# Positive X is the character's left. Plant left at 0, right at 20.
# Phase, lateral and vertical offsets in cm, yaw/roll in degrees.
trunk = [
    (0,   0.1, -4.3, -6.8,  0.0,  7.5,  0.2),
    (3,   1.0, -4.8, -6.2,  1.3,  8.2, -1.6),
    (6,   1.8, -2.4, -4.0,  2.0,  6.8, -2.1),
    (10,  2.2,  0.0,  0.3,  1.1,  1.7, -1.4),
    (14,  1.9, -0.5,  4.5,  0.1, -3.7, -0.2),
    (17,  1.1, -2.1,  6.0, -0.4, -6.3,  0.6),
]
# Tool follows the chest with a short lag. Phase, cm and degrees.
carry = [
    (0,  3.2, -0.3,  1.5,  -0.7,  2.8),
    (4,  4.0, -1.6,  0.8,   1.7,  3.4),
    (9,  2.7, -0.4, -0.8,   1.0,  1.6),
    (13, 0.2,  1.1, -1.4,  -0.8, -0.3),
    (17,-2.2,  0.8, -0.3,  -1.7, -1.8),
]
channels = {}
for frame,x,y,pelvis,roll,thorax,bank in trunk:
    for f,sign in ((frame,1),(frame+20,-1)):
        channels.setdefault("01 Pelvis",{})[f] = dict(side=x*sign,height=y,yaw=pelvis*sign,roll=roll*sign)
        channels.setdefault("02 Chest",{})[f] = dict(yaw=thorax*sign,roll=bank*sign)
for frame,x,y,z,pitch,yaw in carry:
    for f,sign in ((frame,1),(frame+20,-1)):
        channels.setdefault("03 Hands",{})[f] = dict(side=x*sign,height=y,depth=z*sign,pitch=pitch,yaw=yaw*sign)
for name,frames in channels.items():
    control = bpy.data.objects.new(name,None)
    scene.collection.objects.link(control)
    control.empty_display_type='ARROWS'
    control.empty_display_size=.16
    control.location.z = {"01 Pelvis":1.0,"02 Chest":1.46,"03 Hands":1.27}[name]
    # Two extra cycles give the seam the same tangents as the interior.
    for offset in (-40,0,40):
        for f,values in sorted(frames.items()):
            for key,value in values.items():
                control[key]=float(value)
                control.keyframe_insert(data_path=f'["{key}"]',frame=f+offset)
    for curve in control.animation_data.action.fcurves:
        for key in curve.keyframe_points:
            key.handle_left_type=key.handle_right_type='AUTO_CLAMPED'
        curve.update()
for f,name in [(0,'L contact'),(3,'Load'),(10,'Pass'),(14,'Rise'),(20,'R contact'),(30,'Pass')]:
    scene.timeline_markers.new(name,frame=f)
def sample(f):
    scene.frame_set(f)
    return [round(scene.objects[name][k],5) for name,frames in channels.items() for k in frames[0]]
data = [sample(f) for f in range(41)]
assert all(abs(x-y)<0.0001 for x,y in zip(data[0],data[-1]))
target=Path(__file__).resolve().parents[1]/'04-hareket'/'adim.gd'
target.write_text('extends RefCounted\n## Generated in Blender by 13-uretim/yuruyus.py.\nconst KEYS := [\n' +',\n'.join('\t'+json.dumps(row) for row in data)+'\n]\n')
scene.frame_set(0)
if os.environ.get("ADA_CURVES"):
    bpy.ops.wm.save_as_mainfile(filepath=os.environ["ADA_CURVES"])
