"""Blender 4.3. Foot roll (degrees) and clearance (cm) in normalized time."""
import bpy
import json
import os
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.frame_start, scene.frame_end, scene.render.fps = 0, 60, 60
# Stance and flight are independent, so changing speed never moves the keys
# for first contact, flat foot or toe release into the opposite interval.
support = [(0,-15,0), (5,-10,0), (11,-1,0), (14,0,0), (32,0,0),
           (39,3,0), (48,15,0), (55,29,0), (60,39,0)]
swing = [(0,39,0), (6,48,1.3), (12,50,3.4), (20,37,4.3),
         (29,14,4.4), (35,3,4.0), (39,-3,3.5), (46,-12,3.0),
         (53,-17,1.9), (58,-16,0.4), (60,-15,0)]
controls = []
for name, keys in (("01 | Destek",support), ("02 | Salınım",swing)):
    obj = bpy.data.objects.new(name,None)
    scene.collection.objects.link(obj)
    obj.empty_display_type='ARROWS'
    obj.empty_display_size=.2
    obj.location.x = len(controls)*.4
    for frame,angle,cm in keys:
        obj.rotation_euler.x = angle*3.141592653589793/180
        obj.location.z = cm/100
        obj.keyframe_insert(data_path="rotation_euler", index=0, frame=frame)
        obj.keyframe_insert(data_path="location", index=2, frame=frame)
    for curve in obj.animation_data.action.fcurves:
        for key in curve.keyframe_points:
            key.handle_left_type=key.handle_right_type='AUTO_CLAMPED'
        curve.update()
    controls.append(obj)
for t, title in [(0,"Temas / ayrılma"),(14,"Taban"),(32,"Topuk geçişi"),(60,"Ayrılma / temas")]:
    scene.timeline_markers.new(title,frame=t)
data = []
for frame in range(0,61,2):
    scene.frame_set(frame)
    data.append([round(v,6) for v in (controls[0].rotation_euler.x,
                controls[1].rotation_euler.x,controls[1].location.z)])
assert data[0][0] == data[-1][1] and data[0][1] == data[-1][0]
target=Path(__file__).resolve().parents[1]/'04-hareket'/'taban05.gd'
target.write_text('extends RefCounted\n## Baked by 13-uretim/basis05.py at 31 normalized samples per interval.\nconst KEYS := [\n' + ',\n'.join('\t'+json.dumps(row) for row in data)+'\n]\n')
scene.frame_set(0)
if os.environ.get('ADA_FOOT_BLEND'):
    bpy.ops.wm.save_as_mainfile(filepath=os.environ['ADA_FOOT_BLEND'])
