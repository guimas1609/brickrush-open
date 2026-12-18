class_name DriverInput
extends Node

var throttle: float = 0.0
var brake: float = 0.0
var handbrake: float = 0.0
var steering: float = 0.0
var automated: bool = false
@export var brake_rise_rate: float = 8.0
var action_prefix: String = ""
static var gamepad_device: int = -1
const PAD_ACTIONS := ["accelerate", "brake", "handbrake", "look_back", "left", "right", "camera", "reset_car", "pause", "wipe_lens", "look_left", "look_right", "look_up", "look_down", "look_center", "use_item", "discard_item"]

static func configure() -> void:
	for action: String in ["look_left", "look_right", "look_up", "look_down", "look_center"]:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.20)
	var bindings := {"accelerate": KEY_W, "brake": KEY_S, "left": KEY_A,
		"right": KEY_D, "camera": KEY_C, "handbrake": KEY_SPACE, "look_back": KEY_B, "reset_car": KEY_R, "pause": KEY_ESCAPE, "mute_audio": KEY_M, "camera_motion": KEY_V, "fullscreen": KEY_F11, "wipe_lens": KEY_J, "use_item": KEY_F, "discard_item": KEY_H}
	for action: String in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = bindings[action]
			InputMap.action_add_event(action, event)
	var second := {"p2_accelerate":KEY_UP,"p2_brake":KEY_DOWN,"p2_left":KEY_LEFT,"p2_right":KEY_RIGHT,"p2_handbrake":KEY_SHIFT,"p2_look_back":KEY_KP_2,"p2_camera":KEY_END,"p2_reset":KEY_HOME,"p2_use_item":KEY_KP_0,"p2_discard_item":KEY_KP_1}
	for action: String in second:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = second[action]
			InputMap.action_add_event(action,event)
	if not Input.joy_connection_changed.is_connected(refresh_gamepad):
		Input.joy_connection_changed.connect(refresh_gamepad)
	refresh_gamepad()
	GameSelection.apply_input_bindings()

static func refresh_gamepad(_device: int = -1, _connected: bool = false) -> void:
	var devices := Input.get_connected_joypads()
	# Keep the selected controller when a second device connects.
	var selected := gamepad_device if devices.has(gamepad_device) else (-1 if devices.is_empty() else devices[0])
	bind_gamepad(selected)
	GameSelection.apply_input_bindings()

static func bind_gamepad(device: int) -> void:
	if device == gamepad_device and device >= 0:
		return
	var previous_device := gamepad_device
	gamepad_device = device
	for action: String in PAD_ACTIONS:
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadMotion or event is InputEventJoypadButton:
				InputMap.action_erase_event(action, event)
		if previous_device >= 0:
			# A disconnect must never leave throttle or a button held down.
			Input.action_release(action)
	InputMap.action_set_deadzone("left", 0.16)
	InputMap.action_set_deadzone("right", 0.16)
	InputMap.action_set_deadzone("accelerate", 0.06)
	InputMap.action_set_deadzone("brake", 0.06)
	if device < 0:
		return
	for binding: Array in [["accelerate", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["brake", JOY_AXIS_TRIGGER_LEFT, 1.0], ["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["look_left", JOY_AXIS_RIGHT_X, -1.0], ["look_right", JOY_AXIS_RIGHT_X, 1.0], ["look_up", JOY_AXIS_RIGHT_Y, -1.0], ["look_down", JOY_AXIS_RIGHT_Y, 1.0]]:
		var event := InputEventJoypadMotion.new()
		event.device = device
		event.axis = binding[1]
		event.axis_value = binding[2]
		InputMap.action_add_event(binding[0], event)
	for binding: Array in [["camera", JOY_BUTTON_A], ["reset_car", JOY_BUTTON_LEFT_SHOULDER], ["handbrake", JOY_BUTTON_RIGHT_SHOULDER], ["look_back", JOY_BUTTON_BACK], ["pause", JOY_BUTTON_START], ["wipe_lens", JOY_BUTTON_X], ["look_center", JOY_BUTTON_RIGHT_STICK], ["use_item", JOY_BUTTON_B], ["discard_item", JOY_BUTTON_Y]]:
		var event := InputEventJoypadButton.new()
		event.device = device
		event.button_index = binding[1]
		InputMap.action_add_event(binding[0], event)


static func restore_defaults() -> void:
	for action: String in ["accelerate", "brake", "handbrake", "look_back", "left", "right", "camera", "reset_car", "pause", "mute_audio", "camera_motion", "fullscreen", "wipe_lens", "p2_accelerate", "p2_brake", "p2_handbrake", "p2_look_back", "p2_left", "p2_right", "p2_camera", "p2_reset", "use_item", "p2_use_item", "discard_item", "p2_discard_item"]:
		if InputMap.has_action(action): InputMap.erase_action(action)
	gamepad_device = -1
	configure()

func _physics_process(delta: float) -> void:
	if get_parent() is RacingCar and (get_parent() as RacingCar).control_locked:
		throttle = 0.0; brake = 0.0; handbrake = 0.0; steering = 0.0
		return
	if automated:
		return
	throttle = move_toward(throttle, Input.get_action_strength(action_prefix+"accelerate"), delta * 2.5)
	brake = move_toward(brake, Input.get_action_strength(action_prefix+"brake"), delta * brake_rise_rate)
	handbrake = Input.get_action_strength(action_prefix+"handbrake")
	steering = Input.get_axis(action_prefix+"right", action_prefix+"left")
