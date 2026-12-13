extends Node3D

const GUNS = ["zip", "buck", "needle", "comet", "volt"]
const SKY = ["mesa", "switchyard", "hub"]
const INK = Color("181528")
const GOLD = Color("ffbc27")
const ICE = Color("49faff")
const STEEL = Color("425068")

var inks = {}
var outline = ShaderMaterial.new()
var camera = Camera3D.new()
var sky = Sprite3D.new()
var skyline = Sprite3D.new()
var stage = Node3D.new()
var hero = Node3D.new()
var body
var aim
var guns = []
var legs = []
var ribbons = []
var shadow
var stride = 0.0
var focus = Vector2.ZERO
var mailbox
var gate
var beacon
var meshes = {}

func _ready():
	outline.shader = preload("ink.gdshader")
	camera.add_child(sky)
	sky.position.z = -60
	sky.shaded = false
	sky.transparent = false
	camera.add_child(skyline)
	skyline.position.z = -59.9
	camera.fov = 30
	camera.rotation.x = -0.13
	add_child(camera)
	add_child(stage)
	add_child(hero)
	make_hero()

func paint(color: Color, edged = true):
	var key = color.to_html() + str(edged)
	if not inks.has(key):
		var mat = ShaderMaterial.new()
		mat.shader = preload("paint.gdshader")
		mat.set_shader_parameter("pigment", color)
		if edged:
			mat.next_pass = outline
		inks[key] = mat
	return inks[key]

func model(parent, id, pos = Vector3.ZERO):
	var node = load("res://models/" + id + ".glb").instantiate()
	parent.add_child(node)
	node.position = pos
	for part in node.find_children("*", "MeshInstance3D", true, false):
		var source = part.get_active_material(0)
		part.material_override = paint(source.albedo_color)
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

func make_hero():
	body = model(hero, "courier")
	for side in [-1, 1]:
		var upper = Node3D.new()
		hero.add_child(upper)
		upper.position = Vector3(0,0.845,0.131*side)
		box(upper, Vector3(0,-0.202,0), Vector3(0.222,0.445,0.203), Color("343042"),true)
		box(upper, Vector3(0,-0.26,0), Vector3(0.229,0.092,0.21), Color("aa6339"))
		legs.append([upper, model(upper,"boot",Vector3(0,-0.4,0))])
		var tail = Node3D.new()
		body.add_child(tail)
		tail.position = Vector3(-0.135,1.458,0.108*side)
		for index in 5:
			var segment = box(tail,Vector3(-0.14 if index == 0 else -0.26,0,0),
					Vector3(0.29,0.102-index*0.01,0.05),ICE if side > 0 else Color("0977a4"))
			ribbons.append(segment)
			tail = segment
	aim = Node3D.new()
	body.add_child(aim)
	model(aim,"arm",Vector3(0,0,-0.236)).rotation.z = 0.12
	for id in GUNS:
		var gun = model(aim,id,Vector3(0.86,0,0.125))
		guns.append(gun)
	model(aim,"arm",Vector3(0,0,0.253))
	shadow = box(self,Vector3.ZERO,Vector3(1.02,0.016,0.52),INK)

func pose(dt, pos, velocity, floor_y, grounded, facing, angle, slot, recoil, dash, invincible):
	var run = minf(1,absf(velocity.x)/8.0)
	stride += dt*run*19.0
	hero.position = Vector3(pos.x,pos.y,0)
	hero.rotation.y = 0 if facing > 0 else PI
	hero.visible = invincible < 0.01 or dash > 0 or int(invincible*18)%3 != 1
	shadow.visible = floor_y > -5
	shadow.position = Vector3(pos.x,floor_y+0.017,0)
	body.position.y = -0.058*absf(sin(stride))*run if grounded else -0.08
	body.rotation.z = -0.095*run
	if dash > 0:
		body.position.y -= 0.29
		body.rotation.z = -0.33
	for i in 2:
		var beat = sin(stride + i*PI)*run
		var thigh = legs[i][0]
		var shin = legs[i][1]
		thigh.rotation.z = 0.22 + beat*0.94 + (0.18 if i else -0.18)*(1-run)
		shin.rotation.z = -0.32 - maxf(0,-cos(stride+i*PI))*1.18*run
		if not grounded or dash > 0:
			thigh.rotation.z = 1.23 if i else -0.32
			shin.rotation.z = -1.32 if i else -0.86
	for i in ribbons.size():
		var wave = 0.185*sin(stride*0.83 - i%5*0.93 + i/5)
		ribbons[i].rotation.z = wave + (0.89-run*0.97 if i%5==0 else 0.0)
	aim.position = Vector3(-recoil*0.075,1.302,0)
	aim.rotation.z = angle - body.rotation.z + recoil*0.115
	for i in guns.size():
		guns[i].visible = i == slot

func platform(left, right, y, catwalk, accent, panel):
	var w = right-left
	var x = (left+right)*0.5
	var base = Node3D.new()
	stage.add_child(base)
	base.position = Vector3(x,y,-1.23 if catwalk else 0.0)
	box(base,Vector3(0,-0.17,0),Vector3(w,0.34,2),STEEL,true)
	box(base,Vector3(0,-0.093,1.031),Vector3(w,0.137,0.077),GOLD if not catwalk else ICE)
	box(base,Vector3(0,-0.28,1.03),Vector3(w,0.124,0.11),INK)
	if not catwalk:
		box(base,Vector3(0,-3.6,-0.5),Vector3(w-0.15,6.6,2.4),Color("222239"),true)
		var count = maxi(1,roundi(w/9.0))
		for i in count:
			var face = Sprite3D.new()
			face.texture = panel
			face.pixel_size = w/count/panel.get_width()
			face.scale.y = 2.71 / (panel.get_height()*face.pixel_size)
			face.position = Vector3((i+0.5)*w/count-w/2,-1.665,0.86)
			face.transparent = false
			face.flip_h = i%2==1
			base.add_child(face)
	for i in int(w/2):
		var px = -w/2 + i*2 + 1
		box(base,Vector3(px,-0.017,0),Vector3(0.044,0.052,1.99),INK)
		box(base,Vector3(px,-0.24,1.083),Vector3(0.4,0.078,0.077),accent)
		if not catwalk:
			box(base,Vector3(px,-0.012,0.63),Vector3(1.38,0.029,0.07),Color("eac99b"))
	for side in [-1,1]:
		for i in 4:
			box(base,Vector3(side*(w/2-0.2-0.22*i),-0.1,1.085),Vector3(0.105,0.161,0.03),INK).rotation.z = -0.43

func route(index, platforms, checkpoint, finish):
	stage.free()
	stage = Node3D.new()
	add_child(stage)
	sky.texture = load("res://art/"+SKY[index]+".jpg")
	sky.pixel_size = 37.0 / sky.texture.get_height()
	skyline.texture = load("res://art/"+["quarry","foundry","tower"][index]+".jpg")
	skyline.pixel_size = 37.0 / skyline.texture.get_height()
	var accent = [Color("ed5227"),Color("fa3760"),Color("03c9ea")][index]
	for p in platforms:
		platform(p.x,p.y,p.z,p.w>0,accent,preload("res://art/nightwall.jpg") if index==2 else preload("res://art/bulkhead.jpg"))
	for i in range(-1,int(finish/9)+2):
		var x = i*9.0
		var h = [-0.5,1.67,-1.25,2.46][posmod(i+index,4)]
		if x>finish-16 or absf(x-checkpoint)<6:
			continue
		if (i+index)%5 == 0:
			model(stage,"tank",Vector3(x-2,h-0.28,-7)).scale = Vector3.ONE*1.26
		elif (i+index)%5 == 1:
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
			box(stage,Vector3(x,h,-4),Vector3(0.19,10,0.19),INK)
			box(stage,Vector3(x,h+4.15,-4),Vector3(2.21,0.165,0.21),INK)
			for j in 10:
				var tilt = (j-4.5)*0.063
				box(stage,Vector3(x+j*0.9+0.45,h+3.38+0.5*pow((j-4.5)/4.5,2),-4),
						Vector3(0.96,0.047,0.049),INK).rotation.z = tilt
		box(stage,Vector3(x,-3.15,-3.42),Vector3(9,0.35,0.43),INK)
		box(stage,Vector3(x,-2.62,-3.42),Vector3(9,0.186,0.24),accent)
	model(stage,"relay",Vector3(checkpoint,0,-0.53))
	beacon = label3(stage,"SAVE",Vector3(checkpoint,2.56,0),0.38,ICE)
	mailbox = model(stage,"relay",Vector3(finish,0,-0.53))
	gate = label3(stage,"LOCKED",Vector3(finish,2.67,0),0.45,GOLD)
	focus = Vector2(5,2.15)

func follow(dt, pos, dir, finish, shake):
	var target = Vector2(clampf(pos.x+dir*2.02,5,finish-4.62),2.04+maxf(0,pos.y-0.74)*0.52)
	focus = focus.lerp(target,1-exp(-dt*8.6))
	var jitter = Vector2.from_angle(randf()*TAU)*shake
	camera.position = Vector3(focus.x+jitter.x,focus.y+2.25+jitter.y,17.1)
	var t = focus.x/finish
	sky.position.x = (0.5-clampf(t*1.78,0,1))*26.0
	skyline.position.x = (0.5-clampf((t-0.44)*1.78,0,1))*26.0
	skyline.modulate.a = smoothstep(0.42,0.56,t)
	sky.position.y = 0.84 - focus.y*0.34
	skyline.position.y = sky.position.y
