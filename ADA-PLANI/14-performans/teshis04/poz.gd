extends "res://scripts/woodcutter.gd"
## Only instantiated by the external recorder. No change to the game's actor.
var mode := "base"
var frozen := false
var plane_normal := Vector3.UP

func pose(time: float, speed := 0.0, delta := 0.0) -> void:
	if not frozen:
		super.pose(time,speed,delta)

func _foot(s: float, stance: float, length: float) -> Transform3D:
	if mode in ["unlock","plane"]:
		foot_contacts.erase(s)
	var ankle := super._foot(s,stance,length)
	if mode!="plane" or plane_normal==Vector3.UP:
		return ankle
	# Cancel only slope height and normal at the sole, preserving lift and toe roll.
	# The level reference passes through the ground under the player's root.
	var n := (global_basis.inverse()*plane_normal).normalized()
	var sole := ankle.origin-n*0.108
	var rise := -(sole.x*n.x+sole.z*n.z)/n.y
	ankle.origin += (Vector3.UP-n)*0.108-Vector3.UP*rise
	ankle.basis = Basis(Quaternion(n,Vector3.UP))*ankle.basis
	return ankle
