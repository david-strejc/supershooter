extends SceneTree

var game
var frame = 0

func _initialize():
	game = load("res://main.tscn").instantiate()
	root.add_child(game)

func press(code, down=true):
	var event = InputEventKey.new()
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _process(_delta):
	frame += 1
	match frame:
		1:
			press(KEY_ENTER)
			press(KEY_D)
			press(KEY_J)
		17, 47, 105, 154:
			press(KEY_SPACE)
		30, 65, 123, 171:
			press(KEY_SPACE,false)
		3: press(KEY_X)
		5, 6, 27, 38:
			press(KEY_T)
			press(KEY_T,false)
		8: preload("pilot.gd").mouse(MOUSE_BUTTON_RIGHT,true)
		26: press(KEY_4)
		34: preload("pilot.gd").mouse(MOUSE_BUTTON_RIGHT,false)
		90: press(KEY_X)
		121: press(KEY_X)
		49, 88, 140, 161:
			press(KEY_TAB)
			press(KEY_TAB,false)
		36: press(KEY_4)
		62: press(KEY_5)
		72, 131:
			press(KEY_SHIFT)
		77, 134:
			press(KEY_SHIFT,false)
		80: press(KEY_2)
		100: press(KEY_1)
		139: press(KEY_3)
		157: press(KEY_4)
	if frame<170:
		preload("pilot.gd").aim(game)
	if frame==170:
		game.set_physics_process(false)
		game.sound.silence()
	if frame==177:
		game.queue_free()
	return frame>=180
