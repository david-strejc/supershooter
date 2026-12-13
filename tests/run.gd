extends SceneTree

var game
var failed = false

func _initialize():
	call_deferred("run")

func check(condition, message):
	if not condition:
		failed = true
		push_error(message)

func capture(title):
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	check(image.save_png("res://build/"+title+".png")==OK,"Save "+title)
	if title=="mesa":
		# A foreground canvas once covered every mesh while leaving the HUD intact.
		var scarf = 0
		var rail = 0
		for x in range(310,445):
			for y in range(352,497):
				var color = image.get_pixel(x,y)
				if color.g>0.64 and color.b>0.68 and color.r<0.44:
					scarf += 1
		for x in range(320,901):
			for y in range(530,558):
				var color = image.get_pixel(x,y)
				if color.r>0.85 and color.g>0.48 and color.b<0.32:
					rail += 1
		check(scarf>50 and rail>600,"Missing courier or platform")

func key(code,pressed=true):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code):
	key(code)
	key(code,false)

func ticks(count):
	for i in count:
		game._physics_process(1.0/120.0)

func handling():
	key(KEY_D)
	ticks(14)
	check(game.speed.x>9,"Accelerate within 117ms")
	tap(KEY_SHIFT)
	ticks(6)
	check(game.speed.x>=23 and game.immune>0,"Invulnerable dash")
	key(KEY_SPACE)
	ticks(4)
	check(game.dash<=0 and game.speed.y>12,"Jump cancels dash")
	ticks(39)
	tap(KEY_SPACE)
	ticks(2)
	check(not game.double_jump and game.speed.y>11,"Double jump")
	tap(KEY_SPACE)
	ticks(12)
	check(game.jump_buffer>0,"Third jump blocked")
	key(KEY_D,false)
	tap(KEY_ESCAPE)
	var frozen = game.position2
	ticks(60)
	check(game.position2==frozen,"Pause")
	tap(KEY_ESCAPE)
	for i in 6:
		game.immune = 0
		game.hurt()
	check(game.mode==game.Mode.DOWN,"Health depleted")
	tap(KEY_R)
	check(game.health==6 and game.position2.x==2,"Fresh retry")

func campaign():
	for level in 3:
		key(KEY_D)
		key(KEY_J)
		var visited = false
		var captured = false
		var next_gap = 0
		var high_chain = 0
		for i in 4000:
			if game.mode!=game.Mode.RUN:
				break
			if i%28==0:
				tap(KEY_1+(i/28)%5)
			if next_gap<game.BASES[level]-1:
				var edge = game.platforms[next_gap].y
				if game.position2.x>=edge-1 and game.grounded:
					key(KEY_SPACE)
					next_gap += 1
			if game.speed.y<0:
				key(KEY_SPACE,false)
			if game.position2.x>=game.finish-10 and not game.defeated:
				key(KEY_D,false)
				if not captured and game.boss.hp < game.boss.max*0.78:
					await capture("boss"+str(level))
					captured = true
			if game.defeated:
				key(KEY_D)
			if game.checkpoint and not visited:
				visited = true
				await capture("district"+str(level))
			ticks(1)
			high_chain = maxi(high_chain,game.chain)
		key(KEY_SPACE,false)
		key(KEY_D,false)
		key(KEY_J,false)
		print("Route ",level," X ",game.position2.x," HP ",game.health," boss ",game.boss.hp," chain ",high_chain," time ",game.elapsed)
		check(visited and high_chain>=3,"Checkpoint and weapon combo")
		check(game.defeated and game.mode==(game.Mode.TRANSIT if level<2 else game.Mode.END),"Route "+str(level)+" complete")
		if failed:
			return
		if level==0:
			await capture("perks")
			tap(KEY_1)
			check(game.power>1.2,"Damage perk")
		elif level==1:
			tap(KEY_2)
			check(game.dash_delay<0.4,"Mobility perk")
	await capture("ending")

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await capture("title")
	tap(KEY_ENTER)
	await capture("mesa")
	key(KEY_J)
	key(KEY_D)
	for i in 24:
		await physics_frame
	await capture("combat")
	key(KEY_J,false)
	key(KEY_D,false)
	check(game.position2.x>3 and game.foes.any(func(e): return e.hp<e.max),"Live movement and damage")
	game.set_physics_process(false)
	game.start_level(false)
	handling()
	await campaign()
	if not failed:
		tap(KEY_SPACE)
		check(game.mode==game.Mode.RUN and game.level==0 and game.score==0,"Replay")
	quit(1 if failed else 0)
