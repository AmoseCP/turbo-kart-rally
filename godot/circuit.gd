extends Node3D

var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/race.json"))
var length: float = data.length
var points := PackedVector3Array()
var boxes := []
var props := []

func _ready():
	for p in data.points:
		points.append(Vector3(p[0], p[1], p[2]))
	var track = preload("res://assets/circuit.glb").instantiate()
	add_child(track)
	for mesh in track.find_children("*","MeshInstance3D",true,false):
		for i in mesh.mesh.get_surface_count():
			var mat = mesh.get_active_material(i)
			if mat is StandardMaterial3D:
				mat.vertex_color_use_as_albedo = true
	for key in data.instances:
		var original = track.find_child(key, true, false)
		var rows = data.instances[key]
		var batch := MultiMesh.new()
		batch.mesh = original.mesh
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.instance_count = rows.size()
		for i in rows.size():
			var m = rows[i]
			var xform := Transform3D(Vector3(m[0],m[1],m[2]), Vector3(m[4],m[5],m[6]),
				Vector3(m[8],m[9],m[10]), Vector3(m[12],m[13],m[14]))
			batch.set_instance_transform(i, xform)
			batch.set_instance_color(i, Color(m[16],m[17],m[18]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = batch
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		original.add_sibling(node)
		original.queue_free()
	for b in data.boxes:
		var box = preload("res://assets/item_box.glb").instantiate()
		add_child(box)
		box.position = at(b[0],b[1]) + Vector3.UP * 1.35
		boxes.append({s=b[0], x=b[1], node=box, cooldown=0.0})
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-53,-35,0)
	sun.light_energy = 1.12
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 58
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("167fdf")
	sky.sky_horizon_color = Color("a2eeff")
	sky.sky_curve = 0.38
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("e1efff")
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_density = 0.0012
	env.fog_light_color = Color("a2eaff")
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

func sample(s: float):
	return data.points[floori(fposmod(s,length)/length*points.size()) % points.size()]

func center(s: float) -> Vector3:
	var u := fposmod(s,length)/length*points.size()
	var i := floori(u)
	return points[i % points.size()].lerp(points[(i+1)%points.size()],u-i)

func forward(s: float) -> Vector3:
	return (center(s+1)-center(s-1)).normalized()

func at(s: float, x: float) -> Vector3:
	return center(s) + forward(s).cross(Vector3.UP).normalized()*x

func distance_to_s(a: float, b: float) -> float:
	return wrapf(b-a,-length/2,length/2)

func animate(dt):
	for box in boxes:
		box.cooldown = maxf(0,box.cooldown-dt)
		box.node.visible = box.cooldown <= 0
		box.node.rotate_y(dt*1.9)

func clear_items():
	for box in boxes:
		box.cooldown = 0
	for prop in props:
		prop.node.queue_free()
	props.clear()
