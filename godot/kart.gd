extends RefCounted

var model: Node3D
var driver
var s := 0.0
var x := 0.0
var speed := 0.0
var steering := 0.0
var charge := 0.0
var boost := 0.0
var spin := 0.0
var star := 0.0
var tiny := 0.0
var height := 0.0
var vy := 0.0
var item := ""
var count := 0
var use_delay := 0.0
var finish := -1.0
var slot: int
var wheels := []
var flames := []

func _init(character, parent):
	driver = character
	model = load("res://assets/%s.glb" % driver.id).instantiate()
	parent.add_child(model)
	for wheel in model.find_children("wheel*", "Node3D", true, false):
		if wheel.name in ["wheelFL","wheelFR","wheelRL","wheelRR"]:
			wheels.append(wheel)
	for side in [-1,1]:
		var flame := MeshInstance3D.new()
		var shape := SphereMesh.new()
		shape.radius = 0.14
		shape.height = 1.5
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shape.material = mat
		flame.mesh = shape
		model.add_child(flame)
		flame.position = Vector3(side*0.5,0.35,-1.48)
		flame.rotation.x = PI/2
		flames.append(flame)

func reset(index):
	slot = index
	s = -8.0 - index*5.2
	x = -4.5 if index%2==0 else 4.5
	speed = 0
	steering = 0
	boost = 0
	charge = 0
	spin = 0
	star = 0
	tiny = 0
	height = 0
	vy = 0
	item = ""
	count = 0
	finish = -1

func hit():
	if star <= 0 and spin <= 0:
		spin = 1.1
		speed *= 0.32
		boost = 0
		charge = 0

func drive(road, dt: float, throttle: float, turn: float, drift: bool, factor: float):
	var tuning = road.data.physics
	for field in ["boost","spin","star","tiny","use_delay"]:
		set(field,maxf(0,get(field)-dt))
	var stats = driver.stats
	var top: float = (tuning.maxSpeed + 1.4*(stats.speed-3))*factor
	if tiny > 0:
		top *= 0.62
	if absf(x)>12 and star<=0 and boost<=0:
		top *= tuning.offroadMaxSpeedFactor
	if boost > 0 or star > 0:
		top += tuning.boostSpeedBonus
		throttle = 1
	if spin > 0:
		throttle = 0
		turn = 0
	var accel: float = tuning.accel + (stats.accel-3)*2
	if throttle < 0:
		accel = tuning.brakeDecel
	elif throttle == 0:
		accel = tuning.coastDecel
	elif boost > 0 or speed > top:
		accel = 68
	speed = move_toward(speed, throttle*(top if throttle>0 else tuning.reverseMaxSpeed),accel*dt)
	if drift and speed>12 and spin<=0:
		if charge==0 and height==0:
			vy = 4.8
		charge += dt * (0.25+0.75*absf(turn))
	else:
		if charge>=0.9:
			boost = maxf(boost,1.5 if charge>=3 else (1.0 if charge>=1.9 else 0.55))
		charge = 0
	steering = move_toward(steering,turn,dt*(4.2+stats.handling*0.45))
	# Track-relative driving. Bends push the kart toward the outside of the turn.
	var bend: float = road.forward(s).signed_angle_to(road.forward(s+8),Vector3.UP)/8
	var lateral: float = steering*(0.49+0.025*stats.handling)*(1.2 if charge>0 else 1.0)
	x += (lateral*speed + clampf(bend*speed*speed*0.25,-13,13))*dt
	var p = road.sample(s)
	var wall := clampf(x,-p[3]+1.3,p[4]-1.3)
	if x != wall:
		speed *= 0.72
		x = wall - signf(x)*0.35
	var advance := speed*dt*(1-absf(steering)*0.055)
	s += advance
	var floor_y := 0.0
	for r in road.data.ramps:
		var d: float = road.distance_to_s(r.t*road.length,s)
		if absf(x)<=r.halfWidth and d>=0:
			if d<r.length:
				floor_y = r.height*d/r.length
			elif d-advance<r.length and speed>12:
				vy = 10
				if drift:
					boost = maxf(boost,1)
	vy -= tuning.gravity*dt
	height = maxf(floor_y,height+vy*dt)
	if height<=floor_y:
		vy = 0
	for pad in road.data.pads:
		var d: float = road.distance_to_s(pad.t*road.length,s)
		if d>=0 and d<pad.length and absf(x-pad.lateral)<pad.halfWidth:
			boost = maxf(boost,0.88)
	if item.is_empty() and height<2:
		for box in road.boxes:
			if box.cooldown<=0 and absf(x-box.x)<2.1 and absf(road.distance_to_s(s,box.s))<1.7:
				box.cooldown = 3.0
				return true
	return false

func display(road,dt):
	model.position = road.at(s,x) + Vector3.UP*(height+0.06)
	model.look_at(model.position+road.forward(s),Vector3.UP,true)
	model.rotate_object_local(Vector3.UP,spin*TAU*2/1.1-steering*(0.48 if charge>0 else 0.23))
	model.rotate_object_local(Vector3.RIGHT,-vy*0.014)
	model.scale = Vector3.ONE*(0.58 if tiny>0 else 1.12)
	for w in wheels:
		w.rotate_object_local(Vector3.RIGHT,speed*dt*3)
	for f in flames:
		f.visible = boost>0 or star>0 or charge>=0.9
		f.mesh.material.albedo_color = Color.GOLD if boost>0 else (Color.MAGENTA if charge>=3 else (Color.ORANGE if charge>=1.9 else Color.CYAN))
