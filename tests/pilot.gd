extends RefCounted

static func mouse(button,pressed,position=Vector2(650,350)):
	var event = InputEventMouseButton.new()
	event.position = position
	event.button_index = button
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()

# Only the CI player chooses a target. Drive the same stick as a human player.
static func point(direction):
	for axis in [JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y]:
		var event = InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = direction.x if axis==JOY_AXIS_RIGHT_X else -direction.y
		Input.parse_input_event(event)
	Input.flush_buffered_events()

static func aim(game):
	var origin = game.position2+Vector2(0,1.27)
	var reach = game.team.REACH+0.62 if game.scene.melee else game.Rack.DATA[game.slot][game.Rack.RANGE]
	var target = game.target(origin,0 if absf(game.speed.x)<0.2 else game.facing,reach)
	point(origin.direction_to(target.p) if target else Vector2.ZERO)
