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
		g.announce(tr(g.Rack.DATA[id][g.Rack.NAME])+"   /   "+tr(MODS[sockets[id]]))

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
	ui.poster(preload("res://art/equipment.jpg"))
	if arsenal:
		stats(ui,ui.game)
		return
	if ui.game.mode==ui.game.Mode.RUN:
		ui.game.postage.draw(ui,ui.game)
	ui.card(Rect2(30,33,652,652))
	ui.words("FIELD KIT",59,101,47,ui.INK,true,0,440)
	ui.status("EQUIPPED",515,70,133)
	ui.words("A / D    Equip         W / S    Row         G    Close",61,138,17,ui.SLATE,false)
	for group in 2:
		var y = 188+group*244
		ui.words("BOOTS" if group==0 else "ARMOR",61,y,19,ui.GREEN if row==group else ui.SLATE,true,0,88)
		ui.draw_line(Vector2(155,y-6),Vector2(650,y-6),ui.LINE)
		for index in 4:
			var x = 56+index*151
			var chosen = selected[group]==index
			var color = ui.GREEN if row==group else ui.LINE
			ui.card(Rect2(x,y+15,140,137),color if chosen else ui.LINE,10,false)
			ui.card(Rect2(x+2,y+17,136,133),ui.MINT if chosen else Color("f5f7f6"),8,false)
			ui.draw_texture_rect_region(BOOTS if group==0 else COATS,Rect2(x+20,y+20,100,100),tile(index))
			if chosen:
				ui.draw_circle(Vector2(x+15,y+31),5,ui.GREEN)
			ui.words(NAMES[group][index],x+24,y+137,15,ui.GREEN if chosen else ui.INK)
		ui.words(DESCRIPTIONS[group][selected[group]],60,y+187,17,ui.SLATE,false)

func stats(ui,g):
	var loot = g.salvage
	var rack = g.Rack
	ui.card(Rect2(31,23,1218,674),Color("fffffd"))
	ui.words("ARSENAL",61,80,40,ui.INK,true,0,290)
	ui.status("%02d / 08     %s" % [page+1,tr(rack.PAGES[page])],365,52,232)
	ui.words("A D / LB RB    Set          H    Close",930,72,16,ui.SLATE)
	ui.words("1–5   Equip       ↑ ↓   Select       Enter / A   Equip          •          DPS assumes all direct hits, before effects",64,114,16,ui.SLATE,false)
	ui.draw_rect(Rect2(32,128,1216,44),Color("f1f3f4"))
	for item in [[73,"WEAPON",300],[395,"HIT",135],[540,"CYCLE",104],[652,"REACH",88],[747,"DPS",80],[835,"SIGNATURE",400]]:
		ui.words(item[1],item[0],156,15,ui.SLATE,true,0,item[2])
	for index in 6:
		var y = 172+66*index
		var blade = index==5
		var i = g.team.BLADE if blade else 5*page+index
		var data = loot.stats(g,i)
		var equipped = blade if g.scene.melee else i==g.slot
		if index==pick:
			ui.draw_rect(Rect2(32,y,1216,66),Color("edf7f2"))
			ui.draw_rect(Rect2(32,y,4,66),ui.GREEN)
		ui.draw_line(Vector2(32,y+66),Vector2(1248,y+66),ui.LINE)
		if blade:
			ui.draw_texture_rect(preload("res://art/katana.png"),Rect2(72,y+21,100,23),false)
		else:
			rack.icon(ui,i,Rect2(73,y+4,108,54))
			gem(ui,sockets[i],Rect2(339,y+12,40,40))
			ui.words(str(index+1),52,y+38,15,ui.SLATE)
		ui.words(loot.title(g,i),188,y+28,16,ui.INK,true,0,148)
		if equipped:
			ui.draw_circle(Vector2(192,y+46),4,ui.GREEN)
		ui.words("%s  +%d%%" % ["KITE" if blade else tr(loot.NAMES[loot.fitted[i]]),loot.ranks[i]*10],203 if equipped else 188,y+51,13,ui.GREEN if equipped else ui.SLATE,true,0,133)
		ui.words(data[0],395,y+39,17,ui.INK)
		ui.words("%.3fs" % data[1],540,y+39,17,ui.SLATE)
		ui.words("%.2fm" % data[2],652,y+39,17,ui.SLATE)
		ui.words(str(data[3]),747,y+39,19,ui.HONEY)
		ui.words("Third cut clears nearby shots" if blade else rack.DATA[i][rack.TRAIT],835,y+39,17,ui.INK,false)
	var link = ["Cinder   /   Flash Fire","Rime   /   Shatter","Mark   /   +25% on follow-up","Gravity   /   Implosion","Arc   /   Overload"]
	var selected_mod = sockets[page*5+pick]
	ui.words("T / D-PAD    MOD",63,615,17,ui.GREEN,true,0,172)
	for i in NATIVE:
		var x = 242+i*56
		ui.card(Rect2(x,580,50,53),ui.GREEN if selected_mod==i else Color("edf1ef"),9,false)
		gem(ui,i,Rect2(x+3,584,44,44))
	ui.status(MODS[selected_mod],611,583,132,true)
	ui.words(HINT[selected_mod],612,632,16,ui.INK,false)
	ui.words(tr("COMBO")+"     "+tr(link[pick]),65,671,17,ui.HONEY,true,0,710)
	ui.words("RMB / LT   Bullet time      •      X   Next set",792,671,17,ui.SLATE)
