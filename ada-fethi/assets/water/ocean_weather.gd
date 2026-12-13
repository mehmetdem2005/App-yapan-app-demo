extends MeshInstance3D

@export_range(0.0, 1.0) var wind_target: float = 0.34
var wind: float = 0.34
var elapsed: float = 0.0
var next_change: float = 45.0
var ocean: ShaderMaterial

func _ready() -> void:
	ocean = mesh.material.duplicate() as ShaderMaterial
	material_override = ocean

func set_weather(strength: float) -> void:
	wind_target = clampf(strength, 0.0, 1.0)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= next_change:
		next_change = elapsed + randf_range(35.0, 90.0)
		set_weather(wind_target + randf_range(-0.18, 0.18))
	wind = lerpf(wind, wind_target, 1.0 - exp(-delta * 0.08))
	ocean.set_shader_parameter("wind_strength", wind)
	ocean.set_shader_parameter("tide_height", sin(elapsed * TAU / 900.0) * 0.35)
