extends RefCounted

const NAMES = ["RIME","ARC","CINDER","GRAVITY"]
const TINT = [Color("64edff"),Color("e782ff"),Color("ff7429"),Color("a7ff54")]
const FINISH = ["SHATTER","OVERLOAD","FLASH FIRE","IMPLOSION"]
var slot = 0
var timer = 0.0
var orbs = []
var requested = false
var callout = ""
var fade = 0.0

func tick(g,dt):
	timer = maxf(0,timer-dt)
	fade -= dt
	if requested and timer<=0:
		var from = g.position2+Vector2(0,1.3)
		var victim = g.target(from,g.facing,11.0)
		var to = victim.p if victim else from+Vector2(g.facing*6,0)
		var mesh = g.scene.model(g.scene.stage,NAMES[slot],g.v3(from))
		orbs.append([from,to,mesh,0.0,slot])
		timer = 3.8
		g.sound.play_fx("swap",-8,0.75)
	requested = false
	for i in range(orbs.size()-1,-1,-1):
		var orb = orbs[i]
		orb[3] = minf(1,orb[3]+dt*2.7)
		var path = orb[0].lerp(orb[1],orb[3])+Vector2(0,sin(PI*orb[3])*1.9)
		orb[2].position = g.v3(path)
		orb[2].rotate_z(dt*12)
		if orb[3]>=1:
			detonate(g,orb[4],orb[1])
			orb[2].queue_free()
			orbs.remove_at(i)

func detonate(g,id,at):
	g.explode(at)
	for i in 20:
		var a = Vector2.from_angle(i*TAU/20)
		g.line(at+a*1.1,at+a*4.3,TINT[id],0.285,4)
	for enemy in g.foes:
		if enemy.hp<=0 or enemy.p.distance_to(at)>4.4:
			continue
		enemy.primer = -1
		enemy.effect = id
		enemy.remaining = 3.2
		enemy.pulse = 0.35
		if id==0 and enemy!=g.boss:
			enemy.stun = 1.86
		if id==3 and enemy!=g.boss:
			enemy.p = enemy.p.lerp(at,0.85)
			enemy.stun = 1.25
		g.damage(enemy,38,TINT[id],false)

func combo(g,enemy,weapon):
	if enemy.remaining<=0 or enemy.primer==weapon or enemy.effect>=4:
		return 1.0
	var id = enemy.effect
	if weapon%5!=[1,4,0,3][id]:
		return 1.0
	callout = FINISH[id]
	fade = 0.84
	if id==2:
		return 2.4
	if id==1:
		return 2.0
	enemy.remaining = 0.0
	timer = maxf(0,timer-1.0)
	g.sound.play_fx("save",-11,1.33)
	g.burst(enemy.p,TINT[id],14)
	return 3.8 if id==0 else 2.65
