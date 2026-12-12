extends RefCounted
## Ortak karaçam modeli. Ada başına bir kere oluşturulur, ağaç başına çalışmaz.

# Ana gövdenin yerel ekseni, kırılma düzlemi başlangıç kabul edilir.
const SPINE := [
	Vector3(0.05,1.92,-0.09), Vector3(0.1,2.67,-0.15), Vector3(0.16,3.44,-0.18),
	Vector3(0.24,4.24,-0.13), Vector3(0.31,4.9,-0.05), Vector3(0.39,5.61,0.04),
	Vector3(0.47,6.26,0.08), Vector3(0.56,6.84,0.04), Vector3(0.63,7.32,-0.04),
	Vector3(0.69,7.7,-0.13), Vector3(0.74,8.02,-0.22)
]
# Çıkış yüksekliği, azimut (derece), yatay erişim, uç yükselişi.
const LIMBS := [
	[2.04, 117, 1.65, 0.31], [2.22, 293, 1.98, 0.53],
	[2.56, 38, 2.38, 0.39], [2.69, 204, 2.14, 0.72],
	[3.04, 137, 2.36, 0.55], [3.23, 324, 2.54, 0.8], [3.34, 70, 2.10, 0.62],
	[3.65, 259, 2.19, 0.87], [3.73, 183, 2.45, 0.74],
	[4.06, 18, 2.24, 1.05], [4.29, 103, 2.27, 0.85], [4.42, 304, 1.98, 1.03],
	[4.67, 224, 2.21, 0.83], [4.78, 143, 1.82, 1.01], [4.96, 56, 2.01, 1.18],
	[5.18, 348, 1.98, 0.98], [5.40, 276, 1.90, 1.13], [5.54, 185, 1.72, 1.11],
	[5.75, 92, 1.65, 1.12], [5.86, 11, 1.29, 1.23], [6.04, 231, 1.58, 1.03],
	[6.25, 136, 1.23, 1.16], [6.38, 310, 1.18, 1.09], [6.66, 39, 1.04, 1.02],
	[6.82, 178, 0.96, 1.01], [7.02, 267, 0.86, 0.96], [7.28, 75, 0.62, 0.81],
	[7.52, 345, 0.32, 0.63]
]

class Geometry:
	var pos := PackedVector3Array()
	var normal := PackedVector3Array()
	var color := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	var tangents := PackedFloat32Array()

	func quad(a: int, b: int, c: int, d: int) -> void:
		indices.append_array(PackedInt32Array([a,b,c, a,c,d]))

	func emit(material: Material) -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = pos
		arrays[Mesh.ARRAY_NORMAL] = normal
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_COLOR] = color
		arrays[Mesh.ARRAY_INDEX] = indices
		if not tangents.is_empty():
			arrays[Mesh.ARRAY_TANGENT] = tangents
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material)
		return mesh

var bark: Geometry
var needles: Geometry
var lod: int
var rng := RandomNumberGenerator.new()

func build(models: Dictionary, broad: bool) -> void:
	for level in 3:
		lod = level
		bark = Geometry.new()
		needles = Geometry.new()
		var trunk_key := "TrunkLOD%d" % lod
		var crown_key := "CrownLOD%d" % lod
		var source: Mesh = models[trunk_key]
		_keep_stem(source)
		for i in LIMBS.size():
			rng.seed = (3255 if broad else 4179) + i * 113
			var spec: Array = LIMBS[i]
			if broad:
				# Daha yaşlı formda alt dallar seyrek, üst dallar yatay ve geniş.
				if i in [0,1,3,6]:
					continue
				var reach: float = spec[2] * lerpf(1.01,1.51,smoothstep(4.5,7.7,spec[0]))
				var rise: float = spec[3]*0.72 + rng.randf_range(-0.18,0.12)
				spec = [lerpf(spec[0],8.0,0.09),spec[1]+rng.randf_range(-32,32),reach,rise]
			_grow(spec)
		if lod == 0:
			_snags(broad)
		var trunk := bark.emit(source.surface_get_material(0))
		for i in range(1, source.get_surface_count()):
			trunk.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, source.surface_get_arrays(i))
			trunk.surface_set_material(i, source.surface_get_material(i))
		models[trunk_key] = trunk
		models[crown_key] = needles.emit(models[crown_key].surface_get_material(0))


# GLB içindeki eski dallar ayrı adalar. Kesim hattından ulaşılabilen yüzleri kopyala.
func _keep_stem(source: Mesh) -> void:
	var a := source.surface_get_arrays(0)
	var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var edges := {}
	var queue: Array[Vector3] = []
	for i in range(0, idx.size(), 3):
		for k in 3:
			var p := points[idx[i+k]]
			if not edges.has(p):
				edges[p] = []
				if p.y < 0.002:
					queue.append(p)
			edges[p].append(points[idx[i+(k+1)%3]])
	var seen := {}
	while not queue.is_empty():
		var point: Vector3 = queue.pop_back()
		if seen.has(point):
			continue
		seen[point] = true
		queue.append_array(edges[point])
	var remap := {}
	var tangent: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	for j in idx:
		if not seen.has(points[j]):
			continue
		if not remap.has(j):
			remap[j] = bark.pos.size()
			bark.pos.append(points[j])
			bark.normal.append(a[Mesh.ARRAY_NORMAL][j])
			bark.color.append(a[Mesh.ARRAY_COLOR][j])
			bark.uv.append(a[Mesh.ARRAY_TEX_UV][j])
			bark.tangents.append_array(tangent.slice(4*j,4*j+4))
		bark.indices.append(remap[j])


func _axis(y: float) -> Vector3:
	for i in range(1,SPINE.size()):
		var p: Vector3 = SPINE[i-1]
		var q: Vector3 = SPINE[i]
		if y <= q.y:
			return p.lerp(q, inverse_lerp(p.y,q.y,y))
	return SPINE.back()


func _branch(path: Array, radius: float, sides: int) -> void:
	var start := bark.pos.size()
	var distance := 0.0
	var u: Vector3 = path[0].direction_to(path[-1]).cross(Vector3.UP).normalized()
	for j in path.size():
		var axis: Vector3 = path[maxi(0,j-1)].direction_to(path[mini(j+1,path.size()-1)])
		u = u.slide(axis).normalized()
		var v := axis.cross(u)
		if j > 0:
			distance += path[j].distance_to(path[j-1])
		var t := float(j) / (path.size()-1)
		var width := radius * lerpf(1.0,0.115,t)
		for k in sides+1:
			var angle := TAU*k/sides
			var n := u*cos(angle) + v*sin(angle)
			var tangent := axis.cross(n)
			bark.pos.append(path[j]+n*width)
			bark.normal.append(n)
			bark.tangents.append_array(PackedFloat32Array([tangent.x,tangent.y,tangent.z,-1.0]))
			bark.uv.append(Vector2(angle*radius,1.0-distance))
			bark.color.append(Color(0.86,0.86,0.86))
			if j > 0 and k < sides:
				var a := start + (j-1)*(sides+1)+k
				bark.quad(a,a+sides+1,a+sides+2,a+1)


func _snags(broad: bool) -> void:
	for i in (6 if broad else 3):
		var angle := 1.3+i*2.42
		var stem := _axis(1.57+0.26*i)
		var dir := Vector3(cos(angle),0,sin(angle))
		var tip := stem + dir*(0.49+0.14*sin(i*4.0)) + Vector3.UP*0.12
		_branch([stem,stem+dir*0.28+Vector3.UP*0.09,tip],0.052,5)
		if i%2 == 0:
			_branch([tip,tip+dir*0.22+Vector3.UP*0.19],0.013,3)


# Her dalın iki yan sürgünü ve kıvrılarak yükselen bir ucu var.
func _grow(spec: Array) -> void:
	var stem := _axis(spec[0])
	var angle := deg_to_rad(spec[1])
	var out := Vector3(cos(angle),0,sin(angle))
	var side := out.cross(Vector3.UP)
	var reach: float = spec[2]
	var end: Vector3 = stem + out*reach + Vector3.UP*spec[3]
	var size := clampf(reach/2.0,0.39,1.0)
	var bend := side*rng.randf_range(-0.28,0.28)*size
	var sag := Vector3.DOWN*rng.randf_range(0.18,0.45)*size
	var collar := stem.lerp(end,0.21) + Vector3.UP*0.024 + bend*0.35
	var fork := stem.lerp(end,0.43) + bend + sag*0.51
	var elbow := stem.lerp(end,0.73) + bend*0.55 + sag
	var width := 0.037*reach + 0.012
	var bud := elbow.lerp(end,0.56) + sag*0.20
	var paths := [[stem, collar, fork, elbow, bud, end], [stem, fork, elbow, end], [stem, end]]
	_branch(paths[lod],width,[5,3,3][lod])
	var seed_base := rng.randi()
	for sign_x in [-1,1]:
		rng.seed = seed_base + sign_x
		var base := fork.lerp(elbow,0.34 if sign_x > 0 else 0.0)
		var tip: Vector3 = base + (out*0.53 + side*sign_x*rng.randf_range(0.52,0.95) + Vector3.UP*rng.randf_range(0.1,0.52))*size
		var joint := base.lerp(tip,0.55)+Vector3.DOWN*0.11*size
		if lod == 0:
			_branch([base, joint,tip],width*0.43,3)
		elif lod == 1:
			_branch([base, tip],width*0.48,3)
		_sprays(base,tip,size,joint)
	rng.seed = seed_base
	_sprays(elbow,end,size,bud,true)
	rng.seed = seed_base + 2
	_sprays(fork,elbow,size,fork.lerp(elbow,0.5),false,true)


# Her demeti kendi dalına sapından bağla. Uzakta aynı demetin az sayıda geniş yüzünü tut.
func _sprays(base: Vector3, tip: Vector3, size: float, joint: Vector3, outer := false, inner := false) -> void:
	var axis := base.direction_to(tip)
	var across := axis.cross(Vector3.UP).normalized()
	var count: int = [10,3 if inner else 4,2 if outer else 1][lod]
	for j in count:
		var t := fmod(0.64 + j*0.382,1.0) if lod < 2 else 0.2
		var origin := base.lerp(tip,t)
		if lod == 0:
			origin = base.lerp(joint,t*2.0) if t < 0.5 else joint.lerp(tip,t*2.0-1.0)
		var spread := sin(j*2.4)*1.25
		var dir := (axis + across*spread + Vector3.UP*rng.randf_range(-0.31,0.44)).normalized()
		var cross_dir := dir.cross(Vector3.UP).normalized().rotated(dir,j*1.13+rng.randf_range(-0.87,0.87))
		var length: float = rng.randf_range(0.65,0.98)*size*[1.0,1.31,1.89][lod]
		var half := cross_dir * length * (0.64 if lod == 2 else 0.48)
		var offset := Vector2(rng.randi_range(0,1),rng.randi_range(0,1))*0.5
		var first := needles.pos.size()
		var start := origin-dir*length*0.06
		var finish := start + dir*length
		needles.pos.append_array(PackedVector3Array([start-half, start+half, finish+half, finish-half]))
		needles.quad(first,first+1,first+2,first+3)
		for k in 4:
			var v := -1.0 if k == 0 or k == 3 else 1.0
			var n := (dir*0.52 + Vector3.UP*0.72 + cross_dir*v*0.62).normalized()
			needles.normal.append(n)
			needles.uv.append(offset + Vector2(0.002 if k < 2 else 0.498,0.25+v*0.248))
			var brightness := (0.65 if k < 2 else 0.94) * (0.88+size*0.08)
			needles.color.append(Color(brightness,brightness,brightness*0.94))
