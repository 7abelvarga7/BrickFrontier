extends RefCounted

# Standardized Godot gamepad layout (Nova Lite in XInput mode).
static var device := -1
static var active := false
static var triggers := [false,false]

static func select_device(id:int)->void:
	device=id
	active=true
	triggers=[false,false]

static func connect_device(id: int, connected: bool) -> void:
	if connected and device<0:
		select_device(id)
	elif not connected and device==id:
		device = -1
		active = false
		triggers = [false,false]
		for other in Input.get_connected_joypads():
			if other!=id:
				connect_device(other,true)
				break

static func held(button: JoyButton) -> bool:
	return device>=0 and Input.is_joy_button_pressed(device,button)

static func axis(id: JoyAxis) -> float:
	return Input.get_joy_axis(device,id) if device>=0 else 0.0

static func radial(v: Vector2, dead: float) -> Vector2:
	var strength := clampf((v.length()-dead)/(1.0-dead),0,1)
	return v.normalized()*strength

static func move() -> Vector2:
	return radial(Vector2(axis(JOY_AXIS_LEFT_X),axis(JOY_AXIS_LEFT_Y)),0.16)

static func look() -> Vector2:
	var v := radial(Vector2(axis(JOY_AXIS_RIGHT_X),axis(JOY_AXIS_RIGHT_Y)),0.19)
	return v*(0.38+0.62*v.length())

static func pressure(value: float) -> float:
	return clampf((value-0.06)/0.94,0,1)

static func drive() -> float:
	return pressure(axis(JOY_AXIS_TRIGGER_RIGHT))-pressure(axis(JOY_AXIS_TRIGGER_LEFT))

static func vertical() -> float:
	return float(held(JOY_BUTTON_A))-float(held(JOY_BUTTON_B))

static func edge(index: int, value: float) -> bool:
	if value<0.24:
		triggers[index] = false
	if value<0.56 or triggers[index]:
		return false
	triggers[index] = true
	return true

const FOOT := {
	JOY_BUTTON_A:KEY_SPACE, JOY_BUTTON_Y:KEY_E, JOY_BUTTON_X:KEY_R,
	JOY_BUTTON_DPAD_UP:KEY_Q, JOY_BUTTON_DPAD_DOWN:KEY_TAB,
	JOY_BUTTON_DPAD_LEFT:KEY_N, JOY_BUTTON_DPAD_RIGHT:KEY_B,
	JOY_BUTTON_RIGHT_SHOULDER:KEY_C, JOY_BUTTON_RIGHT_STICK:KEY_F,
	JOY_BUTTON_BACK:KEY_M, JOY_BUTTON_B:KEY_Z}
const GARAGE := {
	JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
	JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
	JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_DELETE,
	JOY_BUTTON_Y:KEY_F,JOY_BUTTON_LEFT_SHOULDER:KEY_A,JOY_BUTTON_RIGHT_SHOULDER:KEY_D,
	JOY_BUTTON_LEFT_STICK:KEY_M,JOY_BUTTON_RIGHT_STICK:KEY_V,
	JOY_BUTTON_START:KEY_ENTER,JOY_BUTTON_BACK:KEY_Z}
const TRACK := {
	JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_R,
	JOY_BUTTON_Y:KEY_K,JOY_BUTTON_RIGHT_SHOULDER:KEY_Q,JOY_BUTTON_LEFT_SHOULDER:KEY_DELETE,
	JOY_BUTTON_DPAD_LEFT:KEY_1,JOY_BUTTON_DPAD_UP:KEY_2,JOY_BUTTON_DPAD_RIGHT:KEY_3,
	JOY_BUTTON_DPAD_DOWN:KEY_4,JOY_BUTTON_BACK:KEY_Z,JOY_BUTTON_LEFT_STICK:KEY_C,
	JOY_BUTTON_RIGHT_STICK:KEY_F}
