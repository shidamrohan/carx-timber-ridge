extends RefCounted

# Sample only while driving. Discrete buttons latch until released.
const BUTTONS:=[JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_Y,
	JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_BACK,JOY_BUTTON_LEFT_STICK]
const ACTIONS:=[KEY_Q,KEY_E,KEY_G,KEY_J,KEY_Z,KEY_K,KEY_V,KEY_F10,KEY_I]
var previous:=0
var pedal:=0.
var steer:=0.
var hand:=false
var refuel:=false

func axis(value:float,deadzone:float)->float:
	return signf(value)*clampf((absf(value)-deadzone)/(1.-deadzone),0.,1.)

func buttons(game,mask:int):
	var pressed:=mask & ~previous
	previous=mask
	for i in ACTIONS.size():
		if pressed & (1<<i):
			var event:=InputEventKey.new()
			event.pressed=true
			event.keycode=ACTIONS[i]
			game._unhandled_key_input(event)

func sample(game):
	pedal=game.held(KEY_W)*(1.-.65*game.held(KEY_SHIFT))-game.held(KEY_S)
	steer=game.held(KEY_D)-game.held(KEY_A)
	hand=game.held(KEY_SPACE)>0.
	refuel=game.held(KEY_F)>0.
	game.drive.clutch_pedal=game.held(KEY_X)
	var pads:=Input.get_connected_joypads()
	if pads.is_empty():
		previous=0
		return
	var pad:=pads[0]
	var mask:=0
	for i in BUTTONS.size():
		if Input.is_joy_button_pressed(pad,BUTTONS[i]):mask|=1<<i
	buttons(game,mask)
	if steer==0.:
		steer=axis(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X),.13)
		steer=lerpf(steer,steer*steer*steer,.38)
	if pedal==0.:
		pedal=axis(Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_RIGHT),.04)-axis(Input.get_joy_axis(pad,JOY_AXIS_TRIGGER_LEFT),.04)
	hand=hand or Input.is_joy_button_pressed(pad,JOY_BUTTON_A)
	refuel=refuel or Input.is_joy_button_pressed(pad,JOY_BUTTON_B)
	if Input.is_joy_button_pressed(pad,JOY_BUTTON_X):game.drive.clutch_pedal=1.
