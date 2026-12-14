extends Node3D

const Skins = preload("skins.gd")
const GUNS = Skins.GUNS
const SKY = ["golden", "switchyard", "hub"]
const INK = Color("181528")
const GOLD = Color("ffbc27")
const ICE = Color("49faff")

var inks = {}
var outline = ShaderMaterial.new()
var distant_ink = ShaderMaterial.new()
var camera = Camera3D.new()
var sky = preload("relief.gd").new()
var skyline = preload("relief.gd").new()
var metal = ShaderMaterial.new()
var stage = Node3D.new()
var hero = Node3D.new()
var body
var aim
var legs = []
var casters = PackedVector4Array()
var stride = 0.0
var breath = 0.0
var compression = 0.0
var last_vertical = 0.0
var flourish = 0.0
var flinch = 0.0
var step_phase = 0.0
var batched = 0
var focus = Vector2.ZERO
var portal
var portal_skin
var gate
var beacon
var meshes = {}
var mesa
var passage
var decks = []
var district = 0
var frame_target = Vector2.ZERO
var filtered_target = Vector2.ZERO
const DISTANCE = 37.0
const VIEW_HEIGHT = 13.2
var key_light = DirectionalLight3D.new()

func world(p):
	if passage:
		return Vector3(p.x,p.y,passage.depth(p.x))
	return Vector3(p.x,p.y,mesa.depth(p.x,p.y>=2.1) if mesa else 0.0)

func _ready():
	outline.shader = preload("ink.gdshader")
	distant_ink.shader = outline.shader
	distant_ink.set_shader_parameter("weight",1.94)
	distant_ink.set_shader_parameter("ink",Vector3(0.21,0.118,0.119))
	camera.add_child(sky)
	camera.add_child(skyline)
	metal.shader = preload("metal.gdshader")
	# Longer fixed lens keeps the original framing and reduces size changes between lanes.
	camera.fov = rad_to_deg(2*atan(VIEW_HEIGHT/(2*DISTANCE)))
	camera.near = 0.15
	camera.rotation.x = -0.13
	add_child(camera)
	add_child(key_light)
	key_light.rotation_degrees = Vector3(-29,44,0)
	key_light.shadow_enabled = true
	key_light.directional_shadow_max_distance = 51
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key_light.shadow_opacity = 0.74
	add_child(stage)
	add_child(hero)
	make_hero()

func paint(color: Color, edged = true, id = "", part = ""):
	var key = color.to_html() + str(edged) + id + part
	if not inks.has(key):
		var mat = ShaderMaterial.new()
		mat.shader = preload("paint.gdshader")
		mat.set_shader_parameter("pigment", color)
		mat.set_shader_parameter("patina",preload("res://art/patina.jpg"))
		mat.set_shader_parameter("rock",id=="mesa")
		mat.set_shader_parameter("stone",preload("res://art/sandstone.jpg"))
		mat.set_shader_parameter("night",district==2)
		mat.set_shader_parameter("haze_color",preload("city.gd").HAZE[district])
		Skins.bind(mat,id,part)
		if edged:
			mat.next_pass = distant_ink if id in ["viaduct","crane","pier","tower","depot","mesa","bracket"] else outline
		inks[key] = mat
	return inks[key]

func model(parent, id, pos = Vector3.ZERO):
	var asset = "thigh" if id=="trousers" else "cache" if id in preload("dispatch.gd").POWER else id
	if id in preload("charges.gd").NAMES:
		asset = "core"
	var node = load("res://models/" + asset + ".glb").instantiate()
	parent.add_child(node)
	node.position = pos
	for part in node.find_children("*", "MeshInstance3D", true, false):
		var source = part.get_active_material(0)
		var distant = id in ["tower","depot","crane","viaduct","mesa","tank"]
		part.material_override = paint(source.albedo_color,not distant,id,part.name)
		if distant:
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func box(parent, pos, size, color, edge = false):
	var node = MeshInstance3D.new()
	if not meshes.has(size):
		var mesh = BoxMesh.new()
		mesh.size = size
		meshes[size] = mesh
	node.mesh = meshes[size]
	node.material_override = paint(color, edge)
	parent.add_child(node)
	node.position = pos
	return node

func label3(parent, words, pos, height, color):
	var sign = Label3D.new()
	sign.text = words
	sign.pixel_size = height / 72
	sign.font_size = 72
	sign.outline_size = 15
	sign.outline_modulate = INK
	sign.modulate = color
	parent.add_child(sign)
	sign.position = pos
	return sign

var blade
var coat
var rigs = [[],[]]
var melee = false
var slash = 0.0
var swing = 0
var swing_time = 1.0
var cut_angle = 0.0
var cut_side = 1
var trail = []

func swap(kite):
	melee = kite
	for i in 2:
		for piece in rigs[i]:
			piece.visible = i==int(kite)

var scarf
var dust
var guns = []
var jets = []
var wardrobe = {}
const Kit = preload("kit.gd")

func equip(selection):
	for i in 2:
		for material in wardrobe[i]:
			if i==1:
				material.set_shader_parameter("pigment",[ICE,Color("4793ff"),Color("fa1851"),Color("c052ff")][selection[i]])
				continue
			var tile = Kit.tile(selection[i])
			material.set_shader_parameter("illustration",Kit.BOOTS)
			material.set_shader_parameter("map_rect",Vector4(0.051,-0.165,0.477,0.695))
			material.set_shader_parameter("crop",Vector4(tile.position.x/1024,tile.position.y/1024,0.5,0.5))
	for jet in jets:
		jet.visible = selection[0]==0

func sprite(parent, texture, pos, width, order = 0):
	var node = Sprite3D.new()
	node.texture = texture
	node.render_priority = order
	node.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	node.pixel_size = width/texture.get_width()
	parent.add_child(node)
	node.position = pos
	return node

func joint(parent, pos = Vector3.ZERO):
	var node = Node3D.new()
	parent.add_child(node)
	node.position = pos
	return node

const Rack = preload("arsenal.gd")
var shells = {}
var firing_arm
var support_arm
var rear_arm

func weapon(parent,id,pos):
	if id<5:
		return model(parent,GUNS[id],pos)
	var mount = joint(parent,pos)
	if not shells.has(id):
		var mesh = Rack.shell(id)
		var mat = paint(INK,false).duplicate()
		mat.set_shader_parameter("map_rect",Vector4(0,0,-1.76 if id in [8,17,19,21] else 1.76,0.72))
		var rect = Rack.region(id)
		mat.set_shader_parameter("crop",Vector4(rect.position.x/2048,rect.position.y/2048,0.5,0.25))
		mat.set_shader_parameter("illustration",Rack.SHEETS[id/8])
		mesh.surface_set_material(0,mat)
		shells[id] = mesh
	for side in ([-1,1] if id==5 else [0]):
		var piece = MeshInstance3D.new()
		piece.mesh = shells[id]
		mount.add_child(piece)
		if side:
			piece.scale = Vector3.ONE*0.64
			piece.position = Vector3(0.14 if side<0 else -0.04,-0.14*side,side*0.24)
			piece.rotation.z = -side*0.075
	return mount

func make_hero():
	body = joint(hero)
	rigs[0].append(model(body,"rook"))
	rigs[1].append(model(body,"courier"))
	wardrobe = {0:[],1:[]}
	for part in body.find_children("*","MeshInstance3D",true,false):
		if part.name in ["belt"]:
			wardrobe[1].append(part.material_override)
	scarf = model(rigs[1][0],"scarf",Vector3(0,1.49,0))
	coat = model(rigs[0][0],"tails",Vector3(-0.07,0.94,0))
	for side in [-1,1]:
		var upper = joint(hero,Vector3(0,0.86,0.147*side))
		rigs[1].append(model(upper,"thigh"))
		var trousers = model(upper,"trousers")
		trousers.scale = Vector3(1.19,1,1.08)
		rigs[0].append(trousers)
		var boot = model(upper,"boot",Vector3(-0.055,-0.392,0))
		for part in boot.find_children("*","MeshInstance3D",true,false):
			if part.material_override not in wardrobe[0]:
				wardrobe[0].append(part.material_override)
		jets.append(model(boot,"jet",Vector3(-0.149,-0.276,0)))
		legs.append([upper,boot])
	equip([0,0])
	aim = joint(body,Vector3(-0.041,1.33,0))
	for side in [-1,1]:
		var arm = model(aim,"gauntlet",Vector3(0,0,0.27*side))
		rigs[0].append(arm)
		if side<0:
			support_arm = arm
		else:
			firing_arm = arm
		var sleeve = model(aim if side>0 else body,"arm",Vector3(0,0,0.216) if side>0 else Vector3(-0.02,1.34,-0.216))
		if side<0:
			rear_arm = sleeve
		rigs[1].append(sleeve)
	blade = model(aim,"katana",Vector3(0.549,-0.064,0.218))
	rigs[1].append(blade)
	swap(false)
	guns.resize(Rack.DATA.size())
	dust = sprite(hero,preload("res://art/gust.webp"),Vector3(-0.88,0.57,0),6.4,1)
	dust.hframes = 4
	dust.vframes = 2
	casters.resize(8)

func light_decks(g):
	var p = hero.position
	casters[0] = Vector4(p.x,p.y+0.32,p.z,0.34)
	casters[1] = Vector4(p.x,p.y+1.12,p.z,0.46)
	casters[2] = Vector4(p.x,p.y+1.82,p.z,0.25)
	var count = 3 if hero.visible else 0
	for enemy in g.foes:
		if enemy.hp<=0 or absf(enemy.p.x-p.x)>16:
			continue
		var at = enemy.node.global_position
		casters[count] = Vector4(at.x,at.y,at.z,enemy.radius)
		count += 1
		if count==casters.size():
			break
	metal.set_shader_parameter("casters",casters)
	metal.set_shader_parameter("caster_count",count)
	var flare = Vector4.ZERO
	for blast in g.blasts:
		if blast[1]<0 or blast[1]>0.31:
			continue
		var power = (1.0-blast[1]/0.31)*blast[2]
		if power>absf(flare.w):
			var at = world(blast[0])
			flare = Vector4(at.x,at.y,at.z,-power if blast[3] else power)
	metal.set_shader_parameter("flare",flare)

func pose(dt, pos, velocity, _floor_y, grounded, facing, angle, slot, recoil, dash, invincible):
	var run = minf(1,absf(velocity.x)/8.0)
	stride += dt*run*19.0
	breath += dt*3.6
	flourish = maxf(0,flourish-dt)
	flinch = maxf(0,flinch-dt)
	compression = maxf(0,compression-dt*5.7)
	if grounded and last_vertical< -4:
		compression = minf(1,-last_vertical/16)
		step_phase = 0
	last_vertical = velocity.y
	var impact = sin(compression*PI)
	var air = clampf(velocity.y/14.0,-1,1)
	var idle = (1-run)*sin(breath)
	var tag_turn = sin(flourish*PI/0.23)
	hero.position = world(pos)
	if passage:
		hero.position.z += passage.lane_z
	if mesa:
		hero.position.z = mesa.depth(pos.x,false)+mesa.fork_z
	var side = cut_side if melee and slash>0 else facing
	hero.rotation.y = 0 if side>0 else PI
	body.rotation.y = 0
	body.position.x = 0
	hero.visible = invincible < 0.01 or dash > 0 or int(invincible*18)%3 != 1
	dust.visible = grounded and (run>0.38 or compression>0)
	step_phase = fposmod(step_phase+dt*(3.25+run),1)
	dust.frame = int(step_phase*8)
	dust.modulate.a = 0.68 if dash>0 or compression>0 else 0.39
	dust.position.x = -0.41-step_phase*1.1
	dust.scale = Vector3.ONE*(1.3 if dash>0 else 0.84)
	coat.rotation.z = -0.5*run+0.12*sin(stride)+0.21*air+0.07*idle
	scarf.rotation.z = 0.16*sin(stride+breath)-0.07+0.8*(1-run)+0.41*air
	body.position.y = (-0.052*absf(sin(stride))*run if grounded else -0.08)-0.14*impact+0.021*idle
	body.rotation.z = -0.095*run-0.09*impact+0.023*idle+0.38*flinch+0.054*recoil
	body.rotation.y = -0.34*tag_turn+0.11*run*sin(stride)
	if dash > 0:
		body.position.y -= 0.27
		body.rotation.z = -0.31
	for i in 2:
		var beat = sin(stride + i*PI)*run
		var thigh = legs[i][0]
		var shin = legs[i][1]
		thigh.rotation.z = 0.305 + beat*1.04 + (0.25 if i else -0.25)*(1-run)
		shin.rotation.z = -0.33 - maxf(0,-cos(stride+i*PI))*1.21*run
		if not grounded or dash > 0:
			thigh.rotation.z = 1.23 if i else -0.32
			shin.rotation.z = (-1.32 if i else -0.86)-0.38*air
			thigh.rotation.z += air*(0.39 if i else 0.54)
		else:
			thigh.rotation.z += 0.34*impact
			shin.rotation.z -= 0.65*impact
	aim.rotation.z = angle - body.rotation.z + recoil*0.092+tag_turn*0.49
	if melee:
		sword_pose(run,grounded)
	support_arm.scale.x = 1.26 if slot==5 else 1.53
	support_arm.rotation.z = 0.21+recoil*0.06 if slot==5 else 0.0
	firing_arm.rotation.z = -0.16+recoil*0.05 if slot==5 else 0.0
	if not guns[slot]:
		guns[slot] = weapon(aim,slot,Vector3(0.752,0.043,0))
	for i in guns.size():
		if guns[i]:
			guns[i].visible = i==slot and not melee
	guns[slot].position.x = 0.752-recoil*0.051

func trim(tint):
	if not inks.has(tint):
		var mat = StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = tint
		inks[tint] = mat
	return inks[tint]

func platform(left, right, y, catwalk, accent, panel):
	var w = right-left
	var base = joint(stage,Vector3((left+right)*0.5,y,0))
	decks.append(base)
	var depth = 1.58 if catwalk else 2.64
	if catwalk:
		var support = model(base,"bracket",Vector3(0,0,-0.73))
		support.scale.x = w/4.6
	var moving = mesa and int(left) in [42,59,97,145]
	var thickness = 0.145 if catwalk else 0.246
	var floor_body = AnimatableBody3D.new() if moving else StaticBody3D.new()
	if moving:
		floor_body.sync_to_physics = false
	var collider = CollisionShape3D.new()
	collider.shape = BoxShape3D.new()
	collider.shape.size = Vector3(w,thickness,depth)
	collider.position.y = -thickness/2
	floor_body.add_child(collider)
	base.add_child(floor_body)
	box(base,Vector3(0,-thickness/2-0.004,0),Vector3(w,thickness,depth),Color("50382d"),true)
	var panels = maxi(1,roundi(w/8.0))
	for i in panels:
		var face = sprite(base,preload("res://art/wet.jpg") if district==2 else preload("res://art/deck.jpg"),Vector3((i+0.5)*w/panels-w/2,0,0),w/panels)
		face.rotation.x = -PI/2
		face.scale.y = depth*4*panels/w
		face.modulate = Color.WHITE
		face.shaded = true
		face.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.transparent = false
		face.material_override = metal
	var count = maxi(1,roundi(w/4.0))
	var lip = ICE if catwalk else GOLD
	var rim = 0.184 if catwalk else 0.554
	var front = depth/2.0+0.05
	var inlay = box(base,Vector3(0,-0.038,front+0.085),Vector3(w,0.104,0.09),lip)
	inlay.material_override = trim(lip)
	for end in [-1,1]:
		var cap = box(base,Vector3((w/2-0.09)*end,-rim*0.42,front+0.09),Vector3(0.16,rim*0.8,0.116),lip)
		cap.material_override = trim(lip)
	for i in count:
		var x = (i+0.5)*w/count-w/2
		var unit = joint(base,Vector3(x,0,0))
		unit.scale.x = w/count/4.0
		if mesa and int(left) in [42,59]:
			model(unit,"truss",Vector3(0,-0.26,0)).scale.y = 0.23
		if not catwalk and not moving:
			if i%2==0:
				model(unit,"railing",Vector3(0,0,-1.22))
			if int(left)%3==0:
				model(unit,"truss",Vector3(0,-0.256,0.35))
				if y>0:
					box(unit,Vector3(-1.862,-12.1,0.35),Vector3(0.302,12.3,0.433),Color("473038"),true)
					for n in 2:
						model(unit,"truss",Vector3(0,-6.2-5.95*n,0.35))
			elif i%2==0:
				var skin = sprite(unit,panel,Vector3(2 if i+1<count else 0,-1.57,0.83),8.0 if i+1<count else 4.0)
				skin.scale.y = 1.35 if i+1<count else 2.7
				skin.transparent = false
		var trim_face = box(unit,Vector3(0,-rim/2,front),Vector3(4,0.554,0.115),INK)
		trim_face.scale.y = rim/0.554
		trim_face.material_override = paint(INK,false,"fascia")
		for dx in [-1.86,1.86]:
			box(unit,Vector3(dx,-rim*0.61,front+0.084),Vector3(0.085,rim*0.62,0.075),accent,true)
	if not catwalk and int(left)%3!=0 and not moving:
		box(base,Vector3(0,-11.6,-0.5),Vector3(w-0.15,22.6,2.4),Color("222239"),true)

	batch(base)

# Each moving platform remains an independent parent. Its repeated trim and
# supports share draw calls, including on duplicated depth lanes.
func batch(base):
	var groups = {}
	for part in base.find_children("*","MeshInstance3D",true,false):
		var key = [part.mesh,part.material_override]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	var inverse = base.global_transform.affine_inverse()
	for key in groups:
		var pieces = groups[key]
		if pieces.size()<3:
			continue
		var draw = MultiMeshInstance3D.new()
		var instances = MultiMesh.new()
		instances.transform_format = MultiMesh.TRANSFORM_3D
		instances.mesh = key[0]
		instances.instance_count = pieces.size()
		for i in pieces.size():
			instances.set_instance_transform(i,inverse*pieces[i].global_transform)
			pieces[i].free()
		draw.multimesh = instances
		draw.material_override = key[1]
		base.add_child(draw)
		batched += pieces.size()-1

func route(index, platforms, checkpoint, finish, saved, canyon):
	passage = canyon
	stage.free()
	district = index
	decks.clear()
	inks.clear()
	mesa = preload("red_mesa.gd").new() if index==0 and not canyon else null
	batched = 0
	compression = 0
	flinch = 0
	flourish = 0
	last_vertical = 0
	key_light.light_color = [Color("ffe7bf"),Color("ffd4ad"),Color("b6daff")][index]
	key_light.light_energy = 1.65
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = [Color("ae89a2"),Color("a67d9c"),Color("6683ba")][index]
	camera.environment.ambient_light_energy = 0.68
	stage = Node3D.new()
	add_child(stage)
	var horizon = SKY[index]
	if canyon:
		var cycle = ["switchyard","foundry","hub","tower","crown","spire","storm","ore","cistern"]
		horizon = canyon.BACKS[canyon.index] if index==0 else cycle[(canyon.index-1+3*(index-1))%9]
	sky.build(horizon,false)
	var wash = [Color("ffecca"),Color("ffb697"),Color("81badf")][index]
	sky.surface.albedo_color = wash
	skyline.surface.albedo_color = wash
	skyline.visible = not canyon
	if not canyon:
		skyline.build(["ore","foundry","tower"][index],true)
	metal.set_shader_parameter("plates",preload("res://art/wet.jpg") if index==2 or horizon=="cistern" else preload("res://art/deck.jpg"))
	metal.set_shader_parameter("wetness",0.76 if index==2 or horizon=="cistern" else 0.46)
	var accent = [Color("ed5227"),Color("fa3760"),Color("03c9ea")][index]
	for p in platforms:
		platform(p.x,p.y,p.z,p.w>0,accent,preload("res://art/nightwall.jpg") if index==2 else preload("res://art/bulkhead.jpg"))
	if mesa:
		for i in platforms.size():
			mesa.place(self,platforms[i],i)
		mesa.prepare(self,saved)
		for i in 21:
			var x = 14.0*i-6
			var height = -4.4+sin(i*1.71)*1.49
			if x>89 and x<225:
				height += 4.1
			var rock = model(stage,"mesa",Vector3(x,height-1,-14.5-(i%3)*3.6))
			rock.scale = Vector3(1.65,0.93,1.05+sin(i*2.7)*0.35)
			rock.rotation.y = i*1.72
			box(rock,Vector3(0,-9,0),Vector3(5,9,2.91),Color("8b4232"))
		model(stage,"pipe",Vector3(-2.39,6.27,5.1)).rotation.x = PI
		model(stage,"main",Vector3(-2.39,12.27,5.1)).rotation.z = PI/2
	skyline_models(finish,horizon)
	for i in range(-1,int(finish/9)+2):
		var x = i*9.0
		var h = [-0.5,1.67,-1.25,2.46][posmod(i+index,4)]
		if canyon or x>finish-16 or absf(x-checkpoint)<6 or (mesa and x>29 and x<228):
			continue
		if (i+index)%5 == 0 and x>12:
			model(stage,"tank",Vector3(x-0.5,h+0.7,-5.5)).scale = Vector3.ONE*1.61
		elif (i+index)%5 == 1 and i>1:
			var ad = Sprite3D.new()
			ad.texture = preload("res://art/billboard.jpg") if i%2 else preload("res://art/express.jpg")
			ad.modulate = Color("d2c2b9")
			ad.pixel_size = 4.65/ad.texture.get_width()
			stage.add_child(ad)
			ad.position = Vector3(x-1.6,h+1.82,-6)
			ad.rotation.z = -0.082
			for dx in [-2,2]:
				box(stage, Vector3(x-1.6+dx,h-2.85,-6.22), Vector3(0.25,7,0.3),INK)
		elif (i+index)%5 == 2:
			for pole in [x,x+9]:
				box(stage,Vector3(pole,h-3,-4),Vector3(0.19,16,0.19),INK)
				box(stage,Vector3(pole,h+4.15,-4),Vector3(2.21,0.165,0.21),INK)
			for j in 10:
				var tilt = (j-4.5)*0.064
				box(stage,Vector3(x+j*0.9+0.45,h+3.43+0.72*pow((j-4.5)/5,2),-4),
						Vector3(0.96,0.047,0.049),INK).rotation.z = tilt
	var stop = world(Vector2(checkpoint,10 if mesa else 0))
	model(stage,"relay",stop+Vector3(0,0,-0.53))
	beacon = label3(stage,"SAVE",stop+Vector3(0,2.56,0),0.38,ICE)
	var end = world(Vector2(finish,0))
	portal = model(stage,"portal",end+Vector3(0,1.56,-0.84))
	var disc = MeshInstance3D.new()
	disc.mesh = QuadMesh.new()
	disc.mesh.size = Vector2(2.83,2.83)
	portal_skin = ShaderMaterial.new()
	portal_skin.shader = preload("portal.gdshader")
	portal_skin.set_shader_parameter("vortex",preload("res://art/vortex.jpg"))
	disc.material_override = portal_skin
	portal.add_child(disc)
	gate = label3(stage,"SEALED",end+Vector3(0,3.98,-0.67),0.43,GOLD)

func open_gate(more):
	portal_skin.set_shader_parameter("opened",true)
	gate.text = "PORTAL   >>" if more else "DELIVER"

func follow(dt, pos, grounded, finish):
	# A fixed forward bias leaves room to see the next ledge. Turning or aiming
	# never moves the frame. Let the player cross the arena without panning.
	var ahead = pos.x+lerpf(1.85,5.5,smoothstep(finish-22,finish-13,pos.x))
	var y = maxf(0,pos.y)
	if dt==0:
		frame_target = Vector2(clampf(ahead,5,finish-7.5),y+2.73)
		filtered_target = frame_target
		focus = frame_target
	else:
		frame_target.x = clampf(clampf(frame_target.x,ahead,ahead+2.2),5,finish-7.5)
		# Hold through ordinary jumps. Reframe on landing or sustained flight.
		frame_target.y = clampf(frame_target.y,y+(1.75 if grounded else -1.6),y+2.73)
		var blend = 1-exp(-dt*13)
		filtered_target = filtered_target.lerp(frame_target,blend)
		focus = focus.lerp(filtered_target,blend)
		# Keep feet in view during fast drops, without following a fall into a pit.
		focus.y = minf(focus.y,y+4.25)
	camera.position = Vector3(focus.x,focus.y,0)+camera.basis.z*DISTANCE
	var t = focus.x/finish
	sky.position.x = (0.5-clampf(t*(1 if passage else 1.78),0,1))*26.0
	skyline.position.x = (0.5-clampf((t-0.44)*1.78,0,1))*26.0
	skyline.surface.albedo_color.a = smoothstep(0.446,0.577,t)
	sky.position.y = clampf(0.3 - focus.y*0.10,-1.96,1.9)
	skyline.position.y = sky.position.y

func viaduct(start, count):
	for i in count:
		model(stage,"viaduct",start+Vector3(i*12+6,0,0))
	for i in count+1:
		model(stage,"pier",start+Vector3(clampf(i*12,0.65,count*12-0.65),0,0))

func skyline_models(length,horizon):
	for i in range(-1,int(length/12)+2):
		var x = i*12.0
		var drift = passage.scenery[i+1] if passage else 0.0
		if horizon=="cistern":
			if i%2==0:
				model(stage,"tank",Vector3(x+drift,-1.7,-16)).scale = Vector3.ONE*1.82
		elif district==2:
			if i%4==1:
				var tower = model(stage,"tower",Vector3(x+drift,-4.8+drift+2.7*sin(i*1.77),-16-(i%3)*3.1))
				tower.rotation.y = 0.32*cos(i)
				tower.scale.y = 0.68+0.23*sin(i*2.7)
		else:
			if i%8==3:
				viaduct(Vector3(x-6,2.2 if district==0 else 0.9,-21.6),4)
			if i%5==2:
				var crane = model(stage,"crane",Vector3(x+drift,-0.98 if i<9 else 2.2,-17.8+drift))
				box(crane,Vector3(0,-12.3,0),Vector3(2.15,9.6,2.67),Color("543536"))
				crane.rotation.y = 0.34 if i%2 else 2.79
			if i%6==4:
				var depot = model(stage,"depot",Vector3(x+drift,-1.7+drift,-13.1))
				depot.rotation.y = sin(i)*0.34
				box(depot,Vector3(0,-9.12,0),Vector3(13.71,14.1,5.68),Color("654042"))
	# Pipe elbows, horizontal mains and brackets share a datum so the runs
	# stay continuous even when seen from the lift.
	for i in range(0,int(length/28)+1):
		var x = 10.77+i*28
		var h = -1.02 if not mesa or x<100 or x>222 else 1.53
		var run = joint(stage,Vector3(x,h,6.1))
		model(run,"pipe").rotation.y = PI
		model(run,"main",Vector3(6,0,0))
		model(run,"pipe",Vector3(12,0,0))
		for dx in [0,6,12]:
			if dx!=6:
				model(run,"main",Vector3(dx,-6,0)).rotation.z = PI/2
			box(run,Vector3(dx,-9.6,0),Vector3(0.315,17.77,0.44),Color("35242d"),true)
			box(run,Vector3(dx,-1.67,-1.39),Vector3(0.334,0.266,2.96),Color("472e2c"),true)

func progress():
	return 1.0-slash/swing_time

func sword_pose(run,grounded):
	# A brief coil, the pass through the target, then a weighted recovery.
	var t = progress()
	var wind = smoothstep(0,0.13,t)
	var pass_through = smoothstep(0.13,0.45,t)
	var weight = 1-smoothstep(0.55,1,t)
	var direction = -1 if swing==1 else 1
	var sweep = direction*lerpf(1.29,-1.34,pass_through)
	var heavy = swing==2
	var lunge = sin(PI*smoothstep(0.08,0.79,t))*(1.34 if heavy else 1.0)
	var guard = -0.46+0.07*cos(stride)
	var arm_angle = lerpf(guard,cut_angle+sweep*0.68,wind)
	body.position.x = 0.16*lunge-0.045*wind*weight
	body.position.y -= lunge*(0.14 if grounded else 0.035)
	body.rotation.z += weight*wind*(0.11-0.34*pass_through)
	body.rotation.y = weight*wind*direction*lerpf(-0.45,0.36,pass_through)
	aim.rotation.z = lerpf(guard,arm_angle,weight)-body.rotation.z
	blade.rotation.z = lerpf(1.12,0.32*sweep,weight*wind)
	blade.rotation.x = direction*lunge*0.46
	rear_arm.rotation.z = -1.93-0.74*lunge+0.23*run
	scarf.rotation.z -= lunge*0.59
	if grounded:
		for i in 2:
			legs[i][0].rotation.z += (0.36 if i else -0.56)*lunge
			legs[i][1].rotation.z -= (0.56 if i else 0.13)*lunge
	if t>=0.13 and t<0.56:
		trail.append(blade.to_global(Vector3(1.83,0.16,0)))
		if trail.size()>13:
			trail.pop_front()
