# PlayerController: 8-direction movement with animation and input locking during dialogue or cutscenes.
extends CharacterBody2D

@export var walk_speed: float = 120.0
@export var run_speed: float = 220.0

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D

func _physics_process(_delta: float) -> void:
	if GameState.is_input_locked():
		velocity = Vector2.ZERO
		anim.play("idle")
		return

	var direction: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if direction == Vector2.ZERO:
		direction = Input.get_vector("left", "right", "up", "down")
	var running: bool = Input.is_action_pressed("run")

	var speed: float = run_speed if running else walk_speed
	velocity = direction * speed
	move_and_slide()
	_update_animation(direction, running)

func _update_animation(direction: Vector2, running: bool) -> void:
	if direction == Vector2.ZERO:
		anim.play("idle")
		return

	if direction.x != 0.0:
		anim.flip_h = direction.x < 0.0

	anim.play("run" if running else "walk")
