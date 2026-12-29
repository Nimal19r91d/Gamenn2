extends CharacterBody3D

@export var acceleration: float = 13.0
@export var reverse_acceleration: float = 8.0
@export var max_speed: float = 23.0
@export var reverse_speed: float = 7.0
@export var steering_speed: float = 1.35
@export var rolling_resistance: float = 4.2
@export var brake_strength: float = 17.0
@export var gravity: float = 24.0

var forward_speed: float = 0.0
var steering_angle: float = 0.0
var wheel_nodes: Array[Node3D] = []
var front_wheels: Array[Node3D] = []

func _physics_process(delta: float) -> void:
    var throttle := Input.get_action_strength("accelerate")
    var reverse := Input.get_action_strength("reverse")
    var steer := Input.get_action_strength("steer_right") - Input.get_action_strength("steer_left")

    if Input.is_action_pressed("brake"):
        forward_speed = move_toward(forward_speed, 0.0, brake_strength * delta)
    elif throttle > 0.0:
        forward_speed = move_toward(forward_speed, max_speed, acceleration * throttle * delta)
    elif reverse > 0.0:
        forward_speed = move_toward(forward_speed, -reverse_speed, reverse_acceleration * reverse * delta)
    else:
        forward_speed = move_toward(forward_speed, 0.0, rolling_resistance * delta)

    var steering_factor := clampf(absf(forward_speed) / 4.0, 0.0, 1.0)
    steering_angle = move_toward(steering_angle, steer, delta * 5.0)
    if absf(forward_speed) > 0.15:
        rotate_y(-steering_angle * steering_speed * steering_factor * delta * signf(forward_speed))

    var forward := -global_transform.basis.z
    velocity.x = forward.x * forward_speed
    velocity.z = forward.z * forward_speed

    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = -0.4

    move_and_slide()

    for wheel in wheel_nodes:
        wheel.rotate_x(forward_speed * delta / 0.43)
    for wheel in front_wheels:
        wheel.rotation.y = -steering_angle * 0.35

func register_wheel(wheel: Node3D, is_front: bool) -> void:
    wheel_nodes.append(wheel)
    if is_front:
        front_wheels.append(wheel)

func get_speed_kmh() -> int:
    return int(absf(forward_speed) * 3.6)
