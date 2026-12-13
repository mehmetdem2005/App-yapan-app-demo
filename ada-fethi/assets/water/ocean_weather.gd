extends MeshInstance3D
@export var auto_change: bool = true
var wind: float = 0.34
var wind_target: float = 0.34
var direction: float = 0.0
var direction_target: float = 0.0
var height: float = 0.16
var height_target: float = 0.16
var elapsed: float = 0.0
var phase_time: float = 0.0
var next_change: float = 45.0
var ocean: ShaderMaterial
var sand: ShaderMaterial
func _ready() -> void:
	ocean = mesh.surface_get_material(0).duplicate() as ShaderMaterial
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 128
	for i in range(n+1):
		for j in range(n+1):
			var u := float(i)/n
			var v := float(j)/n
			var x := u*2.0-1.0
			var z := v*2.0-1.0
			st.set_uv(Vector2(u,v))
			st.add_vertex(Vector3(signf(x)*pow(absf(x),1.5)*320.0,0,signf(z)*pow(absf(z),1.5)*320.0))
	for i in range(n):
		for j in range(n):
			var a := i*(n+1)+j
			var b := a+n+1
			st.add_index(a)
			st.add_index(b)
			st.add_index(b+1)
			st.add_index(a)
			st.add_index(b+1)
			st.add_index(a+1)
	st.generate_normals()
	st.generate_tangents()
	mesh = st.commit()
	material_override = ocean
	extra_cull_margin = 5.0
	_find_sand.call_deferred()
func _find_sand() -> void:
	var island := get_parent().get_node_or_null("Island")
	if island == null:
		return
	var meshes := island.find_children("*","MeshInstance3D",true,false)
	if island is MeshInstance3D:
		meshes.push_back(island)
	for child in meshes:
		var mat := (child as MeshInstance3D).material_override as ShaderMaterial
		if mat != null and mat.get_shader_parameter("coast_distance") != null:
			sand = mat
			break
func set_weather(strength: float) -> void:
	wind_target = clampf(strength,0.0,1.0)
	height_target = lerpf(0.06,0.38,wind_target)
func _process(delta: float) -> void:
	elapsed += delta
	if auto_change and elapsed >= next_change:
		next_change = elapsed + randf_range(45.0,120.0)
		set_weather([0.05,0.25,0.55,0.85,1.0][randi_range(0,4)])
		direction_target += randf_range(-0.8,0.8)
	var blend := 1.0-exp(-delta*0.15)
	wind = lerpf(wind,wind_target,blend)
	height = lerpf(height,height_target,blend)
	direction = lerp_angle(direction,direction_target,blend)
	phase_time += delta*lerpf(0.55,1.0,wind)
	var tide := sin(elapsed*TAU/900.0)*0.045
	ocean.set_shader_parameter("u_time",phase_time)
	ocean.set_shader_parameter("wind_strength",wind)
	ocean.set_shader_parameter("wind_direction",direction)
	ocean.set_shader_parameter("wave_height",height)
	ocean.set_shader_parameter("foam_density",lerpf(0.3,1.0,wind))
	ocean.set_shader_parameter("tide_height",tide)
	if sand != null:
		sand.set_shader_parameter("tide_level",tide)
		sand.set_shader_parameter("wave_reach",height*wind)
