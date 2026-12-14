extends RefCounted

const BLADE = preload("arsenal.gd").DATA.size()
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
	g.scene.slash = 0
	g.recoil = 0
	g.burst(g.position2+g.CHEST,g.CYAN if g.scene.melee else g.GOLD,9)
	g.sound.play_fx("swap",-8,1.3 if g.scene.melee else 0.83)
	g.scene.pose(0,g.position2,g.speed,g.floor_at(g.position2.x,g.position2.y),g.grounded,g.facing,g.angle,g.slot,0,g.dash,g.immune)

func tick(g,dt):
	recovery -= dt
	reset -= dt
	callout -= dt
	g.scene.slash = maxf(0,g.scene.slash-dt)
	if reset<=0:
		beat = 0

func cut(g,origin,direction):
	if recovery>0:
		return
	var finisher = beat==2
	g.scene.reverse = beat==1
	g.scene.slash = 0.22
	recovery = BEATS[beat]*(0.7 if g.effects_active.has("RUSH") else 1.0)
	reset = 0.79
	g.sound.play_fx("cut",-7,[1.15,1.34,0.81][beat])
	var bonus = 1.75 if g.salvage.counter>0 else 1.0
	g.salvage.counter = 0
	for enemy in g.foes:
		var delta = enemy.p-origin
		if enemy.hp<=0 or delta.length()>REACH+enemy.radius or delta.dot(direction)< -0.25:
			continue
		g.damage(enemy,CUTS[beat]*bonus,g.CYAN,false,true)
		if enemy!=g.boss:
			enemy.stun = maxf(enemy.stun,0.36 if finisher else 0.09)
		g.hit_stop = maxf(g.hit_stop,0.05 if finisher else 0.018)
	if finisher:
		for i in range(g.shots.size()-1,-1,-1):
			var shot = g.shots[i]
			if shot[0].distance_to(origin)<REACH:
				g.burst(shot[0],g.CYAN,6)
				g.shots.remove_at(i)
				g.dash_lock = 0
	beat = (beat+1)%3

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

func draw_arc(ui,g):
	if not g.scene.melee or g.scene.slash<=0:
		return
	var t = 1-g.scene.slash/0.22
	var center = g.position2+Vector2(0,1.27)
	var sweep = (1 if g.scene.reverse else -1)
	var previous
	for i in 19:
		var p = i/18.0
		var angle = g.angle+sweep*lerpf(-1.16,1.16,smoothstep(0,0.86,maxf(0,t-0.48*(1-p))))
		var point = ui.project(center+Vector2(g.facing*cos(angle),sin(angle))*REACH)
		if i:
			var width = (0.4+sin(p*PI))*smoothstep(0,0.28,1-t)
			ui.draw_line(previous,point,Color(0.06,0.85,1,0.43),19*width,true)
			ui.draw_line(previous,point,Color("d4ffff"),5*width,true)
		previous = point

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
