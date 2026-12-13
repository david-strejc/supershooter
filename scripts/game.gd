extends Node3D

const Stage = preload("stage.gd")
const Overlay = preload("overlay.gd")
const Sound = preload("sound.gd")
const ROUTES = ["RED MESA", "SWITCHYARD", "NIGHT SHIFT"]
const BOSSES = ["THE SORTER", "EXPRESS", "POSTMASTER"]
const TITLES = ["ZIPLINE", "BUCKSHOT", "NEEDLE", "COMET", "VOLT"]
const COLORS = [Color("31fafa"),Color("ffb22b"),Color("ff59bc"),Color("b1ff4b"),Color("87bfff")]
const DELAY = [0.087,0.44,0.31,0.55,0.205]
const DAMAGE = [10,12,39,65,21]
const REACH = [12.5,6.6,17.0,12.0,8.5]
const RED = Color("ff3053")
const GOLD = Color("ffbf24")
const CYAN = Color("39efff")
const Routes = preload("routes.gd")
const CHECKS = Routes.CHECKS
const EXITS = Routes.EXITS
enum Mode { TITLE, RUN, PAUSE, DOWN, TRANSIT, END }

var scene = Stage.new()
var hud = Overlay.new()
var sound = Sound.new()
var mode = Mode.TITLE
var level = 0
var finish = 0
var platforms = []
var foes = []
var shots = []
var drops = []
var effects = []
var debris = []
var blasts = []
var step_timer = 0.0
var position2 = Vector2(2,0)
var speed = Vector2.ZERO
var grounded = true
var facing = 1
var dash_dir = 1
var dash = 0.0
var dash_lock = 0.0
var dodge_buffer = 0.0
var jump_buffer = 0.0
var grace = 0.0
var double_jump = true
var immune = 0.0
var drop_time = 0.0
var slot = 0
var locks = [0.0,0.0,0.0,0.0,0.0]
var recoil = 0.0
var angle = 0.0
var health = 6
var score = 0
var saved_score = 0
var checkpoint = false
var defeated = false
var boss
var clock = 0.0
var elapsed = 0.0
var shake = 0.0
var hit_stop = 0.0
var banner = ""
var banner_time = 0.0
var chain = 0
var chain_time = 0.0
var last_slot = -1
var mouse_aim = false
var shooting = false
var muted = false
var perk = -1
var power = 1.0
var dash_delay = 0.52
var armor = 0
var lane_count = 0

func _ready():
	add_child(scene)
	add_child(sound)
	var layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.hero.hide()
	scene.shadow.hide()

func _input(e):
	if e is InputEventKey and e.echo:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		shooting = e.pressed and mode == Mode.RUN
		mouse_aim = shooting
	if not e.is_pressed():
		return
	var key = e.keycode if e is InputEventKey else KEY_NONE
	var pad = e.button_index if e is InputEventJoypadButton else -1
	var click = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT
	var accept = key in [KEY_SPACE,KEY_ENTER] or pad == JOY_BUTTON_A or click
	if key == KEY_M:
		muted = not muted
		AudioServer.set_bus_mute(0,muted)
	if key == KEY_F11:
		var window = get_window()
		window.mode = Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if key == KEY_ESCAPE or pad == JOY_BUTTON_START:
		if mode in [Mode.RUN,Mode.PAUSE]:
			mode = Mode.PAUSE if mode==Mode.RUN else Mode.RUN
			shooting = false
		elif mode == Mode.TITLE:
			get_tree().quit()
		else:
			mode = Mode.TITLE
		return
	if mode == Mode.RUN:
		if key in [KEY_W,KEY_UP,KEY_SPACE] or pad==JOY_BUTTON_A:
			jump_buffer = 0.14
		if key in [KEY_SHIFT,KEY_K] or pad==JOY_BUTTON_B or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_RIGHT):
			dodge_buffer = 0.12
		if key >= KEY_1 and key <= KEY_5:
			equip(key-KEY_1)
		if key in [KEY_Q,KEY_E,KEY_TAB] or pad in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER] or (e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]):
			var back = key==KEY_Q or pad==JOY_BUTTON_LEFT_SHOULDER or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_WHEEL_UP)
			equip(posmod(slot + (-1 if back else 1),5))
	elif mode == Mode.TRANSIT:
		if key in [KEY_1,KEY_2,KEY_3] or accept or pad in [JOY_BUTTON_X,JOY_BUTTON_Y]:
			perk = key-KEY_1 if key in [KEY_1,KEY_2,KEY_3] else (1 if pad==JOY_BUTTON_X else 2 if pad==JOY_BUTTON_Y else 0)
			if click:
				perk = clampi(int((get_viewport().get_mouse_position().x-145)/330),0,2)
			if perk == 0:
				power += 0.22
			if perk == 1:
				dash_delay *= 0.72
			if perk == 2:
				armor += 2
			level += 1
			saved_score = score
			start_level(false)
	elif accept or key == KEY_R:
		if mode == Mode.PAUSE:
			mode = Mode.RUN
		elif mode == Mode.DOWN:
			start_level(checkpoint)
		else:
			level = 0
			saved_score = 0
			elapsed = 0
			slot = 0
			power = 1
			dash_delay = 0.52
			perk = -1
			armor = 0
			start_level(false)

func equip(next):
	if slot != next:
		slot = next
		recoil = 0.22
		sound.play_fx("swap")

func start_level(saved):
	mode = Mode.RUN
	checkpoint = saved
	defeated = false
	score = saved_score
	health = 6+armor
	clock = 0
	finish = EXITS[level]
	platforms.clear()
	lane_count = Routes.GROUND[level].size()
	var spans = Routes.GROUND[level]+Routes.UPPER[level]
	for i in spans.size():
		var p = spans[i]
		platforms.append(Vector4(p[0],p[1],p[2],int(i>=lane_count)))
	scene.route(level,platforms,CHECKS[level],finish)
	position2 = Vector2(CHECKS[level] if saved else 2,0)
	speed = Vector2.ZERO
	grounded = true
	double_jump = true
	facing = 1
	shooting = false
	immune = 0
	shake = 0
	dash = 0
	dash_lock = 0
	jump_buffer = 0
	dodge_buffer = 0
	drop_time = 0
	grace = 0
	angle = 0
	hit_stop = 0
	recoil = 0
	locks.fill(0.0)
	chain = 0
	last_slot = -1
	foes.clear()
	drops.clear()
	shots.clear()
	effects.clear()
	debris.clear()
	blasts.clear()
	for i in lane_count:
		var p = platforms[i]
		var left = maxf(p.x+1,9.5)
		var right = minf(p.y-1,finish-12)
		if right-left > 2 and right > position2.x:
			spawn("wheel",Vector2(right-1,p.z+0.52),left,right)
	for i in range(lane_count,platforms.size()):
		var p = platforms[i]
		if p.x<finish-14 and p.y>position2.x:
			spawn("wasp",Vector2((p.x+p.y)/2,p.z+0.94),p.x,p.y)
		if i%3 == 0 and p.x>position2.x:
			var spot = Vector2(p.x+0.78,p.z+0.58)
			drops.append([spot,scene.model(scene.stage,"medkit",v3(spot))])
	boss = spawn(["sorter","express","warden"][level],Vector2(finish-5,2.9),finish-11,finish-2)
	boss.node.scale = Vector3.ONE*(0.88+level*0.095)
	scene.beacon.text = "SAVED" if saved else "SAVE"
	scene.hero.show()
	scene.follow(1,position2,1,finish,0)
	scene.pose(0,position2,speed,0,true,1,0,slot,0,0,0)
	announce("0%d    /    %s" % [level+1,ROUTES[level]])
	sound.play_fx("save")

func announce(words):
	banner = words
	banner_time = 1.34

func v3(p):
	return Vector3(p.x,p.y,0)

func spawn(kind, p, left, right):
	var elite = kind in ["sorter","express","warden"]
	var hp = (1100+level*580) if elite else (56 if kind=="wheel" else 45)+level*14
	var enemy = {"node":scene.model(scene.stage,kind,v3(p)),"type":kind,"p":p,"home":p,
		"left":left,"right":right,"hp":hp,"max":hp,"timer":1.1,"flash":0.0,"dir":-1,
		"radius":1.23 if elite else 0.55,"stun":0.0,"pattern":0}
	foes.append(enemy)
	return enemy

func floor_at(x, y):
	var floor_y = -100.0
	for p in platforms:
		if x >= p.x-0.18 and x <= p.y+0.18 and y >= p.z-0.01 and (drop_time<=0 or p.w==0):
			floor_y = maxf(floor_y,p.z)
	return floor_y

func move_player(dt, axis, held, down):
	jump_buffer -= dt
	dodge_buffer -= dt
	dash_lock -= dt
	immune -= dt
	drop_time -= dt
	grace = 0.097 if grounded else grace-dt
	if axis:
		facing = signi(axis)
	if dodge_buffer>0 and dash_lock<=0:
		dodge_buffer = 0
		dash_dir = facing
		dash = 0.147
		dash_lock = dash_delay
		immune = maxf(immune,0.22)
		sound.play_fx("dash")
	if jump_buffer>0 and (grace>0 or double_jump):
		jump_buffer = 0
		dash = 0
		if down and grounded and position2.y>1.5:
			drop_time = 0.19
			speed.y = -4
		else:
			if grace<=0:
				double_jump = false
			speed.y = 14.35 if grace>0 else 13.25
			burst(position2,CYAN,7)
			sound.play_fx("jump")
		grounded = false
		grace = 0
	if dash>0:
		dash -= dt
		speed = Vector2(24*dash_dir,0)
		if int(clock*120)%3 == 0:
			line(position2+Vector2(0,randf_range(0.37,1.3)),position2+Vector2(-dash_dir*1.65,0.8),CYAN,0.15,5)
	else:
		speed.x = move_toward(speed.x,axis*9.15,(126 if grounded else 88)*dt)
		speed.y = maxf(-23,speed.y-(53 if speed.y>0 and not held else 34 if speed.y>0 else 42)*dt)
	position2.x = clampf(position2.x+speed.x*dt,0,finish+1.25)
	var ground = floor_at(position2.x,position2.y)
	position2.y += speed.y*dt
	var landed = position2.y<=ground and speed.y<=0
	if landed:
		if not grounded and speed.y < -7:
			sound.play_fx("land",-12)
			burst(Vector2(position2.x,ground),Color("ffcd86"),5)
		position2.y = ground
		speed.y = 0
		double_jump = true
	grounded = landed
	if position2.y < -4:
		immune = 0
		hurt()
		var safe_x = 2.0
		for i in lane_count:
			var p = platforms[i]
			if p.y<position2.x:
				safe_x = p.y-1
		position2 = Vector2(safe_x,floor_at(safe_x,2.1))
		speed = Vector2.ZERO
		dash = 0

func line(a,b,color,life,width):
	effects.append([a,b,color,life,life,width])

func burst(p,color,count):
	for i in count:
		var d = Vector2.from_angle(randf()*TAU)
		line(p+d*0.11,p+d*randf_range(0.22,1.06),color,randf_range(0.085,0.24),randf_range(2,7))

func explode(at, big = false):
	var count = 18 if big else 7
	for i in count:
		var chip = scene.box(scene.stage,v3(at),Vector3(0.126,0.082,0.117),[GOLD,RED,Color("483335")][i%3])
		var impulse = Vector3(randf_range(-6,6),randf_range(1,8),randf_range(-2,2))
		debris.append([chip,impulse,randf_range(0.28,0.62)])
	blasts.append([at,0.0,2.1 if big else 1.0])
	sound.play_fx("boom",-6.5,0.72 if big else randf_range(0.93,1.15))
	if big:
		for i in 4:
			blasts.append([at+Vector2.from_angle(i*1.67)*1.32,-0.076*(i+1),1.25])
		sound.play_fx("alarm",-9,0.6)

func tick_blasts(dt):
	for i in range(debris.size()-1,-1,-1):
		var bit = debris[i]
		bit[2] -= dt
		bit[1].y -= 23*dt
		bit[0].position += bit[1]*dt
		bit[0].rotate_x(dt*11)
		bit[0].rotate_z(dt*15)
		if bit[2]<=0:
			bit[0].queue_free()
			debris.remove_at(i)
	for i in range(blasts.size()-1,-1,-1):
		blasts[i][1] += dt
		if blasts[i][1]>=0.56:
			blasts.remove_at(i)

func damage(enemy, amount, color):
	if enemy.hp<=0:
		return
	if last_slot != slot:
		chain = mini(5,chain+1)
		last_slot = slot
		if chain>1:
			dash_lock = maxf(0,dash_lock-0.14)
	chain_time = 1.42
	enemy.hp -= roundi(amount*power*(1+0.18*(chain-1)))
	enemy.flash = 0.085
	var hit = enemy.p.move_toward(position2+Vector2.UP,enemy.radius*0.77)
	line(hit,hit,color,0.091,-78 if enemy.hp>0 else -144)
	burst(hit,color,3)
	if enemy.hp<=0:
		enemy.node.hide()
		score += (500 if enemy==boss else 50)*chain
		explode(enemy.p,enemy==boss)
		burst(enemy.p,GOLD,16)
		shake = 0.116
		hit_stop = 0.045
		sound.play_fx("break")
		if enemy==boss:
			defeated = true
			scene.gate.text = "DELIVER"
			scene.gate.modulate = CYAN
			shots.clear()
			announce("ROUTE CLEAR    /    DELIVER  >>")

func target(origin, direction, radius, ignore = []):
	var nearest = null
	var distance = radius
	for enemy in foes:
		if enemy.hp<=0 or enemy in ignore:
			continue
		var delta = enemy.p-origin
		var length = delta.length()
		if length > distance+0.001:
			continue
		if direction != 0 and delta.x*direction < -0.5:
			continue
		nearest = enemy
		distance = length
	return nearest

func combat(dt):
	for i in locks.size():
		locks[i] -= dt
	recoil = maxf(0,recoil-dt*9)
	var origin = position2+Vector2(0,1.27)
	var aim_dir = Vector2(facing,0)
	if shooting and mouse_aim:
		var pointer = get_viewport().get_mouse_position()
		var start = scene.camera.project_ray_origin(pointer)
		var ray = scene.camera.project_ray_normal(pointer)
		var destination = start-ray*(start.z/ray.z)
		aim_dir = (Vector2(destination.x,destination.y)-origin).normalized()
		if absf(aim_dir.x)>0.01:
			facing = signf(aim_dir.x)
	else:
		var victim = target(origin,0 if absf(speed.x)<0.2 else facing,REACH[slot])
		if victim:
			aim_dir = origin.direction_to(victim.p)
			if absf(aim_dir.x)>0.01:
				facing = signf(aim_dir.x)
	angle = atan2(aim_dir.y,absf(aim_dir.x))
	var fire = shooting or Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_Z) or Input.is_joy_button_pressed(0,JOY_BUTTON_X) or Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)>0.2
	if not fire or locks[slot]>0 or dash>0:
		return
	locks[slot] = DELAY[slot]
	recoil = 1
	sound.play_fx(Stage.GUNS[slot])
	shake = maxf(shake,0.034 if slot==0 else 0.067)
	var muzzle = origin+aim_dir*1.68
	line(muzzle,muzzle,COLORS[slot],0.077,-56 if slot==0 else -79)
	for pellet in (6 if slot==1 else 1):
		var dir = aim_dir.rotated((pellet-2.5)*0.085 if slot==1 else 0.0)
		var length = REACH[slot]
		var contact = null
		for enemy in foes:
			if enemy.hp<=0:
				continue
			var delta = enemy.p-origin
			var dist = delta.dot(dir)
			if dist < -0.15 or dist>length or absf(delta.cross(dir))>enemy.radius:
				continue
			if slot==2:
				damage(enemy,DAMAGE[slot],COLORS[slot])
			else:
				length = dist
				contact = enemy
		var end = origin+dir*length
		var tint = COLORS[slot]
		var start = origin+dir*minf(1.56,length)
		line(start,end,tint,0.145 if slot==2 else 0.093,7 if slot>=2 else 4)
		if slot in [0,4]:
			var corner = start.lerp(end,0.42)+dir.orthogonal()*0.128
			line(start.lerp(end,0.28),corner,tint,0.072,2)
			line(corner,start.lerp(end,0.65),tint,0.072,2)
		if slot==3:
			for enemy in foes:
				if enemy.p.distance_to(end)<2.64:
					damage(enemy,DAMAGE[slot],tint)
			explode(end)
			burst(end,tint,14)
		elif contact:
			damage(contact,DAMAGE[slot],tint)
			if slot==4:
				var previous = [contact]
				for i in 3:
					contact.stun = 0.17 if contact!=boss else 0.0
					var next = target(contact.p,0,5.75,previous)
					if not next:
						break
					line(contact.p,next.p,tint,0.156,8)
					damage(next,DAMAGE[slot],tint)
					contact = next
					previous.append(next)

func hurt():
	if immune>0 or health<=0:
		return
	health -= 1
	immune = 1.08
	shake = 0.21
	chain = 0
	last_slot = -1
	sound.play_fx("hurt")
	burst(position2+Vector2.UP,RED,14)
	if health<=0:
		mode = Mode.DOWN
		shooting = false

func tick_enemies(dt):
	var center = position2+Vector2.UP
	for enemy in foes:
		if enemy.hp<=0 or absf(center.x-enemy.p.x)>14:
			continue
		enemy.flash -= dt
		enemy.stun -= dt
		if enemy.stun<=0:
			if enemy==boss and enemy.timer>=0.32 and enemy.timer-dt<0.32:
				sound.play_fx("alarm",-16)
			enemy.timer -= dt
			if enemy.type == "wheel":
				enemy.p.x += enemy.dir*dt*(3.92+level*0.68)
				if enemy.p.x<enemy.left or enemy.p.x>enemy.right:
					enemy.dir *= -1
				enemy.node.rotation.z -= enemy.dir*dt*8
			else:
				var elite = enemy==boss
				var range_x = 3.72 if elite else 1.57
				var freq = 1.49+level*0.32 if elite else 2.4
				enemy.p = enemy.home+Vector2(sin(clock*freq+enemy.home.x)*range_x,cos(clock*2.7+enemy.home.x)*(1.36 if elite else 0.46))
				if elite and level==0:
					enemy.p.y = 1.33+absf(sin(clock*2.5))*2.2
				if elite and level==1:
					enemy.p.x = enemy.home.x-2+6.0*tanh(2.4*sin(clock*1.7))
					enemy.p.y = 1.4+absf(sin(clock*1.7))*2.55
				enemy.node.rotation.y = PI if enemy.p.x>center.x else 0
				enemy.node.rotation.z = sin(clock*6)*0.12
				if enemy.timer<0 and center.distance_to(enemy.p)<11.2:
					enemy.pattern += 1
					var pattern = enemy.pattern%3
					var rays = (3+level*2 if pattern==0 else 1+level) if elite else 1
					var aim_dir = enemy.p.direction_to(center)
					if elite and level==2 and pattern==0:
						rays = 14
					for i in rays:
						var offset = (i-(rays-1)*0.5)*(0.29 if pattern==0 else 0.15)
						if rays==14:
							offset = i*TAU/14
						var velocity = aim_dir.rotated(offset)*(6.1+level*0.78)
						shots.append([enemy.p,velocity,2.65])
					enemy.timer = (0.91-level*0.13 if pattern!=1 else 0.38) if elite else 2.04
					sound.play_fx("enemy")
		enemy.node.position = v3(enemy.p)
		enemy.node.scale = Vector3.ONE*((0.88+level*0.095 if enemy==boss else 1.0)+maxf(0,enemy.flash))
		if absf(center.x-enemy.p.x)<enemy.radius+0.21 and absf(center.y-enemy.p.y)<enemy.radius+0.56:
			hurt()
	for i in range(shots.size()-1,-1,-1):
		var shot = shots[i]
		shot[0] += shot[1]*dt
		shot[2] -= dt
		var offset = shot[0]-center
		if absf(offset.x)<0.39 and absf(offset.y)<0.82:
			shots.remove_at(i)
			hurt()
		elif shot[2]<0:
			shots.remove_at(i)

func _physics_process(dt):
	if mode!=Mode.RUN:
		return
	elapsed += dt
	hit_stop -= dt
	if hit_stop>0:
		return
	clock += dt
	tick_blasts(dt)
	step_timer -= dt
	if grounded and absf(speed.x)>4 and step_timer<=0:
		sound.play_fx("step",-19,randf_range(0.82,1.12))
		step_timer = 0.165
	sound.beat(clock,level)
	banner_time -= dt
	shake = move_toward(shake,0,dt*0.69)
	chain_time -= dt
	if chain_time<=0:
		chain = 0
		last_slot = -1
	for i in range(effects.size()-1,-1,-1):
		effects[i][3] -= dt
		if effects[i][3]<=0:
			effects.remove_at(i)
	var stick = Input.get_joy_axis(0,JOY_AXIS_LEFT_X)
	var axis = int(Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or stick>0.22) - int(Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or stick< -0.22)
	var held = Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SPACE) or Input.is_joy_button_pressed(0,JOY_BUTTON_A)
	move_player(dt,axis,held,Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)>0.5)
	combat(dt)
	tick_enemies(dt)
	if mode!=Mode.RUN:
		return
	for i in range(drops.size()-1,-1,-1):
		if health<6 and (position2+Vector2(0,0.64)).distance_to(drops[i][0])<1.17:
			health = mini(6,health+2)
			drops[i][1].queue_free()
			drops.remove_at(i)
			sound.play_fx("save")
	if not checkpoint and position2.x>=CHECKS[level]:
		checkpoint = true
		saved_score = score
		health = 6+armor
		announce("CHECKPOINT   /   REPAIRED")
		scene.beacon.text = "SAVED"
		sound.play_fx("save")
	if defeated and absf(position2.x-finish)<1.17 and position2.y<2:
		mode = Mode.TRANSIT if level<2 else Mode.END
		sound.play_fx("save")
	scene.pose(dt,position2,speed,floor_at(position2.x,position2.y),grounded,facing,angle,slot,recoil,dash,immune)
	scene.follow(dt,position2,axis if axis else 1,finish,shake)
