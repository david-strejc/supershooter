extends RefCounted

# Every keeper has its own sequence. A broken guard stays broken.
enum { SWEEP, RETURN, EYE, MARK, BLAST }
const PATTERNS = [
	[[SWEEP],[MARK,SWEEP],[SWEEP,RETURN]],
	[[RETURN],[EYE,RETURN],[BLAST,RETURN]],
	[[EYE],[BLAST,EYE],[EYE,MARK]],
	[[MARK],[SWEEP,MARK],[MARK,RETURN]],
	[[BLAST,SWEEP],[RETURN,BLAST],[EYE,BLAST,SWEEP]],
	[[SWEEP,EYE],[EYE,SWEEP],[SWEEP,MARK,EYE]],
	[[BLAST],[MARK,BLAST],[RETURN,EYE]],
	[[MARK,RETURN],[RETURN,MARK],[BLAST,MARK,RETURN]],
	[[RETURN,SWEEP],[SWEEP,BLAST],[RETURN,SWEEP,BLAST]],
	[[EYE,MARK,RETURN],[SWEEP,RETURN,EYE],[MARK,EYE,BLAST,RETURN]]
]
const CUES = ["RISE ABOVE THE SWEEP","DASH THROUGH THE PULSE","GET INSIDE THE EYE","LEAVE THE STRIKE ZONE","GET OUTSIDE THE RING"]
const RANGE = [1.65,0.74,3.35,2.38,4.87]
var pattern
var cleared = 0
var attack = -1
var remaining = 0.0
var windup = 0.0
var anchor = 0.0
var wall = 0.0
var direction = 0
var failures = 0

func _init(district,sector):
	pattern = PATTERNS[sector][district]

func active():
	return attack>=0

func guard(g):
	var unit = g.boss
	if cleared==pattern.size():
		return
	var threshold = roundi(unit.max*(pattern.size()-cleared)/float(pattern.size()+1))
	if unit.hp>threshold:
		return
	unit.hp = threshold
	if g.position2.x>=g.finish-16:
		attack = pattern[cleared]
		warn(g)

func warn(g):
	# A fixed origin gives the player a fair chance to move before impact.
	anchor = g.position2.x if attack==MARK else g.boss.p.x
	if attack==RETURN:
		anchor = g.finish+1 if g.position2.x<g.finish-6 else g.finish-15
	direction = -1 if g.position2.x<anchor else 1
	wall = anchor
	windup = [1.52,1.34,1.17][g.level]
	remaining = windup
	g.dash_lock = 0
	g.sound.play_fx("alarm",-8,0.79+attack*0.14)

func tick(g,dt):
	remaining -= dt
	if remaining>0:
		return
	var x = g.position2.x
	var reach = RANGE[attack]
	var safe = false
	match attack:
		SWEEP:
			safe = g.position2.y>reach
		EYE:
			safe = absf(x-anchor)<reach
		MARK,BLAST:
			safe = absf(x-anchor)>reach
		RETURN:
			wall += direction*dt*(12.0+g.level*1.35)
			if absf(x-wall)>reach and (x-wall)*direction>0:
				return
			safe = g.dash>0 and absf(x-wall)<=reach
	if safe:
		cleared += 1
		var reflected = attack==RETURN
		attack = -1
		g.line(g.position2+g.CHEST,g.boss.p,g.CYAN,0.29,11)
		g.burst(g.boss.p,g.CYAN,18)
		g.boss.stun = 1.08
		g.boss.timer = 0.66
		g.dash_lock = 0
		g.score += 300
		g.announce("RETURN TO SENDER" if reflected else "GUARD BROKEN")
		g.sound.play_fx("save")
	else:
		failures += 1
		g.explode(g.position2+g.CHEST)
		g.hurt()
		warn(g)

func draw(ui):
	var g = ui.game
	var p = ui.project(g.boss.p)
	var left = ui.project(Vector2(anchor-RANGE[attack],0)).x
	var right = ui.project(Vector2(anchor+RANGE[attack],0)).x
	var impact = clampf(1-remaining/windup,0,1)
	var tint = ui.BLUE if attack==RETURN else ui.RED
	var wash = Color(tint,0.06+0.14*impact)
	var radius = 94.0+4.0*sin(g.clock*7)
	for i in 6:
		var angle = g.clock*0.7+i*TAU/6
		ui.draw_arc(p,radius,angle,angle+0.88,16,ui.DARK,8,true)
		ui.draw_arc(p,radius,angle,angle+0.88,16,tint,4,true)
	if attack==SWEEP:
		var height = ui.project(Vector2(g.position2.x,RANGE[SWEEP])).y
		ui.draw_rect(Rect2(0,height,1280,720-height),wash)
		ui.draw_dashed_line(Vector2(0,height),Vector2(1280,height),tint,5,21)
	elif attack==RETURN:
		var px = ui.project(Vector2(wall,g.position2.y+1)).x
		ui.draw_rect(Rect2(px-20,0,40,720),wash)
		ui.draw_line(Vector2(px,0),Vector2(px,720),tint,6)
		for y in range(0,720,55):
			var tip = Vector2(px+direction*22,y)
			for side in [-1,1]:
				ui.draw_line(tip,tip+Vector2(-direction*18,side*16),ui.CREAM,4,true)
	else:
		if attack==EYE:
			ui.draw_rect(Rect2(0,0,left,720),wash)
			ui.draw_rect(Rect2(right,0,1280-right,720),wash)
		else:
			ui.draw_rect(Rect2(left,0,right-left,720),wash)
		for edge in [left,right]:
			ui.draw_dashed_line(Vector2(edge,0),Vector2(edge,720),tint,5,19)
	ui.card(Rect2(432,92,416,46),ui.DARK,10,false)
	ui.center(CUES[attack],123,22,ui.CREAM)
	ui.panel(425,137,416*impact,6,tint)
