# Film the normal game with keyboard and stick input on either fork.
extends SceneTree

var game
var tick = -120
var jump = 0
var finished = 0
var sweep = "--sweep" in OS.get_cmdline_user_args()
var held = {}
var sweep_start = 0
var upper = "--lower" not in OS.get_cmdline_user_args()
var jumps = [17.6,26.4,33.5,42.4,52.4,63.4,75.4] if upper else [17.6,38.6,54.6,76.6]

func _initialize():
	if sweep:
		RenderingServer.render_loop_enabled = false
	jumps.append_array([92.6,108.6,138.6,212.6,227.6])
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	physics_frame.connect(play)

func key(code, down):
	if held.get(code,false)==down:
		return
	held[code] = down
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tap(code):
	key(code,true)
	key(code,false)

func play():
	tick += 1
	if sweep:
		if tick==1472 or tick==1612:
			RenderingServer.render_loop_enabled = tick==1472
		if tick==1556:
			sweep_start = Time.get_ticks_msec()
		if tick==1560:
			var cost = Time.get_ticks_msec()-sweep_start
			print("Grazing frame on CI renderer: ",cost,"ms")
			if cost>5000:
				push_error("Grazing deck frame stalled")
				quit(1)
				return
	if tick%240==0 or (tick>=1512 and tick<=1584 and tick%4==0):
		print("Stage progress ",tick/120,"s at ",game.position2)
	if tick<0:
		return
	if tick==0:
		tap(KEY_ENTER)
		key(KEY_J,true)
	if game.mode!=game.Mode.RUN or game.sector>0:
		if finished==0:
			print("End mode ",game.mode," HP ",game.health," score ",game.score," seconds ",game.elapsed)
			print("Next sector ",game.sector)
		finished += 1
		if finished==120:
			game.set_physics_process(false)
			game.sound.silence()
			RenderingServer.render_loop_enabled = true
		if finished>168:
			var passed = game.sector==1
			physics_frame.disconnect(play)
			game.queue_free()
			await process_frame
			await process_frame
			quit(0 if passed else 1)
		return
	if tick>6000:
		push_error("Route timeout at "+str(game.position2))
		quit(1)
		return
	var x = game.position2.x
	var mesa = game.scene.mesa
	var arena = x>=game.finish-13 and not game.defeated
	key(KEY_D,not arena and not (mesa.rising and mesa.lift<8 and x>=(103.75 if upper else 106.3)))
	var cadence = 24 if upper else 28
	if tick%cadence==0:
		tap(KEY_1+(tick/cadence)%5)
	preload("pilot.gd").aim(game)
	if not upper and jump in [2,3] and game.grounded and game.dash_lock<=0:
		var deck = game.platforms[jump]
		if x>deck.x+1.4 and x<deck.y-7:
			tap(KEY_SHIFT)
	if game.speed.y<0:
		key(KEY_SPACE,false)
	if game.grounded:
		if jump<jumps.size() and x>=jumps[jump]:
			key(KEY_SPACE,true)
			jump += 1
		elif game.duel.active() and game.duel.remaining<0.44:
			key(KEY_SPACE,true)
		elif arena and not game.duel.active() and game.boss.timer>0 and game.boss.timer<0.24:
			key(KEY_SPACE,true)
		elif mesa.aboard and mesa.train<53:
			for gate in mesa.alarms:
				var gap = gate.position.x-x
				if gap>1.5 and gap<3:
					key(KEY_SPACE,true)
