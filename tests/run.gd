extends SceneTree

var game
func _initialize():
	call_deferred("run")

func capture(title):
	await process_frame
	await RenderingServer.frame_post_draw
	var image = root.get_texture().get_image()
	var result = image.save_png("res://build/"+title+".png")
	if result!=OK:
		quit(1)

func key(code,pressed=true):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func run():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await capture("title")
	key(KEY_ENTER)
	key(KEY_ENTER,false)
	await capture("mesa")
	key(KEY_J)
	key(KEY_D)
	for i in 32:
		await physics_frame
	await capture("combat")
	quit()
