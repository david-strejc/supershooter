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
	TranslationServer.set_locale("en")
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
	ui.start_capture(voice)
	await create_timer(0.65).timeout
	ui.toggle_record()
	assert(ui.audio.size()>6000 and ui.audio.size()<=960000)
	print("Captured voice bytes ",ui.audio.size())
	await ui.submit()
	assert(ui.status.text.begins_with("Published"))
	ui.category.select(2)
	ui.alias_field.text = "Kite"
	game.score = 750
	await ui.submit()
	assert(ui.status.text=="Score submitted." and game.elapsed==time)
	assert(not ui.update.trusted({"version":3},ui.update.KEY,1))
	var dir = OS.get_environment("DISPATCH_DATA")
	var path = dir+"/game"
	var key = FileAccess.get_file_as_string(dir+"/test.pub")
	var release = JSON.parse_string(FileAccess.get_file_as_string(dir+"/release.json"))
	assert(not ui.update.trusted(release,key,12))
	assert(not ui.update.trusted(release,ui.update.KEY,1))
	var old = FileAccess.get_sha256(path)
	DirAccess.copy_absolute(path,path+".new")
	assert(not ui.update.install(path,release) and FileAccess.get_sha256(path)==old)
	await ui.update.sync_release(ui.SERVER,path,11,key)
	assert(FileAccess.get_sha256(path)==release.sha256 and FileAccess.get_sha256(path+".previous")==old)
	await ui.update.announce(ui.SERVER,12,key)
	assert(ui.update.page=="")
	await ui.update.announce(ui.SERVER,11,ui.update.KEY)
	assert(ui.update.page=="")
	await ui.update.announce(ui.SERVER,11,key)
	assert(ui.update.page==ui.SERVER+"/dead-letter" and ui.update.notice=="Build 12 is out · press U to download")
	print("Signed upgrade, rollback copy, invalid download and new-build notice checks passed")
	press(KEY_ESCAPE)
	assert(not paused and not ui.panel.visible)
	game.sound.silence()
	game.queue_free()
	await process_frame
	await process_frame
	quit()
