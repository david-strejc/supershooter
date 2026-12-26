extends Control

const DARK = Color("10252b")
const HUD = Color("0d202bcc")
const MUTED = Color("bfd2d0")
const TRACK = Color("ffffff38")
const SEA = Color("89dfc4")
const INK = Color("152f36")
const SLATE = Color("53666e")
const LINE = Color("cddad7")
const GREEN = Color("14624b")
const HONEY = Color("92491a")
const MINT = Color("dcf3e8")
const WARM = Color("fff0d9")
const PAPER = Color("fffffcf7")
const BADGES = preload("res://art/perks.webp")
const WIDE = 9999.0
# Width of the headline column left of the painted figures.
const HEAD = 470
var styles = {}
var cards = []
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
		font.variation_embolden = 1.08 if font==heavy else 0.18
		font.variation_transform = Transform2D(Vector2(0.96,0.0),Vector2(0,1),Vector2.ZERO)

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

# Text arrives in English and is translated here, so names stay usable as keys.
# It shrinks to the given width and to the card it stands on.
func words(s,x,y,px,col = CREAM,bold = true,edge = 0,width = WIDE):
	s = tr(s)
	var font = heavy if bold else regular
	write(s,x,y,fit(s,font,px,minf(width,room(x,y))),col,font,edge)

func center(s,y,px,col = CREAM,x = 640,edge = 6):
	s = tr(s)
	px = fit(s,heavy,px,minf(760,2*room(x,y)))
	write(s,x-heavy.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x/2,y,px,col,heavy,edge)

func write(s,x,y,px,col,font,edge):
	if edge:
		draw_string_outline(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,edge,DARK)
	draw_string(font,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,-1,px,col)

func fit(s,font,px,width):
	var size = font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	return px if size<=width else maxi(1,int(px*width/size))

# Space from x to the right edge of the topmost card under a point.
func room(x,y):
	for i in range(cards.size()-1,-1,-1):
		if cards[i].has_point(Vector2(x,y)):
			return cards[i].end.x-8-x
	return WIDE

func project(p):
	return game.scene.camera.unproject_position(game.scene.world(p)+Vector3(0,0,0.28))

# Pale enamel, hairline borders and a single accent for status.
func card(rect,tint=PAPER,radius=12,raised=true):
	cards.append(rect)
	var key = [tint,radius,raised]
	if not styles.has(key):
		var style = StyleBoxFlat.new()
		style.bg_color = tint
		style.set_corner_radius_all(radius)
		if raised:
			style.set_border_width_all(1)
			style.border_color = LINE
			style.shadow_color = Color("10272838")
			style.shadow_size = 8
			style.shadow_offset = Vector2(0,4)
		styles[key] = style
	draw_style_box(styles[key],rect)

func status(text,x,y,w,amber=false):
	var tint = HONEY if amber else GREEN
	card(Rect2(x,y,w,28),WARM if amber else MINT,14,false)
	draw_circle(Vector2(x+15,y+14),4,Color("ed982b") if amber else Color("21a465"))
	words(text,x+27,y+19,14,tint)

func badge(index,rect):
	draw_texture_rect_region(BADGES,rect,Rect2(index%2*512,index/2*512,512,512))

func poster(texture):
	draw_texture_rect(texture,Rect2(0,0,1280,720),false)
	var time = Time.get_ticks_msec()*0.001
	for i in 32:
		var x = 484+fposmod(i*257+time*11,803)
		var y = fposmod(i*157-time*(7+i%13),720)
		draw_circle(Vector2(x,y),1.0+i%3,Color(1.0,0.91,0.56,0.32+0.27*sin(i+time*1.6)))

func masthead(title):
	badge(3,Rect2(47,30,80,80))
	words("SUPERSHOOTER",139,65,21,INK)
	words(title,140,89,14,GREEN)
	draw_line(Vector2(62,115),Vector2(485,115),Color("8b9b8e"),1)

func action(label):
	var bounds = Rect2(61,464,411,65)
	card(bounds,Color("0c493c") if bounds.has_point(get_local_mouse_position()) else GREEN,12,false)
	words(label,86,506,26,Color.WHITE,true,0,256)
	card(Rect2(354,480,96,33),MINT,7,false)
	center("SPACE",503,17,GREEN,402,0)

func splash(won):
	poster(ARRIVAL if won else COVER)
	masthead("HIGH LINE   /   PROOF OF DELIVERY" if won else "HIGH LINE   /   POSTAL SERVICE")
	words("SIGNED" if won else "DEAD",52,241,99 if won else 119,INK,true,0,HEAD)
	words("& SEALED" if won else "LETTER",55,342,80 if won else 100,GREEN,true,0,HEAD)
	if won:
		status("DELIVERED",62,371,130)
		words(tr("%06d PTS     %.2f s") % [game.score,game.elapsed],206,392,19,INK)
		words(D.MESSAGES[2],63,431,18,INK,false,0,HEAD)
	else:
		words("Two couriers. One letter. Eight lost towns.",63,400,20,INK,false,0,HEAD)
	action("RUN AGAIN" if won else "START RUN")
	card(Rect2(61,553,447,126),PAPER,12,false)
	controls([["A / D    Move","LMB     Aim & fire","H          Arsenal"],
		["Space   Jump","RMB   Slow time","G          Field kit"],
		["Shift   Dash","Tab     Swap","I          Archive"]])

# Columns take the width of their longest entry and share one text size.
func controls(columns):
	var widths = columns.map(func(column): return column.map(func(s): return heavy.get_string_size(tr(s),HORIZONTAL_ALIGNMENT_LEFT,-1,16).x).max())
	var total = widths[0]+widths[1]+widths[2]
	var scale = minf(1,384/total)
	var x = 80
	for c in 3:
		for i in 3:
			words(columns[c][i],x,585+i*35,int(16*scale),SLATE if c else INK)
		x += widths[c]*scale+(412-total*scale)/2

const D = preload("dispatch.gd")

func paragraph(content, y, width = 614):
	content = tr(content)
	var font = ThemeDB.fallback_font
	var px = 22
	while font.get_multiline_string_size(content,HORIZONTAL_ALIGNMENT_LEFT,width,px).y>590-y:
		px -= 1
	draw_multiline_string(font,Vector2(70,y),content,HORIZONTAL_ALIGNMENT_LEFT,width,px,-1,INK)

func archive():
	poster(preload("res://art/depot.jpg"))
	card(Rect2(33,34,690,652))
	badge(3,Rect2(54,48,82,82))
	var index = game.page
	var entry
	var section
	if index<D.RECORDS.size():
		entry = D.RECORDS[index]
		section = "THE HIGH LINE   /   DISPATCHES"
	elif index<D.RECORDS.size()+D.LETTERS.size():
		var i = index-D.RECORDS.size()
		entry = D.LETTERS[i] if game.letters.has(i) else ["MISSING LETTER",tr("Check the upper path in %s, near route marker %d. Look for a cream envelope with a red wax seal.") % [tr(game.ROUTES[i/2]),D.FRAGMENTS[i/2][i%2]]]
		section = tr("RECOVERED MAIL   /   %d OF 6") % game.letters.size()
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
		card(Rect2(792,153,370,370))
		draw_texture_rect_region(sheet,Rect2(812,173,330,330),crop)
	elif index==D.RECORDS.size()+D.LETTERS.size()+D.BOOK.size():
		section = "FIELD GUIDE   /   SUPPLIES"
		entry = ["POWER CELLS",""]
		for effect in D.POWER:
			entry[1] += tr(effect)+"   "+tr(D.EFFECTS[effect])+"\n"
		entry[1] += "\n"+tr("Every cell removes all negative effects. Medical bags restore two health cells.")
		card(Rect2(772,121,388,388))
		draw_texture_rect(preload("res://art/loot.png"),Rect2(786,135,360,360),false)
	elif index==D.RECORDS.size()+D.LETTERS.size()+D.BOOK.size()+1:
		section = "FIELD GUIDE   /   GRENADES"
		entry = ["PRIME AND FINISH","C selects a grenade. F throws it while you keep firing. You have 3.2 seconds to finish the combo.\n\nRime + Buckshot shatters frozen targets. Arc + Volt conducts further. Cinder + Zipline ignites burning foes. Gravity + Comet draws enemies together for an implosion. Shatter and Implosion return a second of cooldown."]
		card(Rect2(772,121,388,388))
		draw_texture_rect(preload("res://art/cores.png"),Rect2(786,135,360,360),false)
	else:
		section = "FIELD GUIDE   /   COMBAT"
		entry = ["SWAP CHAINS","Recover modified guns with R or D-pad up. Each replaces its matching model for this run. Perfect dash primes your next volley for 1.25 seconds.\n\nH opens the arsenal. T cycles elements on each gun. Hold the right mouse button for bullet time. Katana kills drop hearts and shields.\n\nHit with a different gun within 1.42 seconds. Each switch adds 18% damage and returns 0.14 seconds of dash recovery, up to chain five."]
	words(section,146,101,21,GREEN)
	draw_line(Vector2(65,145),Vector2(686,145),LINE,1)
	words(entry[0],66,210,35,INK)
	paragraph(entry[1],269)
	draw_line(Vector2(65,584),Vector2(686,584),LINE,1)
	words("%02d   /   %02d" % [index+1,D.RECORDS.size()+D.LETTERS.size()+D.BOOK.size()+3],70,640,20,GREEN)
	words("A / D    TURN PAGE            I    CLOSE ARCHIVE",245,638,17,SLATE)

func meter(x,y,w,h,fill,tint):
	draw_rect(Rect2(x,y,w,h),TRACK)
	draw_rect(Rect2(x,y,w*clampf(fill,0,1),h),tint)

func status_strip():
	var y = 121 if game.chain>=2 else 88
	for id in game.effects_active:
		card(Rect2(18,y,154,24),HUD,6,false)
		words(id,27,y+17,13,D.TINT[id],true,0,94)
		words("%.1fs" % game.effects_active[id],125,y+17,13,CREAM,false)
		y += 28

func atmosphere():
	var t = game.clock
	var distance = game.scene.focus.x
	var storm = game.level==2
	if game.sector==3:
		var edge = project(Vector2(game.canyon.storm_edge,game.position2.y)).x
		draw_rect(Rect2(0,0,maxf(0,edge),720),Color(0.52,0.14,0.035,0.76))
		for i in 32:
			draw_circle(Vector2(edge+17*sin(i*8+t*4),i*24),39,Color(1,0.48,0.09,0.34))
		words(tr("FRONT   %02d m") % maxi(0,int(game.position2.x-game.canyon.storm_edge)),1052,175,19,GOLD,true,5)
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
	cards.clear()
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
	if g.mode!=g.Mode.RUN and g.collapse<=0.18:
		intermission(g)
		dispatch_hint()
		return
	atmosphere()
	if g.show_rate and rate_label!="":
		card(Rect2(1032,604,230,30),HUD,6,false)
		words(rate_label,1046,625,15,MUTED)
	if g.arsenal.slow:
		draw_rect(Rect2(0,0,1280,720),Color(0.19,0.07,0.42,0.14))
		for i in 36:
			var ray = Vector2.from_angle(i*TAU/36)*Vector2(661,380)
			draw_line(Vector2(640,360)+ray,Vector2(640,360)+ray*(0.85+0.06*sin(g.clock*10+i)),Color(0.74,0.56,1,0.17),1.5,true)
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
			words(str(enemy.total),number.x,number.y,19 if enemy.total>=70 else 15,Color(enemy.tint,1-smoothstep(0.25,0.44,age)),true,4)
		if enemy.hp<=0 or absf(enemy.p.x-g.position2.x)>19:
			continue
		if enemy==g.boss and g.duel.active():
			continue
		var point = project(enemy.p)+Vector2(0,-71)
		if enemy.type in ["bulwark","kestrel"]:
			var needs_blade = enemy.type=="bulwark"
			var color = BLUE if needs_blade else GOLD
			panel(point.x-36,point.y-47,66,21,DARK)
			words("BLADE" if needs_blade else "GUN",point.x-25,point.y-31,14,color,true,0,48)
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
	if g.mode!=g.Mode.RUN:
		return
	card(Rect2(18,16,243,64),HUD,10,false)
	var portrait = Rect2(21,18,60,60)
	if g.scene.melee:
		draw_texture_rect(preload("res://art/portrait.png"),portrait,false)
	else:
		draw_texture_rect_region(g.scene.Skins.ROOK,portrait,Rect2(0,1024,1024,1024))
	var cells = g.max_hp()
	var step = 164.0/cells
	for i in cells:
		var color = Color("ff796a") if i<6 else GOLD
		draw_rect(Rect2(86+i*step,28,step-2,9),color if g.health>i else TRACK)
	for i in g.shield:
		draw_texture_rect_region(g.Rack.ORBS,Rect2(22+i*18,57,20,20),g.kit.tile(1))
	words("DASH",86,54,11,MUTED,true,0,52)
	meter(140,47,108,4,1-g.dash_lock/g.dash_delay,SEA)
	words("RMB",86,70,11,MUTED,true,0,52)
	meter(140,63,108,4,g.arsenal.focus,BLUE if g.arsenal.slow else Color("c4abe2"))
	if g.kit.selected[0]==0 and g.kit.fuel<1:
		meter(30,81,218,3,g.kit.fuel,GOLD)
	card(Rect2(1055,16,207,55),HUD,9,false)
	words(g.Canyon.TITLES[g.sector] if g.canyon else g.ROUTES[g.level],1069,38,15,CREAM,true,0,120)
	words("%02d / 10" % (g.sector+1),1195,38,13,MUTED)
	meter(1069,53,93,3,(g.sector+g.position2.x/g.finish)/10,SEA)
	words("%06d" % g.score,1183,61,15,MUTED,false)
	if g.postage.active>=0:
		g.postage.icon(self,g.postage.active,268,18,32)
		if g.postage.rally>0:
			meter(268,50,32,3,g.postage.rally/2,RED)
	if g.chain>=2:
		card(Rect2(18,88,102,25),HUD,6,false)
		words(tr("SWAP  ×%d") % g.chain,30,105,14,GOLD)
		meter(25,111,88,2,g.chain_time/1.42,GOLD)
	status_strip()
	var orb = g.charges
	card(Rect2(1111,648,151,54),HUD,9,false)
	draw_texture_rect_region(preload("res://art/cores.png"),Rect2(1116,651,48,48),g.kit.tile(orb.slot))
	words(orb.NAMES[orb.slot],1170,670,15,CREAM)
	words("F   /   C" if orb.timer<=0 else "%.1f s" % orb.timer,1170,690,13,SEA,false)
	if orb.fade>0:
		words(orb.callout,22,316,18,GOLD,true,4)
	if g.team.callout>0:
		center("CROSSCUT   ×1.6",148,19,BLUE)
	var slot = g.slot
	var loot = g.salvage
	var near_gun = loot.nearest(g)
	if near_gun and near_gun[2] is Vector2i:
		var gun = near_gun[2]
		card(Rect2(376,637,528,60),HUD,8,false)
		center(tr("R / D-UP    %s %s    replaces    %s") % [tr(loot.NAMES[gun.y]),tr(loot.title(g,gun.x)),tr(loot.NAMES[loot.fitted[gun.x]])],661,15,GOLD)
		center(loot.TRAITS[gun.y],683,15)
	elif near_gun:
		var id = g.team.BLADE if g.scene.melee else slot
		card(Rect2(390,637,500,60),HUD,8,false)
		center("R  /  D-UP     OPEN CACHE",661,16,GOLD)
		var reward = tr("%s +10%% DMG") % tr(loot.title(g,id)) if loot.ranks[id]<loot.MAX_RANK else tr("BARRIER")
		center(tr("%s    +1 HP    GRENADE READY") % reward,683,15)
	card(Rect2(18,637,251,65),HUD,10,false)
	var active = g.team.BLADE if g.scene.melee else slot
	if g.scene.melee:
		draw_texture_rect(preload("res://art/katana.png"),Rect2(28,655,77,16),false)
	else:
		g.Rack.icon(self,slot,Rect2(25,641,84,42))
	words(loot.title(g,active),115,660,15,CREAM)
	if not g.scene.melee:
		var socket = g.kit.sockets[slot]
		g.kit.gem(self,socket,Rect2(112,664,20,20))
		words(g.kit.MODS[socket],136 if socket!=g.kit.NATIVE else 115,679,12,MUTED,false,0,80)
		words("%d / 8" % (slot/5+1),219,679,12,MUTED,false)
	else:
		words(tr("CUT   %d / 3") % (g.team.beat+1),115,679,12,MUTED,false)
	if loot.counter>0:
		meter(29,637,229,3,loot.counter/1.25,GOLD)
	for i in (3 if g.scene.melee else 5):
		var id = slot/5*5+i
		var selected = g.team.beat==i if g.scene.melee else slot==id
		var w = 77 if g.scene.melee else 46
		var x = 30+i*w
		var ready = 1.0
		if g.scene.melee:
			if i==posmod(g.team.beat-1,3):
				ready -= g.team.recovery/g.team.BEATS[i]
		else:
			ready -= g.locks[id]/g.Rack.DATA[id][g.Rack.DELAY]
		meter(x,688,w-5,4,ready,SEA if selected else Color("9bb2b288"))
	if not g.defeated and (g.duel.active() or g.position2.x>g.finish-16):
		card(Rect2(410,22,457,62),DARK,12,false)
		center(g.boss_name,54,23,GOLD)
		if g.sector in [4,9] and g.canyon.seals:
			center(tr("TAG OR SWAP   /   %d SEALS") % g.canyon.seals,117,21,BLUE)
		panel(427,64,419,10,Color("383444"))
		panel(427,64,419.0*g.boss.hp/g.boss.max,10,RED)
	elif g.banner_time>0 and (g.clock>1.6 or g.canyon):
		center(g.banner,75,20,CREAM)
	var area = g.canyon
	if area:
		if area.lane_enabled(g.position2.x):
			card(Rect2(1102,78,160,29),HUD,7,false)
			words("V    /    BACK LANE" if area.lane else "V    /    FRONT LANE",1116,98,14,SEA)
		if area.index in [7,9] and area.hazard_clock>1.6 and g.position2.x<g.finish-18:
			var p = project(Vector2(area.warning_x,g.position2.y))
			draw_line(Vector2(p.x,0),Vector2(p.x,720),Color(1,0.12,0.065,0.56),8)
			words("!",p.x-9,p.y-160,36,RED,true,6)
	if not near_gun and g.clock>1.7 and g.clock<4.2 and g.position2.x>=8:
		card(Rect2(345,666,590,34),HUD,8,false)
		words(("KITE   /   " if g.scene.melee else "ROOK   /   ")+tr(g.Canyon.GOALS[g.sector] if g.canyon else D.QUOTES[g.level]),362,689,14,CREAM,false)

func intermission(g):
	if g.mode==g.Mode.TRANSIT:
		poster(preload("res://art/crossing.webp"))
		card(Rect2(120,286,1040,325))
		status("DISTRICT CLEAR",159,314,178)
		words(D.MESSAGES[g.level],368,335,19,SLATE,false)
		words("CHOOSE A PERK",158,391,37,INK)
		var pointer = get_local_mouse_position()
		var selection = clampi(int((pointer.x-145)/330),0,2) if pointer.y>=410 and pointer.y<=570 else 0
		for index in 3:
			var x = 145+index*330
			card(Rect2(x,410,305,160),MINT if index==selection else Color("eef2f1"),10,false)
			badge(index,Rect2(x+8,416,107,107))
			words("0%d" % (index+1),x+120,459,17,HONEY)
			words(["OVERDRIVE","QUICKSTEP","ARMOR"][index],x+120,493,23,GREEN)
			words(["+22% damage","28% faster dash recovery","+2 shield on spawn"][index],x+23,547,18,INK,false)
		return
	var down = g.mode==g.Mode.DOWN
	poster(preload("res://art/return.webp") if down else preload("res://art/pause.webp"))
	masthead(tr("ROUTE   %05d     /     %s") % [g.route_seed,tr(g.ROUTES[g.level])])
	status("DELIVERY FAILED" if down else "ON HOLD",61,161,182 if down else 126,down)
	words("RETURN TO" if down else "PAUSED",54,276,66 if down else 85,INK,true,0,HEAD)
	if down:
		words("SENDER",53,357,81,HONEY,true,0,HEAD)
	words(tr("SECTOR   %02d / 10       •       %06d  PTS") % [g.sector+1,g.score],62,411,19,INK,true,0,HEAD)
	action(("RETRY CHECKPOINT" if g.checkpoint else "RETRY") if down else "RESUME")
	card(Rect2(61,549,411,51 if down else 132),PAPER,10,false)
	words("ESC    Back to title" if down else "Q    Back to title",80,582,18,INK)
	if not down:
		words("RMB   Bullet time      Shift   Dash      J   Attack",80,610,15,SLATE)
		words("Tab   Swap     H   Arsenal     X   Set     T   Mod",80,638,15,SLATE)
		words("G   %s   /   %s" % [tr(g.kit.NAMES[0][g.kit.selected[0]]),tr(g.kit.NAMES[1][g.kit.selected[1]])],80,666,15,GREEN)

func dispatch_hint():
	if game.feedback.update.notice:
		words(game.feedback.update.notice,915,705,15,GOLD,true,4,350)
