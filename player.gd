extends CharacterBody3D

const MOUSE_SENSITIVITY := 0.0019
const WALK_SPEED := 3.0
const SPRINT_SPEED := 4.45
const ACCELERATION := 12.0
const GRAVITY := 18.0

var game: Node
var camera: Camera3D
var ray: RayCast3D
var yaw := 0.0
var pitch := 0.0
var bob_time := 0.0
var base_camera_y := 1.58
var step_clock := 0.0

func _ready() -> void:
	var shape := CapsuleShape3D.new()
	shape.radius = 0.34
	shape.height = 1.78
	var collider := CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.89
	add_child(collider)
	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.position.y = base_camera_y
	camera.fov = 76.0
	add_child(camera)
	ray = RayCast3D.new()
	ray.name = "RayCast3D"
	ray.target_position = Vector3(0, 0, -2.65)
	ray.collide_with_areas = false
	camera.add_child(ray)

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(game) or not game.playing:
		return
	if event.is_action_pressed("ui_cancel"):
		if game.modal_open:
			game._close_modals()
		else:
			game.toggle_pause()
		return
	if event.is_action_pressed("inventory"):
		game.toggle_inventory()
		return
	if event.is_action_pressed("notes"):
		game.toggle_notes()
		return
	if game.modal_open:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * MOUSE_SENSITIVITY
		pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY, -1.35, 1.25)
		rotation.y = yaw
		camera.rotation.x = pitch
	if event.is_action_pressed("interact"):
		game.interact_target()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(game) or not game.playing or game.modal_open:
		velocity = Vector3.ZERO
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_dir := (transform.basis * Vector3(input.x, 0, input.y)).normalized()
	var speed := SPRINT_SPEED if Input.is_action_pressed("run") else WALK_SPEED
	velocity.x = move_toward(velocity.x, move_dir.x * speed, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, move_dir.z * speed, ACCELERATION * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = -0.15
	move_and_slide()
	if input.length() > 0.1 and is_on_floor():
		bob_time += delta * (11.0 if speed > WALK_SPEED else 8.0)
		camera.position.y = base_camera_y + sin(bob_time) * 0.025
		step_clock -= delta
		if step_clock <= 0.0:
			game.play_sfx("step")
			step_clock = 0.54 if speed > WALK_SPEED else 0.72
	else:
		camera.position.y = lerpf(camera.position.y, base_camera_y, delta * 6.0)
		step_clock = minf(step_clock, 0.18)
	ray.force_raycast_update()
	game.update_prompt(ray.get_collider() if ray.is_colliding() else null)

