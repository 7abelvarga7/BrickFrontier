extends Node3D

const Grid := preload("res://src/core/grid.gd")
const Stream := preload("res://src/world/stream.gd")
const Terrain := preload("res://src/world/terrain.gd")
const HALF_WIDTH := 0.36
const HEIGHT := 3.45
const OFFSET := Vector3(-HALF_WIDTH, 0.0, -HALF_WIDTH)
const BODY := Vector3(HALF_WIDTH * 2, HEIGHT, HALF_WIDTH * 2)
const EPS := Vector3.ONE * 0.0001

var camera := Camera3D.new()
var world: Stream
var flying := false
var grounded := false
var velocity := Vector3.ZERO
var _jump := false

func _ready() -> void:
	camera.position.y = 3.08
	camera.near = 0.065
	camera.fov = 75.0
	add_child(camera)
	camera.current = true
	reset()

func reset() -> void:
	position = Terrain.SPAWN
	rotation = Vector3.ZERO
	camera.rotation.x = -0.175
	velocity = Vector3.ZERO
	flying = false
	grounded = false
	_jump = false

func look(delta: Vector2) -> void:
	rotation.y -= delta.x * 0.0024
	camera.rotation.x = clampf(camera.rotation.x - delta.y * 0.0024, -1.55, 1.55)

func toggle_flight() -> void:
	flying = not flying
	velocity.y = 0
	_jump = false

func jump() -> void:
	_jump = true

func occupies(cell: Vector3i) -> bool:
	return AABB(position + OFFSET + EPS, BODY - 2.0 * EPS).intersects(
		AABB(Vector3(cell) * Grid.SIZE, Grid.SIZE))

func _axis(positive: Key, negative: Key) -> float:
	return float(Input.is_physical_key_pressed(positive)) - float(Input.is_physical_key_pressed(negative))

func step(delta: float) -> void:
	var direction := Vector3(_axis(KEY_D, KEY_A), 0, _axis(KEY_S, KEY_W))
	if flying:
		direction.y = _axis(KEY_SPACE, KEY_CTRL)
	var speed := 14.0 if flying else 7.8
	if Input.is_physical_key_pressed(KEY_SHIFT):
		speed *= 1.85
	var wish := basis * direction.normalized() * speed
	velocity.x = move_toward(velocity.x, wish.x, 85.0 * delta)
	velocity.z = move_toward(velocity.z, wish.z, 85.0 * delta)
	if flying:
		velocity.y = wish.y
	elif grounded and _jump:
		velocity.y = 11.8
	else:
		velocity.y = maxf(-38.0, velocity.y - 30.0 * delta)
	_jump = false
	move_body(velocity * delta)

# Axis-separated swept box against the current grid. Substeps keep the box
# thinner than one cell of travel, including after a frame stall or in flight.
func move_body(motion: Vector3) -> void:
	var steps := maxi(1, ceili(motion.length() / 0.45))
	var displacement := motion / steps
	grounded = false
	for i in steps:
		for axis: int in [0, 2, 1]:
			var amount := displacement[axis]
			if is_zero_approx(amount):
				continue
			var next := position
			next[axis] += amount
			var lo := Grid.brick_at(next + OFFSET + EPS)
			var hi := Grid.brick_at(next + OFFSET + BODY - EPS)
			var hit := false
			for z in range(lo.z, hi.z + 1):
				for x in range(lo.x, hi.x + 1):
					for y in range(lo.y, hi.y + 1):
						var cell := Vector3i(x, y, z)
						if world.block(cell) == Grid.EMPTY:
							continue
						var wall := cell[axis] * Grid.SIZE[axis] - OFFSET[axis]
						if amount > 0:
							next[axis] = minf(next[axis], wall - BODY[axis])
						else:
							next[axis] = maxf(next[axis], wall + Grid.SIZE[axis])
						hit = true
			if hit:
				if axis == 1 and amount < 0:
					grounded = true
				velocity[axis] = 0.0
				displacement[axis] = 0.0
			position = next
