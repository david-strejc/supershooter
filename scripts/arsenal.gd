extends RefCounted

# Each column keeps its grenade finisher across all eight pages.
const PAGES = ["DISPATCH","OUTLAW","GLACIER","FOUNDRY","ORBIT","TEMPEST","RIFT","RELIC"]
const SHEETS = [preload("res://art/rack0.webp"),preload("res://art/rack1.webp"),preload("res://art/rack2.webp"),preload("res://art/rack3.webp"),preload("res://art/rack4.webp")]
const ORBS = preload("res://art/orbs.webp")
const TYPES = [Color("31fafa"),Color("ffb22b"),Color("ff59bc"),Color("b1ff4b"),Color("87bfff")]
const PALETTE = [Color.WHITE,Color("ffcd77"),Color("74f4ff"),Color("ff763f"),Color("baf259"),Color("779aff"),Color("c278ff"),Color("ffe07b")]
enum { NAME, HIT, COUNT, DELAY, RANGE, TRAIT }
# Per-projectile damage, simultaneous hits, seconds, metres and signature.
const DATA = [
	["ZIPLINE",10,1,0.087,12.5,"Rapid pulse"],
	["BUCKSHOT",12,6,0.44,6.6,"Six-pellet fan"],
	["NEEDLE",39,1,0.31,17.0,"Mark +25% for 1.7s"],
	["COMET",65,1,0.55,12.0,"2.64m blast"],
	["VOLT",21,1,0.205,8.5,"4 links / 0.17s stun"],

	["DUAL BERETTAS",14,2,0.18,11.0,"Twin fire / 2x in bullet time"],
	["BRASS FAN",11,9,0.55,5.5,"Wide / +50% within 3m"],
	["LONGSHOT",63,1,0.53,20.0,"2x past 8m"],
	["SEEKER",83,1,0.64,16.0,"Homing / 2.4m blast"],
	["MAGNET",30,1,0.29,10.0,"3 links pull inward"],

	["SLEET",9,1,0.10,13.0,"Frost / rapid"],
	["WHITEOUT",10,7,0.51,7.5,"Frost / wide cone"],
	["ICICLE",51,1,0.47,19.0,"Frost / pierce"],
	["BLIZZARD",68,1,0.71,14.0,"Frost / 3.8m blast"],
	["POLARIS",24,1,0.32,9.0,"Frost / 5 links"],

	["DRAGON",8,3,0.19,5.0,"Burn / short flame fan"],
	["CINDERS",15,5,0.54,8.0,"Burn / tight cone"],
	["SUN RAY",44,1,0.39,17.0,"Burn / pierce"],
	["CALDERA",85,1,0.8,13.0,"Burn / 3.6m blast"],
	["FIRETAIL",18,2,0.42,9.0,"Burn / twin 3-link arcs"],

	["BRIAR",15,1,0.14,12.0,"Ricochet to 2 more"],
	["DISCUS",18,4,0.55,9.0,"Each disc bounces once"],
	["SUNBOW",29,3,0.61,18.0,"Three piercing rays"],
	["STARFALL",34,3,0.76,18.0,"3 homing / 1.8m blast"],
	["SINGULARITY",42,1,0.45,11.0,"Gravity / 4 links"],

	["SPARK",12,1,0.12,12.0,"Shock / prime Volt"],
	["THUNDER",14,8,0.68,6.5,"Shock / heavy fan"],
	["PRISM",34,2,0.55,16.0,"Shock / twin pierce"],
	["STORMBIRD",48,2,0.78,17.0,"2 homing / shock"],
	["TESLA",32,1,0.37,10.5,"Shock / 7 links"],

	["ECHO",18,1,0.16,11.0,"Repel / stagger"],
	["HOWLER",13,7,0.52,6.0,"Repel / wide wave"],
	["RAVEN",56,1,0.47,16.0,"2x below 30% HP"],
	["ABYSS",64,1,0.63,13.0,"Pull / 4m blast"],
	["LOTUS",24,1,0.24,10.0,"5 links / kills refill time"],

	["SUNDIAL",36,1,0.31,14.0,"Hits restore bullet time"],
	["TIDAL",14,6,0.55,8.0,"2x vs frozen / repel"],
	["ECLIPSE",89,1,0.72,22.0,"Pierce / 2x in bullet time"],
	["PHOENIX",74,1,0.65,19.0,"Homing / burn / 3m blast"],
	["HALO",23,2,0.39,12.0,"Twin 4-link execute arcs"]
]
const SEEKERS = [8,23,28,38]
const RADIUS = {3:2.64,8:2.4,13:3.8,18:3.6,23:1.8,28:2.6,33:4.0,38:3.0}
const LINKS = {4:4,9:3,14:5,19:3,24:4,29:7,34:5,39:4,20:3,21:2}
var missiles = []
var focus = 1.0
var slow = false
var exhausted = false

static func tint(id):
	return TYPES[id] if id<5 else PALETTE[id/5]

static func region(id):
	return Rect2(id%2*1024,id%8/2*512,1024,512)

static func icon(ui,id,rect):
	var flipped = id in [8,17,19,21]
	if flipped:
		rect.size.x *= -1
	ui.draw_texture_rect_region(SHEETS[id/8],rect,region(id))

func time_scale(g,dt):
	var held = (Input.is_key_pressed(KEY_B) and not Input.is_key_pressed(KEY_CTRL)) or Input.get_joy_axis(0,JOY_AXIS_TRIGGER_LEFT)>0.42
	if not held:
		exhausted = false
	var active = held and not exhausted and focus>0
	if active!=slow:
		g.sound.play_fx("clock",-10,0.68 if active else 1.4)
	slow = active
	if slow:
		focus = maxf(0,focus-dt/2.5)
		exhausted = focus<=0
	elif not held:
		focus = minf(1,focus+dt/12)
	return 0.28 if slow else 1.0

func strike(g,e,id,volley,socket):
	if e.hp<=0 or (e==g.boss and g.duel.active()):
		return
	var spec = DATA[id]
	var amount = spec[HIT]
	var distance = e.p.distance_to(g.position2+g.CHEST)
	if (id in [5,37] and slow) or (id==7 and distance>8) or (id in [32,39] and e.hp<e.max*0.3) or (id==36 and e.effect==0 and e.remaining>0):
		amount *= 2
	if id==6 and distance<3:
		amount *= 1.5
	if id==35:
		focus = minf(1,focus+0.07)
	var element = {2:0,3:2,5:1}.get(id/5,-1)
	if id==38:
		element = 2
	if id in [9,24,33]:
		element = 3
	if socket!=g.kit.NATIVE:
		element = g.kit.ELEMENT[socket]
	var color = tint(id) if socket==g.kit.NATIVE else g.kit.COLORS[socket]
	var soaked = e.remaining>0 and e.effect==4
	var thaw = element==2 and e.remaining>0 and e.effect==0
	if thaw or (soaked and element in [0,1]):
		amount *= 2
		g.burst(e.p,color,8)
		g.charges.callout = "THERMAL SHOCK" if thaw else "FLASH FREEZE" if element==0 else "CONDUCTION"
		g.charges.fade = 0.8
	g.damage(e,amount,color,true,false,id,volley)
	if e.hp<=0:
		if id==34:
			focus = minf(1,focus+0.18)
		return
	if element>=0:
		if e.remaining<=0 or e.effect!=element:
			e.pulse = 0.35
			e.poison = 0
		if element==5:
			e.poison = mini(4,e.poison+1)
		e.remaining = [2.4 if soaked else 1.2,2.4,2.1,1.6,3.0,2.8][element]
		e.effect = element
		e.primer = id
	if e==g.boss:
		return
	if thaw:
		e.stun = 0.0
	if element==0:
		e.stun = maxf(e.stun,e.remaining)
	elif element==1:
		e.stun = maxf(e.stun,0.32)
	elif id%5==4:
		e.stun = maxf(e.stun,0.17)
	if element==3 or id in [30,31,36]:
		e.stun = maxf(e.stun,0.4)
		var shift = signf(e.p.x-g.position2.x)*1.65
		# A displaced target may be outside its original patrol. Never teleport it back on impact.
		var next = move_toward(e.p.x,g.position2.x,1.3) if element==3 else e.p.x+shift
		e.p.x = clampf(next,minf(e.left,e.p.x),maxf(e.right,e.p.x))

func blast(g,at,id,volley,socket):
	for e in g.foes:
		if e.p.distance_to(at)<RADIUS[id]:
			strike(g,e,id,volley,socket)
	g.explode(at)
	g.burst(at,tint(id) if socket==g.kit.NATIVE else g.kit.COLORS[socket],14)

func launch(g,id,origin,dir):
	var target = g.target(origin,signf(dir.x),DATA[id][RANGE])
	missiles.append({"id":id,"socket":g.kit.sockets[id],"color":g.kit.shot_color(id),"pos":origin,"dir":dir,"target":target,"range":DATA[id][RANGE],"volley":g.salvage.volley})

func guide(g,dt):
	for i in range(missiles.size()-1,-1,-1):
		var m = missiles[i]
		if not m.target or m.target.hp<=0:
			m.target = g.target(m.pos,0,m.range)
		if m.target:
			var delta = m.target.p-m.pos
			var turn = dt*maxf(11,26.0/maxf(delta.length(),0.3))
			m.dir = m.dir.rotated(clampf(m.dir.angle_to(delta),-turn,turn))
		var step = minf(m.range,dt*15.0)
		m.range -= step
		var old = m.pos
		m.pos += m.dir*step
		g.line(old,m.pos,m.color,0.17,4)
		if m.range<=0 or (m.target and m.target.p.distance_to(m.pos)<m.target.radius+0.18):
			blast(g,m.pos,m.id,m.volley,m.socket)
			missiles.remove_at(i)

func fire(g,origin,aim):
	var id = g.slot
	var spec = DATA[id]
	var socket = g.kit.sockets[id]
	var color = g.kit.shot_color(id)
	var family = id%5
	g.locks[id] = spec[DELAY]*(0.5 if g.effects_active.has("RUSH") else 1.75 if g.effects_active.has("JAM") else 1.0)
	g.salvage.fire(g)
	g.recoil = 1
	var voice = g.Stage.GUNS[family]
	if id in SEEKERS:
		voice = "rocket"
	elif socket==2 or (socket==g.kit.NATIVE and id/5==2):
		voice = "ice"
	elif socket==0 or (socket==g.kit.NATIVE and id/5==3):
		voice = "flame"
	g.sound.play_fx(voice,-9,1.0 if id<5 else 0.84+0.045*(id%8))
	var spread = 0.085 if family==1 else 0.045
	if id in [6,11,15,31]:
		spread = 0.124
	elif id in SEEKERS:
		spread = 0.48
	for n in spec[COUNT]:
		var dir = aim.rotated((n-(spec[COUNT]-1)*0.5)*spread)
		var from = origin
		if id==5:
			from += Vector2.UP*(0.14 if n else -0.14)
		var muzzle_distance = 1.15 if id==5 else 1.56
		var muzzle = from+dir*muzzle_distance
		if n==0 or id==5:
			g.line(muzzle,muzzle,color,0.061,-49 if family==0 else -72,id<5)
		if id in SEEKERS:
			launch(g,id,from,dir)
			continue
		var length = spec[RANGE]
		var contact = null
		for e in g.foes:
			if e.hp<=0:
				continue
			var delta = e.p-from
			var dist = delta.dot(dir)
			if dist< -0.15 or dist>length or absf(delta.cross(dir))>e.radius:
				continue
			if family==2:
				strike(g,e,id,g.salvage.volley,socket)
			else:
				length = dist
				contact = e
		var end = from+dir*length
		g.line(from+dir*minf(muzzle_distance,length),end,color,0.145 if family==2 else 0.093,7 if family>=2 else 4,id<5)
		if family==3:
			blast(g,end,id,g.salvage.volley,socket)
		elif contact:
			var previous = []
			for link in LINKS.get(id,1):
				if link>0:
					var last = previous.back()
					contact = g.target(last.p,0,9.0 if last.remaining>0 and last.effect==1 else 5.75,previous)
					if not contact:
						break
					g.line(last.p,contact.p,color,0.156,7)
				previous.append(contact)
				strike(g,contact,id,g.salvage.volley,socket)

# Build each item's solid silhouette once from its painted alpha. The two
# outside faces share artwork and the thickness remains visible during recoil.
static var masks = {}

static func shell(id):
	var page = id/8
	if not masks.has(page):
		var art = SHEETS[page].get_image()
		if art.is_compressed():
			art.decompress()
		art.resize(320,320,Image.INTERPOLATE_LANCZOS)
		masks[page] = art
	var tile = masks[page].get_region(Rect2i(id%2*160,id%8/2*80,160,80))
	var mask = BitMap.new()
	mask.create_from_image_alpha(tile,0.64)
	var st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base = 0
	for loop in mask.opaque_to_polygons(Rect2i(0,0,160,80),1.1):
		if loop.size()<5:
			continue
		var faces = Geometry2D.triangulate_polygon(loop)
		if id in [8,17,19,21]:
			faces.reverse()
		for p in loop:
			var xy = (p-Vector2(80,40))*Vector2(-0.011 if id in [8,17,19,21] else 0.011,-0.009)
			for side in [-1,1]:
				st.add_vertex(Vector3(xy.x,xy.y,side*0.086))
		for k in faces:
			st.add_index(base+k*2+1)
		for j in range(faces.size()-1,-1,-1):
			st.add_index(base+faces[j]*2)
		for j in loop.size():
			var a = base+j*2
			var b = base+(j+1)%loop.size()*2
			for k in [a,a+1,b,b,a+1,b+1]:
				st.add_index(k)
		base += loop.size()*2
	st.generate_normals()
	return st.commit()
