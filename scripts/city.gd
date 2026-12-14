extends RefCounted

# The second UV channel selects a tile and animation for each piece of a landmark.
const HAZE = [Color("f7dfb9"),Color("eeb58d"),Color("37719a")]
const LANDMARKS = ["terminal","aqueduct","pump","windmill","spire","spillway","viaduct","kiln","antenna","orrery"]
var batch = SurfaceTool.new()
var tiles = PackedVector2Array()
var cube
var material = ShaderMaterial.new()
var cache = {}
var drives = []
var trains = []
var district
var landmark
var count = 0

func add(shape,at,tile,angles = Vector3.ZERO,size = Vector3.ONE):
	var ids = PackedVector2Array()
	ids.resize(shape.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size())
	ids.fill(Vector2(tile,1 if tile in [0,4,6,8,10,11] else 0))
	tiles.append_array(ids)
	batch.append_from(shape,0,Transform3D(Basis.from_euler(angles)*Basis.from_scale(size),at))

func block(at,size,tile,angles = Vector3.ZERO):
	# BoxMesh packs six faces into a 3x2 UV map. Give each face a whole tile.
	if not cube:
		var arrays = BoxMesh.new().get_mesh_arrays()
		var uv = arrays[Mesh.ARRAY_TEX_UV]
		for i in uv.size():
			var n = arrays[Mesh.ARRAY_NORMAL][i].abs()
			var p = arrays[Mesh.ARRAY_VERTEX][i]
			uv[i] = Vector2(p.z if n.x>0.5 else p.x,p.z if n.y>0.5 else -p.y)+Vector2.ONE*0.5
		arrays[Mesh.ARRAY_TEX_UV] = uv
		cube = ArrayMesh.new()
		cube.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	add(cube,at,tile,angles,size)

func drum(at,r,h,tile,top = -1.0,rot = Vector3.ZERO):
	var mesh = CylinderMesh.new()
	mesh.radial_segments = 24
	mesh.rings = 1
	mesh.bottom_radius = r
	mesh.top_radius = r if top<0 else top
	mesh.height = h
	add(mesh,at,tile,rot)

func hoop(at,r,width,tile,tilt = Vector3.ZERO):
	var mesh = TorusMesh.new()
	mesh.rings = 36
	mesh.ring_segments = 6
	mesh.outer_radius = r+width
	mesh.inner_radius = r-width
	add(mesh,at,tile,tilt)

func terminal(tile):
	drum(Vector3(0,-6,0),4.4,22,14)
	for i in 16:
		var a = TAU*i/16
		var axis = Vector3(sin(a),0,cos(a))
		var turn = Vector3(0,a,0)
		block(axis*4.43,Vector3(1.56,7.6,0.31),tile,turn)
		drum(axis*4.6+Vector3(0,-3.3,0),0.17,14.4,5)
		block(axis*4.47+Vector3(0,-7.2,0),Vector3(1.52,5.2,0.35),tile,turn)
	for y in [-10.0,-4.1,3.8,4.35,5.0]:
		drum(Vector3(0,y,0),4.95,0.38,1,4.73)
	var dome = SphereMesh.new()
	dome.radius = 4.65
	dome.height = 4.55
	dome.is_hemisphere = true
	dome.radial_segments = 32
	dome.rings = 10
	add(dome,Vector3(0,5,0),1)
	for i in 8:
		hoop(Vector3(0,5,0),4.66,0.063,5,Vector3(PI/2,i*PI/8,0))
	drum(Vector3(0,10,0),0.78,1.5,3,0.55)
	drum(Vector3(0,11.8,0),0.42,2.4,7,0.02)
	for side in [-1,1]:
		block(Vector3(side*3.4,-5,2.9),Vector3(1.24,15,2.2),14)
		block(Vector3(side*3.4,2.8,2.9),Vector3(1.45,0.8,2.49),1)
		drum(Vector3(side*2.7,-2.5,4.0),0.38,12.7,1)
		for y in [-7,-1,3.55]:
			drum(Vector3(side*2.7,y,4.0),0.48,0.25,5)
	block(Vector3(0,1.74,4.72),Vector3(4.2,4.2,0.88),2)
	hoop(Vector3(0,1.74,5.22),2.08,0.15,5,Vector3(PI/2,0,0))
	for i in 12:
		var a = TAU*i/12
		block(Vector3(1.94*sin(a),1.74+1.94*cos(a),5.36),Vector3(0.085,0.29,0.12),5,Vector3(0,0,-a))
	drum(Vector3(0,1.74,5.48),0.16,0.22,5,-1,Vector3(PI/2,0,0))
	block(Vector3(0,-2.14,4.8),Vector3(3.9,2.94,0.62),3)

func bridge(water):
	for x in [-10,0,10]:
		block(Vector3(x,-8,0),Vector3(2,20,3.2),14 if water else 7)
		for y in [-4,0,1]:
			block(Vector3(x,y,0),Vector3(2.46,0.55,3.65),5)
	for x in [-5,5]:
		for i in 16:
			var a = PI*(i+0.5)/16
			block(Vector3(x+4.38*cos(a),-3.1+4.38*sin(a),0),Vector3(1.05,0.92,2.96),14 if water else 7,Vector3(0,0,a))
		if water:
			block(Vector3(x,-7,-0.65),Vector3(5,15,0.72),13)
	for side in [-1,1]:
		block(Vector3(0,2,side*1.35),Vector3(20,1.18,0.58),15 if water else 7)
		for i in 11:
			block(Vector3(-10+i*2,3.07,side*1.59),Vector3(0.12,1.3,0.16),7)
		block(Vector3(0,3.7,side*1.59),Vector3(20,0.14,0.16),5)

func plant(kind):
	var wall = 4 if district==1 else 8 if district==2 else 0
	for i in 3:
		var x = (i-1)*4.2
		var h = [0.0,2.2,-1.2][i]
		block(Vector3(x,-6+h,-1),Vector3(4.1,15,5),15)
		for j in 3:
			block(Vector3(x,h-0.64-4*j,1.6),Vector3(3.99,3.85,0.49),wall)
		block(Vector3(x,h+1.6,-1),Vector3(4.4,0.38,5.3),7)
		if kind=="kiln" or kind=="pump":
			drum(Vector3(x,h+4.68,-0.4),1.52,6,5,1.0)
			for y in [2,3,5,7.7]:
				drum(Vector3(x,h+y,-0.4),1.83-y*0.08,0.3,7)
			block(Vector3(x,h+0.3,2),Vector3(2.7,2.7,0.43),6 if kind=="kiln" else 10)
		else:
			var height = 5 if i!=1 else 9
			block(Vector3(x,h+1.8+height*0.5,0),Vector3(2.62,height,2.9),9 if i==1 else wall)
			drum(Vector3(x,h+2.7+height,0),0.46,3.5,1,0.035)
			if kind=="antenna":
				hoop(Vector3(x,h+height+2,0),1.46,0.13,11,Vector3(1,0,0.5))
	for side in [-1,1]:
		drum(Vector3(side*6.46,-5,1.99),0.34,16,5)
		for i in 6:
			drum(Vector3(side*6.46,2-i*2.6,1.99),0.46,0.21,7)

func assembly(kind):
	if cache.has(kind):
		return cache[kind]
	batch.begin(Mesh.PRIMITIVE_TRIANGLES)
	tiles.clear()
	match kind:
		"terminal","orrery":
			terminal(8 if district==2 else 0)
		"aqueduct","viaduct","spillway":
			bridge(kind!="viaduct")
		"coach":
			for i in 3:
				var x = i*6.4
				block(Vector3(x,0,0),Vector3(6.23,1.66,1.95),15)
				for j in 5:
					block(Vector3(x-2.37+j*1.18,0.12,1),Vector3(1,1.1,0.19),8 if district==2 else 4)
				block(Vector3(x,0.86,0),Vector3(6.34,0.18,2.11),1)
				for dx in [-2.2,-1.47,1.47,2.2]:
					drum(Vector3(x+dx,-0.87,0),0.34,2,7,-1,Vector3(PI/2,0,0))
			block(Vector3(17.5,0,0),Vector3(2.2,1.6,1.8),1)
			block(Vector3(19.45,0.28,0),Vector3(1.34,1.72,1.86),8)
			drum(Vector3(22.5,0.49,0),0.58,4.7,1,-1,Vector3(0,0,PI/2))
			drum(Vector3(24.4,1.12,0),0.14,0.62,5,0.21)
			block(Vector3(21,-0.41,0),Vector3(9.42,0.29,1.7),7)
			for x in [17.02,18.05,19.5,21.04,22.06,23.12,24.01,25.15]:
				drum(Vector3(x,-0.79,0),0.42,1.92,7,-1,Vector3(PI/2,0,0))
		"hands":
			for i in 2:
				var a = i*1.78
				block(Vector3(sin(a),cos(a),0)*0.75,Vector3(0.12,1.71-i*0.43,0.12),5,Vector3(0,0,-a))
		"rotor":
			hoop(Vector3.ZERO,3.2,0.19,5,Vector3(PI/2,0,0))
			for i in 12:
				var a = TAU*i/12
				block(Vector3(sin(a),cos(a),0)*1.71,Vector3(0.44,2.91,0.26),7,Vector3(0,0,-a))
			drum(Vector3.ZERO,0.74,0.8,10,-1,Vector3(PI/2,0,0))
		"globe":
			for i in 3:
				hoop(Vector3.ZERO,2+i*0.52,0.12,5,Vector3(i*0.61,0,i*0.96))
			var core = SphereMesh.new()
			core.radius = 1.24
			core.height = 2.48
			add(core,Vector3.ZERO,11)
		_:
			plant(kind)
	var mesh = ArrayMesh.new()
	var arrays = batch.commit_to_arrays()
	arrays[Mesh.ARRAY_TEX_UV2] = tiles
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,material)
	cache[kind] = mesh
	return mesh

func place(parent,kind,at):
	var node = MeshInstance3D.new()
	node.mesh = assembly(kind)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.position = at
	return node

func build(g):
	district = g.level
	material.shader = preload("city.gdshader")
	material.set_shader_parameter("atlas",preload("res://art/station.webp"))
	material.set_shader_parameter("fog",HAZE[district])
	landmark = LANDMARKS[g.sector]
	var theme = ["terminal","kiln","orrery"][district]
	var neighbour = ["windmill","pump","antenna"][district]
	for i in range(-1,ceili(g.finish/21.0)+1):
		var x = 13+i*21
		var height = maxf(0,g.floor_at(x,30))
		var kind = [landmark,theme if theme!=landmark else "spire",LANDMARKS[(g.sector+3+district)%10],neighbour][posmod(i,4)]
		var at = Vector3(x,height-(1.15 if i%2==0 else 4.7),-25.5 if i%2==0 else -39.0)
		var hall = place(g.scene.stage,kind,at)
		hall.rotation.y = sin(i*1.7+0.27)*0.36
		hall.scale = Vector3.ONE*(0.86+0.08*cos(i*2.6))
		if kind in ["terminal","orrery"]:
			drives.append([place(hall,"hands",Vector3(0,1.74,5.31)),-0.14])
		if kind=="orrery" or district==2 and i%2:
			drives.append([place(hall,"globe",Vector3(5,5,3)),0.53])
		elif kind in ["pump","windmill","kiln","spillway","antenna"]:
			drives.append([place(hall,"rotor",Vector3(0,1,3)),0.46 if kind=="pump" else -0.7])
		var span = place(g.scene.stage,"viaduct" if district or g.sector==6 else "aqueduct",Vector3(x,-3.3,-43))
		span.scale.x = 1.05
		count += 1
	# Trains run 84 m apart. Two consist lengths cover the widest camera view.
	for i in 2:
		var train = place(g.scene.stage,"coach",Vector3(i*84-19,0.5,-43))
		var engine = g.scene.sprite(train,preload("res://art/locomotive.webp"),Vector3(21,0.1,1.1),10.6)
		engine.modulate = Color("a0bcda") if district==2 else Color("fff3dc")
		var puffs = []
		for j in 8:
			puffs.append(g.scene.sprite(train,preload("res://art/steam.webp"),Vector3.ZERO,3.8))
		trains.append([train,puffs])

func animate(g):
	var camera_x = g.scene.focus.x
	for i in trains.size():
		var train = trains[i][0]
		var x = wrapf(g.clock*(5.2+district)+i*84-19-camera_x,-96,72)
		train.visible = x>= -58 and x<=35
		if not train.visible:
			continue
		train.position.x = camera_x+x
		for j in 8:
			var puff = trains[i][1][j]
			var u = fposmod(g.clock*0.49+j*0.125,1.0)
			puff.position = Vector3(24.4-12*u,1.6+3.1*sqrt(u)+0.23*sin(j*9+g.clock*2),0.9)
			puff.scale = Vector3.ONE*(0.26+u*1.29)
			puff.modulate.a = (1-u)*0.63
	for drive in drives:
		var obj = drive[0]
		if absf(obj.global_position.x-camera_x)<30:
			obj.rotation.z = g.clock*drive[1]
			if drive[1]==0.53:
				obj.rotation.y = g.clock*0.38
