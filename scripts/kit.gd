extends RefCounted

const BOOTS = preload("res://art/boots.png")
const COATS = preload("res://art/armor.png")
const NAMES = [
	["JETSTREAM","FLASH","PISTON","LOCUST"],
	["COURIER","BASTION","BRAMBLE","VAMPIRE"]
]
const DESCRIPTIONS = [
	["Hold jump after your second leap to fly. Land to refuel.",
	"Dash recovery is 45% faster.",
	"Press down in the air to slam the deck and hit nearby machines.",
	"Press jump a third time in the air."],
	["Earn 15% bonus damage at chain three and above.",
	"Two extra health cells. Dash recharges 15% slower.",
	"Release a burst of damage when you take a hit.",
	"Patch one health cell every four kills."]
]
var selected = [0,0]
var row = 0
var active = false
var fuel = 1.0
var flying = false
var third = true
var slamming = false
var kills = 0

static func tile(id):
	return Rect2((id%2)*512,(id/2)*512,512,512)

func handle(g,key,pad):
	if key==KEY_G or pad==JOY_BUTTON_RIGHT_STICK:
		active = not active
		g.shooting = false
		return true
	if not active:
		return false
	if key in [KEY_Q,KEY_E] or pad in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		g.postage.choose(g,int(key==KEY_E or pad==JOY_BUTTON_RIGHT_SHOULDER))
		return true
	if key in [KEY_ESCAPE,KEY_SPACE,KEY_ENTER] or pad in [JOY_BUTTON_A,JOY_BUTTON_B]:
		active = false
		return true
	if key in [KEY_W,KEY_UP,KEY_S,KEY_DOWN] or pad in [JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN]:
		row = 1-row
	elif key in [KEY_A,KEY_LEFT] or pad==JOY_BUTTON_DPAD_LEFT:
		selected[row] = posmod(selected[row]-1,4)
	elif key in [KEY_D,KEY_RIGHT] or pad==JOY_BUTTON_DPAD_RIGHT:
		selected[row] = (selected[row]+1)%4
	elif key>=KEY_1 and key<=KEY_4:
		selected[row] = key-KEY_1
	else:
		return true
	g.health = mini(g.health,g.max_hp())
	g.scene.equip(selected)
	g.sound.play_fx("swap")
	return true

func refill():
	third = true
	fuel = 1
	slamming = false
	flying = false

func draw(ui):
	ui.draw_texture_rect(preload("res://art/equipment.jpg"),Rect2(0,0,1280,720),false)
	if ui.game.mode==ui.game.Mode.RUN:
		ui.game.postage.draw(ui,ui.game)
	ui.words("FIELD KIT",46,91,61,ui.GOLD,true,6)
	ui.words("A / D   EQUIP      W / S   ROW      G   CLOSE",51,131,18,ui.CREAM)
	for group in 2:
		var y = 193+group*245
		ui.words("BOOTS" if group==0 else "ARMOR",53,y,22,ui.BLUE if row==group else ui.CREAM)
		for index in 4:
			var x = 49+index*151
			var chosen = selected[group]==index
			var color = ui.GOLD if chosen else Color("374056")
			ui.panel(x,y+14,138,138,ui.BLUE if row==group and chosen else color)
			ui.panel(x+4,y+18,130,130,ui.DARK)
			ui.draw_texture_rect_region(BOOTS if group==0 else COATS,Rect2(x+20,y+18,109,109),tile(index))
			ui.words(NAMES[group][index],x+21,y+141,16,ui.GOLD if chosen else ui.CREAM)
		ui.words(DESCRIPTIONS[group][selected[group]],50,y+187,17,ui.CREAM,false,3)
