extends RefCounted

const ATLAS = preload("res://art/forge.jpg")
const STEEL = Color("394056")
const BRASS = Color("c57939")
var cabins = []
var rotors = []
var traps = []
var panels = {}

func panel(s,parent,pos,size,tile):
	var block = s.box(parent,pos,size,STEEL)
	if not panels.has(size):
		var mat = block.material_override.duplicate()
		mat.set_shader_parameter("map_rect",Vector4(0,0,size.x,size.y))
		mat.set_shader_parameter("crop",Vector4((tile%2)*0.5+0.003,(tile/2)*0.5+0.003,0.494,0.494))
		mat.set_shader_parameter("illustration",ATLAS)
		panels[size] = mat
	block.material_override = panels[size]
	return block

# A continuous valley floor and two staggered ridges join the modelled
# stations to the distant relief. Keep vertices in world space for rock grain.
func valley(g):
	var s = g.scene
	var surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile = [Vector2(-13,-12),Vector2(-23,-8),Vector2(-29,-4),Vector2(-34,-4),
		Vector2(-42,2),Vector2(-46,2),Vector2(-50,-2),Vector2(-58,6),Vector2(-64,6),Vector2(-69,-6)]
	var rng = RandomNumberGenerator.new()
	rng.seed = g.route_seed+g.sector+g.level*31
	var index = 0
	for x in range(-48,int(g.finish)+56,7):
		for j in profile.size():
			var p = profile[j]
			var ridge = sin(x*0.12+j*0.25+g.sector)+cos(x*0.21-j*0.7)
			var y = p.y-4.1+ridge*2.35+rng.randf_range(-0.74,0.74)
			surface.add_vertex(Vector3(x,y,p.x+rng.randf_range(-0.93,0.93)))
			if j>0 and x> -48:
				var previous = index-profile.size()
				for k in [previous-1,previous,index,index,index-1,previous-1]:
					surface.add_index(k)
			index += 1
	surface.generate_normals()
	var land = MeshInstance3D.new()
	land.mesh = surface.commit()
	land.material_override = s.paint(BRASS,false,"mesa")
	s.stage.add_child(land)

func build(g):
	valley(g)
	var s = g.scene
	# A second railway crosses the valley behind the playable switchbacks.
	# Its cable grade follows the terrain at both ends of each span.
	var last
	for i in range(-1,ceili(g.finish/24.0)+2):
		var x = i*24.0
		var h = maxf(0,g.floor_at(x,30))
		var at = Vector3(x,h+7+2.7*sin(i*1.73),-22+3*cos(i*2.35))
		var station = s.joint(s.stage,at)
		station.rotation.y = 0.47*sin(i+g.sector)
		s.box(station,Vector3(0,-13,0),Vector3(1.15,27,1.15),STEEL)
		s.box(station,Vector3.ZERO,Vector3(3.2,0.46,2.4),BRASS)
		if last!=null:
			var delta = at-last
			var cable = s.box(s.stage,(at+last)/2,Vector3(0.096,0.096,delta.length()),s.INK)
			cable.look_at(at)
			var cabin = panel(s,s.stage,last,Vector3(2.6,2.5,2.2),3)
			s.box(cabin,Vector3(0,1.59,0),Vector3(0.24,0.8,0.26),STEEL)
			cabins.append([cabin,last,delta])
		last = at
		# Stagger solid cliff buttresses with terraced sorting halls and shafts.
		var block = s.joint(s.stage,Vector3(x+7,h-1.6,-32-5*sin(i)))
		block.rotation.y = 0.55*cos(i*1.44)
		if (i+g.sector)%3==0 or g.level==0 and i%2==0:
			var cliff = s.model(block,"mesa")
			cliff.scale = Vector3(3,2.6+sin(i),3)
			cliff.rotation.y = i*2.11
		else:
			for j in 3:
				var y = -10+j*5.8
				var hall = panel(s,block,Vector3(0,y,-j*1.7),Vector3(9,5.8,8),2)
				s.box(hall,Vector3(0,2.88,0),Vector3(9.4,0.39,8.4),BRASS)
			var housing = panel(s,block,Vector3(5,-1,3),Vector3(5,5,4),1)
			var hub = s.joint(housing,Vector3(0,0,2.15))
			for j in 4:
				s.box(hub,Vector3.ZERO,Vector3(3.44,0.14,0.17),BRASS).rotation.z = j*PI/4
			rotors.append([hub,1.4])
			s.box(block,Vector3(5,-10,2),Vector3(4,14,4),STEEL)
	for i in range(1,g.lane_count-1):
		var span = g.platforms[i]
		var x = (span.x+span.y)*0.5
		if s.mesa and i==6:
			x = span.y-5
		if g.sector in [2,4,5,6,8,9]:
			x = span.x+2.45
		if absf(x-g.check_x)<6 or x>g.finish-22 or span.y-span.x<8:
			continue
		if s.mesa:
			if i not in [1,6,8]:
				continue
		elif (i-1)%(2 if g.level==2 else 3)!=0:
			continue
		make_trap(g,Vector2(x,span.z),(traps.size()+g.sector+g.level)%3)

func make_trap(g,origin,kind):
	var s = g.scene
	var root = s.joint(s.stage,g.v3(origin))
	var head = s.joint(root)
	var sign = s.label3(root,["PRESS","SAW","PULSE"][kind],Vector3(0,2.35,1),0.34,g.GOLD)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var strip = s.box(root,Vector3(0,0.06,0),Vector3(1.9 if kind==0 else 4.8,0.10,1.68),g.RED)
	var fuse = s.box(root,Vector3(0,0.14,0.88),Vector3(1,0.092,0.12),g.GOLD)
	fuse.hide()
	match kind:
		0:
			s.box(root,Vector3(0,3,-1.34),Vector3(0.28,6,0.36),STEEL)
			s.box(root,Vector3(0,6,-0.57),Vector3(1,0.44,2.4),BRASS)
			panel(s,head,Vector3(0,0.86,0),Vector3(1.83,1.72,1.75),0)
			s.box(head,Vector3(0,3,0),Vector3(0.46,3,0.47),STEEL)
		1:
			var blade = s.joint(head,Vector3(0,0.49,0))
			for j in 6:
				s.box(blade,Vector3.ZERO,Vector3(1.32,0.18,0.23),g.RED,true).rotation.z = j*PI/6
			panel(s,head,Vector3(0,0.49,0),Vector3(0.7,0.7,0.36),1)
			rotors.append([blade,7.0])
		2:
			panel(s,root,Vector3(0,0.42,-0.8),Vector3(0.88,0.88,0.59),1)
			for side in [-1,1]:
				s.box(head,Vector3(side,0.36,0),Vector3(0.32,0.71,1.4),g.RED)
	head.hide()
	sign.hide()
	strip.hide()
	traps.append({"at":origin,"head":head,"kind":kind,"sign":sign,"strip":strip,"fuse":fuse,"phase":-1.0})

func tick(g,dt):
	for car in cabins:
		var t = 0.5+0.46*sin(g.clock*0.52+car[1].x*0.13)
		car[0].position = car[1]+car[2]*t-Vector3.UP*2
	for hub in rotors:
		hub[0].rotation.z += dt*hub[1]
	for trap in traps:
		var offset = g.position2-trap.at
		if absf(offset.x)>16:
			continue
		var period = 3.1-g.level*0.24-g.sector*0.033
		var phase = fposmod(g.clock+trap.at.x*0.23,period)
		var warning = phase<0.82
		var t = clampf((phase-0.82)/0.82,0,1)
		var active = t>0 and t<1
		trap.strip.visible = warning or active
		trap.sign.visible = warning
		trap.fuse.visible = warning
		trap.fuse.scale.x = maxf(0.01,(1-phase/0.82)*trap.strip.mesh.size.x)
		trap.sign.position.y = 2.3+0.12*sin(phase*27)
		if absf(offset.x)<10:
			if phase<trap.phase or trap.phase<0 and warning:
				g.sound.play_fx("alarm",-16)
			if phase>=0.82 and trap.phase>=0 and trap.phase<0.82:
				g.sound.play_fx("press",-12,1+trap.kind*0.25)
				g.burst(trap.at,g.GOLD,7)
		trap.phase = phase
		var head = trap.head
		head.visible = active or trap.kind==0
		var contact = false
		match trap.kind:
			0:
				head.position.y = 4.25*(1-smoothstep(0,0.2,t)+smoothstep(0.68,1,t))
				contact = absf(offset.x)<1.02 and offset.y+1.66>head.position.y and offset.y<head.position.y+1.72
			1:
				head.position.x = -1.78*cos(t*TAU)
				contact = absf(offset.x-head.position.x)<0.74 and offset.y<1.09
			2:
				head.scale.x = 0.1+2.15*t
				contact = absf(absf(offset.x)-head.scale.x)<0.42 and offset.y<0.72
		if active and contact and offset.y>=-0.1 and absf(g.scene.hero.position.z-head.get_parent().position.z)<2.4:
			g.hurt()
