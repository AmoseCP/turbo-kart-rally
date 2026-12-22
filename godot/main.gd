extends Node3D

const Kart = preload("res://kart.gd")
const Circuit = preload("res://circuit.gd")
const Hud = preload("res://hud.gd")
const LAPS = [1,3,5]
var road = Circuit.new()
var cam := Camera3D.new()
var hud = Hud.new()
var cars := []
var order := []
var player
var state := "title"
var previous := ""
var choice := 0
var field := 0
var difficulty := 1
var lap_option := 1
var timer := 0.0
var elapsed := 0.0
var start_hold := 0.0
var stick := Vector2.ZERO
var pad := -1
var music = preload("res://music.gd").new()
var sound := AudioStreamPlayer.new()
var engine := AudioStreamPlayer.new()
var handheld := false
var test := false

func _ready():
	test = "--test" in OS.get_cmdline_user_args()
	if not test and DisplayServer.get_name()!="headless":
		if not OS.has_feature("editor") and not OS.has_feature("web") and not "--windowed" in OS.get_cmdline_user_args():
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		handheld = OS.has_feature("web") or OS.has_environment("SteamDeck") or DisplayServer.screen_get_size().y<=800 or "--handheld" in OS.get_cmdline_user_args()
	if handheld:
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		get_viewport().size_changed.connect(fit)
		fit()
	add_child(road)
	for ch in road.data.roster:
		cars.append(Kart.new(ch,self))
	add_child(cam)
	cam.fov = 62
	cam.far = 1800
	hud.game = self
	add_child(hud)
	add_child(music)
	add_child(sound)
	add_child(engine)
	engine.stream = tone(72,0.25,true)
	engine.volume_db = -24
	if not test: engine.play()
	Input.joy_connection_changed.connect(on_pad)
	for id in Input.get_connected_joypads():
		on_pad(id,true)
	if not test:
		var prefs := ConfigFile.new()
		if prefs.load("user://rally.cfg")==OK:
			choice = clampi(prefs.get_value("race","car",0),0,7)
			difficulty = clampi(prefs.get_value("race","class",1),0,2)
			lap_option = clampi(prefs.get_value("race","laps",1),0,2)
	reset_grid()
	if test:
		run_test()
	elif OS.has_feature("web"):
		await RenderingServer.frame_post_draw
		JavaScriptBridge.get_interface("window").rallyReady()
	elif "--capture" in OS.get_cmdline_user_args():
		capture()

func fit():
	var size = get_viewport().size
	get_viewport().scaling_3d_scale = minf(1,minf(1280.0/size.x,800.0/size.y))

func tone(freq,seconds,loop=false):
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 22050
	wav.format = AudioStreamWAV.FORMAT_8_BITS
	var samples := PackedByteArray()
	var n := int(wav.mix_rate*seconds)
	for i in n:
		var phase = TAU*freq*i/wav.mix_rate
		samples.append(int((sin(phase)+0.45*sin(phase*3)+0.26*sin(phase*5))*68*(1 if loop else 1.0-float(i)/n)) & 255)
	wav.data = samples
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = n
	return wav

func beep(freq):
	if test: return
	sound.stream = tone(freq,0.2)
	sound.volume_db = -12
	sound.play()

func reset_grid():
	player = cars[choice]
	order = cars.duplicate()
	order.erase(player)
	order.push_back(player)
	for i in order.size():
		order[i].reset(i)
		order[i].display(road,0)
	road.clear_items()
	timer = 0
	elapsed = 0
	start_hold = 0
	camera_update(0)

func on_pad(id,connected):
	if connected and pad<0:
		pad = id
	elif not connected and id==pad:
		pad = -1
		stick = Vector2.ZERO
		pause_game()
		for other in Input.get_connected_joypads():
			if other!=id:
				pad = other
				break

func pause_game():
	if state in ["race","countdown"]:
		previous = state
		state = "pause"
		field = 0

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause_game()

func button(index):
	return pad>=0 and Input.is_joy_button_pressed(pad,index)

func axis(index):
	return Input.get_joy_axis(pad,index) if pad>=0 else 0.0

func _input(e):
	if state=="title" and e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		command(KEY_ENTER)
		return
	var key = KEY_NONE
	if e is InputEventKey and e.pressed and not e.echo:
		key = e.keycode
	elif e is InputEventJoypadButton and e.pressed:
		pad = e.device
		key = {JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_BACKSPACE,JOY_BUTTON_START:KEY_ESCAPE,
			JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_UP:KEY_UP,
			JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_Y:KEY_Y,JOY_BUTTON_LEFT_SHOULDER:KEY_E,
			JOY_BUTTON_BACK:KEY_M}.get(e.button_index,KEY_NONE)
	elif e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
		var v = signf(e.axis_value) if absf(e.axis_value)>0.6 else 0.0
		if stick[e.axis]!=v and v!=0:
			key = (KEY_LEFT if v<0 else KEY_RIGHT) if e.axis==0 else (KEY_UP if v<0 else KEY_DOWN)
		stick[e.axis] = v
	if key!=KEY_NONE:
		command(key)

func command(key):
	var confirm = key in [KEY_ENTER,KEY_SPACE,KEY_KP_ENTER]
	var back = key in [KEY_ESCAPE,KEY_BACKSPACE,KEY_P]
	var dx = int(key in [KEY_RIGHT,KEY_D])-int(key in [KEY_LEFT,KEY_A])
	var dy = int(key in [KEY_DOWN,KEY_S])-int(key in [KEY_UP,KEY_W])
	if key==KEY_F11:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	if key==KEY_M:
		AudioServer.set_bus_mute(0,not AudioServer.is_bus_mute(0))
		return
	match state:
		"title":
			if confirm or (key==KEY_ESCAPE and pad>=0):
				state = "select"
				field = 0
			elif key in [KEY_Y,KEY_ESCAPE] and not OS.has_feature("web"):
				get_tree().quit()
		"select":
			if back:
				state = "title"
			elif confirm:
				if field==3:
					if not test:
						var prefs := ConfigFile.new()
						prefs.set_value("race","car",choice)
						prefs.set_value("race","class",difficulty)
						prefs.set_value("race","laps",lap_option)
						prefs.save("user://rally.cfg")
					state = "countdown"
					reset_grid()
					timer = 3
				else:
					field = 3
			elif field==0:
				if (dy>0 and choice>=4) or (dy<0 and choice<4):
					field = 1 if dy>0 else 3
				else:
					choice = posmod(choice+dx+4*dy,8)
			else:
				field = posmod(field+dy,4)
				if field==1:
					difficulty = posmod(difficulty+dx,3)
				if field==2:
					lap_option = posmod(lap_option+dx,3)
		"countdown","race":
			if key in [KEY_ESCAPE,KEY_P]:
				pause_game()
			elif state=="race" and key in [KEY_E,KEY_X,KEY_SHIFT,KEY_Y]:
				use_item(player)
			return
		"pause","results":
			var paused = state=="pause"
			field = wrapi(field+dy+dx,0 if paused else 1,3)
			if back or (confirm and field==0):
				state = previous if paused else "title"
			elif confirm:
				state = "countdown" if field==1 else "title"
				reset_grid()
				timer = 3
	beep(660 if confirm else 440)

func award(k):
	var rank = order.find(k)
	var pool = ["banana","green_shell","mushroom"] if rank<2 else ["mushroom","red_shell","green_shell","banana","triple_mushroom"]
	if rank>=4:
		pool.append_array(["star","blue_shell","lightning"])
	k.item = pool.pick_random()
	k.count = 3 if k.item=="triple_mushroom" else 1
	k.use_delay = randf_range(1,3)
	if k==player:
		beep(940)

func use_item(k):
	if k.count<=0 or k.spin>0:
		return
	match k.item:
		"mushroom","triple_mushroom":
			k.boost = road.data.physics.mushroomBoostTime
		"lightning":
			for target in cars:
				if target!=k and target.star<=0:
					target.tiny = road.data.physics.lightningShrinkTime
					target.hit()
		"star":
			k.star = road.data.physics.starTime
			k.tiny = 0
		_:
			var node = load("res://assets/%s.glb"%k.item).instantiate()
			road.add_child(node)
			var rank = order.find(k)
			var target = null
			if rank>0 and k.item in ["red_shell","blue_shell"]:
				target = order[0 if k.item=="blue_shell" else rank-1]
			road.props.append({node=node,owner=k,s=k.s+(-3 if k.item=="banana" else 2),x=k.x,
				target=target,time=24.0 if k.item=="banana" else 9.0,speed=0 if k.item=="banana" else 76})
	k.count -= 1
	k.use_delay = 1.4
	if k.count==0:
		k.item = ""
	if k==player:
		beep(1240)

func update_items(dt):
	for p in road.props.duplicate():
		p.time -= dt
		if p.target:
			p.x = move_toward(p.x,p.target.x,dt*24)
			p.s = move_toward(p.s,p.target.s,dt*p.speed)
		else:
			p.s += dt*p.speed
		p.node.position = road.at(p.s,p.x)+Vector3.UP*0.52
		p.node.rotate_y(6*dt)
		for k in cars:
			if k!=p.owner and k.height<1.5 and absf(road.distance_to_s(k.s,p.s))<1.8 and absf(p.x-k.x)<1.65:
				k.hit()
				p.time = 0
				break
		if p.time<=0:
			p.node.queue_free()
			road.props.erase(p)

func race_step(dt,auto=false):
	elapsed += dt
	for k in cars:
		var factor = 1.0
		var throttle = 1.0
		var turn = 0.0
		var drift = false
		if k==player and not auto and k.finish<0:
			throttle = pedal()
			turn = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT) or button(JOY_BUTTON_DPAD_RIGHT))-float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT) or button(JOY_BUTTON_DPAD_LEFT))
			var analog = axis(JOY_AXIS_LEFT_X)
			if absf(analog)>0.15:
				turn = signf(analog)*(absf(analog)-0.15)/0.85
			drift = Input.is_key_pressed(KEY_SPACE) or button(JOY_BUTTON_X) or button(JOY_BUTTON_RIGHT_SHOULDER)
		else:
			var goal = road.sample(k.s+10)[5]*0.6 + (k.slot%4-1.5)*2
			turn = clampf((goal-k.x)*0.16,-1,1)
			factor = [0.84,0.92,1.0][difficulty]+clampf((player.s-k.s)/1400,-0.06,0.06)
			drift = absf(turn)>0.36
			if k.use_delay<=0:
				use_item(k)
		if k.drive(road,dt,throttle,turn,drift,factor):
			award(k)
		if k.s>=road.length*LAPS[lap_option] and k.finish<0:
			k.finish = elapsed
	for i in cars.size():
		var a = cars[i]
		for j in range(i):
			var b = cars[j]
			if absf(road.distance_to_s(a.s,b.s))<2.2 and absf(a.x-b.x)<1.9 and absf(a.height-b.height)<1:
				var push = (1.9-absf(a.x-b.x))*(1 if a.x>=b.x else -1)
				var ratio = float(a.driver.stats.weight)/(a.driver.stats.weight+b.driver.stats.weight)
				a.x += push*(1-ratio)
				b.x -= push*ratio
				if a.star>0: b.hit()
				if b.star>0: a.hit()
	update_items(dt)
	order.sort_custom(func(a,b):
		if a.finish>=0 and b.finish>=0: return a.finish<b.finish
		return a.s>b.s)
	if player.finish>=0:
		state = "results"
		field = 1
		beep(1100)

func pedal():
	var gas = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or button(JOY_BUTTON_A)
	var brake = Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or button(JOY_BUTTON_B)
	return maxf(float(gas),axis(JOY_AXIS_TRIGGER_RIGHT))-maxf(float(brake),axis(JOY_AXIS_TRIGGER_LEFT))

func _physics_process(dt):
	if state=="countdown":
		var old = ceili(timer)
		timer -= dt
		start_hold = start_hold+dt if pedal()>0.6 else 0
		if old!=ceili(timer):
			beep(480 if timer>0 else 960)
		if timer<=0:
			state = "race"
			if start_hold>0 and start_hold<1:
				player.boost = 1.25
	elif state=="race":
		race_step(dt)

func camera_update(dt):
	var k = player
	var dir = road.forward(k.s)
	var focus = road.at(k.s,k.x)
	var target = road.at(k.s+7,k.x)+Vector3.UP*(1.1+k.height*0.45)
	var pos = focus-dir*7.4+Vector3.UP*(3.6+k.height*0.65)
	if state in ["title","select"]:
		k = cars[choice]
		focus = k.model.position
		pos = focus+Vector3(2.7,1.9,4.3)
		target = focus+Vector3(-2.0,1.1,1.25)
	elif Input.is_key_pressed(KEY_C) or button(JOY_BUTTON_LEFT_STICK) or button(JOY_BUTTON_RIGHT_STICK):
		pos = focus+dir*7+Vector3.UP*3
		target = focus-dir*5+Vector3.UP
	cam.position = pos
	cam.look_at(target)
	cam.fov = move_toward(cam.fov,72 if player.boost>0 else 62,50*dt)

func _process(dt):
	if state not in ["pause","results"]:
		road.animate(dt)
		for k in cars:
			k.display(road,dt if state=="race" else 0)
		camera_update(dt)
	if state!="pause" and not test:
		music.tick(dt,state=="race",player.s>=road.length*(LAPS[lap_option]-1))
	engine.stream_paused = state!="race"
	engine.pitch_scale = 0.8+absf(player.speed)*0.055
	hud.queue_redraw()

func capture():
	if not OS.has_feature("editor"): return
	for screen in ["title","select","race","results","boxes"]:
		state = screen
		if screen=="boxes":
			player.s = road.boxes[2].s-10
			elapsed = 3
			state = "race"
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/private/tmp/kart-"+screen+".png")
	get_tree().quit()

func run_test():
	await get_tree().process_frame
	var press := InputEventJoypadButton.new()
	press.device = 0
	press.pressed = true
	press.button_index = JOY_BUTTON_A
	_input(press)
	assert(state=="select")
	press.button_index = JOY_BUTTON_B
	_input(press)
	assert(state=="title")
	pad = -1
	seed(2026)
	assert(road.boxes.size()==30 and cars.size()==8)
	command(KEY_ENTER)
	command(KEY_RIGHT)
	command(KEY_ENTER)
	lap_option = 0
	command(KEY_ENTER)
	assert(state=="countdown" and player==cars[1])
	for i in 181: _physics_process(1.0/60)
	assert(state=="race")
	player.speed = 30
	for i in 75:
		player.drive(road,1.0/60,1,1 if i<30 else -1,true,1)
	player.drive(road,1.0/60,1,0,false,1)
	assert(player.boost>0)
	var ramp = road.data.ramps[0]
	player.s = ramp.t*road.length+ramp.length-0.1
	player.x = 0
	player.drive(road,1.0/60,1,0,false,1)
	assert(player.vy>0)
	reset_grid()
	pad = 0
	on_pad(0,false)
	assert(state=="pause")
	command(KEY_ESCAPE)
	for item in road.data.items:
		player.item = item
		player.count = 1
		use_item(player)
		assert(player.count==0)
	for i in 10000:
		race_step(1.0/60,true)
		if state=="results": break
	print("TEST ",state," time=",elapsed," position=",order.find(player)+1," wheels=",player.wheels.size())
	assert(state=="results")
	command(KEY_ENTER)
	assert(state=="countdown" and player.s<0)
	get_tree().quit()
