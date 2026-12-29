extends Node3D

var birds: Array[Node3D] = []
var velocities: Array[Vector3] = []
var time_passed := 0.0

func _ready() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 711
    for i in range(9):
        var bird := Node3D.new()
        bird.position = Vector3(rng.randf_range(-18.0, 18.0), rng.randf_range(13.0, 20.0), rng.randf_range(-24.0, 8.0))
        add_child(bird)
        var wing_mat := StandardMaterial3D.new()
        wing_mat.albedo_color = Color(0.12, 0.16, 0.17)
        for side in [-1.0, 1.0]:
            var wing := MeshInstance3D.new()
            var mesh := BoxMesh.new()
            mesh.size = Vector3(0.62, 0.035, 0.16)
            wing.mesh = mesh
            wing.material_override = wing_mat
            wing.position.x = side * 0.30
            wing.rotation.z = side * -0.22
            bird.add_child(wing)
        birds.append(bird)
        velocities.append(Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.15, 0.15), rng.randf_range(-1.0, 1.0)).normalized() * 2.2)

func _process(delta: float) -> void:
    time_passed += delta
    for i in range(birds.size()):
        var separation := Vector3.ZERO
        var alignment := Vector3.ZERO
        var cohesion := Vector3.ZERO
        var neighbors := 0
        for j in range(birds.size()):
            if i == j:
                continue
            var offset: Vector3 = birds[j].position - birds[i].position
            if offset.length() < 9.0:
                neighbors += 1
                alignment += velocities[j]
                cohesion += birds[j].position
                if offset.length() < 3.0:
                    separation -= offset
        if neighbors > 0:
            alignment = (alignment / float(neighbors)).normalized()
            cohesion = ((cohesion / float(neighbors)) - birds[i].position).normalized()
        var desired := (velocities[i].normalized() + alignment * 0.35 + cohesion * 0.28 + separation * 0.12 + Vector3(0, sin(time_passed + float(i)) * 0.08, 0)).normalized()
        velocities[i] = velocities[i].lerp(desired * 2.4, delta * 0.65)
        birds[i].position += velocities[i] * delta
        birds[i].position.y = clampf(birds[i].position.y, 12.0, 22.0)
        birds[i].rotation.y = atan2(-velocities[i].x, -velocities[i].z)
