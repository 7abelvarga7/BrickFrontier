extends RefCounted
var pitch := 0.499
var pressed := false
var down := Vector2.ZERO
var dragged := false

func drag(at: Vector2, delta: Vector2) -> float:
	if not pressed:
		return 0
	if at.distance_squared_to(down)>16:
		dragged = true
	if not dragged:
		return 0
	pitch = clampf(pitch+delta.y*0.005,0.07,1.51)
	return -delta.x*0.006

func arm(yaw: float) -> Vector3:
	return Vector3.BACK.rotated(Vector3.RIGHT,-pitch).rotated(Vector3.UP,yaw)*12.53
