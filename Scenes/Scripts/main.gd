
extends Node3D

var hero: CharacterBody3D
var status_label: Label
var move_touch_id := -1
var move_vector := Vector2.ZERO
var touch_origin := Vector2.ZERO
var attack_cooldown := 0.0

func _ready() -> void:
    _create_world()
    _create_player()
    _create_hud()

func _create_world() -> void:
    var env_node := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_SKY
    env.sky = Sky.new()
    env.sky.sky_material = ProceduralSkyMaterial.new()
    env_node.environment = env
    add_child(env_node)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50, -30, 0)
    sun.shadow_enabled = true
    sun.light_energy = 1.2
    add_child(sun)

    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(70, 70)
    ground.mesh = plane
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12, 0.19, 0.16)
    ground.material_override = mat
    add_child(ground)

func _create_player() -> void:
    hero = CharacterBody3D.new()
    hero.name = "Player"
    hero.position.y = 1.0

    var mesh_instance := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.4
    capsule.height = 1.8
    mesh_instance.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.28, 0.42, 0.72)
    mesh_instance.material_override = mat
    hero.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.4
    shape.height = 1.8
    collision.shape = shape
    hero.add_child(collision)
    add_child(hero)

    var camera := Camera3D.new()
    camera.position = Vector3(0, 6.5, 9)
    camera.rotation_degrees = Vector3(-30, 0, 0)
    camera.current = true
    hero.add_child(camera)

func _create_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)

    status_label = Label.new()
    status_label.text = "ETERNAL REALMS"
    status_label.position = Vector2(20, 20)
    layer.add_child(status_label)

    var attack := Button.new()
    attack.text = "ATTACCO"
    attack.position = Vector2(510, 1060)
    attack.size = Vector2(190, 110)
    attack.pressed.connect(_attack)
    layer.add_child(attack)

    var help := Label.new()
    help.text = "Trascina a sinistra per muoverti"
    help.position = Vector2(16, 1120)
    layer.add_child(help)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            if event.position.x < get_viewport().get_visible_rect().size.x * 0.55:
                move_touch_id = event.index
                touch_origin = event.position
                move_vector = Vector2.ZERO
            else:
                _attack()
        elif event.index == move_touch_id:
            move_touch_id = -1
            move_vector = Vector2.ZERO

    elif event is InputEventScreenDrag and event.index == move_touch_id:
        var drag_delta: Vector2 = event.position - touch_origin
        move_vector = Vector2(
            clampf(drag_delta.x / 85.0, -1.0, 1.0),
            clampf(drag_delta.y / 85.0, -1.0, 1.0)
        )

    elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
        _attack()

func _physics_process(delta: float) -> void:
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

    if move_touch_id >= 0:
        input_dir = move_vector

    var direction := Vector3(input_dir.x, 0, input_dir.y)

    if direction.length() > 0.08:
        direction = direction.normalized()
        hero.velocity.x = direction.x * 5.0
        hero.velocity.z = direction.z * 5.0
        hero.rotation.y = atan2(direction.x, direction.z)
    else:
        hero.velocity.x = move_toward(hero.velocity.x, 0.0, 18.0 * delta)
        hero.velocity.z = move_toward(hero.velocity.z, 0.0, 18.0 * delta)

    hero.velocity.y -= 20.0 * delta
    hero.move_and_slide()

func _attack() -> void:
    if attack_cooldown > 0.0:
        return
    attack_cooldown = 0.5
    status_label.text = "ETERNAL REALMS | Attacco!"
