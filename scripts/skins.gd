# Side projection on authored Sculta solids. The vector maps the illustrated
# rectangle to model-local XY (centre and full width/height in metres).
const ROOK = preload("res://art/rook_parts.png")
const RIVALS = preload("res://art/rivals.png")
const LAND = preload("res://art/crawlers.webp")
const FLY = preload("res://art/hunters.webp")
const MAPS = {
	"cache": [preload("res://art/cache.webp"),Vector4(0,0,0.64,0.64)],
	"hound": [LAND,Vector4(0,0,1.71,1.71),Rect2(0,0,1024,1024)],
	"borer": [LAND,Vector4(0,0,1.71,1.71),Rect2(1024,0,1024,1024)],
	"scuttle": [LAND,Vector4(0,0,1.71,1.71),Rect2(0,1024,1024,1024)],
	"weaver": [LAND,Vector4(0,0,1.71,1.71),Rect2(1024,1024,1024,1024)],
	"kitehawk": [FLY,Vector4(0,0,1.71,1.71),Rect2(0,0,1024,1024)],
	"medusa": [FLY,Vector4(0,0,1.71,1.71),Rect2(1024,0,1024,1024)],
	"oracle": [FLY,Vector4(0,0,1.71,1.71),Rect2(0,1024,1024,1024)],
	"dirigible": [FLY,Vector4(0,0,1.71,1.71),Rect2(1024,1024,1024,1024)],
	"fascia": [preload("res://art/edge.jpg"),Vector4(0,0,4,0.56),Rect2(0,120,5632,461)],
	"rook": [preload("res://art/rook.png"),Vector4(0.023,1.44,1.165,1.51)],
	"gauntlet": [ROOK,Vector4(0.279,-0.099,0.96,0.764),Rect2(0,0,1024,1024)],
	"trousers": [ROOK,Vector4(-0.035,-0.18,-0.61,0.61),Rect2(1024,0,1024,1024)],
	"tails": [ROOK,Vector4(-0.292,-0.283,1.06,0.72),Rect2(1024,1024,1024,1024)],
	"strongbox": [RIVALS,Vector4(0,0,1.68,1.68),Rect2(0,0,1024,1024)],
	"bulwark": [RIVALS,Vector4(0,0,1.71,1.71),Rect2(1024,0,1024,1024)],
	"kestrel": [RIVALS,Vector4(-0.016,0.025,1.64,1.64),Rect2(0,1024,1024,1024)],
	"portal":[preload("res://art/gateway.png"),Vector4(0,0,4.14,4.14)],
	"relay": [preload("res://art/stamp.png"),Vector4(0,1.03,1.49,2.26)],
	"tram": [preload("res://art/tram.png"),Vector4(0,-1.56,16.35,4.08)],
	"courier": [preload("res://art/runner.png"), Vector4(0.045,1.331,1.17,1.56)],
	"thigh": [preload("res://art/limbs.png"),Vector4(-0.02,-0.177,-0.49,0.59),Rect2(0,0,512,512)],
	"arm": [preload("res://art/limbs.png"),Vector4(0.274,-0.102,0.91,0.59),Rect2(0,512,512,512)],
	"scarf": [preload("res://art/limbs.png"),Vector4(-0.64,0.16,1.51,0.83),Rect2(512,512,512,512)],
	"boot": [preload("res://art/limbs.png"),Vector4(0.038,-0.148,0.762,0.762),Rect2(512,0,512,512)],
	"wasp": [preload("res://art/hornet.png"),Vector4(0.0,0,-2.61,2.61)],
	"wheel": [preload("res://art/wheel.png"),Vector4(0,0,1.14,1.14)],
	"express": [preload("res://art/express.png"),Vector4(-0.423,0.225,4.22,2.38)],
	"warden": [preload("res://art/warden.png"),Vector4(0,0.025,3.8,3.01)],
	"sorter": [preload("res://art/sorter.png"),Vector4(0,0.19,-3.94,2.64)],
	"medkit": [preload("res://art/salvage.png"),Vector4(0,0.015,0.68,0.63)]
}
# The art atlas is arranged by silhouette, independently of encounter order.
const PATROL_TILE = {"bastion":0,"hopper":1,"jammer":2,"etcher":3,"medic":0,"frost":1,"lancer":2,"bomber":3}
const GUNS = ["zip","buck","needle","comet","volt"]
const ROWS = [15,240,475,681,913,1151]

static func gun_region(index):
	return Rect2(30,ROWS[index],804,ROWS[index+1]-ROWS[index])

const IRON = preload("res://art/ironworks.jpg")
const PLATES = {
	"tank/tank": [Vector4(0,0,2.61,4),0],
	"crane/cab": [Vector4(0.21,7.05,2.016,1.515),1],
	"crane/window": [Vector4(0.394,7.129,2.026,1.85),1],
	"crane/weight": [Vector4(-2.772,7.489,2.16,1.293),2],
	"crane/block": [Vector4(8.279,2.762,0.66,0.753),2],
	"pier/pier": [Vector4(0,-7.77,2.2,13),3],
	"pier/crown": [Vector4(0,-1.55,2.97,0.657),3],
	"depot/penthouse": [Vector4(1.81,3.143,5.85,1.61),3],
	"tower/boxroom": [Vector4(0,8.364,3.016,2.24),3],
	"bracket/clamp": [Vector4(0,-1.706,0.426,0.457),2],
	"gantry/top": [Vector4(0,5.723,12.27,0.524),2]
}

static func bind(mat, id, part):
	var data = MAPS.get(id)
	if id=="katana" and part in ["blade","grip","braid","guard"]:
		data = [preload("res://art/katana.png"),Vector4(0.73,0.015,2.32,0.46)]
	if id=="rook" and part in ["head","profile","bridge","hair","forelock"]:
		mat.set_shader_parameter("portrait",true)
		mat.set_shader_parameter("face_front",preload("res://art/rook_front.png"))
	if id in ["courier","rook"] and part=="belt":
		return
	var plate = PLATES.get(id+"/"+part)
	if plate:
		var quadrant = plate[1]
		data = [IRON,plate[0],Rect2(4+(quadrant%2)*1024,4+(quadrant/2)*1024,1016,1016)]
	if id=="tower" and part=="stack":
		data = [preload("res://art/windows.jpg"),Vector4(0,0,5.08,14.4)]
	if id=="depot" and part=="hall":
		data = [preload("res://art/plant.jpg"),Vector4(0,0,13.71,4.35)]
	if id in ["main","pipe"] and part in ["elbow","pipe"]:
		data = [preload("res://art/steel.jpg"),Vector4(-1.5 if id=="pipe" else 0,0,6,0.665)]
	const D = preload("dispatch.gd")
	if id in D.GROUND and id!="wheel":
		data = tile(preload("res://art/ground.png"),PATROL_TILE[id],1.56)
	if id in D.AIR and id!="wasp":
		data = tile(preload("res://art/air.png"),PATROL_TILE[id],1.8 if id=="bomber" else 1.56)
	const Orbs = preload("charges.gd")
	if id in Orbs.NAMES:
		data = tile(preload("res://art/cores.png"),Orbs.NAMES.find(id),0.56)
	if id in D.POWER:
		data = tile(preload("res://art/loot.png"),D.POWER.find(id),0.77)
	if id in GUNS:
		var region = gun_region(GUNS.find(id))
		data = [preload("res://art/blasters.png"),Vector4(0.153,-0.038,1.58,0.49),region]
	if not data:
		return
	var plane = data[1]
	if id=="sorter":
		if part in ["visor","pupils","teeth","jaw"]:
			plane = Vector4(2.27,-0.067,8.0,5.15)
		elif part in ["gear","other","caps"]:
			plane = Vector4(0.37,-0.06,3.17,2.12)
	var image = data[0]
	var bounds = Vector4(0,0,1,1)
	if data.size()>2:
		var pixels = image.get_size()
		var a = data[2].position/pixels
		var b = data[2].size/pixels
		bounds = Vector4(a.x,a.y,b.x,b.y)
	mat.set_shader_parameter("map_rect",plane)
	mat.set_shader_parameter("crop",bounds)
	mat.set_shader_parameter("illustration",image)

static func tile(sheet, index, dimension):
	return [sheet,Vector4(0,0,-dimension,dimension),Rect2((index%2)*512,(index/2)*512,512,512)]
