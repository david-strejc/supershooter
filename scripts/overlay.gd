extends Control

const DARK = Color("0d0b10")
const CREAM = Color("fff1cd")
const GOLD = Color("ffbf24")
const BLUE = Color("40f6fb")
const RED = Color("ff3e53")
const COVER = preload("res://art/cover.jpg")
const ARRIVAL = preload("res://art/arrival.jpg")
var game
var heavy = FontVariation.new()
var regular = FontVariation.new()
var intervals = PackedInt64Array()
var previous_frame = 0
var window_start = 0
var rate_label = ""

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for font in [heavy,regular]:
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 1.25 if font==heavy else 0.62
		font.variation_transform = Transform2D(Vector2(0.94,0.13),Vector2(0,1),Vector2.ZERO)

func _process(_dt):
	queue_redraw()

# Sample completed render frames against wall time, independent of bullet time.
func sample_frame():
	if game.mode!=game.Mode.RUN or game.archive or game.kit.active or game.feedback.panel.visible:
		reset_rate()
		return
	var now = Time.get_ticks_usec()
	if previous_frame==0:
		window_start = now
	else:
		intervals.append(now-previous_frame)
	previous_frame = now
	var elapsed = now-window_start
	if elapsed<1000000:
		return
	intervals.sort()
	var fps = intervals.size()*1000000.0/elapsed
	var p95 = intervals[ceili(intervals.size()*0.95)-1]/1000.0
	rate_label = "%.1f FPS    P95 %.2f ms" % [fps,p95]
	print("Gameplay frames=%d elapsed_us=%d cap=%d sector=%d " % [intervals.size(),elapsed,Engine.max_fps,game.level*10+game.sector],rate_label)
	intervals.clear()
	window_start = now

func reset_rate():
	previous_frame = 0
	intervals.clear()
	rate_label = ""

func panel(x,y,w,h,tint = DARK):
	draw_colored_polygon(PackedVector2Array([Vector2(x+10,y),Vector2(x+w+10,y),Vector2(x+w,y+h),Vector2(x,y+h)]),tint)

func words(s,x,y,px,col = CREAM,bold = true,edge = 0):
	var font = heavy if bold else regular
	if edge:
		draw_string_outline(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,edge,DARK)
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func center(s,y,px,col = CREAM):
	words(s,640-heavy.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2,y,px,col,true,6)

func project(p):
	return game.scene.camera.unproject_position(game.scene.world(p)+Vector3(0,0,0.28))

func splash(won):
	draw_rect(Rect2(0,0,1280,720),DARK)
	draw_texture_rect(ARRIVAL if won else COVER,Rect2(0,0,1280,720),false)
	panel(61,101,278,34,GOLD)
	words("S U P E R S H O O T E R",84,125,18,DARK)
	for i in 3:
		panel(354+18*i,101,10,34,GOLD)
	var first = "SIGNED" if won else "DEAD"
	var second = "& SEALED" if won else "LETTER"
	words(first,54,267,116,DARK)
	words(first,48,258,116,CREAM,true,5)
	words(second,53,369,98 if won else 111,DARK)
	words(second,47,359,98 if won else 111,GOLD,true,6)
	words("DELIVERED   /   %06d  PTS    %06.2f s" % [game.score,game.elapsed] if won else "Two couriers. One letter. Eight lost towns.",63,414,23,CREAM,false,4)
	if won:
		words(D.MESSAGES[2],63,447,17,BLUE,false,3)
	panel(60,472,383,63,BLUE)
	words("RUN AGAIN" if won else "START RUN",88,515,32,DARK)
	words("[ SPACE ]",313,511,19,DARK)
	words("A D   MOVE      SPACE   DOUBLE JUMP      SHIFT   DASH",63,599,16,CREAM,false,3)
	words("J   ATTACK     LMB   AIM     TAB   TAG     1–5   GUNS",63,631,16,CREAM,false,3)
	words("H   ARSENAL     X   SET     B   BULLET TIME     R   LOOT     G   KIT",63,663,15,BLUE,false,3)

const D = preload("dispatch.gd")

func paragraph(content, y, width = 614):
	draw_multiline_string(ThemeDB.fallback_font,Vector2(70,y),content,HORIZONTAL_ALIGNMENT_LEFT,width,23,-1,CREAM)

func archive():
	draw_texture_rect(preload("res://art/depot.jpg"),Rect2(0,0,1280,720),false)
	draw_rect(Rect2(0,0,720,720),Color(0.026,0.043,0.084,0.63))
	var index = game.page
	var entry
	var section
	if index<D.RECORDS.size():
		entry = D.RECORDS[index]
		section = "THE HIGH LINE   /   DISPATCHES"
	elif index<D.RECORDS.size()+D.LETTERS.size():
		var i = index-D.RECORDS.size()
		entry = D.LETTERS[i] if game.letters.has(i) else ["MISSING LETTER","Check the upper path in "+game.ROUTES[i/2]+", near route marker "+str(D.FRAGMENTS[i/2][i%2])+". Look for a cream envelope with a red wax seal."]
		section = "RECOVERED MAIL   /   %d OF 6" % game.letters.size()
	elif index<D.RECORDS.size()+D.LETTERS.size()+D.BOOK.size():
		var kind = D.BOOK.keys()[index-D.RECORDS.size()-D.LETTERS.size()]
		section = "FIELD GUIDE   /   DISPATCH MACHINES"
		entry = D.BOOK[kind]
		var skin = game.scene.Skins.MAPS.get(kind)
		var sheet = skin[0] if skin else preload("res://art/air.png") if kind in D.AIR else preload("res://art/ground.png")
		var slot = game.scene.Skins.PATROL_TILE.get(kind,0)
		var crop = Rect2(Vector2.ZERO,sheet.get_size()) if skin else Rect2((slot%2)*512,(slot/2)*512,512,512)
		if skin and skin.size()>2:
			crop = skin[2]
		panel(792,153,370,370,DARK)
		draw_texture_rect_region(sheet,Rect2(812,173,330,330),crop)
	elif index==D.RECORDS.size()+D.LETTERS.size()+D.BOOK.size():
		section = "FIELD GUIDE   /   SUPPLIES"
		entry = ["POWER CELLS",""]
		for effect in D.POWER:
			entry[1] += effect+"   "+D.EFFECTS[effect]+"\n"
		entry[1] += "\nEvery cell removes all negative effects. Medical bags restore two health cells."
		draw_texture_rect(preload("res://art/loot.png"),Rect2(786,135,360,360),false)
	elif index==D.RECORDS.size()+D.LETTERS.size()+D.BOOK.size()+1:
		section = "FIELD GUIDE   /   GRENADES"
		entry = ["PRIME AND FINISH","C selects a grenade. F throws it while you keep firing. You have 3.2 seconds to finish the combo.\n\nRime + Buckshot shatters frozen targets. Arc + Volt conducts further. Cinder + Zipline ignites burning foes. Gravity + Comet draws enemies together for an implosion. Shatter and Implosion return a second of cooldown."]
		draw_texture_rect(preload("res://art/cores.png"),Rect2(786,135,360,360),false)
	else:
		section = "FIELD GUIDE   /   COMBAT"
		entry = ["SWAP CHAINS","Recover modified guns with R or D-pad up. Each replaces its matching model for this run. Perfect dash primes your next volley for 1.25 seconds.\n\nH opens the arsenal. T cycles elements on each gun. Hold B for bullet time. Katana kills drop hearts and shields.\n\nHit with a different gun within 1.42 seconds. Each switch adds 18% damage and returns 0.14 seconds of dash recovery, up to chain five."]
	panel(60,79,572,48,GOLD)
	words(section,79,112,23,DARK)
	words(entry[0],64,217,38,CREAM)
	paragraph(entry[1],281)
	words("%02d  /  %02d" % [index+1,D.RECORDS.size()+D.LETTERS.size()+D.BOOK.size()+3],70,595,22,BLUE)
	words("A  /  D    TURN PAGE             I    CLOSE ARCHIVE",70,650,19,GOLD)

func status_strip():
	var y = 160
	for id in game.effects_active:
		var tint = D.TINT[id]
		panel(24,y,204,34,DARK)
		words(id,38,y+23,16,tint)
		words("%.1fs" % game.effects_active[id],166,y+23,15,CREAM)
		y += 39

func atmosphere():
	var t = game.clock
	var distance = game.scene.focus.x
	var storm = game.level==2
	if game.sector==3:
		var edge = project(Vector2(game.canyon.storm_edge,game.position2.y)).x
		draw_rect(Rect2(0,0,maxf(0,edge),720),Color(0.52,0.14,0.035,0.76))
		for i in 32:
			draw_circle(Vector2(edge+17*sin(i*8+t*4),i*24),39,Color(1,0.48,0.09,0.34))
		words("FRONT   %02d m" % maxi(0,int(game.position2.x-game.canyon.storm_edge)),1052,175,19,GOLD,true,5)
	# Three depths of blown grit, sparks or rain tracked against camera travel.
	for i in (145 if storm else 63):
		var layer = i%3+1
		var x = fposmod(i*113.8-distance*(12+layer*11)-t*layer*(107 if storm else 20),1310)-15
		var y = fposmod(i*211.31+t*layer*(393 if storm else -14)+11*sin(i+t),768)-24
		var point = Vector2(x,y)
		if storm:
			draw_line(point,point+Vector2(-3,12)*layer,Color(0.76,0.88,1,0.075+0.026*layer),1,true)
		else:
			draw_circle(point,layer*0.49,Color(1,0.8 if game.level==0 else 0.45,0.2,0.28+0.16*sin(t*4+i)))
	if game.boss.hp>0 and game.boss.flash>0:
		var p = project(game.boss.p)
		var radius = 72+game.boss.flash*287
		draw_arc(p,radius,0,TAU,55,Color(1,0.39,0.11,game.boss.flash*6),3,true)
		draw_arc(p,radius-3,0,TAU,55,Color(1,0.86,0.44,game.boss.flash*4),1,true)

func _draw():
	var g = game
	if g.kit.active:
		g.kit.draw(self)
		return
	if g.archive:
		archive()
		return
	if g.mode in [g.Mode.TITLE,g.Mode.END]:
		splash(g.mode==g.Mode.END)
		dispatch_hint()
		return
	atmosphere()
	if g.show_rate and rate_label!="":
		panel(952,520,282,40)
		words(rate_label,970,547,18,BLUE)
	if g.arsenal.slow:
		draw_rect(Rect2(0,0,1280,720),Color(0.19,0.07,0.42,0.25))
		for i in 36:
			var ray = Vector2.from_angle(i*TAU/36)*Vector2(661,380)
			draw_line(Vector2(640,360)+ray,Vector2(640,360)+ray*(0.78+0.12*sin(g.clock*16+i)),Color(0.74,0.56,1,0.32),2,true)
	for missile in g.arsenal.missiles:
		draw_set_transform(project(missile.pos),-missile.dir.angle())
		draw_texture_rect_region(g.Rack.ORBS,Rect2(-27,-22,54,44),g.kit.tile(2))
	draw_set_transform(Vector2.ZERO)
	g.team.draw_arc(self,g)
	if g.duel.active():
		g.duel.draw(self)
	for f in g.effects:
		var ratio = f[3]/f[4]
		var a = project(f[0])
		var b = project(f[1])
		if f[6]>=0:
			if g.scene.melee or f[6]!=g.slot:
				continue
			var tip = g.scene.guns[g.slot].to_global(Vector3(0.99 if g.slot==2 else 0.82,0,0))
			a = g.scene.camera.unproject_position(tip)
			if f[5]<0:
				b = a
		a = a.lerp(b,1-smoothstep(0.0,0.4,ratio) if f[6]>=0 else 1-ratio)
		if f[5]<0:
			var width = -f[5]*(0.7+ratio*0.3)
			draw_circle(b,width*0.47,Color(1,0.71,0.23,0.13*ratio))
			draw_texture_rect(preload("res://art/impact.png"),Rect2(b-Vector2.ONE*width/2,Vector2.ONE*width),false,Color(1,1,1,minf(1,ratio*2)))
			continue
		draw_line(a,b,Color(f[2],0.26),f[5]*ratio+5,true)
		draw_line(a,b,f[2],f[5]*ratio+0.9,true)
		if f[5]>=3:
			draw_line(a,b,CREAM,ratio*1.6,true)
	for blast in g.blasts:
		if blast[1]<0:
			continue
		var frame = mini(7,int(blast[1]/0.07))
		var radius = 64*blast[2]
		var point = project(blast[0])+Vector2(0,-29*blast[1])
		var atlas = preload("res://art/blast2.webp") if blast[3] else preload("res://art/blast.png")
		var cell = atlas.get_size()/Vector2(4,2)
		draw_texture_rect_region(atlas,Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2),Rect2(Vector2(frame%4,frame/4)*cell,cell))
		if blast[1]<0.21:
			var u = blast[1]/0.21
			draw_arc(point,radius*(0.24+u),0,TAU,32,Color(BLUE if blast[3] else GOLD,0.7*(1-u)),4*(1-u),true)
	for mine in g.mines:
		var at = project(g.mine_impact(mine))
		draw_arc(at,100,0,TAU,40,GOLD,3,true)
		var fall = project(mine[1]).lerp(at,clampf(1-mine[2]/0.89,0,1))
		draw_circle(fall,14,DARK)
		draw_circle(fall,8,GOLD)
	for shot in g.shots:
		var p = project(shot[0])
		var color = D.TINT[shot[3]]
		draw_line(p,project(shot[0]-shot[1]*0.053),color,6,true)
		draw_circle(p,12,DARK)
		draw_circle(p,9,color)
		draw_circle(p,4,CREAM)
	for enemy in g.foes:
		var age = g.clock-enemy.hit_time
		if age<0.44:
			var number = project(enemy.p)+Vector2(34,-39-84*age)
			words(str(enemy.total),number.x,number.y,24 if enemy.total>=70 else 18,Color(enemy.tint,1-smoothstep(0.25,0.44,age)),true,4)
		if enemy.hp<=0 or absf(enemy.p.x-g.position2.x)>19:
			continue
		if enemy==g.boss and g.duel.active():
			continue
		var point = project(enemy.p)+Vector2(0,-71)
		if enemy.type in ["bulwark","kestrel"]:
			var needs_blade = enemy.type=="bulwark"
			var color = BLUE if needs_blade else GOLD
			panel(point.x-36,point.y-47,66,21,DARK)
			words("BLADE" if needs_blade else "GUN",point.x-25,point.y-31,14,color)
		if enemy.mark_until>g.clock and enemy.cut_mark!=g.scene.melee:
			draw_arc(project(enemy.p),enemy.radius*72,0,TAU*(enemy.mark_until-g.clock)/g.team.WINDOW,32,GOLD,4,true)
		if enemy.lock!=Vector2.ZERO and enemy.type not in ["medusa","scuttle","borer","weaver","oracle","dirigible"]:
			draw_line(project(enemy.p),project(enemy.p+enemy.lock*18),RED,2,true)
		if enemy.remaining>0:
			var radius = enemy.radius*(83+5*sin(g.clock*12))
			var origin = project(enemy.p)-Vector2.ONE*radius
			var tile = [0,2,1,3,0,3][enemy.effect]
			var aura = [Color.WHITE,Color.WHITE,Color.WHITE,Color.WHITE,Color("397cff"),Color("93ff31")][enemy.effect]
			var ring = g.charges.TINT[enemy.effect] if enemy.effect<4 else aura
			draw_texture_rect_region(preload("res://art/elements.webp"),Rect2(origin,Vector2.ONE*radius*2),g.kit.tile(tile),Color(aura,0.82*minf(1,enemy.remaining*3)))
			draw_arc(project(enemy.p),enemy.radius*64,-PI/2,-PI/2+TAU*enemy.remaining/3.2,32,ring,4,true)
		if enemy.tag>0:
			draw_arc(project(enemy.p),enemy.radius*58,0,TAU,24,Color("ff64c4"),2,true)
		if enemy.type not in ["wheel","bastion","hopper","medic"] and enemy.timer<0.38:
			words("!",point.x-6,point.y-9,28,RED,true,6)
		if enemy!=g.boss and enemy.hp<enemy.max:
			draw_rect(Rect2(point.x-27,point.y,54,8),DARK)
			draw_rect(Rect2(point.x-25,point.y+2,50.0*enemy.hp/enemy.max,4),RED)
	panel(38,26,302,43,DARK)
	panel(37,54,277,35,DARK)
	panel(48,72,112,30,DARK)
	if g.scene.melee:
		draw_texture_rect(preload("res://art/portrait.png"),Rect2(10,0,124,119),false)
	else:
		draw_texture_rect_region(g.scene.Skins.ROOK,Rect2(10,0,124,119),Rect2(0,1024,1024,1024))
	var cells = g.max_hp()
	var step = 202.0/cells
	for i in cells:
		panel(130+i*step,35,step-5,23,(Color("ff263c") if i<6 else GOLD) if g.health>i else Color("45252b"))
	words("HP",281,81,16)
	panel(119,68,149,10,Color("3c3748"))
	var fill = clampf(1-g.dash_lock/g.dash_delay,0,1)
	if fill>0:
		panel(119,68,149*fill,10,BLUE)
		panel(121,69,147*fill,3,Color("aaffff"))
	words("DASH",113,96,14)
	for i in g.salvage.SHIELD_MAX:
		var tint_cell = Color.WHITE if g.shield>i else Color(0.32,0.46,0.59,0.65)
		draw_texture_rect_region(g.Rack.ORBS,Rect2(174+31*i,79,32,32),g.kit.tile(1),tint_cell)
	panel(23,501,267,39)
	draw_texture_rect_region(g.Rack.ORBS,Rect2(28,501,40,40),g.kit.tile(3))
	words("B   /   BULLET TIME",76,521,15,Color("d9a8ff"))
	panel(71,526,200,7,Color("45325d"))
	if g.arsenal.focus>0:
		panel(71,526,200*g.arsenal.focus,7,BLUE if g.arsenal.slow else Color("be78ff"))
	panel(981,19,259,56,DARK)
	words("0%d" % (g.level+1),1005,55,26,GOLD)
	words("/  "+(g.Canyon.TITLES[g.sector] if g.canyon else g.ROUTES[g.level]),1054,55,22)
	panel(996,64,222,5,Color("424054"))
	panel(996,64,222*(g.sector+g.position2.x/g.finish)/10,5,BLUE)
	panel(1062,79,172,33,DARK)
	words("SCORE",1079,103,17,Color("d4ba91"))
	words("%06d" % g.score,1146,103,20)
	if g.postage.active>=0:
		g.postage.icon(self,g.postage.active,353,25,48)
		if g.postage.rally>0:
			panel(353,78,48*g.postage.rally/2,5,RED)
	if g.chain>=2:
		words("SWAP  x%d" % g.chain,36,141,25,GOLD,true,6)
		panel(33,150,124*g.chain_time/1.42,5,GOLD)
	status_strip()
	panel(1008,649,226,40)
	words("G",1026,675,16,GOLD)
	words(g.kit.NAMES[0][g.kit.selected[0]],1055,675,16,BLUE)
	words(g.kit.NAMES[1][g.kit.selected[1]],1151,675,15)
	if g.kit.selected[0]==0:
		panel(1017,683,204*g.kit.fuel,4,BLUE)
	var orb = g.charges
	panel(1009,576,225,65)
	draw_texture_rect_region(preload("res://art/cores.png"),Rect2(1022,578,60,60),g.kit.tile(orb.slot))
	words(orb.NAMES[orb.slot],1088,602,18,orb.TINT[orb.slot])
	words("F   THROW    C   NEXT" if orb.timer<=0 else "%.1f s" % orb.timer,1088,624,13)
	if orb.fade>0:
		words(orb.callout,34,358,24,GOLD,true,6)
	if g.team.callout>0:
		center("CROSSCUT   ×1.6",212,25,BLUE)
	var slot = g.slot
	var tint = g.kit.shot_color(slot)
	if not g.scene.melee:
		panel(289,502,102,38)
		words("X  %d/8" % (slot/5+1),309,527,17,tint)

	var loot = g.salvage
	var near_gun = loot.nearest(g)
	if near_gun and near_gun[2] is Vector2i:
		var gun = near_gun[2]
		panel(361,563,558,67)
		center("R / D-UP    "+loot.NAMES[gun.y]+" "+loot.title(g,gun.x)+"    replaces    "+loot.NAMES[loot.fitted[gun.x]],590,16,GOLD)
		center(loot.TRAITS[gun.y],615,17)
	elif near_gun:
		var id = g.team.BLADE if g.scene.melee else slot
		panel(390,563,500,67)
		center("R  /  D-UP     OPEN CACHE",590,19,GOLD)
		var reward = loot.title(g,id)+" +10% DMG" if loot.ranks[id]<loot.MAX_RANK else "BARRIER"
		center(reward+"    +1 HP    GRENADE READY",615,16)
	panel(23,550,340,31)
	if loot.counter>0:
		panel(26,577,290*loot.counter/1.25,5,BLUE)
	words("TAB / LS    "+("KITE   →   ROOK" if g.scene.melee else "ROOK   →   KITE"),42,572,17,BLUE)
	words("H   STATS",277,571,14,CREAM)
	panel(171,580,208,32)
	var active = g.team.BLADE if g.scene.melee else slot
	var variant = "KITE" if g.scene.melee else loot.NAMES[loot.fitted[slot]]
	var rank = "   +%d%%" % (loot.ranks[active]*10) if loot.ranks[active] else ""
	words(variant+rank,193,603,14,GOLD)
	if not g.scene.melee:
		g.kit.gem(self,g.kit.sockets[slot],Rect2(283,580,30,30))
		words("T  "+g.kit.MODS[g.kit.sockets[slot]],314,602,13,tint)
	panel(72,612,320,45,DARK)
	panel(71,646,320,40,DARK)
	panel(18,601,162,94,DARK)
	draw_texture_rect(preload("res://art/brass.webp"),Rect2(25,606,153,84),false)
	draw_set_transform(Vector2(104,649),-0.18)
	if g.scene.melee:
		draw_texture_rect(preload("res://art/katana.png"),Rect2(-81,-15,162,30),false)
	else:
		g.Rack.icon(self,slot,Rect2(-77,-39,154,78))
	draw_set_transform(Vector2.ZERO)
	words(loot.title(g,active),193,642,19 if loot.title(g,active).length()>9 else 25,BLUE if g.scene.melee else tint)
	if g.scene.melee:
		for i in 3:
			panel(182+i*64,652,57,25,BLUE if g.team.beat==i else Color("393842"))
			if g.team.recovery>0 and i==posmod(g.team.beat-1,3):
				panel(182+i*64,680,57*g.team.recovery/g.team.BEATS[i],3,BLUE)
			words(str(roundi(g.team.CUTS[i]*loot.power(active)*g.power)),197+i*64,671,17,DARK if g.team.beat==i else CREAM)
	for i in (0 if g.scene.melee else 5):
		var id = slot/5*5+i
		panel(176+i*41,652,35,25,tint if slot==id else Color("393842"))
		words(str(i+1),190+i*41,671,17,DARK if slot==id else CREAM)
		if loot.fitted[id]:
			panel(176+i*41,648,35,3,GOLD)
		if g.locks[id]>0:
			panel(176+i*41,680,35*minf(1,g.locks[id]/g.Rack.DATA[id][g.Rack.DELAY]),3,g.Rack.tint(id))
	if not g.defeated and (g.duel.active() or g.position2.x>g.finish-16):
		panel(410,22,457,62)
		center(g.boss_name,54,23,GOLD)
		if g.sector in [4,9] and g.canyon.seals:
			center("TAG OR SWAP   /   %d SEALS" % g.canyon.seals,117,21,BLUE)
		panel(427,64,419,10,Color("383444"))
		panel(427,64,419.0*g.boss.hp/g.boss.max,10,RED)
	elif g.banner_time>0 and (g.clock>1.6 or g.canyon):
		center(g.banner,124,32,GOLD)
	elif not near_gun and g.position2.x<8 and g.level==0 and g.clock>1.75:
		panel(402,636,476,44)
		words("X   SET      B   BULLET TIME      G   GEAR",437,665,19,GOLD)
	if g.mode==g.Mode.RUN:
		var area = g.canyon
		words("PORTAL   %02d / 10" % (g.sector+1),1088,138,15,CREAM,true,4)
		if area:
			if area.lane_enabled(g.position2.x):
				panel(1006,150,224,38)
				words("V    /    "+("BACK LANE" if area.lane else "FRONT LANE"),1028,176,17,BLUE)
			if area.index in [7,9] and area.hazard_clock>1.6 and g.position2.x<g.finish-18:
				var p = project(Vector2(area.warning_x,g.position2.y))
				draw_line(Vector2(p.x,0),Vector2(p.x,720),Color(1,0.12,0.065,0.56),8)
				words("!",p.x-9,p.y-160,36,RED,true,6)
		if not near_gun and g.clock>1.7 and g.clock<5.4 and g.position2.x>=8:
			panel(396,642,591,42,Color(0.06,0.05,0.12,0.86))
			words(("KITE   /   " if g.scene.melee else "ROOK   /   ")+(g.Canyon.GOALS[g.sector] if g.canyon else D.QUOTES[g.level]),411,669,15,CREAM,false)
		return
	if g.collapse>0.18:
		return
	draw_rect(Rect2(0,0,1280,720),Color(0.04,0.03,0.13,0.83))
	dispatch_hint()
	if g.mode==g.Mode.TRANSIT:
		center("DISTRICT CLEAR",240,68,GOLD)
		center(D.MESSAGES[g.level],291,21)
		center("CHOOSE A PERK",332,19,BLUE)
		for index in 3:
			var x = 145+index*330
			panel(x,353,305,129,DARK)
			panel(x,353,305,7,g.COLORS[index])
			words(["1   OVERDRIVE","2   QUICKSTEP","3   ARMOR"][index],x+28,415,26,g.COLORS[index])
			words(["+22% damage","28% faster dash recovery","+2 shield on spawn"][index],x+25,458,18,CREAM,false)
	else:
		var down = g.mode==g.Mode.DOWN
		center("ROUTE   %05d     /     %s     /     %02d OF 10" % [g.route_seed,g.ROUTES[g.level],g.sector+1],234,19,BLUE)
		center("RETURN TO SENDER" if down else "PAUSED",324,63,GOLD)
		center("SPACE   /   RETRY CHECKPOINT" if down and g.checkpoint else "SPACE   /   RETRY" if down else "SPACE   /   RESUME       Q   /   TITLE",397,26)
		center("ESC   /   TITLE" if down else "TAB   TAG      H   STATS      SHIFT   DASH      J   ATTACK      R   LOOT",472,18,BLUE)

func dispatch_hint():
	if game.feedback.update.notice:
		words(game.feedback.update.notice,915,705,15,GOLD,true,4)
