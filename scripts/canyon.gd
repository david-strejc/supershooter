extends RefCounted

# A continuous delivery. Each relay streams the next area and banks the run.
const TITLES = ["RED MESA","SALT GORGE","PUMP WORKS","DUST FRONT","THE SPIRE","SLUICE","SKY RAIL","KILN","RELAY NINE","CROWN"]
const BACKS = ["golden","gorge","furnace","storm","spire","cistern","crown","furnace","gorge","spire"]
const KEEPERS = ["THE SORTER","DEEP FREEZE","THE FOREMAN","REDLINE","THE REGISTRAR","THE LEAK","SKY MARSHAL","THE STOKER","THE INSPECTOR","DISPATCH ZERO"]
const SKINS = ["sorter","frost","bastion","lancer","warden","etcher","express","hopper","jammer","warden"]
const GOALS = [
	"Eight towns went silent. I can still hear them in the pipes.",
	"Deep water. Jump twice, then hold jump to fire flight boots.",
	"Destroy the violet control dishes. Dash through steam jets.",
	"That wall of dust eats steel. Don't let it catch you.",
	"Three seals guard the tower. Change guns to break each one.",
	"Match the relay depth with V. Red columns hurt.",
	"Jump through the high relays. Change lanes in midair with V.",
	"Watch the red sight. Reverse or dash before the strike.",
	"Dash through the four relays in the marked lane.",
	"Match the lanes and break the crown. Last portal ahead."
]
const CHECKS = [122,119,128,134,132]
const EXITS = [258,254,263,273,268]
const GROUND = [
	[],
	[
		[-6,14,0],[22,36,1],[42,55,2],[63,73,4],[79,95,2],[104,128,0],
		[136,148,2],[155,167,4],[173,186,6],[193,202,4],[211,226,2],[232,259,0]
	],
	[
		[-6,19,0],[22,45,1],[49,62,2],[67,77,5],[81,96,7],[102,114,4],[120,140,0],
		[143,156,2],[160,180,4],[184,198,2],[202,222,1],[227,236,2],[242,268,0]
	],
	[
		[-6,23,0],[27,44,0],[48,61,1],[68,80,2],[85,103,0],[108,119,1],[124,146,0],
		[151,161,1],[165,183,0],[190,205,1],[211,222,0],[227,241,1],[247,278,0]
	],
	[
		[-6,13,0],[19,31,2],[35,43,5],[49,60,8],[66,79,6],[85,97,5],
		[104,117,2],[123,141,0],[149,162,2],[167,177,4],[182,198,7],[206,218,5],
		[224,236,2],[242,273,0]
	]
]
const UPPER = [
	[],
	[
		[7,13,2.4],[20,26,4.2],[32,37,4.8],[39,46,6],[56,60,5.4],[66,71,7.2],
		[77,83,5.6],[89,95,4.6],[102,108,5],[110,114,2.5],[121,126,3],
		[132,138,4.8],[152,159,7],[168,173,8],[178,185,8.5],[195,200,7.6],
		[206,214,6.6],[220,227,4.5],[235,241,2.8],[249,253,2.4]
	],
	[
		[5,10,2.3],[15,23,3.8],[28,34,4],[37,44,5.6],[48,53,4.5],[58,63,5.1],
		[73,81,8],[87,93,9.5],[98,105,7.7],[112,119,6.3],[127,133,2.6],[138,143,4.5],
		[151,159,5],[167,174,6.5],[183,191,5.4],[198,204,5.8],[211,218,4.3],
		[223,230,5.6],[235,242,5.1],[244,249,2.6],[258,263,3.0]
	],
	[
		[10,17,2.4],[21,27,4.5],[32,39,2.6],[45,52,4.7],[59,66,3.6],[73,80,5.3],
		[85,92,3.7],[96,102,2.5],[107,112,3.4],[119,125,5.4],[131,138,2.4],
		[147,154,4.5],[162,168,3.2],[174,181,2.9],[185,191,5.3],[196,200,3.5],
		[209,214,4.4],[220,227,3.5],[236,242,4.2],[246,253,3.2],[265,271,2.5]
	],
	[
		[7,12,2.4],[15,20,4.4],[25,32,5.8],[39,46,8.3],[51,57,11.3],[64,72,9.7],
		[79,86,8.1],[91,98,8.4],[102,110,6.2],[114,119,5],[125,129,2.5],[137,143,4.7],
		[152,159,4.8],[162,169,6.7],[176,182,7.6],[191,198,10.2],[204,210,8],
		[218,226,7.2],[234,241,5],[246,252,3],[262,267,3.2]
	]
]
var index
var vents = []
var locks = []
var storm_edge = -14.0
var seals = 3
var key_slot = -1
var next_call = 0.0

func _init(number):
	index = number

func depth(x):
	# Follow the chord of each rigid deck, including the long boss arenas.
	var wavelength = [0,21,28,32,18,14,16,24,17,14][index]
	var start = ground.front()[0]
	for span in ground:
		if x<start:
			break
		if x<=span[1]:
			if x>=span[0]:
				start = span[0]
			var end = span[0] if x<span[0] else span[1]
			var t = inverse_lerp(start,end,x)
			return lerpf(sin(float(start)/wavelength),sin(float(end)/wavelength),t)*5.75
		start = span[1]
	return sin(x/wavelength)*5.75

func setup(g):
	var s = g.scene
	storm_edge = g.position2.x-13
	if index==1:
		var water = s.box(s.stage,Vector3(finish/2.0,-3.15,-3),Vector3(finish+40,1,30),Color("138493"))
		var flow = ShaderMaterial.new()
		flow.shader = preload("river.gdshader")
		flow.set_shader_parameter("current",preload("res://art/river.jpg"))
		flow.set_shader_parameter("tint",[Color("fff7e2"),Color("e2ad87"),Color("6785bf")][district])
		water.material_override = flow
	for i in g.platforms.size():
		var p = g.platforms[i]
		var deck = s.decks[i]
		var a = depth(p.x)
		var b = depth(p.y)
		deck.position.z = (a+b)/2.0
		deck.rotation.y = -atan2(b-a,p.y-p.x)
		deck.scale.x = Vector2(p.y-p.x,b-a).length()/(p.y-p.x)
		if p.w or p.y>g.finish-15:
			continue
		var x = (p.x+p.y)/2
		if index==2 or index==4:
			var pos = g.v3(Vector2(x,p.z))
			var jet = s.joint(s.stage,pos)
			s.box(jet,Vector3(0,0.04,0),Vector3(1.46,0.089,1.58),g.GOLD,true)
			var column = s.box(jet,Vector3(0,1.32,0),Vector3(0.61,2.62,0.62),Color("ff7824"))
			var warn = s.label3(jet,"!",Vector3(0,3.4,0),0.56,g.GOLD)
			vents.append([pos,column,warn])
	if index==2:
		for j in [1,4,8,10]:
			var x = ground[j][1]-6
			if x<g.position2.x:
				continue
			var y = g.floor_at(x,14)
			var unit = g.spawn("jammer",Vector2(x,y+0.69),x-1,x+1)
			unit.max = 289
			unit.hp = unit.max
			var notice = s.label3(s.stage,"BREAK",g.v3(unit.p)+Vector3.UP*1.6,0.41,g.GOLD)
			var shutter = s.model(s.stage,"gantry",g.v3(Vector2(x+8,y-2))+Vector3(0,0,-1.92))
			locks.append([unit,notice,shutter])
	lanes(g)
	if index==3:
		s.label3(s.stage,"RUN  >>",g.v3(Vector2(9,3.6)),0.5,g.GOLD)

func tick(g,dt):
	var pos = g.position2
	contacts(g,dt)
	for trap in vents:
		var cycle = fmod(g.clock+trap[0].x,2.32)
		trap[1].visible = cycle>1.74
		trap[2].visible = cycle>1.05
		if not trap[1].visible:
			continue
		if absf(pos.x-trap[0].x)<0.6:
			if pos.y<trap[0].y+2.55 and pos.y>=trap[0].y-0.1:
				g.hurt()
			if int(g.clock*60)%4==0:
				g.burst(Vector2(trap[0].x,trap[0].y+2.4),g.GOLD,3)
	for lock in locks:
		var unit = lock[0]
		if unit.hp<=0:
			lock[1].hide()
			lock[2].position.y = move_toward(lock[2].position.y,-13,dt*11)
		elif pos.x>unit.home.x-2:
			g.position2.x = unit.home.x-2
			break
	if index==3:
		storm_edge = minf(g.finish-22,maxf(storm_edge+dt*6.38,pos.x-21))
		if pos.x<storm_edge:
			g.hurt()
			storm_edge = pos.x-6
		if g.checkpoint:
			storm_edge = maxf(storm_edge,check_x-9)
	if index in [4,9] and not g.defeated and not g.duel.active() and g.position2.x>g.finish-17:
		if g.clock>next_call:
			next_call = g.clock+3.4
			g.spawn("wasp",Vector2(g.finish-14,4.4),g.finish-16,g.finish)

# Later legs splice short, hand-authored climbing and diving sequences together.
# Longer districts have wider platforms but never stretch a jump.
const RIDGES = [
	[0,2,4,3,1,3,1,0,1,4,6,5,3,1,0],
	[0,1,4,7,5,3,2,0,3,6,8,6,4,2,0],
	[0,1,0,1,2,0,1,0,2,1,3,1,0,1,0],
	[0,2,1,3,5,3,2,0,1,3,6,8,6,3,0],
	[0,3,6,8,5,4,2,0,2,5,7,4,3,2,0]
]
var ground = []
var upper = []
var check_x
var finish
var district
var rng = RandomNumberGenerator.new()
var patrols = []
var flyers = []
var cells = []
var scenery = []
var lane = 0
var lane_z = 0.0
var switches = []
var swept = []
var hazard_clock = 0.0
var warning_x = 0.0

func layout(zone,run_seed):
	district = zone
	rng.seed = run_seed+index*7919+zone*193
	var extra = [0,4,9][zone]
	if index<=4:
		for i in GROUND[index].size():
			var p = GROUND[index][i]
			ground.append([p[0]+extra*i,p[1]+extra*(i+1),p[2]])
		for p in UPPER[index]:
			var shift = extra*int(ground.size()*p[0]/EXITS[index])
			upper.append([p[0]+shift,p[1]+shift,p[2]])
		finish = EXITS[index]+extra*ground.size()
		for i in ground.size():
			if GROUND[index][i][0]<CHECKS[index] and GROUND[index][i][1]>CHECKS[index]:
				check_x = CHECKS[index]+extra*i
	else:
		var x = -6
		var heights = RIDGES[index-5]
		for i in heights.size():
			var y = heights[i]
			var width = (30 if i==14 else 21 if i in [0,7] else 10+(i*3+index*2+zone)%7)+extra
			var edge = x+width
			ground.append([x,edge,y])
			if i==7:
				check_x = x+9
			upper.append([x+3,x+9,y+2.6])
			if i%2==0 and i<14:
				upper.append([edge-3,edge+3,y+4.4])
			x = edge+4+(i*5+index*3+zone)%5
		finish = ground.back()[1]-5
	if zone>0:
		# Keep the checkpoint and arena level. Reverse each climb in the
		# switchyard, then interleave steep ridges and short steps at night.
		var before = ground.map(func(p): return p[2])
		var checkpoint = 0
		while ground[checkpoint][1]<check_x:
			checkpoint += 1
		var end = ground.size()-1
		for i in ground.size():
			var mirror = checkpoint-i if i<=checkpoint else end+checkpoint-i
			var steps = mini(mini(i,end-i),absi(i-checkpoint))
			var rise = 3 if (index+int(i>checkpoint))%2==0 else 2
			ground[i][2] = before[mirror] if zone==1 else steps*rise
			if i>0:
				# Reversing the pump room's four-metre drop makes a steep ascent.
				ground[i][2] = mini(ground[i][2],ground[i-1][2]+3)
		for i in upper.size():
			var p = upper[i]
			var below = 0
			while below<end and ground[below][1]<(p[0]+p[1])*0.5:
				below += 1
			p[2] = ground[below][2]+clampf(p[2]-before[below],2.22,5.1)
			p[2] += [0.0,0.44,-0.23][(i+zone)%3]
			if i%3==zone:
				p[0] += 1
				p[1] += 2
	# Randomize only side routes. The main path and required relay positions
	# remain traversable without any specific pair of boots.
	for i in ground.size():
		var p = ground[i]
		var choice = (i+district+index*2)%5
		patrols.append(rng.randi_range(0,4) if i%3==1 else choice)
		cells.append(rng.randi_range(0,3))
		if i<ground.size()-1 and i%3==1 and rng.randf()<0.65:
			var next = ground[i+1]
			var mid = (p[1]+next[0])*0.5
			upper.append([mid-1.6,mid+1.6,maxf(p[2],next[2])+1.65])
	for i in upper.size():
		var p = upper[i]
		var shift = rng.randf_range(-1.05,1.05)
		p[0] += shift
		p[1] += shift+rng.randf_range(-0.74,0.82)
		p[2] += rng.randf_range(-0.19,0.41)
		flyers.append(rng.randi_range(0,4) if i%4==0 else (i+district+index)%5)
	for i in range(-1,int(finish/12)+2):
		scenery.append(rng.randf_range(-1.7,1.85))

func shift(g):
	if not lane_enabled(g.position2.x) or absf(lane_z+lane*5.2)>0.05:
		return
	lane = 1-lane
	g.sound.play_fx("dash")
	g.immune = maxf(g.immune,0.21)

func lane_enabled(x):
	return index in [5,6,8,9] and x>12 and x<finish-21

func lanes(g):
	var s = g.scene
	if index in [5,6,8,9]:
		for i in g.platforms.size():
			var other = s.decks[i].duplicate()
			s.stage.add_child(other)
			other.position.z -= 5.2
			if i>=ground.size()-1:
				continue
			var p = ground[i]
			var hub = Vector2(p[0]+(p[1]-p[0])*0.57,p[2]+1.55)
			if i in [0,7]:
				s.label3(s.stage,"V   /   SHIFT DEPTH",g.v3(hub)+Vector3.UP*2.7,0.36,g.CYAN)
				continue
			var back = (i+district)%2
			var at = g.v3(hub)
			at.z -= 5.2*back
			if i%3==0:
				var action = "JUMP " if index==6 else "DASH " if index==8 else ""
				at.y += 1.94 if index==6 else -0.61
				var lock = s.model(s.stage,"cache",at)
				lock.scale = Vector3.ONE*1.72
				var sig = s.label3(s.stage,action+("BACK" if back else "FRONT"),at+Vector3.UP*1.08,0.37,g.GOLD)
				sig.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				sig.no_depth_test = true
				switches.append([hub.x,back,lock,sig,hub.x<g.position2.x])
			else:
				var beam = s.box(s.stage,at,Vector3(0.39,3.2,1.15),Color("ff2c44"),true)
				var label = s.label3(s.stage,"!",at+Vector3.UP*2,0.62,g.GOLD)
				swept.append([hub.x,back,beam,label,p[2]])

func contacts(g,dt):
	var pos = g.position2
	if not lane_enabled(pos.x):
		lane = 0
	lane_z = move_toward(lane_z,-5.2*lane,dt*22)
	for cell in switches:
		if cell[4]:
			cell[2].hide()
			cell[3].hide()
		elif pos.x>=cell[0]-0.75:
			var aligned = lane==cell[1] and absf(lane_z+5.2*lane)<0.5
			var reached = index!=6 or pos.y+2>cell[2].position.y
			if aligned and reached and (index!=8 or g.dash>0):
				cell[4] = true
				g.announce("RELAY LINKED")
				g.sound.play_fx("save")
				g.burst(pos,g.CYAN,12)
			else:
				g.position2.x = cell[0]-0.75
				if not aligned:
					cell[3].text = "V   /   "+("BACK" if cell[1] else "FRONT")
				else:
					cell[3].text = "JUMP" if index==6 else "DASH"
			break
	for gate in swept:
		if absf(pos.x-gate[0])<0.44 and lane==gate[1] and pos.y<gate[4]+3.0:
			g.hurt()
	if index in [7,9] and not g.defeated and pos.x<g.finish-18:
		hazard_clock -= dt
		if hazard_clock<=0:
			hazard_clock = 2.26
			warning_x = pos.x+g.speed.x*0.68
		if hazard_clock<1.6 and hazard_clock+dt>=1.6:
			g.explode(Vector2(warning_x,pos.y+0.65))
			if absf(pos.x-warning_x)<1.02:
				g.hurt()
