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

func _ready():
	for font in [heavy,regular]:
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 1.25 if font==heavy else 0.62
		font.variation_transform = Transform2D(Vector2(0.94,0.13),Vector2(0,1),Vector2.ZERO)

func _process(_dt):
	queue_redraw()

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
	return game.scene.camera.unproject_position(Vector3(p.x,p.y,0.28))

func splash(won):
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
	words("DELIVERED   /   %06d  PTS    %06.2f s" % [game.score,game.elapsed] if won else "One last delivery. Three hostile districts.",63,414,23,CREAM,false,4)
	panel(60,472,383,63,BLUE)
	words("RUN AGAIN" if won else "START RUN",88,515,32,DARK)
	words("[ SPACE ]",313,511,19,DARK)
	words("A D   MOVE      SPACE   DOUBLE JUMP      SHIFT   DASH",63,599,16,CREAM,false,3)
	words("J   AUTO AIM      LMB   AIM + FIRE      Q E  /  1–5   SWAP",63,631,16,CREAM,false,3)
	words("F11   FULLSCREEN      M   SOUND      ESC   MENU",63,663,15,BLUE,false,3)

func _draw():
	var g = game
	if g.mode in [g.Mode.TITLE,g.Mode.END]:
		splash(g.mode==g.Mode.END)
		return
	for f in g.effects:
		var ratio = f[3]/f[4]
		var a = project(f[0].lerp(f[1],1-ratio))
		var b = project(f[1])
		if f[5]<0:
			var width = -f[5]*(0.7+ratio*0.3)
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
		draw_texture_rect_region(preload("res://art/blast.png"),Rect2(point-Vector2.ONE*radius,Vector2.ONE*radius*2),Rect2((frame%4)*336,(frame/4)*378,336,378))
	for shot in g.shots:
		var p = project(shot[0])
		draw_line(p,p-shot[1]*3,RED,6,true)
		draw_circle(p,12,DARK)
		draw_circle(p,9,RED)
		draw_circle(p,4,CREAM)
	for enemy in g.foes:
		if enemy.hp<=0:
			continue
		var point = project(enemy.p)+Vector2(0,-71)
		if enemy.type!="wheel" and enemy.timer<0.38:
			words("!",point.x-6,point.y-9,28,RED,true,6)
		if enemy!=g.boss and enemy.hp<enemy.max:
			draw_rect(Rect2(point.x-27,point.y,54,8),DARK)
			draw_rect(Rect2(point.x-25,point.y+2,50.0*enemy.hp/enemy.max,4),RED)
	panel(38,26,302,43,DARK)
	panel(37,54,277,35,DARK)
	panel(48,72,112,30,DARK)
	draw_texture_rect(preload("res://art/portrait.png"),Rect2(10,0,124,119),false)
	var cells = 6+g.armor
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
	panel(981,19,259,56,DARK)
	words("0%d" % (g.level+1),1005,55,26,GOLD)
	words("/  "+g.ROUTES[g.level],1054,55,25)
	panel(996,64,222,5,Color("424054"))
	panel(996,64,222*g.position2.x/g.finish,5,BLUE)
	panel(1062,79,172,33,DARK)
	words("SCORE",1079,103,17,Color("d4ba91"))
	words("%06d" % g.score,1146,103,20)
	if g.chain>=2:
		words("SWAP  x%d" % g.chain,36,141,25,GOLD,true,6)
		panel(33,150,124*g.chain_time/1.42,5,GOLD)
	var slot = g.slot
	var tint = g.COLORS[slot]
	panel(72,612,248,45,DARK)
	panel(71,646,320,40,DARK)
	panel(18,601,162,94,DARK)
	panel(23,606,151,84,GOLD)
	for row in 13:
		for col in 24:
			draw_circle(Vector2(36+col*5.7-row*0.6,610+row*6),0.9,Color("c4841b"))
	draw_set_transform(Vector2(104,649),-0.18)
	draw_texture_rect_region(preload("res://art/blasters.png"),Rect2(-75,-28,150,56),g.scene.Skins.gun_region(slot))
	draw_set_transform(Vector2.ZERO)
	words(g.TITLES[slot],193,642,27,tint)
	for i in 5:
		panel(176+i*41,652,35,25,tint if slot==i else Color("393842"))
		words(str(i+1),190+i*41,671,17,DARK if slot==i else CREAM)
		if g.locks[i]>0:
			panel(176+i*41,680,35*g.locks[i]/g.DELAY[i],3,g.COLORS[i])
	if not g.defeated and g.position2.x>g.finish-16:
		panel(410,22,457,62)
		center(g.BOSSES[g.level],54,23,GOLD)
		panel(427,64,419,10,Color("383444"))
		panel(427,64,419.0*g.boss.hp/g.boss.max,10,RED)
	elif g.banner_time>0 and g.clock>1.6:
		center(g.banner,124,32,GOLD)
	elif g.position2.x<8 and g.level==0 and g.clock>1.75:
		panel(402,636,476,44)
		words("CHAIN GUN SWAPS FOR EXTRA DAMAGE",437,665,19,GOLD)
	if g.mode==g.Mode.RUN:
		return
	draw_rect(Rect2(0,0,1280,720),Color(0.04,0.03,0.13,0.83))
	if g.mode==g.Mode.TRANSIT:
		center("DISTRICT CLEAR",240,68,GOLD)
		center("Pick a perk for the next district",299,26)
		for index in 3:
			var x = 145+index*330
			panel(x,353,305,129,DARK)
			panel(x,353,305,7,g.COLORS[index])
			words(["1   OVERDRIVE","2   QUICKSTEP","3   ARMOR"][index],x+28,415,26,g.COLORS[index])
			words(["+22% damage","28% faster dash recovery","+2 shield on spawn"][index],x+25,458,18,CREAM,false)
	else:
		var down = g.mode==g.Mode.DOWN
		center("RETURN TO SENDER" if down else "PAUSED",324,63,GOLD)
		center("SPACE   /   RETRY CHECKPOINT" if down and g.checkpoint else "SPACE   /   RETRY" if down else "SPACE   /   RESUME",397,26)
		center("ESC   /   TITLE" if down else "A D   MOVE     SPACE   JUMP     SHIFT   DASH     J   FIRE     Q E   SWAP",472,18,BLUE)
