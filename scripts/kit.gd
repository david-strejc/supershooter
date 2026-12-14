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
var arsenal = false
var page = 0
var pick = 0
var starter = 0
var fuel = 1.0
var flying = false
var third = true
var slamming = false
var kills = 0

static func tile(id):
	return Rect2((id%2)*512,(id/2)*512,512,512)

const GEMS = preload("res://art/mods.webp")
# Selectable sockets are separate from salvaged traits and rank.
const MODS = ["FIRE","WATER","ICE","SHOCK","VENOM","GRAVITY","NATIVE"]
const ELEMENT = [2,4,0,1,5,3,-1]
const HINT = ["Ignite for 2.1s. Strike ice for double damage.",
	"Soak for 3s. Follow with shock or ice for double damage.",
	"Freeze patrols for 1.2s, or 2.4s when wet.",
	"Stun for 0.32s. Discharge on water for double damage.",
	"Stack poison up to 4 times. Each stack deals 5 per tick.",
	"Pull patrols inward and prime Implosion.",
	"Restore the weapon's built-in element."]
const COLORS = [Color("ff6931"),Color("409aff"),Color("74f4ff"),Color("ffd33f"),Color("94ff4d"),Color("e27aff"),Color.WHITE]
const NATIVE = 6

static func gem(ui,index,rect):
	if index!=NATIVE:
		ui.draw_texture_rect_region(GEMS,rect,Rect2(index%3*416,index/3*416,416,416))

func change_mod(g,id,step):
	sockets[id] = posmod(sockets[id]+step,MODS.size())
	g.sound.play_fx("swap",-8,1.08+0.07*sockets[id])
	if not active:
		g.announce(g.Rack.DATA[id][g.Rack.NAME]+"   /   "+MODS[sockets[id]])

func shot_color(id):
	return COLORS[sockets[id]] if sockets[id]!=NATIVE else preload("arsenal.gd").tint(id)

var sockets = []

func _init():
	sockets.resize(preload("arsenal.gd").DATA.size())
	sockets.fill(NATIVE)

func handle(g,key,pad):
	if key==KEY_H or (not active and pad==JOY_BUTTON_DPAD_DOWN):
		active = not (active and arsenal)
		arsenal = active
		page = g.slot/5
		pick = g.slot%5
		g.shooting = false
		return true
	if key==KEY_G or pad==JOY_BUTTON_RIGHT_STICK:
		arsenal = false
		active = not active
		g.shooting = false
		return true
	if not active:
		return false
	if arsenal and key not in [KEY_ESCAPE,KEY_SPACE] and pad!=JOY_BUTTON_B:
		if key==KEY_T or pad in [JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_LEFT]:
			change_mod(g,page*5+pick,-1 if pad==JOY_BUTTON_DPAD_LEFT else 1)
			return true
		if key in [KEY_A,KEY_LEFT,KEY_Q] or pad==JOY_BUTTON_LEFT_SHOULDER:
			page = posmod(page-1,g.Rack.PAGES.size())
		elif key in [KEY_D,KEY_RIGHT,KEY_E] or pad==JOY_BUTTON_RIGHT_SHOULDER:
			page = (page+1)%g.Rack.PAGES.size()
		elif key in [KEY_W,KEY_UP] or pad==JOY_BUTTON_DPAD_UP:
			pick = posmod(pick-1,5)
		elif key in [KEY_S,KEY_DOWN] or pad==JOY_BUTTON_DPAD_DOWN:
			pick = (pick+1)%5
		elif key==KEY_ENTER or pad==JOY_BUTTON_A or (key>=KEY_1 and key<=KEY_5):
			if key>=KEY_1 and key<=KEY_5:
				pick = key-KEY_1
			g.equip(page*5+pick)
			if g.mode==g.Mode.TITLE:
				starter = g.slot
			if g.scene.melee and g.mode==g.Mode.RUN:
				g.team.swap(g)
			active = false
		return true
	if not arsenal and (key in [KEY_Q,KEY_E] or pad in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]):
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
	if arsenal:
		stats(ui,ui.game)
		return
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

func stats(ui,g):
	var loot = g.salvage
	var rack = g.Rack
	ui.draw_rect(Rect2(0,0,1280,720),Color(0.022,0.038,0.083,0.95))
	ui.words("ARSENAL",60,76,45,ui.GOLD)
	ui.words("‹    %02d / 08     %s    ›" % [page+1,rack.PAGES[page]],382,71,29,rack.tint(page*5))
	ui.words("A D / LB RB   SET      H   CLOSE",933,68,16,ui.CREAM)
	ui.words("1–5   EQUIP      ↑ ↓   SELECT      ENTER / A   EQUIP       •       DPS assumes all direct hits, before effects",64,114,17,ui.CREAM,false)
	for item in [[73,"WEAPON"],[395,"HIT"],[540,"CYCLE"],[652,"REACH"],[747,"DPS"],[835,"SIGNATURE"]]:
		ui.words(item[1],item[0],157,16,ui.BLUE)
	for row in 6:
		var y = 172+66*row
		var blade = row==5
		var i = g.team.BLADE if blade else 5*page+row
		var data = loot.stats(g,i)
		var tint = ui.BLUE if blade else shot_color(i)
		var equipped = blade if g.scene.melee else i==g.slot
		ui.panel(54,y,1160,60,Color("263a55") if row==pick else Color("111929"))
		if equipped:
			ui.panel(54,y,5,60,tint)
		if blade:
			ui.draw_texture_rect(preload("res://art/katana.png"),Rect2(72,y+18,100,23),false)
		else:
			rack.icon(ui,i,Rect2(75,y+2,112,56))
			gem(ui,sockets[i],Rect2(342,y+9,40,40))
			ui.words(str(row+1),65,y+36,14,tint)
		ui.words(loot.title(g,i),197,y+28,18,tint)
		ui.words("%s  +%d%%" % ["KITE" if blade else loot.NAMES[loot.fitted[i]],loot.ranks[i]*10],197,y+49,14,ui.CREAM)
		ui.words(data[0],395,y+37,18,ui.CREAM)
		ui.words("%.3fs" % data[1],540,y+37,18,ui.CREAM)
		ui.words("%.2fm" % data[2],652,y+37,18,ui.CREAM)
		ui.words(str(data[3]),747,y+37,19,ui.GOLD)
		ui.words("Third cut clears nearby shots" if blade else rack.DATA[i][rack.TRAIT],835,y+37,18,ui.CREAM,false)
	var link = ["Cinder   /   Flash Fire","Rime   /   Shatter","Mark   /   +25% on follow-up","Gravity   /   Implosion","Arc   /   Overload"]
	var selected_mod = sockets[page*5+pick]
	ui.words("T / D-PAD   MOD",64,612,18,ui.GOLD)
	for i in NATIVE:
		var x = 245+i*57
		ui.panel(x,575,51,54,ui.CREAM if selected_mod==i else ui.DARK)
		gem(ui,i,Rect2(x+4,576,54,54))
	ui.words(MODS[selected_mod],611,597,19,COLORS[selected_mod])
	ui.words(HINT[selected_mod],611,622,16,ui.CREAM,false)
	ui.words("COMBO    "+link[pick],65,671,19,ui.GOLD)
	ui.words("B / LT   Bullet time      •      X   Next set",795,671,18,ui.BLUE)
