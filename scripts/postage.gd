extends RefCounted

enum { WINGS, FLARE, HEART, STORM }
const NAMES = ["TAILWIND","FIRE MAIL","SECOND WIND","LIVE WIRE"]
const PAYOFF = [
	["Hit enemies while dashing.","One hit per target per dash."],
	["Chain 3 ignites targets.","Swap to Zipline for Flash Fire."],
	["Kill within 2s of getting hit","to recover one health cell."],
	["Perfect dash recharges","and throws a free grenade."]
]
const STAMPS = preload("res://art/stamps.jpg")
var active = -1
var offers = []
var signed_sector = -1
var rally = 0.0
var struck = []

func deal(g):
	rally = 0
	struck.clear()
	var rng = RandomNumberGenerator.new()
	rng.seed = g.route_seed+g.level*941+g.sector*353
	var first = rng.randi_range(0,3)
	offers = [first,(first+rng.randi_range(1,3))%4]

func signed_here(g):
	return signed_sector==g.level*10+g.sector

func choose(g,i):
	if signed_here(g) or g.mode!=g.Mode.RUN:
		return
	active = offers[i]
	signed_sector = g.level*10+g.sector
	g.health = mini(g.health,g.max_hp())
	g.sound.play_fx("loot")

func dash(g):
	for enemy in g.foes:
		if enemy.hp>0 and enemy.p.distance_to(g.position2+g.CHEST)<enemy.radius+0.85 and enemy.node not in struck:
			struck.append(enemy.node)
			g.damage(enemy,70,g.CYAN,false)

func icon(ui,id,x,y,size):
	ui.draw_texture_rect_region(STAMPS,Rect2(x,y,size,size),ui.game.kit.tile(id))

func draw(ui,g):
	ui.panel(706,365,520,322,Color(0.03,0.04,0.09,0.94))
	ui.words("PRIORITY CONTRACT",750,407,27,ui.GOLD)
	ui.words("Double kill points    /    -2 max HP until run ends",750,437,17,ui.CREAM)
	ui.words("One stamp at a time. Replace once per sector.",750,464,17,ui.CREAM)
	for i in 2:
		var y = 486+i*92
		var id = offers[i]
		icon(ui,id,736,y,84)
		var key = ["Q / LB","E / RB"][i] if not signed_here(g) else ("SIGNED" if id==active else "LOCKED")
		ui.words(key+"    "+NAMES[id],830,y+21,19,ui.BLUE if active==id else ui.GOLD)
		for j in 2:
			ui.words(PAYOFF[id][j],830,y+45+j*21,16,ui.CREAM,false)
