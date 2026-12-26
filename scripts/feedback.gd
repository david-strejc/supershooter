extends CanvasLayer

const UI = preload("overlay.gd")

# Public board and release server; DISPATCH_SERVER points tests at a local dispatch server.
var SERVER = OS.get_environment("DISPATCH_SERVER") if OS.has_environment("DISPATCH_SERVER") else "https://cartridgecode.com"
var game
var panel = ColorRect.new()
var shortcut = Button.new()
var language = preload("language.gd").new()
var box = VBoxContainer.new()
var category = OptionButton.new()
var message = TextEdit.new()
var alias_field = LineEdit.new()
var status = Label.new()
var request = HTTPRequest.new()
var record
var remove
var send
var cancel
var update = preload("updates.gd").new()
var audio = PackedByteArray()
var microphone = AudioStreamPlayer.new()
var capture = AudioEffectRecord.new()
var started = 0
var pending = false
var previous_pause = false

func button(title, action):
	var control = Button.new()
	control.text = title
	control.custom_minimum_size.y = 42
	control.pressed.connect(action)
	box.add_child(control)
	return control

func style(control):
	var primary = control==send
	var frame = StyleBoxFlat.new()
	frame.bg_color = UI.GREEN if primary else Color("f5f8f6")
	frame.set_corner_radius_all(8)
	frame.set_border_width_all(1)
	frame.border_color = UI.GREEN if primary else UI.LINE
	frame.content_margin_left = 14
	frame.content_margin_right = 14
	frame.content_margin_top = 9
	frame.content_margin_bottom = 9
	control.add_theme_stylebox_override("normal",frame)
	var focus = frame.duplicate()
	focus.border_color = UI.GREEN
	focus.bg_color = Color("0d493b") if primary else UI.MINT
	for state in ["hover","pressed","focus"]:
		control.add_theme_stylebox_override(state,focus)
	for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:
		control.add_theme_color_override(key,Color.WHITE if primary else UI.INK)
	control.add_theme_color_override("font_placeholder_color",UI.SLATE)
	control.add_theme_color_override("caret_color",UI.GREEN)

func _ready():
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(shortcut)
	shortcut.text = "Ctrl + B    /    Feedback & scores"
	shortcut.position = Vector2(953,640)
	shortcut.pressed.connect(open)
	add_child(language)
	language.position = Vector2(953,588)
	for control in [shortcut,language]:
		control.size = Vector2(291,43)
		control.focus_mode = Control.FOCUS_NONE
		# Longer languages widen the button away from the screen edge.
		control.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.color = UI.PAPER
	var backdrop = TextureRect.new()
	backdrop.texture = preload("res://art/depot.jpg")
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.add_child(backdrop)
	var surface = Panel.new()
	var frame = StyleBoxFlat.new()
	frame.bg_color = UI.PAPER
	frame.set_corner_radius_all(14)
	frame.shadow_size = 8
	frame.shadow_color = Color("10272838")
	surface.add_theme_stylebox_override("panel",frame)
	surface.position = Vector2(32,32)
	surface.size = Vector2(672,656)
	panel.add_child(surface)
	panel.add_child(box)
	box.position = Vector2(63,73)
	box.size.x = 610
	box.add_theme_constant_override("separation",10)
	var title = Label.new()
	title.text = "DISPATCH   /   PUBLIC BOARD"
	title.add_theme_color_override("font_color",UI.INK)
	title.add_theme_font_size_override("font_size",32)
	box.add_child(title)
	for item in ["Report a bug","Request a feature","Share score"]:
		category.add_item(item)
	category.custom_minimum_size.y = 44
	category.item_selected.connect(select)
	box.add_child(category)
	message.placeholder_text = "Describe what happened or what you would change…"
	message.custom_minimum_size.y = 142
	message.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	box.add_child(message)
	alias_field.placeholder_text = "Public courier name"
	alias_field.max_length = 20
	alias_field.custom_minimum_size.y = 44
	box.add_child(alias_field)
	record = button("Record voice · 30 s, transcribed",toggle_record)
	remove = button("Remove recording",discard)
	var notice = Label.new()
	notice.add_theme_color_override("font_color",UI.SLATE)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.text = "Text, voice transcripts and scores are public. Recordings are not kept."
	box.add_child(notice)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size.y = 48
	status.add_theme_color_override("font_color",UI.GREEN)
	box.add_child(status)
	send = button("Publish",submit)
	cancel = button("Back   /   Esc",close)
	for control in [category,message,alias_field,record,remove,send,cancel,shortcut,language]:
		style(control)
	add_child(request)
	request.timeout = 20
	request.max_redirects = 0
	request.body_size_limit = 4096
	add_child(microphone)
	add_child(update)
	panel.hide()
	update.check(SERVER)

func open():
	game.shooting = false
	game.jump_buffer = 0
	game.dodge_buffer = 0
	previous_pause = get_tree().paused
	get_tree().paused = true
	panel.show()
	category.select(0)
	select(0)
	message.grab_focus()

func close():
	if pending:
		return
	if started:
		toggle_record()
	discard()
	message.clear()
	panel.hide()
	get_tree().paused = previous_pause

func _input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_B and event.ctrl_pressed:
			if not panel.visible:
				open()
			get_viewport().set_input_as_handled()
		elif event.keycode==KEY_U and update.page and not panel.visible and game.mode!=game.Mode.RUN:
			OS.shell_open(update.page)
			get_viewport().set_input_as_handled()
		elif panel.visible and event.keycode==KEY_ESCAPE:
			close()
			get_viewport().set_input_as_handled()

func select(index):
	var score = index==2
	message.visible = not score
	record.visible = not score
	remove.visible = not score and not audio.is_empty()
	alias_field.visible = score
	status.text = (tr("Run score   %d") % game.score if game.score>0 else "Earn points before sharing a score.") if score else "Type a message, record voice, or both."
	send.disabled = score and game.score<=0

func discard():
	audio.clear()
	remove.hide()
	status.text = ""

func _process(_delta):
	var collapsing = game.mode==game.Mode.DOWN and game.collapse>0.18
	shortcut.visible = not panel.visible and game.mode!=game.Mode.RUN and not collapsing and not game.archive and not game.kit.active
	language.visible = shortcut.visible and game.mode in [game.Mode.TITLE,game.Mode.PAUSE]
	if started:
		var left = 30-int((Time.get_ticks_msec()-started)/1000)
		status.text = tr("Recording · %d s left") % left
		if left<=0:
			toggle_record()

func start_capture(stream):
	discard()
	if microphone.stream==null:
		AudioServer.add_bus()
		var bus = AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"Voice")
		AudioServer.set_bus_mute(bus,true)
		AudioServer.add_bus_effect(bus,capture)
		microphone.bus = "Voice"
		capture.format = AudioStreamWAV.FORMAT_16_BITS
	microphone.stream = stream
	started = Time.get_ticks_msec()
	category.disabled = true
	send.disabled = true
	record.text = "Stop recording"
	microphone.play()
	capture.set_recording_active(true)

func toggle_record():
	if not started:
		start_capture(AudioStreamMicrophone.new())
		return
	capture.set_recording_active(false)
	microphone.stop()
	started = 0
	category.disabled = false
	send.disabled = false
	record.text = "Record voice · 30 s, transcribed"
	var clip = capture.get_recording()
	if clip and not attach(clip):
		status.text = "No voice detected. Check microphone or type instead."
	elif clip==null:
		status.text = "Microphone unavailable. Type instead."

func attach(clip):
	var bytes = clip.data
	var stride = 4 if clip.stereo else 2
	var frames = mini(480000,int(bytes.size()/stride*16000.0/clip.mix_rate))
	audio.resize(frames*2)
	var peak = 0
	for i in frames:
		var sample = bytes.decode_s16(int(i*clip.mix_rate/16000.0)*stride)
		peak = maxi(peak,absi(sample))
		audio.encode_s16(i*2,sample)
	if frames<1600 or peak<32:
		audio.clear()
		return false
	remove.show()
	status.text = tr("Voice attached · %.1f s") % (frames/16000.0)
	return true

func submit():
	if started or pending:
		return
	var score = category.selected==2
	var payload = {"source":"game"}
	if score:
		if alias_field.text.strip_edges()=="" or game.score<=0:
			status.text = "Add a courier name and earn points first."
			return
		payload.merge({"name":alias_field.text.strip_edges(),"score":game.score,"sector":game.level*10+game.sector+1})
	else:
		var text = message.text.strip_edges()
		if (text=="" and audio.is_empty()) or text.length()>1500:
			status.text = "Add voice or text. Maximum 1500 characters."
			return
		payload.merge({"kind":"bug" if category.selected==0 else "feature","message":text,"audio":Marshalls.raw_to_base64(audio) if not audio.is_empty() else ""})
		# CI stamps the pipeline number into config/version; source runs report build 0, which the board omits.
		payload.merge({"build":int(str(ProjectSettings.get_setting("application/config/version","0"))),"platform":OS.get_name()})
	pending = true
	for control in [send,record,cancel,category,remove]:
		control.disabled = true
	message.editable = false
	alias_field.editable = false
	status.text = "Sending…"
	var endpoint = "/api/scores" if score else "/api/posts"
	var result = request.request(SERVER+endpoint,["Content-Type: application/json"],HTTPClient.METHOD_POST,JSON.stringify(payload))
	var success = false
	if result==OK:
		var response = await request.request_completed
		var data = JSON.parse_string(response[3].get_string_from_utf8())
		success = response[0]==HTTPRequest.RESULT_SUCCESS and response[1] in [200,201] and data is Dictionary and (data.has("id") or data.get("ok",false))
	pending = false
	for control in [send,record,cancel,category,remove]:
		control.disabled = false
	message.editable = true
	alias_field.editable = true
	if success:
		if not score:
			message.clear()
			discard()
		status.text = "Score submitted." if score else "Published on the dispatch board."
	else:
		status.text = "Could not publish. Check connection and try again."
