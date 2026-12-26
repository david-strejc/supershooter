extends Node3D

const Patrol = preload("patrol.gd")
const D = preload("dispatch.gd")
# Simulation coordinates use the 3D world's positive Y for elevation.
const CHEST = Vector2(0,1)
const Stage = preload("stage.gd")
const Overlay = preload("overlay.gd")
const Sound = preload("sound.gd")
const ROUTES = ["RED MESA", "SWITCHYARD", "NIGHT SHIFT"]
const BOSSES = ["THE SORTER", "EXPRESS", "POSTMASTER"]
const Rack = preload("arsenal.gd")
const COLORS = Rack.TYPES
const RED = Color("ff3053")
const GOLD = Color("ffbf24")
const CYAN = Color("39efff")
const Canyon = preload("canyon.gd")
const Routes = preload("routes.gd")
const CHECKS = Routes.CHECKS
const EXITS = Routes.EXITS
enum Mode { TITLE, RUN, PAUSE, DOWN, TRANSIT, END }

var arsenal = Rack.new()
var shield = 0
var collapse = 0.0
var team = preload("tandem.gd").new()
var postage = preload("postage.gd").new()
var works
var salvage = preload("salvage.gd").new()
var charges = preload("charges.gd").new()
var kit = preload("kit.gd").new()
var scene = Stage.new()
var hud = Overlay.new()
var feedback = preload("feedback.gd").new()
var sound = Sound.new()
var mode = Mode.TITLE
var level = 0
var sector = 0
var route_seed = 0
var check_x = 0
var canyon
var boss_name = ""
var finish = 0
var platforms = []
var foes = []
var shots = []
var drops = []
var effects_active = {}
var mines = []
var letters = {}
var archive = false
var page = 0
var effects = []
var debris = []
var debris_rate = 1.0
var physics_active = true
var scrap = PhysicsMaterial.new()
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
var locks = []
var recoil = 0.0
var angle = 0.0
var health = 6
var score = 0
var saved_score = 0
var checkpoint = false
var defeated = false
var boss
var duel
var clock = 0.0
var elapsed = 0.0
var hit_stop = 0.0
var banner = ""
var banner_time = 0.0
var chain = 0
var chain_time = 0.0
var last_slot = -1
var shooting = false
var wait_for_release = false
var muted = false
var show_rate = false
var perk = -1
var power = 1.0
var dash_delay = 0.52
var armor = 0
var lane_count = 0

func _ready():
	print("3D physics: ",ProjectSettings.get_setting("physics/3d/physics_engine")," / ",get_world_3d().direct_space_state.get_class())
	scrap.bounce = 0.48
	scrap.friction = 0.62
	locks.resize(Rack.DATA.size())
	locks.fill(0.0)
	add_child(scene)
	add_child(sound)
	feedback.game = self
	add_child(feedback)
	var layer = CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	hud.game = self
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scene.hero.hide()
	get_window().focus_exited.connect(release_attack)
	get_window().title = "Dead Letter - Dispatch"

func release_attack():
	shooting = false
	wait_for_release = true

func _process(_dt):
	if mode in [Mode.RUN,Mode.DOWN] and not kit.active and not archive:
		works.animate(self)
		scene.light_decks(self)

func title_screen():
	mode = Mode.TITLE
	get_window().title = "Dead Letter - Dispatch"
	sound.silence()

func max_hp():
	return 6+armor-(2 if postage.active>=0 else 0)+(2 if kit.selected[1]==1 else 0)

func _input(e):
	# A release belongs to the original press, even over a HUD control.
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not e.pressed:
		shooting = false
		return
	if feedback.panel.visible:
		return
	if e is InputEventMouseButton:
		for control in [feedback.shortcut,feedback.language]:
			if control.visible and control.get_global_rect().has_point(e.position):
				return
	if e is InputEventKey and e.echo:
		return
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		shooting = mode == Mode.RUN and not kit.active
	if archive and e is InputEventMouseButton:
		shooting = false
	if not e.is_pressed():
		return
	var key = e.keycode if e is InputEventKey else KEY_NONE
	var pad = e.button_index if e is InputEventJoypadButton else -1
	if not archive and kit.handle(self,key,pad):
		return
	var click = e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT
	var accept = key in [KEY_SPACE,KEY_ENTER] or pad == JOY_BUTTON_A or click
	if key==KEY_I or pad==JOY_BUTTON_BACK:
		archive = not archive
		shooting = false
		return
	if archive:
		var count = D.RECORDS.size()+D.LETTERS.size()+D.BOOK.size()+3
		if key in [KEY_LEFT,KEY_A] or pad==JOY_BUTTON_LEFT_SHOULDER:
			page = posmod(page-1,count)
		if key in [KEY_RIGHT,KEY_D] or accept or pad==JOY_BUTTON_RIGHT_SHOULDER:
			page = (page+1)%count
		if key==KEY_ESCAPE or pad==JOY_BUTTON_START:
			archive = false
		return
	if mode in [Mode.TITLE,Mode.PAUSE] and (key==KEY_L or pad==JOY_BUTTON_X):
		feedback.language.next()
		return
	if key == KEY_M:
		muted = not muted
		AudioServer.set_bus_mute(0,muted)
	if key==KEY_F3:
		show_rate = not show_rate
		if show_rate:
			RenderingServer.frame_post_draw.connect(hud.sample_frame)
		else:
			RenderingServer.frame_post_draw.disconnect(hud.sample_frame)
			hud.reset_rate()
	if key == KEY_F11:
		var window = get_window()
		window.mode = Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
	if mode==Mode.PAUSE and (key==KEY_Q or pad==JOY_BUTTON_Y):
		title_screen()
		return
	if key == KEY_ESCAPE or pad == JOY_BUTTON_START:
		if mode in [Mode.RUN,Mode.PAUSE]:
			mode = Mode.PAUSE if mode==Mode.RUN else Mode.RUN
			get_window().title = "Dead Letter - Paused" if mode==Mode.PAUSE else "Dead Letter - "+tr(ROUTES[level])
			shooting = false
		elif mode == Mode.TITLE:
			get_tree().quit()
		else:
			title_screen()
		return
	if mode == Mode.RUN:
		if key==KEY_TAB or pad==JOY_BUTTON_LEFT_STICK:
			team.swap(self)
		if key==KEY_R or pad==JOY_BUTTON_DPAD_UP:
			salvage.take(self)
		if canyon and (key==KEY_V or pad==JOY_BUTTON_DPAD_LEFT):
			canyon.shift(self)
		if key==KEY_F or pad==JOY_BUTTON_Y:
			charges.requested = true
		if key==KEY_C or pad==JOY_BUTTON_DPAD_RIGHT:
			charges.slot = (charges.slot+1)%4
			sound.play_fx("swap")
		if key in [KEY_W,KEY_UP,KEY_SPACE] or pad==JOY_BUTTON_A:
			jump_buffer = 0.14
		if key==KEY_SHIFT or pad==JOY_BUTTON_B:
			dodge_buffer = 0.12
		if key >= KEY_1 and key <= KEY_5:
			equip(slot/5*5+key-KEY_1)
		if key==KEY_T and not scene.melee:
			kit.change_mod(self,slot,1)
		if key==KEY_X:
			equip((slot+5)%Rack.DATA.size())
			announce(Rack.PAGES[slot/5])
		if key in [KEY_Q,KEY_E] or pad in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER] or (e is InputEventMouseButton and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]):
			var back = key==KEY_Q or pad==JOY_BUTTON_LEFT_SHOULDER or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_WHEEL_UP)
			equip(slot/5*5+posmod(slot + (-1 if back else 1),5))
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
			sector = 0
			level += 1
			saved_score = score
			start_level(false)
	elif accept or key == KEY_R:
		if mode == Mode.PAUSE:
			mode = Mode.RUN
			get_window().title = "Dead Letter - "+tr(ROUTES[level])
		elif mode == Mode.DOWN:
			start_level(checkpoint)
		else:
			level = 0
			postage = preload("postage.gd").new()
			scene.swap(false)
			salvage = preload("salvage.gd").new()
			route_seed = randi_range(10000,99999)
			sector = 0
			saved_score = 0
			elapsed = 0
			slot = kit.starter
			power = 1
			dash_delay = 0.52
			perk = -1
			armor = 0
			start_level(false)

func equip(next):
	if slot != next:
		slot = next
		effects_active.erase("JAM")
		recoil = 0.22
		sound.play_fx("swap")

func start_level(saved):
	mode = Mode.RUN
	get_window().title = "Dead Letter - "+tr(ROUTES[level])
	checkpoint = saved
	salvage.reset(self)
	arsenal = Rack.new()
	shield = 0
	collapse = 0
	scene.hero.scale = Vector3.ONE
	team = preload("tandem.gd").new()
	scene.slash = 0
	defeated = false
	score = saved_score
	postage.deal(self)
	health = max_hp()
	kit.refill()
	kit.kills = 0
	clock = 0
	canyon = Canyon.new(sector) if sector>0 else null
	if canyon:
		canyon.layout(level,route_seed)
	check_x = canyon.check_x if canyon else CHECKS[level]
	finish = canyon.finish if canyon else EXITS[level]
	boss_name = Canyon.KEEPERS[sector] if canyon else BOSSES[level]
	platforms.clear()
	var ground = canyon.ground if canyon else Routes.GROUND[level]
	lane_count = ground.size()
	var spans = ground+(canyon.upper if canyon else Routes.UPPER[level])
	for i in spans.size():
		var p = spans[i]
		platforms.append(Vector4(p[0],p[1],p[2],int(i>=lane_count)))
	if saved and level==0 and not canyon:
		platforms[5].z = 10
	scene.route(level,platforms,check_x,finish,saved,canyon)
	position2 = Vector2(check_x if saved else 2,10 if saved and scene.mesa else 0)
	speed = Vector2.ZERO
	grounded = true
	double_jump = true
	facing = 1
	shooting = false
	immune = 0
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
	mines.clear()
	charges.orbs.clear()
	charges.timer = 0
	charges.requested = false
	charges.fade = 0
	effects_active.clear()
	effects.clear()
	debris.clear()
	debris_rate = 1.0
	blasts.clear()
	for i in lane_count:
		var p = platforms[i]
		var left = maxf(p.x+1,9.5)
		var right = minf(p.y-1,finish-12)
		if scene.mesa and i in [5,7]:
			continue
		if right-left > 2 and right > position2.x:
			var kind = D.GROUND[canyon.patrols[i] if canyon else (i+level)%5]
			spawn(kind,Vector2(right-1,p.z+(0.52 if kind=="wheel" else 0.67)),left,right)
		if i%2==1 and left>position2.x and right>left+2:
			var spot = Vector2(left+1.05,p.z+0.68)
			var item = D.POWER[canyon.cells[i] if canyon else (i/2+level)%4]
			drops.append([spot,scene.model(scene.stage,item,v3(spot)),item])
	for i in range(lane_count,platforms.size()):
		var p = platforms[i]
		if p.x<finish-14 and p.y>position2.x:
			spawn(D.AIR[canyon.flyers[i-lane_count] if canyon else (i-lane_count+level)%5],Vector2((p.x+p.y)/2,p.z+0.94),p.x,p.y)
		if i%4 == 0 and p.x>position2.x:
			var spot = Vector2(p.x+0.78,p.z+0.58)
			drops.append([spot,scene.model(scene.stage,"medkit",v3(spot)),"medkit"])
	for i in [1, lane_count-2]:
		var p = platforms[i]
		var x = p.x+(p.y-p.x)*0.45
		if x>position2.x:
			spawn("bulwark",Vector2(x,p.z+0.74),p.x+0.9,p.y-0.9)
			spawn("kestrel",Vector2(x+4,p.z+4.1),x+2,x+6)
	if scene.mesa:
		for i in 5:
			spawn(["frost","wasp","bomber","medic","lancer"][i],Vector2(154+12*i,11.8),150,215)
	for i in (0 if canyon else 2):
		var index = 2*level+i
		var x = D.FRAGMENTS[level][i]
		var spot = Vector2(x,floor_at(x,14)+0.87)
		if not letters.has(index):
			drops.append([spot,scene.model(scene.stage,"letter",v3(spot)),index])
	if canyon:
		canyon.setup(self)
	works = preload("works.gd").new()
	works.build(self)
	Patrol.populate(self)
	salvage.place(self)
	var guardian = Canyon.SKINS[sector] if canyon else ["sorter","express","warden"][level]
	duel = preload("duel.gd").new(level,sector)
	boss = spawn(guardian,Vector2(finish-5,2.9),finish-11,finish-2)
	if canyon:
		boss.max = [0,1275,1780,1540,1940,1580,1730,1880,1950,2370][sector]+170*level
		boss.radius = 1.28
		boss.hp = boss.max
	boss.node.scale = Vector3.ONE*boss_scale()
	scene.beacon.text = "SAVED" if saved else "SAVE"
	scene.hero.show()
	scene.follow(0,position2,true,finish)
	scene.pose(0,position2,speed,true,1,0,slot,0,0,0)
	works.tick(self)
	announce("%02d   /   %s" % [sector+1,tr(Canyon.TITLES[sector] if canyon else ROUTES[level])])
	sound.play_fx("save")

func boss_scale():
	return (1.07 if sector in [4,6,9] else 1.87) if canyon else 0.88+level*0.095

func announce(words):
	banner = words
	banner_time = 1.34

func v3(p):
	return scene.world(p)

func spawn(kind, p, left, right):
	var elite = kind in ["sorter","express","warden"]
	var hp = (1100+level*580) if elite else (56 if kind=="wheel" else 45)+level*14+sector*4
	if kind in ["bulwark","kestrel"]:
		hp = (129 if kind=="bulwark" else 85)+level*22+sector*4
	var enemy = {"start":p,"goal":p,"hit_time":-1.0,"total":0,"tint":GOLD,"mark_until":0.0,"cut_mark":false,"node":scene.model(scene.stage,kind,v3(p)),"type":kind,"p":p,"home":p,
		"left":left,"right":right,"hp":hp,"max":hp,"timer":maxf(0.49,1.1-sector*0.09),"flash":0.0,"dir":-1,
		"poison":0,"primer":-1,"effect":-1,"remaining":0.0,"pulse":0.0,"lock":Vector2.ZERO,"tag":0.0,"radius":1.23 if elite else 0.59,"stun":0.0,"pattern":0}
	Patrol.rig(enemy)
	foes.append(enemy)
	return enemy

func floor_at(x, y):
	var floor_y = -100.0
	for p in platforms:
		if scene.mesa and not scene.mesa.high and x>34.2 and x<89 and p.w>0:
			continue
		if x >= p.x-0.18 and x <= p.y+0.18 and y >= p.z-0.01 and (drop_time<=0 or p.w==0):
			floor_y = maxf(floor_y,p.z)
	return floor_y

func mine_impact(mine):
	var y = floor_at(mine[0],mine[1].y)
	return Vector2(mine[0],maxf(-5,y)+0.43)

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
		postage.struck.clear()
		dash = 0.147
		dash_lock = dash_delay*(0.55 if kit.selected[0]==1 else 1.0)*(1.15 if kit.selected[1]==1 else 1.0)*(2.0 if effects_active.has("CHILL") else 1.0)
		immune = maxf(immune,0.22)
		sound.play_fx("dash")
	if jump_buffer>0 and (grace>0 or double_jump or (kit.selected[0]==3 and kit.third)):
		jump_buffer = 0
		dash = 0
		if down and grounded and position2.y>1.5:
			drop_time = 0.19
			speed.y = -4
		else:
			if grace<=0:
				if not double_jump:
					kit.third = false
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
	if not grounded and kit.selected[0]==2 and down and dash<=0:
		kit.slamming = true
		speed.y = -31
	var burn = not double_jump and kit.selected[0]==0 and held and jump_buffer<=0 and speed.y<4.2 and kit.fuel>0 and dash<=0
	if burn:
		if not kit.flying:
			sound.play_fx("dash",-13,1.5)
		kit.fuel = maxf(0,kit.fuel-dt*1.35)
		speed.y = move_toward(speed.y,4.0,dt*68)
		for side in [-1,1]:
			var foot = position2+Vector2(0.24*side,0.34)
			line(foot,foot+Vector2(-speed.x*0.026,-randf_range(0.57,1.23)),CYAN,0.084,4)
	kit.flying = burn
	position2.x = clampf(position2.x+speed.x*dt,0,finish+1.25)
	var ground = floor_at(position2.x,position2.y)
	position2.y += speed.y*dt
	var landed = position2.y<=ground and speed.y<=0
	if landed:
		if kit.slamming:
			explode(position2)
			for enemy in foes:
				if enemy.p.distance_to(position2)<3.5:
					damage(enemy,92,GOLD,false)
		kit.refill()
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
		if scene.mesa:
			for i in [2,3]:
				scene.mesa.reset_span(self,i)
		drop_time = 0
		position2 = Vector2(safe_x,floor_at(safe_x,14))
		speed = Vector2.ZERO
		grounded = true
		double_jump = true
		kit.refill()
		dash = 0
		# Recovery teleports to a ledge, sometimes several storeys above the pit.
		scene.follow(0,position2,true,finish)

func line(a,b,color,life,width,from_gun = false):
	effects.append([a,b,color,life,life,width,slot if from_gun else -1])

func burst(p,color,count):
	for i in count:
		var d = Vector2.from_angle(randf()*TAU)
		line(p+d*0.11,p+d*randf_range(0.22,1.06),color,randf_range(0.085,0.24),randf_range(2,7))

func fragment(part,impulse,life):
	var bounds = part.get_aabb()
	var body = RigidBody3D.new()
	# Fragments collide with the decks, never with each other or the courier.
	body.collision_layer = 0
	body.physics_material_override = scrap
	body.continuous_cd = true
	body.gravity_scale = 2.35*debris_rate*debris_rate
	body.linear_velocity = impulse*debris_rate
	body.angular_velocity = Vector3(11,0,15)*debris_rate
	var shape = CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = (bounds.size*part.global_basis.get_scale().abs()).max(Vector3.ONE*0.05)
	body.add_child(shape)
	body.transform = Transform3D(part.global_basis.orthonormalized(),part.to_global(bounds.get_center()))
	scene.stage.add_child(body)
	part.reparent(body)
	debris.append([body,life])

func debris_speed(rate):
	if rate==debris_rate:
		return
	for bit in debris:
		var body = bit[0]
		body.linear_velocity *= rate/debris_rate
		body.angular_velocity *= rate/debris_rate
		body.gravity_scale = 2.35*rate*rate
	debris_rate = rate

func explode(at, big = false, plasma = false):
	var count = 18 if big else 7
	for i in count:
		var chip = scene.box(scene.stage,v3(at),Vector3(0.126,0.082,0.117),[GOLD,RED,Color("483335")][i%3])
		var impulse = Vector3(randf_range(-6,6),randf_range(1,8),randf_range(-2,2))
		fragment(chip,impulse,randf_range(0.48,0.85))
	blasts.append([at,0.0,2.1 if big else 1.0,plasma])
	sound.play_fx("boom",-6.5,0.72 if big else randf_range(0.93,1.15))
	if big:
		for i in 4:
			blasts.append([at+Vector2.from_angle(i*1.67)*1.32,-0.076*(i+1),1.25,i%2==0])
		sound.play_fx("alarm",-9,0.6)

func tick_blasts(dt):
	for i in range(debris.size()-1,-1,-1):
		var bit = debris[i]
		bit[1] -= dt
		if bit[1]<=0:
			bit[0].queue_free()
			debris.remove_at(i)
	for i in range(blasts.size()-1,-1,-1):
		blasts[i][1] += dt
		if blasts[i][1]>=0.56:
			blasts.remove_at(i)

func damage(enemy, amount, color, from_gun = true, blade = false, source = -1, volley = -1.0):
	if enemy.hp<=0 or (enemy==boss and duel.active()):
		return
	var weapon = team.BLADE if blade else (source if source>=0 else slot)
	if (from_gun or blade) and last_slot != weapon:
		chain = mini(5,chain+1)
		last_slot = weapon
		if chain>1:
			dash_lock = maxf(0,dash_lock-0.14)
	chain_time = 1.42
	if enemy==boss and sector in [4,9] and canyon.seals>0:
		if (from_gun or blade) and canyon.key_slot!=weapon:
			canyon.key_slot = weapon
			canyon.seals -= 1
			sound.play_fx("swap")
			burst(enemy.p,CYAN,7)
		if canyon.seals:
			return
	var boost = 1.4 if effects_active.has("OVERDRIVE") else 1.0
	if kit.selected[1]==0 and chain>=3:
		boost *= 1.15
	if enemy!=boss and enemy.type=="bastion" and enemy.dir*(position2.x-enemy.p.x)>0 and not blade and weapon%5!=2 and enemy.stun<=0:
		boost *= 0.3
	if enemy.type=="scuttle" and from_gun and Patrol.guarded(enemy):
		boost *= 0.44
	if from_gun or blade:
		boost *= team.multiplier(self,enemy,blade)*salvage.power(weapon)
	if from_gun:
		if salvage.fitted[weapon]==3 and (enemy.tag>0 or enemy.remaining>0):
			boost *= 1.4
		boost *= (volley if volley>=0 else salvage.volley)*charges.combo(self,enemy,weapon)
	if from_gun and postage.active==postage.FLARE and chain>=3 and enemy.remaining<=0:
		enemy.primer = -1
		enemy.effect = 2
		enemy.remaining = 3.2
		enemy.pulse = 0.35
	if weapon%5==2 and from_gun:
		enemy.tag = 1.7
	elif enemy.tag>0:
		boost *= 1.25
	var before = enemy.hp
	enemy.hp -= roundi(amount*power*boost*(1+0.18*maxi(0,chain-1)))
	if enemy==boss:
		duel.guard(self)
	if clock!=enemy.hit_time:
		enemy.total = 0
	enemy.hit_time = clock
	enemy.total += before-maxi(0,enemy.hp)
	enemy.tint = color
	enemy.flash = 0.085
	var hit = enemy.p.move_toward(position2+CHEST,enemy.radius*0.77)
	line(hit,hit,color,0.085,(-44 if blade else -74) if enemy.hp>0 else (-72 if blade else -131))
	burst(hit,color,3)
	if enemy.hp<=0:
		for part in enemy.node.find_children("*","MeshInstance3D",true,false).slice(0,4):
			fragment(part,Vector3(randf_range(-6,6),randf_range(3,9),randf_range(-3,4)),randf_range(0.62,0.94))
		enemy.node.hide()
		kit.kills += 1
		arsenal.focus = minf(1,arsenal.focus+(0.14 if blade else 0.045))
		if blade:
			salvage.vitals(self,enemy)
		if enemy!=boss:
			salvage.drop(self,enemy)
			if from_gun and salvage.fitted[weapon]==2:
				charges.timer = maxf(0,charges.timer-1.25)
		if effects_active.has("SIPHON") or (kit.selected[1]==3 and kit.kills%4==0):
			health = mini(health+1,max_hp())
		if postage.rally>0 and health>0:
			health = mini(max_hp(),health+1)
			postage.rally = 0
			sound.play_fx("save")
		score += (500 if enemy==boss else 50)*maxi(1,chain)*(2 if postage.active>=0 else 1)
		explode(enemy.p,enemy==boss,blade or enemy.type in Patrol.AIR or enemy.effect in [0,1,3])
		burst(enemy.p,GOLD,16)
		hit_stop = 0.045
		sound.play_fx("break")
		if enemy==boss:
			defeated = true
			scene.open_gate(sector<9)
			scene.gate.modulate = CYAN
			shots.clear()
			announce("GATE OPEN    /    NEXT SECTOR  >>" if sector<9 else "DISTRICT CLEAR    >>")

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
	team.tick(self,dt)
	for i in locks.size():
		locks[i] -= dt
	recoil = maxf(0,recoil-dt*9)
	var origin = position2+Vector2(0,1.27)
	var aim_dir = Vector2(facing,0)
	if shooting and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		shooting = false
	if shooting:
		var pointer = get_viewport().get_mouse_position()
		var start = scene.camera.project_ray_origin(pointer)
		var ray = scene.camera.project_ray_normal(pointer)
		var destination = start-ray*((start.z-scene.hero.position.z)/ray.z)
		aim_dir = (Vector2(destination.x,destination.y)-origin).normalized()
	else:
		var stick = Vector2(Input.get_joy_axis(0,JOY_AXIS_RIGHT_X),-Input.get_joy_axis(0,JOY_AXIS_RIGHT_Y))
		if stick.length_squared()>0.09:
			aim_dir = stick.normalized()
	if absf(aim_dir.x)>0.01:
		facing = signf(aim_dir.x)
	angle = atan2(aim_dir.y,absf(aim_dir.x))
	var fire = shooting or Input.is_key_pressed(KEY_J) or Input.is_key_pressed(KEY_Z) or Input.is_joy_button_pressed(0,JOY_BUTTON_X) or Input.get_joy_axis(0,JOY_AXIS_TRIGGER_RIGHT)>0.5
	if wait_for_release:
		wait_for_release = fire
		return
	if not fire or dash>0:
		return
	if scene.melee:
		team.cut(self,origin,aim_dir)
		return
	if locks[slot]>0:
		return
	arsenal.fire(self,origin,aim_dir)

func hurt(status = ""):
	if immune>0 or health<=0 or effects_active.has("BARRIER"):
		return
	var cost = 2 if effects_active.has("CORROSION") else 1
	var absorbed = mini(shield,cost)
	shield -= absorbed
	health = maxi(0,health-cost+absorbed)
	if absorbed:
		sound.play_fx("ice")
		burst(position2+CHEST,CYAN,7)
	effects_active.erase("CORROSION")
	if status!="":
		effects_active[status] = 3.0 if status=="JAM" else 4.0
	immune = 1.08
	scene.flinch = 0.25
	if postage.active==postage.HEART and cost>absorbed:
		postage.rally = 2.0
	chain = 0
	last_slot = -1
	sound.play_fx("hurt")
	if kit.selected[1]==2 and health>0:
		for enemy in foes:
			if enemy.p.distance_to(position2+CHEST)<4.4:
				damage(enemy,65,RED,false)
	burst(position2+CHEST,RED,14)
	if health<=0:
		mode = Mode.DOWN
		collapse = 0.62
		explode(position2+CHEST,true,true)
		scene.hero.show()
		shooting = false

func tick_patrol(enemy, center, dt):
	var kind = enemy.type
	if kind in Patrol.GUIDE:
		Patrol.tick(self,enemy,center,dt)
		return
	if kind in ["bulwark","kestrel"]:
		team.patrol(self,enemy,center,dt)
		return
	var ground = kind in D.GROUND
	var radius = 4.1+level*0.49
	if ground:
		var rate = {"wheel":1.0,"hopper":0.7,"bastion":0.43,"jammer":0.0,"etcher":0.57}[kind]
		enemy.p.x += enemy.dir*dt*radius*rate
		if enemy.p.x<enemy.left or enemy.p.x>enemy.right:
			enemy.dir *= -1
		if kind=="wheel":
			enemy.node.rotation.z -= enemy.dir*dt*8
			return
		if kind=="hopper":
			enemy.p.y = enemy.home.y+2.67*maxf(0,sin((clock+enemy.home.x)*TAU/1.6))
		if kind in ["bastion","hopper"]:
			enemy.node.rotation.y = PI if enemy.dir<0 else 0
			return
	else:
		var phase = clock*2.4+enemy.home.x
		enemy.p = enemy.home+Vector2(sin(phase)*1.57,cos(phase)*0.46)
		enemy.node.rotation.z = sin(clock*6)*0.12
	enemy.node.rotation.y = PI if enemy.p.x>center.x else 0
	if center.distance_to(enemy.p)>11.2:
		enemy.timer = maxf(0.52,enemy.timer)
		return
	if kind=="lancer" and enemy.timer<0.44 and enemy.lock==Vector2.ZERO:
		enemy.lock = enemy.p.direction_to(center)
	if enemy.timer>0:
		return
	enemy.timer = 1.94
	if kind=="medic":
		var ally = null
		for other in foes:
			if other.hp>0 and other.hp<other.max and other!=enemy and other.p.distance_to(enemy.p)<8:
				ally = other
				break
		if ally:
			ally.hp = mini(ally.hp+36,ally.max)
			line(enemy.p,ally.p,Color("79ff93"),0.45,7)
		enemy.timer = 0.62
		return
	if kind=="bomber":
		mines.append([clampf(center.x+speed.x*0.39,enemy.p.x-4,enemy.p.x+4),enemy.p,0.89])
		sound.play_fx("alarm",-16)
		return
	var status = {"jammer":"JAM","frost":"CHILL","etcher":"CORROSION"}.get(kind,"")
	var dir = enemy.p.direction_to(center)
	if kind=="lancer":
		dir = enemy.lock
		enemy.lock = Vector2.ZERO
	for i in (3 if kind=="jammer" else 1):
		var angle_offset = (i-1)*0.31 if kind=="jammer" else 0.0
		shots.append([enemy.p,dir.rotated(angle_offset)*(17.0 if kind=="lancer" else 6.7+level*0.64),2.65,status])
	sound.play_fx("enemy")

func tick_boss(enemy, center, dt):
	if enemy.timer>=0.32 and enemy.timer-dt<0.32:
		sound.play_fx("alarm",-16)
	var phase = clock*(1.49+level*0.12+sector*0.075)+enemy.home.x
	enemy.p = enemy.home+Vector2(sin(phase)*3.72,cos(clock*2.7+enemy.home.x)*1.36)
	if level==0:
		enemy.p.y = 1.33+absf(sin(clock*2.5))*2.2
	if sector==1:
		enemy.p.y = 3.04+sin(clock*3.1)*1.76
	if sector==2:
		enemy.p.y = 1.4
		enemy.p.x -= 2.45
	if (level==1 and not canyon) or sector in [3,6]:
		enemy.p.x = enemy.home.x-2+6.0*tanh(2.4*sin(clock*1.7))
		enemy.p.y = 1.4+absf(sin(clock*1.7))*2.55
	enemy.node.rotation.y = PI if enemy.p.x>center.x else 0
	enemy.node.rotation.z = sin(clock*6)*0.12
	if enemy.timer<0 and center.distance_to(enemy.p)<11.2:
		enemy.pattern += 1
		var pattern = enemy.pattern%3
		var rays = [3,5,14][level] if pattern==0 else 1+level
		if canyon:
			rays = [0,5,7,3,14,4,5,8,7,14][sector] if pattern==0 else 2
		var dir = enemy.p.direction_to(center)
		for i in rays:
			var offset = (i-(rays-1)*0.5)*(0.29 if pattern==0 else 0.15)
			if rays==14:
				offset = i*TAU/14
			var status = ["","CHILL","CORROSION","JAM","","CORROSION","JAM","","CHILL",""][sector] if pattern==0 else ""
			shots.append([enemy.p,dir.rotated(offset)*(6.1+level*0.78+sector*0.24),2.65,status])
		enemy.timer = 0.91-level*0.13 if pattern!=1 else 0.38
		sound.play_fx("enemy")

func grant(kind):
	if kind is int:
		letters[kind] = true
		announce(tr("LETTER   /   %s     [ I ]") % tr(D.LETTERS[kind][0]))
		page = D.RECORDS.size()+kind
		score += 250
	elif kind=="medkit":
		health = mini(max_hp(),health+2)
	else:
		for status in ["JAM","CHILL","CORROSION"]:
			effects_active.erase(status)
		effects_active[kind] = [8.0,8.0,5.0,9.0][D.POWER.find(kind)]
		announce(kind)
	sound.play_fx("save")

func tick_pickups(dt):
	for id in effects_active.keys():
		effects_active[id] -= dt
		if effects_active[id]<=0:
			effects_active.erase(id)
	for i in range(drops.size()-1,-1,-1):
		var drop = drops[i]
		var item = drop[2]
		if item is String and item=="strongbox":
			continue
		if item is String and item in ["heart","shield"]:
			if salvage.collect(self,drop,dt):
				drops.remove_at(i)
			continue
		if item is Vector2i:
			salvage.animate(self,drop,dt)
		if absf(position2.x-drop[0].x)>15:
			continue
		drop[1].position.y = drop[0].y+sin(4*clock+drop[0].x)*0.11
		drop[1].rotation.y = sin(clock*2)*0.4
		if (position2+Vector2(0,0.74)).distance_to(drop[0])>1.17:
			continue
		if item is Vector2i:
			continue
		if item is String and item=="medkit" and health>=max_hp():
			continue
		grant(item)
		drop[1].queue_free()
		drops.remove_at(i)

func tick_enemies(dt):
	var center = position2+CHEST
	if duel.active():
		duel.tick(self,dt)
	for enemy in foes:
		if enemy.hp<=0 or absf(center.x-enemy.p.x)>14 or (enemy==boss and duel.active()):
			continue
		enemy.flash -= dt
		enemy.stun -= dt
		enemy.tag -= dt
		enemy.remaining -= dt
		if enemy.remaining>0 and enemy.effect in [2,5]:
			enemy.pulse -= dt
			if enemy.pulse<=0:
				enemy.pulse = 0.35
				damage(enemy,11 if enemy.effect==2 else 5*enemy.poison,Color("ff8400") if enemy.effect==2 else Color("94ff4d"),false)
				if enemy.hp<=0:
					continue
		if enemy.stun<=0:
			enemy.timer -= dt
			if enemy==boss:
				tick_boss(enemy,center,dt)
			else:
				tick_patrol(enemy,center,dt)
		Patrol.animate(enemy,clock,dt)
		enemy.node.position = v3(enemy.p)
		enemy.node.scale = Vector3.ONE*((boss_scale() if enemy==boss else 1.0)+maxf(0,enemy.flash))
		if enemy.stun>0 or (canyon and canyon.lane and (enemy.type in D.GROUND or enemy.type in Patrol.GROUND or enemy.type=="bulwark") and enemy!=boss):
			continue
		if absf(center.x-enemy.p.x)<enemy.radius+0.21 and absf(center.y-enemy.p.y)<enemy.radius+0.56:
			hurt()
	for i in range(mines.size()-1,-1,-1):
		var mine = mines[i]
		mine[2] -= dt
		if mine[2]<=0:
			var at = mine_impact(mine)
			explode(at)
			if at.distance_to(center)<2:
				hurt()
			mines.remove_at(i)
	for i in range(shots.size()-1,-1,-1):
		var shot = shots[i]
		shot[0] += shot[1]*dt
		shot[2] -= dt
		var offset = shot[0]-center
		if absf(offset.x)<0.39 and absf(offset.y)<0.82:
			shots.remove_at(i)
			if dash>0:
				dash_lock = 0
				double_jump = true
				kit.fuel = 1
				score += 100
				burst(shot[0],CYAN,9)
				sound.play_fx("swap")
				if postage.active==postage.STORM:
					charges.timer = 0
					charges.requested = true
				arsenal.focus = minf(1,arsenal.focus+0.25)
				salvage.counter = 1.25
				locks.fill(0.0)
				sound.play_fx("counter")
				announce("PERFECT DASH   /   NEXT SHOT +75%")
			else:
				hurt(shot[3])
		elif shot[2]<0:
			shots.remove_at(i)

func _physics_process(dt):
	var playing = (mode==Mode.RUN and hit_stop<=dt) or (mode==Mode.DOWN and collapse>0)
	var active = playing and not archive and not kit.active and not feedback.panel.visible
	if active!=physics_active:
		physics_active = active
		PhysicsServer3D.space_set_active(get_world_3d().space,active)
	if feedback.panel.visible:
		return
	if mode==Mode.DOWN and collapse>0 and not archive and not kit.active:
		collapse = maxf(0,collapse-dt)
		debris_speed(1.0)
		tick_blasts(dt)
		scene.hero.scale = Vector3.ONE*maxf(0.01,smoothstep(0.22,0.62,collapse))
		scene.hero.visible = collapse>0.22
		return
	if mode!=Mode.RUN or archive or kit.active:
		return
	elapsed += dt
	hit_stop -= dt
	if hit_stop>0:
		scene.follow(dt,position2,grounded,finish)
		return
	var rate = arsenal.time_scale(self,dt)
	debris_speed(rate)
	var world_dt = dt*rate
	clock += world_dt
	tick_blasts(world_dt)
	step_timer -= dt
	if not sound.music.playing:
		sound.music.play()
	banner_time -= dt
	postage.rally -= dt
	salvage.counter -= dt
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
	var previous_x = position2.x
	var previous_train = scene.mesa.train if scene.mesa else 0.0
	move_player(dt,axis,held,Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.get_joy_axis(0,JOY_AXIS_LEFT_Y)>0.5)
	if scene.mesa:
		scene.mesa.tick(self,world_dt)
	elif canyon:
		canyon.tick(self,world_dt)
	# Resolve motion in the platform's frame after gates and carriers constrain it.
	var carried = scene.mesa.train-previous_train if scene.mesa else 0.0
	if absf(position2.x-previous_x-carried)<0.0001:
		speed.x = 0
		dash = 0
	if grounded and absf(speed.x)>4 and step_timer<=0:
		sound.play_fx("step",-19,randf_range(0.82,1.12))
		step_timer = 0.165
	if dash>0 and postage.active==postage.WINGS:
		postage.dash(self)
	works.tick(self)
	if mode!=Mode.RUN:
		return
	charges.tick(self,dt)
	combat(dt)
	arsenal.guide(self,dt)
	tick_enemies(world_dt)
	if mode!=Mode.RUN:
		return
	tick_pickups(dt)
	if not checkpoint and position2.x>=check_x:
		checkpoint = true
		saved_score = score
		health = max_hp()
		announce("CHECKPOINT   /   REPAIRED")
		scene.beacon.text = "SAVED"
		sound.play_fx("save")
	if defeated and position2.x>=finish-1.17 and position2.y<2:
		if sector<9:
			print("Sector ",sector," clear in ",clock,"s, run ",elapsed,"s")
			saved_score = score
			sector += 1
			var manual = shooting
			start_level(false)
			shooting = manual
			return
		mode = Mode.TRANSIT if level<2 else Mode.END
		sound.play_fx("save")
	scene.pose(dt,position2,speed,grounded,facing,angle,slot,recoil,dash,immune)
	scene.follow(dt,position2,grounded,finish)
