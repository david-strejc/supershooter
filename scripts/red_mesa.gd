# The switchback, cage and roof are physical spans. Draw and contact state move together.
extends RefCounted

var lift = 0.0
var train = 0.0
var aboard = false
var rising = false
var high = false
var broken = {}
var lift_label
var tram_label
var alarms = []
var passed = {}
var route_chosen = false
var split_taken = false

func depth(x, upper):
	var fork = -7.0*clampf((x-28)/15.0,0,1)*clampf((89-x)/16.0,0,1) if upper else 0.0
	var bend = 5.0*smoothstep(86,110,x)-5.0*smoothstep(120,144,x)
	var rail = -6.0*smoothstep(146,184,x)+6.0*smoothstep(188,226,x)
	return fork+bend+rail

func prepare(s, saved):
	if saved:
		lift = 8.0
	for x in [42.8,54.2,59.8,76.2]:
		s.model(s.stage,"pier",Vector3(x,-0.4,0))
	s.model(s.stage,"gantry",Vector3(103,7,2.4))
	for support in [-5.87,5.87]:
		s.box(s.stage,Vector3(103+support,-5,2.4),Vector3(0.296,12.12,0.442),Color("412735"),true)
	s.label3(s.stage,"HIGH LINE   ↑",Vector3(30,4.14,-1),0.38,Color("38edff"))
	s.label3(s.stage,"FALLING SPAN",Vector3(38,1.73,-0.75),0.36,Color("ffba3d"))
	lift_label = s.label3(s.stage,"RIDE  ↑",Vector3(103,4.76,3.8),0.48,Color("ffe145"))
	tram_label = s.label3(s.stage,"BOARD   >>",Vector3(152.5,10.94,0),0.53,Color("ffcc3b"))
	s.model(s.decks[7],"tram")
	for i in 3:
		var x = 164+i*16
		var group = s.joint(s.stage,Vector3(x,0,depth(x,false)))
		s.box(group,Vector3(0,4.3,-1.7),Vector3(0.26,9,0.27),Color("322439"),true)
		s.box(group,Vector3(0,8.52,0),Vector3(0.32,1.01,3.4),Color("bb3823"),true)
		s.box(group,Vector3(0,9.12,0),Vector3(0.37,0.1,3.52),Color("ffcc24"))
		s.label3(group,"!",Vector3(0,9.88,0),0.6,Color("ff562e"))
		alarms.append(group)
	for i in 21:
		var x = 142+i*3.6
		var track = s.joint(s.stage,Vector3(x,4.45,depth(x,false)))
		track.rotation.y = -atan2(depth(x+1.8,false)-depth(x-1.8,false),3.6)
		for side in [-1,1]:
			s.box(track,Vector3(0,0,side*0.86),Vector3(3.88,0.19,0.16),Color("4b3138"),true)
		s.box(track,Vector3(0,-0.19,0),Vector3(0.24,0.193,2.54),Color("442f31"))
		if i%2==0:
			s.model(track,"truss",Vector3(1.86,-0.28,0))

func place(s, span, i):
	var node = s.decks[i]
	var upper = span.w>0
	var a = depth(span.x,upper)
	var b = depth(span.y,upper)
	node.position.z = (a+b)/2.0
	node.rotation.y = -atan2(b-a,span.y-span.x)
	node.scale.x = Vector2(span.y-span.x,b-a).length()/(span.y-span.x)

func reset_span(g, i):
	g.platforms[i].z = 0
	g.scene.decks[i].position.y = 0
	g.scene.decks[i].rotation.z = 0
	broken.erase(i)

func tick(g,dt):
	var s = g.scene
	var p = g.position2
	if p.x>=32 and not route_chosen:
		route_chosen = true
		high = p.y>=2.27
		split_taken = high
		g.announce("HIGH LINE   /   RUSH" if high else "LOW LINE   /   KEEP MOVING")
		if high:
			g.grant("RUSH")
	if p.x>89 or p.y<1.75:
		high = false
	if p.x<26:
		route_chosen = false
	for i in [2,3]:
		var span = g.platforms[i]
		var deck = s.decks[i]
		if not broken.has(i) and p.x>span.x and p.x<span.y and p.y<1.8:
			broken[i] = 0.0
			g.sound.play_fx("alarm")
			g.announce("BRIDGE FAILING    >>")
		if broken.has(i):
			broken[i] += dt
			var age = broken[i]
			if age<1.24:
				deck.rotation.z = sin(age*47)*0.012
			else:
				deck.position.y = -minf(24,12*pow(age-1.24,2))
				deck.rotation.z = minf(1.4,(age-1.24)*0.76)
				g.platforms[i].z = -100
			if age>4.65:
				reset_span(g,i)
	if p.x>98 and p.x<109 and g.grounded and lift<8 and not rising:
		rising = true
		lift_label.text = "HOLD THE CAGE"
		g.sound.play_fx("alarm")
		g.spawn("wasp",Vector2(98,7),96,101)
		g.spawn("lancer",Vector2(109,11),106,111)
	if rising and lift<8:
		var amount = minf(8-lift,dt*2.35)
		lift += amount
		g.platforms[5].z = 2+lift
		s.decks[5].position.y = 2+lift
		lift_label.position.y = 4.76+lift
		lift_label.position.x = lerpf(103.0,p.x,0.47)
		if p.x>=96.8 and p.x<110 and p.y<=2+lift:
			g.position2.y = 2+lift
			g.speed.y = maxf(0,g.speed.y)
		if lift>=8:
			lift_label.text = "CLEAR   >>"
			g.sound.play_fx("save")
	if lift<8:
		g.position2.x = minf(g.position2.x,107.9)
	if rising or g.checkpoint:
		g.position2.x = maxf(g.position2.x,97.86)
	if not aboard and p.x>145 and p.x<160 and g.grounded and p.y>=7.98:
		aboard = true
		g.announce("JUMP THE SIGNALS")
		tram_label.hide()
		g.sound.play_fx("alarm")
	if aboard and train<53:
		var step = minf(53-train,dt*7.26)
		train += step
		g.platforms[7].x = 145+train
		g.platforms[7].y = 160+train
		s.decks[7].position.x = 152.5+train
		place(s,g.platforms[7],7)
		# Carry horizontal momentum through jumps, not only on contact.
		g.position2.x = clampf(p.x+step,145.5+train,159.55+train)
		for i in alarms.size():
			var gap = alarms[i].position.x-g.position2.x
			if absf(gap)<0.42 and not passed.has(i):
				passed[i] = true
				if g.position2.y<9.16:
					g.hurt()
					g.explode(Vector2(alarms[i].position.x,8.73))
				else:
					g.score += 125
					g.sound.play_fx("swap")
			if gap< -0.5:
				alarms[i].position.y = move_toward(alarms[i].position.y,-2,dt*9)
	if aboard and train>=53:
		g.position2.x = maxf(g.position2.x,198.42)
