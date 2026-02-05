extends CharacterBody3D

# =======================
# Camera
# =======================
@export_group("Camera")
@export_range(0.0, 1.0) var mouse_sensitivity := 0.25

@onready var camera_pivot: Node3D = %CameraPivot
@onready var camera: Camera3D = %Camera3D
@onready var skin: Node3D = %PlayerSkin

var camera_input := Vector2.ZERO


# =======================
# Movement
# =======================
@export_group("Movement")
@export var walk_speed := 2.0
@export var sprint_speed := 8.0
@export var acceleration := 20.0
@export var rotation_speed := 12.0
@export var jump_impulse := 12.0

var gravity := -30.0


# =======================
# Attack
# =======================
@export_group("Attack")
@export var attack_cooldown := 0.5

var is_attacking := false
var attack_timer := 0.0


# =======================
# Input
# =======================
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_input = event.screen_relative * mouse_sensitivity


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("left_click"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event.is_action_pressed("attack"):
		is_attacking = true
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# =======================
# Physics
# =======================
func _physics_process(delta: float) -> void:
	# --- Camera rotation ---
	camera_pivot.rotation.x += camera_input.y * delta
	camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, -PI / 6.0, PI / 3.0)
	camera_pivot.rotation.y -= camera_input.x * delta
	camera_input = Vector2.ZERO

	# --- Movement input ---
	var input_dir := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_backward"
	)

	var forward := camera.global_basis.z
	var right := camera.global_basis.x

	var move_dir := (forward * input_dir.y + right * input_dir.x)
	move_dir.y = 0.0
	move_dir = move_dir.normalized()

	# --- Speed ---
	var target_speed := sprint_speed if Input.is_action_pressed("run") else walk_speed

	# --- Horizontal movement ---
	var y_vel := velocity.y
	velocity.y = 0.0
	velocity = velocity.move_toward(
		move_dir * target_speed,
		acceleration * delta
	)
	velocity.y = y_vel

	# --- Jump ---
	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = jump_impulse
	else:
		velocity.y += gravity * delta

	move_and_slide()

	# --- Rotate player toward movement ---
	if move_dir.length() > 0.01:
		var target_angle := Vector3.BACK.signed_angle_to(move_dir, Vector3.UP)
		skin.global_rotation.y = lerp_angle(
			skin.global_rotation.y,
			target_angle,
			rotation_speed * delta
		)

	# --- Attack cooldown ---
	if is_attacking:
		attack_timer -= delta
		if attack_timer <= 0.0:
			is_attacking = false


# =======================
# Attack Logic
# =======================
func _try_attack() -> void:
	if is_attacking:
		return

	is_attacking = true
	attack_timer = attack_cooldown

	# 🔥 Hook point:
	# - Play attack animation
	# - Enable hitbox
	# - Raycast / Area3D damage check
