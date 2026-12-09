@tool
extends Node3D

const TERRAIN_MATERIAL := preload("res://assets/terrain/island_surface.tres")

@export var terrain_paint: Texture2D
@export var paint_bounds: Vector4


func _ready() -> void:
	if terrain_paint == null or paint_bounds.z <= 0.0 or paint_bounds.w <= 0.0:
		return
	var material := TERRAIN_MATERIAL.duplicate() as ShaderMaterial
	material.set_shader_parameter("terrain_paint", terrain_paint)
	material.set_shader_parameter("paint_bounds", paint_bounds)
	for mesh in get_node("Island").find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = material
	var island := get_node("Island") as MeshInstance3D
	if island != null:
		island.material_override = material
