extends RefCounted

# Starter models stay available for seals. Each recovered gun replaces one
# matching model until the next run. Rerolling a sector cannot stack bonuses.
const NAMES = ["STOCK","RELAY","DYNAMO","HUNTER"]
const TRAITS = ["","+55% on swap","Kills cut grenade cooldown by 1.25s","+40% vs marked or primed"]
var fitted = [0,0,0,0,0]
var rng = RandomNumberGenerator.new()
var counter = 0.0
var volley = 1.0

func reset(g):
	rng.seed = g.route_seed+g.level*1009+g.sector*97+int(g.checkpoint)
	counter = 0
	volley = 1

func drop(g,enemy):
	if g.kit.kills!=1 and g.kit.kills%4!=0:
		return
	var slot = rng.randi_range(0,4)
	var trait_id = rng.randi_range(1,3)
	if fitted[slot]==trait_id:
		trait_id = trait_id%3+1
	# Snap to nearest reachable ledge, including enemies defeated above pits.
	var distance = INF
	var at = enemy.p
	var deck = 0
	for i in g.platforms.size():
		var p = g.platforms[i]
		if p.z < -4:
			continue
		var point = Vector2(clampf(enemy.p.x,p.x+0.65,p.y-0.65),p.z+0.8)
		var d = point.distance_squared_to(enemy.p)
		if d<distance:
			distance = d
			at = point
			deck = i
	var node = g.scene.model(g.scene.stage,g.Stage.GUNS[slot],g.v3(at))
	node.rotation.z = 0.18
	node.scale = Vector3.ONE*1.14
	var tag = g.scene.label3(node,g.TITLES[slot],Vector3(0,0.74,0),0.29,g.COLORS[slot])
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	g.drops.append([at,node,Vector2i(slot,trait_id),deck,at.x-g.platforms[deck].x,enemy.p,0.0])
	g.sound.play_fx("loot",-12)

func animate(g,d,dt):
	var span = g.platforms[d[3]]
	d[6] = minf(1,d[6]+dt*2.7)
	d[0] = d[5].lerp(Vector2(span.x+d[4],span.z+0.8),d[6])+Vector2.UP*sin(PI*d[6])*1.15
	d[1].position = g.v3(d[0])

func nearest(g):
	var best = 2.05
	var result = null
	for d in g.drops:
		if d[2] is Vector2i:
			var distance = (g.position2+g.CHEST).distance_to(d[0])
			if distance<best and absf(g.scene.hero.position.z-d[1].position.z)<2.6:
				result = d
				best = distance
	return result

func take(g):
	var d = nearest(g)
	if not d:
		return
	var gun = d[2]
	fitted[gun.x] = gun.y
	g.equip(gun.x)
	g.locks[gun.x] = 0
	g.announce(NAMES[gun.y]+"   /   "+g.TITLES[gun.x])
	g.burst(d[0],g.COLORS[gun.x],12)
	g.sound.play_fx("loot")
	d[1].queue_free()
	g.drops.erase(d)

func fire(g):
	volley = 1.75 if counter>0 else 1.0
	if fitted[g.slot]==1 and g.last_slot>=0 and g.last_slot!=g.slot:
		volley *= 1.55
	counter = 0
