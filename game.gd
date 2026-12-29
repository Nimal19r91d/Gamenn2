extends Node3D

const SUVController = preload("res://scripts/suv_controller.gd")

var suv: CharacterBody3D
var chase_camera: Camera3D
var cockpit_camera: Camera3D
var camera_mode: int = 0
var speed_label: Label
var hint_label: Label
var touch_buttons: Array[Button] = []
var bird_flock: Node3D

func _ready() -> void:
    _build_environment()
    _build_terrain_and_road()
    _build_forest()
    _build_bird_flock()
    _build_campsite()
    _build_suv()
    _build_ui()

func _process(_delta: float) -> void:
    if is_instance_valid(suv) and speed_label:
        speed_label.text = "%03d km/h" % int(suv.call("get_speed_kmh"))

func _mat(color: Color, roughness: float = 0.9, metallic: float = 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = roughness
    m.metallic = metallic
    m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    return m

func _mesh(parent: Node3D, mesh: Mesh, material: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    item.mesh = mesh
    item.material_override = material
    item.position = pos
    item.rotation = rot
    parent.add_child(item)
    return item

func _make_detail_texture(normal_map: bool) -> Texture2D:
    var image := Image.create(128, 128, false, Image.FORMAT_RGBA8)
    var noise := FastNoiseLite.new()
    noise.seed = 8821
    noise.frequency = 0.075
    noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
    for y in range(128):
        for x in range(128):
            var n := noise.get_noise_2d(float(x), float(y))
            if normal_map:
                var nx := clampf(0.5 + n * 0.22, 0.0, 1.0)
                var ny := clampf(0.5 + noise.get_noise_2d(float(x + 13), float(y - 7)) * 0.22, 0.0, 1.0)
                image.set_pixel(x, y, Color(nx, ny, 0.98, 1.0))
            else:
                var rough := clampf(0.72 + n * 0.20, 0.35, 1.0)
                image.set_pixel(x, y, Color(rough, rough, rough, 1.0))
    return ImageTexture.create_from_image(image)

func _build_environment() -> void:
    var world_env := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.16, 0.32, 0.49)
    sky_mat.sky_horizon_color = Color(0.68, 0.78, 0.82)
    sky_mat.ground_bottom_color = Color(0.16, 0.20, 0.16)
    sky_mat.ground_horizon_color = Color(0.48, 0.54, 0.48)
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
    env.ambient_light_energy = 0.72
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.adjustment_enabled = true
    env.adjustment_brightness = 1.02
    env.adjustment_contrast = 1.08
    env.adjustment_saturation = 1.12
    env.fog_enabled = true
    env.fog_light_color = Color(0.68, 0.75, 0.78)
    env.fog_density = 0.0018
    world_env.environment = env
    add_child(world_env)

    var sun := DirectionalLight3D.new()
    sun.name = "Sun"
    sun.rotation_degrees = Vector3(-42, -28, 0)
    sun.light_energy = 1.35
    sun.shadow_enabled = true
    sun.shadow_blur = 1.2
    sun.directional_shadow_max_distance = 90.0
    add_child(sun)

func _build_terrain_and_road() -> void:
    var ground := StaticBody3D.new()
    ground.name = "Ground"
    var ground_mesh := PlaneMesh.new()
    ground_mesh.size = Vector2(420, 420)
    ground_mesh.subdivide_width = 48
    ground_mesh.subdivide_depth = 48
    var ground_mat := _mat(Color(0.28, 0.36, 0.22), 0.96)
    ground_mat.uv1_scale = Vector3(34, 34, 34)
    ground_mat.normal_enabled = true
    ground_mat.normal_scale = 0.55
    ground_mat.normal_texture = _make_detail_texture(true)
    ground_mat.roughness_texture = _make_detail_texture(false)
    ground_mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
    _mesh(ground, ground_mesh, ground_mat, Vector3.ZERO)
    var ground_collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = Vector3(420, 1.0, 420)
    ground_collision.shape = ground_shape
    ground_collision.position.y = -0.55
    ground.add_child(ground_collision)
    add_child(ground)

    var road := StaticBody3D.new()
    road.name = "ForestRoad"
    var road_mesh := BoxMesh.new()
    road_mesh.size = Vector3(10.5, 0.12, 340)
    var asphalt := _mat(Color(0.105, 0.105, 0.095), 0.88)
    asphalt.uv1_scale = Vector3(5, 65, 5)
    asphalt.normal_enabled = true
    asphalt.normal_scale = 0.28
    asphalt.normal_texture = _make_detail_texture(true)
    asphalt.roughness_texture = _make_detail_texture(false)
    _mesh(road, road_mesh, asphalt, Vector3(0, 0.015, -35))
    var road_collision := CollisionShape3D.new()
    var road_shape := BoxShape3D.new()
    road_shape.size = Vector3(10.5, 0.2, 340)
    road_collision.shape = road_shape
    road_collision.position = Vector3(0, 0.0, -35)
    road.add_child(road_collision)
    add_child(road)

    var edge_mat := _mat(Color(0.55, 0.49, 0.34))
    for z in range(-195, 125, 12):
        var dash := BoxMesh.new()
        dash.size = Vector3(0.12, 0.035, 3.0)
        _mesh(self, dash, edge_mat, Vector3(0, 0.09, float(z)))

func _build_forest() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 240912
    var bark := _mat(Color(0.20, 0.12, 0.075))
    var greens: Array[Material] = [
        _mat(Color(0.055, 0.18, 0.10)),
        _mat(Color(0.075, 0.23, 0.12)),
        _mat(Color(0.10, 0.27, 0.14))
    ]
    for i in range(150):
        var z := rng.randf_range(-195.0, 125.0)
        var side := -1.0 if i % 2 == 0 else 1.0
        var x := side * rng.randf_range(10.5, 78.0)
        var h := rng.randf_range(5.5, 10.5)
        var tree := Node3D.new()
        tree.position = Vector3(x, 0, z)
        add_child(tree)
        var trunk_mesh := CylinderMesh.new()
        trunk_mesh.top_radius = 0.16
        trunk_mesh.bottom_radius = 0.28
        trunk_mesh.height = h * 0.42
        _mesh(tree, trunk_mesh, bark, Vector3(0, h * 0.21, 0))
        var foliage_mat: Material = greens[rng.randi_range(0, greens.size() - 1)]
        var crown_mesh := SphereMesh.new()
        crown_mesh.radial_segments = 20
        crown_mesh.rings = 12
        crown_mesh.radius = rng.randf_range(1.65, 2.45)
        crown_mesh.height = h * 0.72
        _mesh(tree, crown_mesh, foliage_mat, Vector3(0, h * 0.68, 0))
        for branch_index in range(3):
            var branch_mesh := SphereMesh.new()
            branch_mesh.radial_segments = 12
            branch_mesh.rings = 8
            branch_mesh.radius = rng.randf_range(0.8, 1.2)
            branch_mesh.height = rng.randf_range(2.0, 3.2)
            var angle := TAU * float(branch_index) / 3.0
            _mesh(tree, branch_mesh, foliage_mat, Vector3(cos(angle) * 1.0, h * 0.58, sin(angle) * 1.0))
    var rock_mat := _mat(Color(0.28, 0.30, 0.27))
    for i in range(55):
        var rock := SphereMesh.new()
        rock.radius = rng.randf_range(0.35, 1.1)
        rock.height = rock.radius * 1.2
        var x := rng.randf_range(-95.0, 95.0)
        var z := rng.randf_range(-190.0, 120.0)
        if absf(x) < 8.0:
            x += 13.0 * signf(x if x != 0.0 else 1.0)
        _mesh(self, rock, rock_mat, Vector3(x, rock.radius * 0.35, z), Vector3(rng.randf(), rng.randf(), rng.randf()))

func _build_bird_flock() -> void:
    bird_flock = Node3D.new()
    bird_flock.name = "BirdFlock"
    bird_flock.set_script(load("res://scripts/bird_flock.gd"))
    add_child(bird_flock)

func _build_campsite() -> void:
    var camp := Node3D.new()
    camp.name = "Campsite"
    camp.position = Vector3(18, 0, -8)
    add_child(camp)
    var tent_mat := _mat(Color(0.72, 0.39, 0.13))
    var tent := _mesh(camp, PrismMesh.new(), tent_mat, Vector3(0, 1.0, 0))
    tent.scale = Vector3(2.2, 1.8, 2.6)
    var floor_mesh := CylinderMesh.new()
    floor_mesh.top_radius = 0.75
    floor_mesh.bottom_radius = 0.75
    floor_mesh.height = 0.12
    _mesh(camp, floor_mesh, _mat(Color(0.10, 0.10, 0.09)), Vector3(3.0, 0.08, 1.0))
    var fire := OmniLight3D.new()
    fire.position = Vector3(3.0, 1.0, 1.0)
    fire.light_color = Color(1.0, 0.39, 0.10)
    fire.light_energy = 1.4
    fire.omni_range = 8.0
    camp.add_child(fire)
    var flame := _mesh(camp, SphereMesh.new(), _mat(Color(1.0, 0.30, 0.035), 0.5, 0.0), Vector3(3.0, 0.55, 1.0))
    flame.scale = Vector3(0.35, 0.65, 0.35)

func _build_suv() -> void:
    suv = CharacterBody3D.new()
    suv.name = "SUV"
    suv.set_script(SUVController)
    suv.position = Vector3(0, 0.72, 14)
    add_child(suv)

    var paint := _mat(Color(0.13, 0.25, 0.22), 0.34, 0.42)
    paint.normal_enabled = true
    paint.normal_scale = 0.18
    paint.normal_texture = _make_detail_texture(true)
    paint.roughness_texture = _make_detail_texture(false)
    var dark := _mat(Color(0.025, 0.035, 0.034), 0.8)
    var glass := _mat(Color(0.045, 0.11, 0.14, 0.78), 0.16, 0.25)
    glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    var chrome := _mat(Color(0.48, 0.52, 0.50), 0.25, 0.75)

    var body_mesh := BoxMesh.new()
    body_mesh.size = Vector3(2.15, 0.72, 4.35)
    _mesh(suv, body_mesh, paint, Vector3(0, 0.52, 0))
    var hood_mesh := BoxMesh.new()
    hood_mesh.size = Vector3(2.08, 0.24, 1.15)
    _mesh(suv, hood_mesh, paint, Vector3(0, 0.94, -1.55))
    var cabin_mesh := BoxMesh.new()
    cabin_mesh.size = Vector3(1.78, 0.88, 2.1)
    _mesh(suv, cabin_mesh, glass, Vector3(0, 1.26, 0.20))
    var roof_mesh := BoxMesh.new()
    roof_mesh.size = Vector3(1.92, 0.12, 2.25)
    _mesh(suv, roof_mesh, paint, Vector3(0, 1.75, 0.18))
    var bumper_mesh := BoxMesh.new()
    bumper_mesh.size = Vector3(2.22, 0.24, 0.22)
    _mesh(suv, bumper_mesh, dark, Vector3(0, 0.32, -2.22))
    _mesh(suv, bumper_mesh, dark, Vector3(0, 0.32, 2.22))

    for x in [-1.0, 1.0]:
        var lamp := BoxMesh.new()
        lamp.size = Vector3(0.38, 0.20, 0.08)
        var lamp_node := _mesh(suv, lamp, _mat(Color(0.92, 0.88, 0.66), 0.25), Vector3(x, 0.78, -2.22))
        var light := SpotLight3D.new()
        light.position = Vector3(x, 0.78, -2.24)
        light.rotation_degrees = Vector3(-5, 180, 0)
        light.light_energy = 1.5
        light.spot_range = 28.0
        light.spot_angle = 34.0
        suv.add_child(light)

    var wheel_positions := [
        Vector3(-1.12, 0.40, -1.42), Vector3(1.12, 0.40, -1.42),
        Vector3(-1.12, 0.40, 1.42), Vector3(1.12, 0.40, 1.42)
    ]
    for idx in range(wheel_positions.size()):
        var wheel_root := Node3D.new()
        wheel_root.position = wheel_positions[idx]
        suv.add_child(wheel_root)
        var tire := CylinderMesh.new()
        tire.top_radius = 0.43
        tire.bottom_radius = 0.43
        tire.height = 0.30
        var tire_node := _mesh(wheel_root, tire, dark, Vector3.ZERO, Vector3(0, 0, deg_to_rad(90)))
        var hub := CylinderMesh.new()
        hub.top_radius = 0.20
        hub.bottom_radius = 0.20
        hub.height = 0.315
        _mesh(wheel_root, hub, chrome, Vector3.ZERO, Vector3(0, 0, deg_to_rad(90)))
        suv.call("register_wheel", wheel_root, idx < 2)

    # Roof rack, mirrors, grille and side steps add readable vehicle detail.
    var rack_mat := _mat(Color(0.055, 0.065, 0.06), 0.42, 0.72)
    for z in [-0.78, 0.88]:
        var rail := BoxMesh.new()
        rail.size = Vector3(1.72, 0.055, 0.07)
        _mesh(suv, rail, rack_mat, Vector3(0, 1.86, z))
    for x in [-0.82, 0.82]:
        var side_rail := BoxMesh.new()
        side_rail.size = Vector3(0.055, 0.055, 1.85)
        _mesh(suv, side_rail, rack_mat, Vector3(x, 1.86, 0.05))
        var mirror := BoxMesh.new()
        mirror.size = Vector3(0.20, 0.14, 0.24)
        _mesh(suv, mirror, dark, Vector3(x * 1.18, 1.20, -0.78))
        var step := BoxMesh.new()
        step.size = Vector3(0.16, 0.10, 2.55)
        _mesh(suv, step, rack_mat, Vector3(x * 1.06, 0.30, 0.05))
    var grille := BoxMesh.new()
    grille.size = Vector3(0.78, 0.30, 0.055)
    _mesh(suv, grille, rack_mat, Vector3(0, 0.69, -2.245))
    for i in range(5):
        var slat := BoxMesh.new()
        slat.size = Vector3(0.035, 0.24, 0.025)
        _mesh(suv, slat, chrome, Vector3(-0.30 + i * 0.15, 0.69, -2.28))

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(2.05, 1.55, 4.1)
    collision.shape = shape
    collision.position.y = 0.85
    suv.add_child(collision)

    var pivot := Node3D.new()
    pivot.name = "CameraPivot"
    pivot.position = Vector3(0, 2.0, 0.2)
    suv.add_child(pivot)
    chase_camera = Camera3D.new()
    chase_camera.position = Vector3(0, 2.1, 7.0)
    chase_camera.rotation_degrees.x = -13
    chase_camera.current = true
    pivot.add_child(chase_camera)

    cockpit_camera = Camera3D.new()
    cockpit_camera.position = Vector3(0, 1.48, -0.40)
    cockpit_camera.rotation_degrees = Vector3(-2, 0, 0)
    suv.add_child(cockpit_camera)

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_PASS
    layer.add_child(root)

    var title := Label.new()
    title.text = "CAMPING SUV  •  FREE DRIVE"
    title.position = Vector2(22, 18)
    title.add_theme_font_size_override("font_size", 20)
    title.add_theme_color_override("font_color", Color(1, 1, 1))
    root.add_child(title)

    speed_label = Label.new()
    speed_label.text = "000 km/h"
    speed_label.position = Vector2(22, 48)
    speed_label.add_theme_font_size_override("font_size", 24)
    speed_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.55))
    root.add_child(speed_label)

    var cam_btn := Button.new()
    cam_btn.text = "CAMERA"
    cam_btn.anchor_left = 1.0
    cam_btn.anchor_right = 1.0
    cam_btn.position = Vector2(-142, 20)
    cam_btn.size = Vector2(120, 48)
    cam_btn.pressed.connect(_toggle_camera)
    root.add_child(cam_btn)

    _add_hold_button(root, "▲", Vector2(0.0, 1.0), Vector2(0.0, -178.0), "accelerate", Vector2(82, 70))
    _add_hold_button(root, "▼", Vector2(0.0, 1.0), Vector2(0.0, -92.0), "reverse", Vector2(82, 70))
    _add_hold_button(root, "◀", Vector2(1.0, 1.0), Vector2(-190.0, -92.0), "steer_left", Vector2(78, 70))
    _add_hold_button(root, "▶", Vector2(1.0, 1.0), Vector2(-102.0, -92.0), "steer_right", Vector2(78, 70))
    _add_hold_button(root, "BRAKE", Vector2(1.0, 1.0), Vector2(-190.0, -178.0), "brake", Vector2(166, 64))

    hint_label = Label.new()
    hint_label.text = "Hold controls to drive  •  CAMERA switches view"
    hint_label.anchor_left = 0.5
    hint_label.anchor_right = 0.5
    hint_label.anchor_top = 1.0
    hint_label.anchor_bottom = 1.0
    hint_label.position = Vector2(-190, -34)
    hint_label.size = Vector2(380, 24)
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
    root.add_child(hint_label)

func _add_hold_button(parent: Control, caption: String, anchor: Vector2, offset: Vector2, action: String, button_size: Vector2) -> void:
    var button := Button.new()
    button.text = caption
    button.anchor_left = anchor.x
    button.anchor_right = anchor.x
    button.anchor_top = anchor.y
    button.anchor_bottom = anchor.y
    button.position = offset
    button.size = button_size
    button.focus_mode = Control.FOCUS_NONE
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    parent.add_child(button)
    touch_buttons.append(button)

func _toggle_camera() -> void:
    camera_mode = 1 - camera_mode
    chase_camera.current = camera_mode == 0
    cockpit_camera.current = camera_mode == 1
