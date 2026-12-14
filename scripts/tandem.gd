extends RefCounted

const BLADE = 40
const CUTS = [36,48,88]
const BEATS = [0.21,0.24,0.42]
const REACH = 2.45
const WINDOW = 1.65
var beat = 0
var reset = 0.0
var recovery = 0.0
var callout = 0.0

func swap(g):
	g.scene.swap(not g.scene.melee)
	g.scene.flourish = 0.23
	g.scene.slash = 0
	pending = false
	g.scene.trail.clear()
	g.recoil = 0
	g.burst(g.position2+g.CHEST,g.CYAN if g.scene.melee else g.GOLD,9)
	g.sound.play_fx("swap",-8,1.3 if g.scene.melee else 0.83)
	g.scene.pose(0,g.position2,g.speed,g.floor_at(g.position2.x,g.position2.y),g.grounded,g.facing,g.angle,g.slot,0,g.dash,g.immune)

var pending = false
var direction = Vector2.RIGHT
var bonus = 1.0

func tick(g,dt):
	recovery -= dt
	reset -= dt
	callout -= dt
	var s = g.scene
	s.slash = maxf(0,s.slash-dt)
	if pending and s.progress()>=0.29:
		pending = false
		connect_cut(g)
	if reset<=0:
		beat = 0

func cut(g,_origin,aim):
	if recovery>0:
		return
	var s = g.scene
	s.swing = beat
	s.swing_time = BEATS[beat]*(0.7 if g.effects_active.has("RUSH") else 1.0)
	s.slash = s.swing_time
	s.trail.clear()
	s.cut_angle = atan2(aim.y,absf(aim.x))
	s.cut_side = g.facing
	direction = aim
	pending = true
	recovery = s.swing_time
	reset = 0.79
	bonus = 1.75 if g.salvage.counter>0 else 1.0
	g.salvage.counter = 0
	g.sound.play_fx("cleave" if beat==2 else "cut",-7,[1.15,1.34,0.89][beat])
	beat = (beat+1)%3

func connect_cut(g):
	var origin = g.position2+Vector2(0,1.27)
	var index = g.scene.swing
	var finisher = index==2
	var tint = g.GOLD if finisher else g.CYAN
	for enemy in g.foes:
		var delta = enemy.p-origin
		if enemy.hp<=0 or delta.length()>REACH+enemy.radius or delta.dot(direction)< -0.25:
			continue
		g.damage(enemy,CUTS[index]*bonus,tint,false,true)
		if enemy!=g.boss:
			enemy.stun = maxf(enemy.stun,0.36 if finisher else 0.09)
		var tangent = direction.rotated(0.82 if index==1 else -0.82)
		g.line(enemy.p-tangent,enemy.p+tangent,tint,0.115,8)
		g.hit_stop = maxf(g.hit_stop,0.057 if finisher else 0.024)
	if finisher:
		for i in range(g.shots.size()-1,-1,-1):
			var shot = g.shots[i]
			if shot[0].distance_to(origin)<REACH:
				g.burst(shot[0],g.CYAN,6)
				g.shots.remove_at(i)
				g.dash_lock = 0

func multiplier(g,enemy,blade):
	var scale = 1.0
	if enemy.type in ["bulwark","kestrel"]:
		scale = 2.25 if blade==(enemy.type=="bulwark") else 0.35
	if enemy.mark_until>g.clock and enemy.cut_mark!=blade:
		scale *= 1.6
		g.charges.timer = maxf(0,g.charges.timer-0.65)
		callout = 0.72
		g.sound.play_fx("counter",-11)
		g.burst(enemy.p,g.GOLD,6)
	enemy.mark_until = g.clock+WINDOW
	enemy.cut_mark = blade
	return scale

const STREAKS = preload("res://art/slashed.webp")

func draw_arc(ui,g):
	var s = g.scene
	if not s.melee or s.slash<=0:
		return
	var t = s.progress()
	var fade = smoothstep(0.12,0.31,t)*(1-smoothstep(0.44,0.86,t))
	if fade<=0:
		return
	var pivot = s.camera.unproject_position(s.aim.global_position)
	var radius = pivot.distance_to(s.camera.unproject_position(s.aim.global_position+Vector3.RIGHT*REACH))
	var size = radius*(2.85 if s.swing==2 else 2.45)
	var tile = 3 if g.arsenal.slow else s.swing
	var flip_y = 1 if s.swing==1 else -1
	ui.draw_set_transform(pivot,-s.cut_angle*s.cut_side,Vector2(s.cut_side,flip_y))
	var dst = Rect2(-size*0.41,-size*0.5,size,size)
	var src = Rect2((tile%2)*1024,(tile/2)*1024,1024,1024)
	ui.draw_texture_rect_region(STREAKS,dst,src,Color(1,1,1,fade))
	ui.draw_set_transform(Vector2.ZERO)
	for i in range(1,s.trail.size()):
		var tail = s.camera.unproject_position(s.trail[i-1])
		var tip = s.camera.unproject_position(s.trail[i])
		var weight = fade*float(i)/s.trail.size()
		ui.draw_line(tail,tip,Color(g.GOLD if s.swing==2 else g.CYAN,weight*0.58),15*weight,true)
		ui.draw_line(tail,tip,Color(1,1,1,weight),3.7*weight,true)

func patrol(g,enemy,center,dt):
	var delta = center-enemy.p
	var sign_x = signf(delta.x)
	if enemy.type=="bulwark":
		# Commit to the direction at wind-up. Crossing over beats the rush.
		if enemy.timer>0.52:
			enemy.dir = sign_x
			enemy.p.x = move_toward(enemy.p.x,clampf(center.x,enemy.left,enemy.right),dt*1.72)
		elif enemy.timer<=0:
			enemy.p.x = clampf(enemy.p.x+enemy.dir*dt*14,enemy.left,enemy.right)
			if enemy.timer< -0.32:
				enemy.timer = 1.97
		enemy.node.rotation.y = PI if enemy.dir>0 else 0
	else:
		enemy.p = enemy.home+Vector2(1.7*sin(g.clock*2),0.54*cos(g.clock*3))
		enemy.node.rotation.y = PI if sign_x>0 else 0
		if delta.length()>11:
			enemy.timer = maxf(enemy.timer,0.8)
			return
		if enemy.timer<0.6 and enemy.lock==Vector2.ZERO:
			enemy.lock = delta.normalized()
		if enemy.timer<=0:
			for i in [-1,0,1]:
				g.shots.append([enemy.p,enemy.lock.rotated(i*0.19)*10,1.8,""])
			enemy.lock = Vector2.ZERO
			enemy.timer = 2.04
			g.sound.play_fx("enemy")
