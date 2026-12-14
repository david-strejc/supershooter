extends SceneTree

func _initialize():
	call_deferred("run")

func press(key,ctrl=false):
	var e = InputEventKey.new()
	e.keycode = key
	e.pressed = true
	e.ctrl_pressed = ctrl
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func run():
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	press(KEY_ENTER)
	await physics_frame
	var ui = game.feedback
	press(KEY_B,true)
	var time = game.elapsed
	await process_frame
	assert(paused and ui.panel.visible)
	ui.message.text = "Lift issue"
	await ui.submit()
	assert(ui.status.text.begins_with("Published"))
	ui.category.select(1)
	var voice = AudioStreamWAV.new()
	voice.mix_rate = 16000
	voice.format = AudioStreamWAV.FORMAT_16_BITS
	var samples = PackedByteArray()
	samples.resize(32000)
	for i in 16000:
		samples.encode_s16(i*2,int(sin(i*0.1)*3000))
	voice.data = samples
	assert(ui.attach(voice))
	await ui.submit()
	assert(ui.status.text.begins_with("Published"))
	ui.category.select(2)
	ui.alias_field.text = "Kite"
	game.score = 750
	await ui.submit()
	assert(ui.status.text=="Score submitted." and game.elapsed==time)
	assert(not ui.update.trusted({"version":3},ui.update.KEY,1))
	press(KEY_ESCAPE)
	assert(not paused and not ui.panel.visible)
	game.sound.silence()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
