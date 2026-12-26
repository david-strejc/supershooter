extends SceneTree

const Pilot = preload("pilot.gd")

var game
var failed = false
var recording = "--record" in OS.get_cmdline_user_args()
var recorded_ticks = 0

func _initialize():
	call_deferred("run")

func check(condition, message):
	if not condition:
		failed = true
		push_error(message)

func capture(title):
	if recording:
		return
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	check(image.save_jpg("res://build/"+title+".jpg",0.89)==OK,"Save "+title)
	if title=="mesa":
		# A foreground canvas once covered every mesh while leaving the HUD intact.
		var brass = 0
		var rail = 0
		for x in range(375,543):
			for y in range(381,496):
				var color = image.get_pixel(x,y)
				if color.r>0.55 and color.g>0.26 and color.b<0.31:
					brass += 1
		for x in range(320,901):
			for y in range(507,570):
				var color = image.get_pixel(x,y)
				if color.r>0.85 and color.g>0.48 and color.b<0.32:
					rail += 1
		check(brass>18 and rail>180,"Missing courier or platform")

func key(code,pressed=true):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code):
	key(code)
	key(code,false)

func ticks(count):
	for i in count:
		game._physics_process(1.0/120.0)

func manual_attacks():
	var victim = game.foes[0]
	victim.p = game.position2+Vector2(-1,3)
	var hp = victim.hp
	game.combat(0.1)
	check(game.facing==1 and game.angle==0 and game.locks[0]<=0,"Idle never tracks or fires at a nearby enemy")
	key(KEY_J)
	game.combat(0.1)
	check(game.locks[0]>0 and victim.hp==hp and game.angle==0 and game.facing==1,"Keyboard fire follows facing")
	game.get_window().focus_exited.emit()
	game.combat(0.2)
	check(game.locks[0]<=0,"Focus loss stops held attacks")
	key(KEY_J,false)
	game.combat(0.1)
	Pilot.point(Vector2(-1,1).normalized())
	game.combat(0.1)
	check(game.facing== -1 and is_equal_approx(game.angle,PI/4) and game.locks[0]<=0,"Stick aims without shooting")
	Pilot.point(Vector2.ZERO)
	Pilot.mouse(MOUSE_BUTTON_LEFT,true)
	game.combat(0.1)
	check(game.shooting and game.locks[0]>0,"Mouse press fires")
	Pilot.mouse(MOUSE_BUTTON_LEFT,false,Vector2(1000,655))
	game.combat(0.2)
	check(not game.shooting and game.locks[0]<=0,"Mouse release stops fire")
	game.start_level(false)

func debris_contact():
	check(ProjectSettings.get_setting("physics/3d/physics_engine")=="Jolt Physics","Jolt selected")
	var chip = game.scene.box(game.scene.stage,Vector3(3,0.5,0),Vector3.ONE*0.16,game.GOLD)
	game.fragment(chip,Vector3.DOWN*3,1.0)
	var body = game.debris.back()[0]
	body.angular_velocity = Vector3.ZERO
	var bounced = false
	for i in 32:
		await physics_frame
		if body.linear_velocity.y>0.15 and body.position.y>0:
			bounced = true
			break
	check(bounced,"Explosion fragments rebound from the Red Mesa deck")
	game.debris_speed(0.28)
	check(is_equal_approx(body.gravity_scale,2.35*0.28*0.28),"Bullet time scales rigid body gravity")
	game.debris_speed(1.0)
	game.tick_blasts(1.1)
	check(game.debris.is_empty(),"Expired physics bodies leave the stage")

func steady_camera():
	var camera = game.scene.camera
	var initial = camera.transform
	key(KEY_J)
	key(KEY_SPACE)
	tap(KEY_F)
	var moved = false
	for i in 115:
		ticks(1)
		moved = moved or not camera.transform.is_equal_approx(initial)
	key(KEY_J,false)
	key(KEY_SPACE,false)
	check(game.grounded and not moved,"Ordinary jump, firing and grenade keep the view still")
	game.start_level(true)
	var raised = camera.transform
	key(KEY_A)
	ticks(13)
	key(KEY_A,false)
	ticks(60)
	check(game.position2.x<game.check_x and camera.transform.is_equal_approx(raised),"Reversing and releasing inside the dead zone preserves framing")
	game.start_level(false)
	check(camera.transform.is_equal_approx(initial),"Retry resets camera without drifting")
	game.start_level(true)
	game.position2 = Vector2(142,-4.1)
	game.scene.follow(0,game.position2,false,game.finish)
	ticks(1)
	check(game.grounded and game.position2.y==10 and camera.is_position_in_frustum(game.scene.hero.position+Vector3.UP*2),"Ledge recovery reframes immediately")
	game.start_level(false)

func handling():
	key(KEY_D)
	ticks(14)
	check(game.scene.body.find_children("*","MeshInstance3D",true,false).size()>=14,"Full 3D courier")
	check(game.speed.x>9,"Accelerate within 117ms")
	tap(KEY_SHIFT)
	ticks(6)
	check(game.speed.x>=23 and game.immune>0,"Invulnerable dash")
	key(KEY_SPACE)
	ticks(4)
	check(game.dash<=0 and game.speed.y>12,"Jump cancels dash")
	ticks(39)
	tap(KEY_SPACE)
	ticks(2)
	check(not game.double_jump and game.speed.y>11,"Double jump")
	tap(KEY_SPACE)
	ticks(12)
	check(game.jump_buffer>0,"Third jump blocked")
	key(KEY_D,false)
	tap(KEY_ESCAPE)
	var frozen = game.position2
	ticks(60)
	check(game.position2==frozen,"Pause")
	tap(KEY_ESCAPE)
	for i in 6:
		game.immune = 0
		game.hurt()
	check(game.mode==game.Mode.DOWN,"Health depleted")
	tap(KEY_R)
	check(game.health==6 and game.position2.x==2,"Fresh retry")

func encounters():
	var units = {}
	for enemy in game.foes:
		units[enemy.type] = enemy
	for kind in game.D.GROUND + game.D.AIR:
		check(units.has(kind),"Patrol "+kind)
	var shield = units.bastion
	game.position2 = shield.p+Vector2(-3,0)
	game.damage(shield,10,Color.RED)
	check(shield.hp==shield.max-3,"Front armor")
	game.equip(2)
	game.damage(shield,10,Color.RED)
	check(shield.hp<shield.max-13 and shield.tag>0,"Piercing tag")
	var medic = units.medic
	medic.timer = 0
	medic.home = shield.p+game.CHEST
	game.tick_patrol(medic,shield.p,0.01)
	check(shield.hp==shield.max,"Repair pulse")
	var old = units.hopper.home.y
	game.clock = 0.4+ceilf(units.hopper.home.x/1.6)*1.6-units.hopper.home.x
	game.tick_patrol(units.hopper,shield.p,0.01)
	check(units.hopper.p.y>old+2,"Spring leap")
	for kind in ["jammer","etcher","frost","lancer","bomber"]:
		var unit = units[kind]
		unit.timer = 0
		game.tick_patrol(unit,unit.p+Vector2(3,0),0.01)
		if kind=="bomber":
			check(game.mines.size()==1,"Fuse armed")
		elif kind=="lancer":
			check(game.shots.back()[1].length()>15,"Lance speed")
		else:
			var status = {"jammer":"JAM","etcher":"CORROSION","frost":"CHILL"}[kind]
			check(game.shots.back()[3]==status,"Shot carries "+kind)
			game.immune = 0
			game.hurt(status)
			check(game.effects_active.has(status),"Affliction "+status)
			if kind=="jammer":
				game.equip(1)
				check(not game.effects_active.has("JAM"),"Switch clears jam")
	check(game.health==2,"Corrosion amplifies next hit")
	game.grant("BARRIER")
	game.immune = 0
	game.hurt()
	check(game.health==2 and game.effects_active.size()==1,"Barrier and purge")
	game.grant("SIPHON")
	game.damage(shield,500,Color.RED)
	check(game.health==3,"Siphon on kill")
	game.grant("OVERDRIVE")
	game.grant("RUSH")
	check(game.effects_active.size()==4,"Stacking cells")
	game.tick_pickups(10)
	check(game.effects_active.is_empty(),"Expiry")
	game.equip(0)
	game.start_level(true)
	check(game.position2==Vector2(122,10),"Raised checkpoint respawn")
	game.slot = 0
	game.start_level(false)

func builds():
	# Holding fire cannot skip a sweep. A missed read never opens the guard.
	game.start_level(true)
	game.position2 = Vector2(game.finish-12,0)
	game.damage(game.boss,9999,Color.RED)
	var guard_hp = game.boss.hp
	key(KEY_J)
	ticks(200)
	key(KEY_J,false)
	check(game.duel.active() and game.duel.failures==1 and game.boss.hp==guard_hp,"Unanswered sweep holds against sustained fire")
	for i in 200:
		if game.duel.remaining<0.42:
			break
		ticks(1)
	key(KEY_SPACE)
	ticks(80)
	key(KEY_SPACE,false)
	check(game.duel.cleared==1,"Jump clears a sweep "+str([game.position2,game.duel.remaining,game.duel.failures,game.mode,game.health]))
	# A dash can cross the portal in the air and land against the end stop.
	game.damage(game.boss,9999,Color.RED)
	game.position2 = Vector2(game.finish+1.25,2.1)
	game.speed.y = -7
	ticks(15)
	check(game.sector==1,"Landing past the portal completes the sector")
	game.sector = 0
	game.saved_score = 0
	game.start_level(false)
	var a = game.Canyon.new(6)
	var b = game.Canyon.new(6)
	var c = game.Canyon.new(6)
	a.layout(0,177)
	b.layout(0,177)
	c.layout(0,178)
	check(a.upper==b.upper and a.cells==b.cells and a.patrols==b.patrols,"Checkpoint reproduces route")
	check(a.upper!=c.upper and a.cells!=c.cells and a.patrols!=c.patrols and a.ground==c.ground,"Run variation with safe main route")
	for zone in 3:
		var distance = game.EXITS[zone]
		for index in range(1,10):
			var layout = game.Canyon.new(index)
			layout.layout(zone,177)
			distance += layout.finish
			check(layout.ground.any(func(p): return p[0]<=layout.check_x and p[1]>=layout.check_x and p[2]==0),"Checkpoint on level ground")
			var arena = layout.ground.back()
			check(is_equal_approx(layout.depth((arena[0]+arena[1])*0.5),(layout.depth(arena[0])+layout.depth(arena[1]))*0.5),"Courier follows the straight arena deck")
			for i in range(1,layout.ground.size()):
				var span = layout.ground[i]
				var prev = layout.ground[i-1]
				check(span[0]-prev[1]<=9 and span[2]-prev[2]<=3,"Jump envelope "+str([zone,index,prev,span]))
		print("District ",zone," total ",distance,"m, baseline ",game.EXITS[zone],"m")
		check(distance>=game.EXITS[zone]*10,"Tenfold route length")
	key(KEY_SPACE)
	ticks(40)
	key(KEY_SPACE,false)
	key(KEY_SPACE)
	ticks(54)
	check(game.kit.flying and game.kit.fuel<0.98,"Jet boots")
	await capture("flight")
	key(KEY_SPACE,false)
	ticks(130)
	check(game.grounded and game.kit.fuel==1,"Landing refuels")
	tap(KEY_G)
	tap(KEY_2)
	tap(KEY_G)
	tap(KEY_SHIFT)
	ticks(1)
	check(game.dash_lock<0.33,"Flash recovery")
	ticks(46)
	tap(KEY_G)
	tap(KEY_3)
	tap(KEY_G)
	tap(KEY_SPACE)
	ticks(18)
	key(KEY_S)
	ticks(10)
	check(game.grounded and not game.blasts.is_empty(),"Impact boot landing")
	key(KEY_S,false)
	tap(KEY_G)
	tap(KEY_4)
	tap(KEY_G)
	for i in 3:
		tap(KEY_SPACE)
		ticks(17)
	check(not game.kit.third and game.speed.y>0,"Third jump")
	tap(KEY_G)
	tap(KEY_1)
	tap(KEY_G)
	game.start_level(false)
	for i in 4:
		var robot = game.foes[0]
		robot.hp = 600
		robot.p = Vector2(6,1)
		game.charges.detonate(game,i,robot.p)
		check(robot.effect==i and robot.remaining>3,"Grenade status "+str(i))
		game.equip([1,4,0,3][i])
		var before = robot.hp
		game.damage(robot,10,Color.RED)
		check(before-robot.hp>=20 and game.charges.callout==game.charges.FINISH[i],"Combo "+str(i))
	game.equip(0)
	game.start_level(false)

func reactions():
	game.start_level(false)
	var rack = game.arsenal
	var first = game.foes[0]
	var second = game.foes[1]
	var origin = game.position2+Vector2(0,1.27)
	for unit in [first,second]:
		unit.hp = 1000
		unit.max = 1000
	first.p = origin+Vector2(3,0)
	second.p = origin+Vector2(5,0)
	game.equip(12)
	rack.fire(game,origin,Vector2.RIGHT)
	check(first.hp==949 and second.hp==949,"Frozen piercing hit through both targets")
	first.node.position = game.v3(first.p)
	second.node.position = game.v3(second.p)
	game.scene.pose(0,game.position2,Vector2.ZERO,true,1,0,12,0,0,0)
	await capture("ice")
	game.equip(18)
	rack.fire(game,origin,Vector2.RIGHT)
	check(first.hp==949-roundi(85*2*1.25*1.18) and first.hp==second.hp and first.effect==2,"Blast radius and thermal shock")
	check(first.stun==0 and second.stun==0,"Thermal shock thaws frozen patrols")
	game.tick_enemies(0.36)
	check(first.hp<698 and second.hp<698,"Burn deals damage over time")
	game.scene.pose(0,game.position2,Vector2.ZERO,true,1,0,18,0,0,0)
	await capture("fire")
	game.equip(8)
	first.p = origin+Vector2(7,0)
	second.p = origin+Vector2(10,0)
	rack.fire(game,origin,Vector2.RIGHT)
	first.p.y += 2.4
	rack.guide(game,0.06)
	check(rack.missiles.front().dir.y>0.1,"Homing missile changes course")
	game.equip(0)
	game.start_level(false)

func new_patrols():
	game.start_level(false)
	var species = game.Patrol.GROUND + game.Patrol.AIR
	for i in species.size():
		var kind = species[i]
		var found = game.foes.filter(func(e): return e.type==kind)
		check(not found.is_empty(),"First route includes "+kind)
		if found.is_empty():
			continue
		var e = found.front()
		check(not e.joints.is_empty(),"Articulated "+kind)
		var center = e.p+Vector2(-2,0)
		e.timer = 0.4
		game.tick_patrol(e,center,0.01)
		check(e.lock!=Vector2.ZERO,"Telegraph "+kind)
		e.timer = -0.3
		game.tick_patrol(e,center,0.01)
		if kind in ["hound","kitehawk"]:
			check(e.p.distance_to(e.start)>0.5,"Pounce "+kind)
		elif kind=="weaver":
			check(game.mines.size()==2,"Paired mines")
		else:
			check(game.shots.size()==[0,2,2,0,0,8,4,3][i],"Pattern "+kind)
		game.shots.clear()
		if kind=="kitehawk":
			e.timer = -0.38
			game.tick_patrol(e,center+Vector2(7,3),0.01)
			check(e.p.is_equal_approx(e.goal),"Dive follows the original warning even after a dodge")
			e.timer = -0.76
			game.tick_patrol(e,center,0.01)
			var landed = e.p
			game.tick_patrol(e,center,0.01)
			check(e.p.is_equal_approx(landed),"Dive ends on the moving flight path")
		if kind=="scuttle":
			e.stun = 0
			e.effect = 1
			e.remaining = 0.05
			game.Patrol.animate(e,0.4,0.1)
			check(not game.Patrol.guarded(e) and e.shell.rotation.z< -0.4,"Shock opens armor")
			e.remaining = 0
			game.Patrol.animate(e,0.5,0.1)
			check(game.Patrol.guarded(e) and is_zero_approx(e.shell.rotation.z),"Armor closes when shock expires")
		game.Patrol.animate(e,0.5,0.01)
		e.node.position = Vector3(1+i%4*3.1,1.3+3*(i/4),0)
		e.node.rotation.y = 0
	game.hud.hide()
	game.scene.hero.hide()
	await capture("patrols")
	game.hud.show()
	game.start_level(false)
	game.health = 1
	game.hurt()
	ticks(16)
	check(game.collapse>0 and game.blasts.size()>=5,"Courier collapse")
	await capture("collapse")
	check(absf(game.scene.metal.get_shader_parameter("flare").w)>0.1,"Explosion lights the deck")
	ticks(70)
	check(game.mode==game.Mode.DOWN and not game.scene.hero.visible,"Death animation ends")
	await capture("retry")
	tap(KEY_R)

func sockets():
	game.start_level(false)
	var kit = game.kit
	var rack = game.arsenal
	var enemy = game.foes[0]
	enemy.hp = 100000
	enemy.max = enemy.hp
	enemy.p = game.position2+game.CHEST+Vector2.RIGHT*2
	var origin = game.position2+game.CHEST
	tap(KEY_H)
	tap(KEY_T)
	tap(KEY_T)
	check(kit.sockets[0]==1 and kit.sockets[1]==kit.NATIVE,"Selected gun alone fitted with water")
	await capture("socket")
	tap(KEY_ENTER)
	rack.fire(game,origin,Vector2.RIGHT)
	check(enemy.effect==4 and enemy.remaining==3.0,"Soaked target")
	tap(KEY_T)
	var before = enemy.hp
	rack.fire(game,origin,Vector2.RIGHT)
	check(before-enemy.hp==20 and enemy.stun==2.4,"Water makes a longer freeze")
	for id in 40:
		game.equip(id)
		for index in 6:
			kit.sockets[id] = index
			enemy.remaining = 0
			enemy.p = origin+Vector2.RIGHT*2
			rack.fire(game,origin,Vector2.RIGHT)
			if id in rack.SEEKERS:
				kit.change_mod(game,id,1)
				for i in 30:
					rack.guide(game,0.008)
				check(rack.missiles.is_empty(),"Volley resolved for "+str([id,index]))
			check(enemy.effect==kit.ELEMENT[index],"%d carries element %d" % [id,index])
		kit.sockets[id] = kit.NATIVE
	game.equip(0)
	game.start_level(false)

func arsenal():
	game.start_level(false)
	var rack = game.arsenal
	var s = game.scene
	var victim = game.foes[0]
	var origin = game.position2+Vector2(0,1.27)
	check(rack.DATA.size()==40 and game.team.BLADE==rack.DATA.size(),"Forty guns and separate katana")
	var names = {}
	for id in rack.DATA.size():
		var entry = rack.DATA[id]
		names[entry[0]] = true
		victim.hp = 5000
		victim.p = origin+Vector2(1.35 if id==11 else 2,0)
		victim.effect = -1
		victim.remaining = 0
		victim.tag = 0
		victim.stun = 0
		game.chain = 0
		game.last_slot = -1
		game.equip(id)
		game.effects.clear()
		game.combat(0.01)
		s.pose(0,game.position2,Vector2.ZERO,true,1,0,id,0,0,0)
		check(s.guns[id].visible and s.guns[id].get_child_count()>0,"Rendered weapon "+entry[0])
		rack.fire(game,origin,Vector2.RIGHT)
		check(game.locks[id]>0 and game.salvage.stats(game,id)[3]>0,"Cooldown and DPS "+entry[0])
		if id in rack.SEEKERS:
			check(victim.hp==5000 and rack.missiles.size()==entry[rack.COUNT],"Launched "+entry[0])
			game.equip(0)
			for i in 36:
				rack.guide(game,1.0/120)
			check(rack.missiles.is_empty() and game.last_slot==id,"Missile retains source after swap")
		check(victim.hp<5000,"Direct hit "+entry[0])
		if id==5:
			check(victim.hp==4972 and s.guns[id].get_child_count()==2,"Both pistols fire")
		if id/5==2:
			check(victim.effect==0 and victim.stun>0,"Freeze "+entry[0])
			if id==11:
				check(victim.hp==4930,"Whiteout cannot repeatedly shatter itself")
		if id/5==3:
			check(victim.effect==2 and victim.remaining>0,"Burn "+entry[0])
		if id%5==3:
			check(not game.blasts.is_empty(),"Explosion "+entry[0])
			game.blasts.clear()
	check(names.size()==40,"Distinct weapon names")
	game.equip(0)
	game.start_level(false)
	var start = game.position2
	Pilot.mouse(MOUSE_BUTTON_RIGHT,true)
	ticks(60)
	check(game.arsenal.slow and game.clock<0.15 and game.arsenal.focus<0.81,"Bullet time slows world")
	check(game.position2==start and game.dash_lock<=0 and game.locks[0]<=0,"Right mouse never dashes or shoots")
	await capture("slow")
	Pilot.mouse(MOUSE_BUTTON_LEFT,true)
	ticks(1)
	check(game.arsenal.slow and game.locks[0]>0,"Left click fires while holding right click")
	Pilot.mouse(MOUSE_BUTTON_LEFT,false)
	tap(KEY_SHIFT)
	ticks(1)
	check(game.arsenal.slow and game.dash>0,"Shift dashes independently during bullet time")
	Pilot.mouse(MOUSE_BUTTON_RIGHT,false)
	ticks(1)
	check(not game.arsenal.slow and not game.shooting,"Both mouse buttons release independently")
	game.start_level(false)
	tap(KEY_H)
	for page in 8:
		check(game.kit.page==page,"Read set "+str(page))
		await capture("set"+str(page))
		tap(KEY_D)
	tap(KEY_D)
	tap(KEY_1)
	check(not game.kit.active and game.slot==5,"Equip dual pistols from arsenal")
	ticks(1)
	var camera = s.camera
	var old = camera.transform
	camera.position = s.hero.position+Vector3(1.7,1.6,4.7)
	camera.look_at(s.hero.position+Vector3(0.34,1.21,0))
	game.hud.hide()
	await capture("dual")
	game.hud.show()
	camera.transform = old
	tap(KEY_X)
	check(game.slot==10,"Next rack")
	game.equip(0)
	game.start_level(false)
	victim = game.foes[0]
	victim.p = game.position2+Vector2(1.6,1)
	game.health = 4
	tap(KEY_TAB)
	game.team.cut(game,game.position2+game.CHEST,Vector2.RIGHT)
	game.team.tick(game,0.08)
	check(victim.hp>0,"First cut")
	game.team.tick(game,0.2)
	game.team.cut(game,game.position2+game.CHEST,Vector2.RIGHT)
	game.team.tick(game,0.08)
	check(victim.hp<=0,"Second cut")
	var drops = game.drops.filter(func(d): return d[2] is String and d[2] in ["heart","shield"])
	check(drops.size()==2,"Katana kill drops both pickups")
	ticks(38)
	for drop in drops:
		check(drop[0].y>victim.p.y+1 and drop[1].position.y>victim.p.y+1,"Vital arcs above deck")
	check(game.drops.back()[0].y>victim.p.y,"Gun arcs above deck")
	await capture("vitals")
	for i in 85:
		game.tick_pickups(1.0/120)
	check(game.health==5 and game.shield==1,"Recover both pickups")
	game.hurt()
	check(game.health==5 and game.shield==0,"Shield absorbs damage first")
	tap(KEY_TAB)
	game.start_level(false)

func tandem():
	game.start_level(false)
	var team = game.team
	var s = game.scene
	var ground = game.foes.filter(func(e): return e.type=="bulwark").front()
	var air = game.foes.filter(func(e): return e.type=="kestrel").front()
	check(s.rigs[0][0].visible and s.guns[game.slot].visible and not s.blade.visible,"Rook starts with a gun")
	check(team.multiplier(game,ground,false)==0.35 and team.multiplier(game,air,false)==2.25,"Gun matchups")
	game.clock += 2
	check(team.multiplier(game,ground,true)==2.25 and team.multiplier(game,air,true)==0.35,"Blade matchups")
	game.clock += 2
	game.position2 = ground.p+Vector2(-1.6,-0.74)
	game.speed = Vector2(6,3)
	game.grounded = false
	var before = game.position2
	game.charges.timer = 3
	game.damage(ground,20,game.GOLD)
	check(game.salvage.stats(game,0)[3]==115 and game.salvage.stats(game,1)[0]=="12 × 6","Direct DPS and multiple pellets")
	var hp = ground.hp
	check(hp==ground.max-7,"Shield resists shots")
	tap(KEY_TAB)
	check(s.melee and s.blade.visible and not s.guns[game.slot].visible and s.rigs[1][0].visible,"Kite draws katana")
	check(game.position2==before and game.speed==Vector2(6,3) and not game.grounded,"Air tag keeps momentum")
	s.follow(0,before,true,game.finish)
	await capture("rivals")
	var camera = s.camera
	var old = camera.transform
	camera.position = Vector3(before.x+1.4,before.y+1.61,s.hero.position.z+4.4)
	camera.look_at(s.hero.position+Vector3(0.27,1.31,0))
	game.hud.hide()
	await capture("kite")
	game.hud.show()
	camera.transform = old
	game.charges.timer = 3
	key(KEY_J)
	game.combat(0.01)
	key(KEY_J,false)
	check(ground.hp==hp,"Windup precedes contact")
	team.tick(game,0.073)
	check(ground.hp==hp-roundi(36*2.25*1.6*1.18) and game.chain==2 and team.callout>0,"Crosscut executes after gun mark")
	check(is_equal_approx(game.charges.timer,2.35),"Crosscut grenade refund")
	team.tick(game,0.01)
	s.pose(0,before,game.speed,true,1,game.angle,game.slot,0,0,0)
	await capture("crosscut")
	tap(KEY_TAB)
	tap(KEY_TAB)
	check(team.recovery>0,"Tag does not erase recovery")
	team.tick(game,0.15)
	team.cut(game,before+game.CHEST,Vector2.RIGHT)
	team.tick(game,0.26)
	game.shots.append([before+game.CHEST,Vector2.LEFT,1.0,""])
	team.cut(game,before+game.CHEST,Vector2.RIGHT)
	team.tick(game,0.14)
	check(team.beat==0 and game.shots.is_empty(),"Third cut parries")
	var chest = game.drops.filter(func(d): return d[2] is String and d[2]=="strongbox").front()
	game.position2 = chest[0]-Vector2(0,0.47)
	s.follow(0,game.position2,true,game.finish)
	s.pose(0,game.position2,Vector2.ZERO,true,1,0,game.slot,0,0,0)
	await capture("chest")
	tap(KEY_R)
	check(game.salvage.ranks[team.BLADE]==1 and chest not in game.drops,"Open chest for katana")
	tap(KEY_H)
	check(game.kit.arsenal and game.kit.active and game.salvage.stats(game,team.BLADE)[0]=="40 / 53 / 97","Stats follow rank")
	await capture("arsenal")
	tap(KEY_H)
	game.start_level(false)
	check(not game.drops.any(func(d): return d[2] is String and d[2]=="strongbox" and d[3]==chest[3]),"Cannot farm opened chest")
	game.title_screen()
	tap(KEY_ENTER)
	check(not s.melee and game.salvage.ranks.max()==0,"Reset couriers and upgrades")
	var rival = game.foes.filter(func(e): return e.type=="kestrel").front()
	rival.timer = 0.41
	game.tick_patrol(rival,rival.p+Vector2(-4,0),0.01)
	check(rival.lock==Vector2.LEFT,"Kestrel fixes its attack direction")
	rival.timer = 0
	game.tick_patrol(rival,rival.p+Vector2(4,0),0.01)
	check(game.shots.size()==3 and game.shots[1][1].x<0,"Kestrel commits after dodge")
	game.start_level(false)

func variants():
	game.start_level(false)
	game.equip(0)
	var loot = game.salvage
	var bot = game.foes[0]
	bot.hp = 500
	loot.fitted[0] = 1
	game.last_slot = 2
	loot.fire(game)
	game.damage(bot,100,Color.RED)
	check(bot.hp==345,"Relay swap")
	loot.fire(game)
	check(loot.volley==1,"Relay needs another swap")
	loot.fitted[0] = 3
	bot.remaining = 1
	bot.effect = 1
	game.damage(bot,100,Color.RED)
	check(bot.hp==205,"Hunter bonus")
	loot.fitted[0] = 2
	game.charges.timer = 3
	game.damage(bot,300,Color.RED)
	check(game.charges.timer==1.75,"Dynamo returns charge")
	game.start_level(false)
	check(loot.fitted[0]==2,"Recovered gun survives retry")
	loot.fitted.fill(0)

func contracts():
	game.start_level(false)
	var job = game.postage
	tap(KEY_G)
	await capture("contracts")
	tap(KEY_Q)
	tap(KEY_E)
	tap(KEY_G)
	check(job.active==job.offers[0] and game.max_hp()==4 and game.health==4,"One contract per sector")
	game.start_level(false)
	check(job.signed_here(game) and game.max_hp()==4,"Retry keeps terms")
	var bot = game.foes[0]
	bot.hp = 500
	game.position2 = bot.p-game.CHEST
	job.active = job.WINGS
	job.dash(game)
	job.dash(game)
	check(bot.hp==430,"Single dash impact")
	job.active = job.FLARE
	game.chain = 3
	game.damage(bot,10,Color.RED)
	check(bot.effect==2 and bot.remaining>3,"Combo ignition")
	job.active = job.HEART
	game.hurt()
	game.damage(bot,9999,Color.RED)
	check(game.health==4 and job.rally==0,"Recover the last hit")
	job.active = job.STORM
	game.charges.timer = 3
	game.dash = 0.1
	game.shots.append([game.position2+game.CHEST,Vector2.ZERO,1.0,""])
	game.tick_enemies(0.01)
	check(game.charges.requested and game.charges.timer==0,"Dodge charges grenade")
	game.title_screen()
	tap(KEY_ENTER)
	check(game.postage.active==-1 and game.max_hp()==6 and game.salvage.fitted.max()==0,"New run clears stamps and recovered guns")

func machinery():
	game.start_level(false)
	for id in game.sound.VOICES:
		var clip = game.sound.sounds[id]
		var samples = clip.data
		check(clip.mix_rate==44100 and samples.decode_s16(0)==0 and samples.decode_s16(samples.size()-2)==0,"Clean endpoints "+id)
	var cabin = game.works.cabins.front()[0]
	game.works.animate(game)
	var origin = cabin.position
	game.clock += 0.25
	game.works.animate(game)
	check(cabin.position.distance_to(origin)>0.01,"Freight car follows cable")
	var enemy = game.foes[0]
	game.damage(enemy,9999,Color.RED)
	game.tick_pickups(0.5)
	var d = game.drops.back()
	check(d[2] is Vector2i and d[6]==1,"Patrol drops a gun")
	tap(KEY_R)
	check(d in game.drops,"Out of range")
	game.position2 = d[0]-Vector2(0,0.8)
	game.scene.hero.position = game.v3(game.position2)
	game.scene.follow(0,game.position2,true,game.finish)
	game.scene.pose(0,game.position2,Vector2.ZERO,true,1,0,0,0,0,0)
	game.effects.clear()
	game.blasts.clear()
	await capture("salvage")
	tap(KEY_R)
	check(not d in game.drops and game.slot==d[2].x and game.salvage.fitted[game.slot]==d[2].y,"Recover and equip")
	game.salvage.fitted.fill(0)
	game.equip(0)
	check(game.works.traps.size()==3,"Three opening hazards")
	for trap in game.works.traps:
		game.effects.clear()
		game.position2 = trap.at
		game.scene.hero.position = game.v3(trap.at)
		game.immune = 0
		var hp = game.health
		game.clock = 31.4-trap.at.x*0.23
		game.works.tick(game)
		check(trap.sign.visible and trap.fuse.visible and game.health==hp,"Prediction window")
		if trap.kind==0:
			game.banner_time = 0
			game.scene.follow(0,game.position2,true,game.finish)
			game.scene.pose(0,game.position2,Vector2.ZERO,true,1,0,0,0,0,0)
			await capture("press")
		game.clock += 0.625
		if trap.kind==2:
			game.position2.x += 0.65
		game.works.tick(game)
		check(game.health==hp-1,"Hazard contact "+str(trap.kind))
		if trap.kind in [1,2]:
			game.scene.follow(0,game.position2,true,game.finish)
			game.scene.pose(0,game.position2,Vector2.ZERO,true,1,0,0,0,0,0)
			await capture("saw" if trap.kind==1 else "pulse")
	game.start_level(false)

func moving_platforms():
	game.start_level(false)
	game.sound.play_fx("swap",-10)
	check(game.sound.music.volume_db==-7 and game.sound.pool[game.sound.cursor-1].volume_db==-13,"Music and effect gain")
	game.kit.fuel = 0.1
	game.shots.append([game.position2+Vector2(0,-1),Vector2(-6,0),1.0,""])
	ticks(1)
	check(game.health==game.max_hp() and game.shots.size()==1,"A shot below the floor misses")
	game.shots.clear()
	game.charges.requested = true
	ticks(22)
	var grenade = game.charges.orbs.front()
	check(grenade[2].position.y>maxf(grenade[0].y,grenade[1].y),"A thrown grenade arcs above its endpoints")
	game.shots.append([game.position2+Vector2(0.2,1),Vector2(-6,0),1.0,""])
	tap(KEY_SHIFT)
	ticks(1)
	check(game.score>=100 and game.dash_lock==0 and game.health==game.max_hp(),"Dash through a live shot resets recovery "+str([game.score,game.dash,game.dash_lock,game.health,game.shots]))
	check(game.salvage.counter>1 and game.locks.max()==0,"Perfect dash primes counter")
	game.salvage.fire(game)
	check(game.salvage.volley==1.75 and game.salvage.counter==0,"Counter applies for one volley")
	game.start_level(false)
	var mesa = game.scene.mesa
	game.position2 = Vector2(62,0)
	var drop = game.drops.filter(func(d): return d[0].x>59 and d[0].x<77 and d[0].y<1).front()
	var patrol = game.foes.filter(func(e): return e.home.x>59 and e.home.x<77 and e.type in game.D.GROUND).front()
	mesa.tick(game,1.8)
	check(game.floor_at(62,1)<-4 and not drop in game.drops and patrol.hp==0,"Falling span removes contacts")
	check(drop[1].global_position.y<0 and patrol.node.global_position.y<0,"Cargo and patrol fall with the deck")
	game.start_level(true)
	mesa = game.scene.mesa
	check(not mesa.lift_label.visible,"Raised lift cannot invite a second ride")
	game.position2 = Vector2(159.55,8)
	key(KEY_D)
	ticks(12)
	check(mesa.train>0 and absf(game.position2.x-mesa.train-159.55)<0.001,"Train carries the courier at the front stop")
	check(game.grounded and game.speed.x==0 and not game.scene.dust.visible,"No running in place on the roof")
	check(is_equal_approx(game.mine_impact([game.position2.x,Vector2(154,11.8),0.0]).y,8.43),"Mine telegraph follows the passing roof")
	ticks(110)
	check(mesa.passed.has(0) and mesa.alarms[0].rotation.x< -1.5,"Signal swings up clear of the carriage")
	key(KEY_D,false)
	game.start_level(false)

func high_line():
	key(KEY_D)
	key(KEY_J)
	var jumps = [17.6,26.4,33.5,42.4,52.4,63.4,75.4]
	var count = 0
	var seen = false
	for i in 1500:
		if i%24==0:
			tap(KEY_1+(i/24)%5)
		if count<jumps.size() and game.position2.x>=jumps[count] and game.grounded:
			key(KEY_SPACE)
			count += 1
		if game.speed.y<0:
			key(KEY_SPACE,false)
		Pilot.aim(game)
		ticks(1)
		if not seen and game.position2.x>=50:
			check(game.scene.mesa.high and game.scene.hero.position.z< -6,"High Line is seven metres behind the falling bridge")
			await capture("upper")
			seen = true
		if game.position2.x>87:
			break
	check(seen and game.position2.x>87 and game.scene.mesa.broken.is_empty(),"Clear the upper fork")
	Pilot.point(Vector2.ZERO)
	key(KEY_J,false)
	key(KEY_D,false)
	key(KEY_SPACE,false)
	game.slot = 0
	game.elapsed = 0
	game.start_level(false)

func counter():
	var duel = game.duel
	var x = game.position2.x
	var goal = game.finish-9.0
	if not duel.active() and game.level>0 and game.dash_lock<=0 and game.immune<=0:
		for shot in game.shots:
			var ahead = shot[0]+shot[1]*0.11
			if ahead.distance_to(game.position2+game.CHEST)<1.17:
				goal = x+(1 if x<game.finish-9 else -1)
				tap(KEY_SHIFT)
				break
	match duel.attack:
		duel.SWEEP:
			goal = x
			if game.grounded and duel.remaining<0.44:
				key(KEY_SPACE)
		duel.EYE:
			goal = duel.anchor
		duel.RETURN:
			goal = x
			if duel.remaining<=0 and absf(duel.wall-x)<2:
				goal = x-duel.direction
				tap(KEY_SHIFT)
		duel.MARK,duel.BLAST:
			goal = duel.anchor+(6 if duel.anchor<game.finish-7 else -6)
	key(KEY_D,x<goal-0.42)
	key(KEY_A,x>goal+0.42)

func campaign():
	var previous = 0.0
	var camera = game.scene.camera
	var basis = camera.basis
	var distance = camera.position.z
	var lens = camera.fov
	for section_index in 30:
		var level = section_index/10
		var section = section_index%10
		var opening = section_index==0
		var continuing = section<9
		var boost = false
		key(KEY_D)
		key(KEY_J)
		var visited = false
		var landmarks = []
		var captured = false
		var next_gap = 0
		var high_chain = 0
		var max_step = Vector2.ZERO
		var last = camera.position
		var last_pos = game.position2
		for i in 9000:
			if game.mode!=game.Mode.RUN or (continuing and game.sector!=section):
				break
			if game.canyon:
				var area = game.canyon
				for cell in area.switches:
					if cell[4] or absf(cell[0]-game.position2.x)>3.4:
						continue
					if area.lane!=cell[1]:
						tap(KEY_V)
					elif area.index==6 and game.grounded and game.position2.y+2<=cell[2].position.y:
						tap(KEY_SPACE)
					elif area.index==8 and absf(area.lane_z+5.2*area.lane)<0.5 and game.dash_lock<=0:
						tap(KEY_SHIFT)
				for ray in area.swept:
					if ray[0]-game.position2.x>0 and ray[0]-game.position2.x<2.8 and area.lane==ray[1]:
						tap(KEY_V)
				if area.index in [7,9] and game.position2.x<game.finish-18 and area.hazard_clock>1.61 and area.hazard_clock<1.73 and game.dash_lock<=0:
					tap(KEY_SHIFT)
			if game.charges.timer<=0 and game.target(game.position2,1,9.5):
				tap(KEY_F)
			if i%28==0:
				tap(KEY_1+(i/28)%5)
			# A fall rewinds the courier to the previous ledge. Retry that jump.
			if next_gap>0 and game.position2.x<game.platforms[next_gap-1].y-0.8:
				next_gap -= 1
				boost = false
			if next_gap<game.lane_count-1:
				var edge = game.platforms[next_gap].y
				if game.position2.x>edge-0.4 and not game.grounded and game.double_jump and game.speed.y<0:
					key(KEY_SPACE,false)
					key(KEY_SPACE)
					next_gap += 1
					boost = false
				elif opening and next_gap in [2,3] and game.grounded and game.position2.x>game.platforms[next_gap].x+1.4 and game.position2.x<edge-7 and game.dash_lock<=0:
					tap(KEY_SHIFT)
				elif game.position2.x>=edge-0.4 and game.grounded:
					var next = game.platforms[next_gap+1]
					boost = next.x-edge>6 or next.z-game.position2.y>2.1 or (next.x-edge>=6 and next.z-game.position2.y>=1.8)
					key(KEY_SPACE)
					next_gap += 1
			if game.kit.flying:
				key(KEY_SPACE,false)
			if boost and game.speed.y<2 and not game.grounded:
				key(KEY_SPACE,false)
				key(KEY_SPACE)
				boost = false
			if game.speed.y<0:
				key(KEY_SPACE,false)
			if opening and game.scene.mesa.aboard and game.scene.mesa.train<53:
				for gate in game.scene.mesa.alarms:
					var gap = gate.position.x-game.position2.x
					if gap>1.5 and gap<3 and game.grounded:
						key(KEY_SPACE)
			if game.duel.active() or (game.position2.x>=game.finish-13 and not game.defeated):
				counter()
				if not game.duel.active() and game.grounded and game.boss.timer>0 and game.boss.timer<0.24:
					key(KEY_SPACE)
				if not captured and game.duel.active() and game.duel.remaining<0.63:
					if section in [0,9]:
						await capture("boss"+str(section_index))
					captured = true
			elif game.position2.x>game.finish-21 and next_gap==game.lane_count-1:
				key(KEY_A,false)
				key(KEY_D)
			if game.defeated:
				key(KEY_A,false)
				key(KEY_D)
			if opening:
				var mesa = game.scene.mesa
				if mesa.rising and mesa.lift>4 and not "lift" in landmarks:
					landmarks.append("lift")
					await capture("lift")
				if mesa.train>12 and not "freight" in landmarks:
					landmarks.append("freight")
					await capture("freight")
			if game.checkpoint and not visited:
				visited = true
				check(game.works.city.count>=10 and game.works.city.landmark==game.works.city.LANDMARKS[section],"Modeled skyline "+str(section_index))
				for mesh in game.works.city.cache.values():
					check(mesh.get_surface_count()==1,"Single surface for each skyline assembly")
				if not recording:
					await capture("district"+str(section_index))
			Pilot.aim(game)
			ticks(1)
			if camera.basis!=basis or camera.position.z!=distance or camera.fov!=lens:
				check(false,"Camera rotated or changed scale during play")
				return
			if game.sector==section and game.mode==game.Mode.RUN:
				var step = (camera.position-last).abs()
				if game.position2.distance_to(last_pos)<1:
					max_step = max_step.max(Vector2(step.x,step.y))
				last_pos = game.position2
				last = camera.position
				var feet = game.scene.hero.position
				if feet.y>=0 and (not camera.is_position_in_frustum(feet) or not camera.is_position_in_frustum(feet+Vector3.UP*2)):
					check(false,"Courier out of view in sector "+str([section_index,feet,camera.position]))
					return
			high_chain = maxi(high_chain,game.chain)
			if recording:
				recorded_ticks += 1
				if recorded_ticks%4==0:
					await process_frame
				if recorded_ticks>=120*121:
					return
		key(KEY_SPACE,false)
		key(KEY_A,false)
		key(KEY_D,false)
		key(KEY_J,false)
		Pilot.point(Vector2.ZERO)
		print("Camera peak step at 120 Hz in sector ",section_index,": ",max_step)
		check(max_step.x<0.30 and max_step.y<0.30,"Continuous camera travel stays below 36 m/s")
		if game.mode==game.Mode.DOWN or (continuing and game.sector==section):
			print("Pilot stopped ",game.position2," guard ",game.duel.attack," cleared ",game.duel.cleared," misses ",game.duel.failures," gap ",next_gap," grounded ",game.grounded)
		print("Section ",section_index," duration ",game.elapsed-previous," X ",game.position2.x," HP ",game.health," boss ",game.boss.hp," chain ",high_chain," time ",game.elapsed)
		previous = game.elapsed
		if opening:
			check(landmarks.size()==2,"Vertical and freight encounters")
		check(visited and high_chain>=3,"Checkpoint and weapon combo")
		if continuing:
			check(game.sector==section+1 and game.mode==game.Mode.RUN,"Next sector "+str(section_index))
			if failed:
				return
			continue
		check(game.defeated and game.mode==(game.Mode.TRANSIT if level<2 else game.Mode.END),"Route "+str(level)+" complete")
		if failed:
			return
		if level==0:
			check(game.elapsed>255 and game.elapsed<480,"Red Mesa clean-run pacing")
			await capture("perks")
			tap(KEY_1)
			check(game.power>1.2,"Damage perk")
			tap(KEY_G)
			tap(KEY_S)
			tap(KEY_2)
			tap(KEY_G)
			check(game.kit.selected[1]==1,"Bastion armor for patrols")
		elif level==1:
			tap(KEY_3)
			check(game.max_hp()==10,"Bastion stacks with armor perk")
	await capture("ending")

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	TranslationServer.set_locale("en")
	if recording:
		game.set_physics_process(false)
		tap(KEY_ENTER)
		game.route_seed = 50167
		await campaign()
		check(recorded_ticks>=120*120 and game.sector>=3 and game.mode==game.Mode.RUN,"Two minutes of active play across four sectors")
		print("Recorded ",recorded_ticks," ticks through sector ",game.sector+1)
		game.sound.silence()
		await process_frame
		game.queue_free()
		await process_frame
		quit(1 if failed else 0)
		return
	await capture("title")
	tap(KEY_G)
	await capture("gear")
	tap(KEY_G)
	tap(KEY_I)
	await capture("archive")
	game.page = game.D.RECORDS.size()+game.D.LETTERS.size()
	await capture("guide")
	game.page = 0
	tap(KEY_I)
	tap(KEY_ENTER)
	await capture("mesa")
	var railway = game.works.city.trains.front()
	check(railway[0].is_inside_tree() and railway[1].size()==8,"Express and steam present in Red Mesa")
	var initial_train = railway[0].position.x
	var initial_steam = railway[1][0].position
	check(game.scene.metal.get_shader_parameter("caster_count")>=3,"Courier casts shadows on the deck")
	check(game.scene.batched>20,"Repeated deck meshes batched")
	check(ProjectSettings.get_setting("application/run/max_fps")==120 and ProjectSettings.get_setting("display/window/vsync/vsync_mode")==0,"120 frame target without VSync")
	print("Deck instances merged ",game.scene.batched)
	tap(KEY_F3)
	check(game.show_rate,"Render counter")
	tap(KEY_F3)
	tap(KEY_ESCAPE)
	await capture("pause")
	game.feedback.shortcut.pressed.emit()
	await capture("dispatch")
	game.feedback.close()
	tap(KEY_ESCAPE)
	key(KEY_J)
	key(KEY_D)
	for i in 24:
		Pilot.aim(game)
		await physics_frame
	await capture("combat")
	check(railway[0].position.x>initial_train and railway[1][0].position!=initial_steam,"Express travel and rising steam")
	key(KEY_J,false)
	key(KEY_D,false)
	Pilot.point(Vector2.ZERO)
	check(game.facing==1,"Forward stick aim keeps hero facing right")
	var camera = game.scene.camera
	var old = camera.transform
	camera.position = Vector3(6.6,2.77,4.05)
	camera.look_at(Vector3(game.position2.x,1.15,0))
	game.hud.hide()
	game.set_physics_process(false)
	await capture("detail")
	camera.position = game.scene.hero.position+Vector3(2.28,1.8,1.42)
	camera.look_at(game.scene.hero.position+Vector3(0,1.73,0))
	await capture("rook")
	game.hud.show()
	camera.transform = old
	check(game.position2.x>3 and game.foes.any(func(e): return e.hp<e.max),"Live movement and damage")
	game.start_level(false)
	await debris_contact()
	manual_attacks()
	steady_camera()
	handling()
	encounters()
	await builds()
	await arsenal()
	await sockets()
	await new_patrols()
	await reactions()
	await tandem()
	variants()
	await machinery()
	await contracts()
	moving_platforms()
	game.route_seed = 50167
	await high_line()
	await campaign()
	if not failed:
		tap(KEY_SPACE)
		check(game.mode==game.Mode.RUN and game.level==0 and game.score==0,"Replay")
	game.sound.silence()
	for frame in 20:
		await process_frame
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
