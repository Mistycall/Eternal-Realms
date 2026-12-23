extends Node3D

var hero: CharacterBody3D
var hero_visual: Node3D
var status_label: Label
var move_touch_id := -1
var camera_touch_id := -1
var camera_touch_last := Vector2.ZERO
var active_touches: Dictionary = {}
var pinch_active := false
var pinch_last_distance := 0.0
var camera_distance := 7.2
var camera_sensitivity := 0.0045
var camera_pivot: Node3D
var camera_yaw := 0.0
var camera_pitch := -0.28
var auto_combat := false
var auto_attack_timer := 0.0
var auto_button: Button
var move_vector := Vector2.ZERO
var touch_origin := Vector2.ZERO
var attack_cooldown := 0.0
var world_time := 0.0
var left_arm: MeshInstance3D
var right_arm: MeshInstance3D
var left_leg: MeshInstance3D
var right_leg: MeshInstance3D
var sword_node: MeshInstance3D
var enemy_node: Node3D
var enemy_hp := 100.0
var enemy_max_hp := 100.0
var hero_hp := 100.0
var enemy_attack_timer := 0.0
var enemy_kind := "ghoul"
var enemy_damage := 8.0
var enemy_speed := 1.65
var enemy_attack_range := 1.9
var enemy_special_timer := 0.0
var health_fill: ColorRect
var attack_anim := 0.0
var enemy_hp_fill: MeshInstance3D
var xp := 0
var hero_level := 1
var xp_label: Label
var restart_button: Button
var is_dead := false
var armor_material: StandardMaterial3D
var skin_material: StandardMaterial3D
var hero_speed := 4.8
var hero_damage := 34.0
var base_hero_damage := 34.0
var race_select: OptionButton
var class_select: OptionButton
var build_label: Label
var special_button: Button
var special_cooldown := 0.0
var race_visual: Node3D
var hero_class_name := "Guerriero"
var gold_coins := 0
var monster_kills := 0
var quest_progress := 0
var quest_completions := 0
var inventory_items: Array[String] = []
var equipped_weapon := ""
var equipped_armor := ""
var weapon_bonus := 0.0
var armor_reduction := 0.0
var inventory_label: Label
var quest_label: Label
var inventory_panel: PanelContainer
var dungeon_marker: MeshInstance3D
var dungeon_notice_cooldown := 0.0
var dungeon_active := false
var dungeon_level := 0
var dungeon_arena_position := Vector3(40, 0, -25)
var dungeon_exit_marker: MeshInstance3D
var merchant_position := Vector3(-5.0, 0.0, -6.0)

func _ready() -> void:
    _create_world()
    _create_player()
    _create_hud()
    _load_progress()

func _mat(c: Color, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = rough
    m.metallic = metal
    return m

func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.material_override = mat
    n.position = pos
    parent.add_child(n)
    return n

func _box(parent: Node3D, size: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
    var b := BoxMesh.new()
    b.size = size
    return _add_mesh(parent, b, mat, pos)

func _create_world() -> void:
    var wn := WorldEnvironment.new()
    var env := Environment.new()
    var sky := Sky.new()
    var sm := ProceduralSkyMaterial.new()
    sm.sky_top_color = Color(0.10, 0.19, 0.34)
    sm.sky_horizon_color = Color(0.72, 0.52, 0.37)
    sm.ground_bottom_color = Color(0.12, 0.10, 0.09)
    sm.ground_horizon_color = Color(0.40, 0.32, 0.25)
    sky.sky_material = sm
    env.background_mode = Environment.BG_SKY
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.48, 0.52, 0.62)
    env.ambient_light_energy = 0.7
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.55, 0.48, 0.40)
    env.fog_density = 0.007
    wn.environment = env
    add_child(wn)

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_color = Color(1.0, 0.82, 0.64)
    sun.light_energy = 1.25
    sun.shadow_enabled = true
    add_child(sun)

    var floor_body := StaticBody3D.new()
    floor_body.position.y = -0.1
    var floor_shape := CollisionShape3D.new()
    var floor_box := BoxShape3D.new()
    floor_box.size = Vector3(220, 0.2, 220)
    floor_shape.shape = floor_box
    floor_body.add_child(floor_shape)
    add_child(floor_body)

    var ground := MeshInstance3D.new()
    var plane := PlaneMesh.new()
    plane.size = Vector2(220, 220)
    plane.subdivide_width = 32
    plane.subdivide_depth = 32
    ground.mesh = plane
    var terrain_shader := Shader.new()
    terrain_shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
    vec2 i = floor(p); vec2 f = fract(p); f = f*f*(3.0-2.0*f);
    return mix(mix(hash(i), hash(i+vec2(1.0,0.0)), f.x),
               mix(hash(i+vec2(0.0,1.0)), hash(i+vec2(1.0,1.0)), f.x), f.y);
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
    float n = noise(world_pos.xz * 0.18) * 0.55 + noise(world_pos.xz * 0.72) * 0.25 + noise(world_pos.xz * 2.8) * 0.12;
    vec3 earth = mix(vec3(0.12,0.15,0.10), vec3(0.34,0.30,0.20), smoothstep(0.25,0.85,n));
    ALBEDO = earth;
    ROUGHNESS = 0.98;
}
"""
    var terrain_material := ShaderMaterial.new()
    terrain_material.shader = terrain_shader
    ground.material_override = terrain_material
    ground.position.y = -0.12
    add_child(ground)

    var road := _mat(Color(0.34, 0.30, 0.25))
    for i in range(14):
        var slab := _box(self, Vector3(3.2, 0.09, 1.5), road, Vector3(0, -0.015, -float(i) * 2.7 - 2))
        slab.rotation.y = randf_range(-0.04, 0.04)

    _create_ruins()
    for i in range(38):
        var side := -1.0 if i % 2 == 0 else 1.0
        _create_tree(Vector3(side * randf_range(5.5, 23.0), 0, randf_range(-34, 18)), randf_range(0.8, 1.5))
    for i in range(28):
        var rock := SphereMesh.new()
        rock.radius = randf_range(0.25, 0.85)
        rock.height = rock.radius * 1.3
        var rn := _add_mesh(self, rock, _mat(Color(0.28, 0.27, 0.25)), Vector3(randf_range(-27, 27), 0.12, randf_range(-35, 25)))
        rn.scale = Vector3(randf_range(0.8, 1.8), randf_range(0.55, 1.0), randf_range(0.8, 1.5))
    var crystal_mat := _mat(Color(0.08, 0.48, 0.78), 0.2, 0.35)
    crystal_mat.emission_enabled = true
    crystal_mat.emission = Color(0.02, 0.18, 0.42)
    crystal_mat.emission_energy_multiplier = 0.8
    for p in [Vector3(-4.5, 0, -8), Vector3(5.5, 0, -23), Vector3(-9, 0, -25)]:
        var crystal := CylinderMesh.new()
        crystal.top_radius = 0.025
        crystal.bottom_radius = 0.42
        crystal.height = 2.0
        crystal.radial_segments = 6
        var cn := _add_mesh(self, crystal, crystal_mat, p + Vector3(0, 1, 0))
        cn.rotation_degrees = Vector3(0, randf_range(0, 60), randf_range(-8, 8))
    _create_enemy(Vector3(3.8, 0, -12))
    _create_dungeon_gate()
    _create_merchant()

func _create_dungeon_gate() -> void:
    var gate := Node3D.new()
    gate.position = Vector3(0, 0, -25)
    add_child(gate)
    var ring := TorusMesh.new()
    ring.inner_radius = 1.15
    ring.outer_radius = 1.42
    var portal_mat := _mat(Color(0.12, 0.30, 0.85), 0.25, 0.25)
    portal_mat.emission_enabled = true
    portal_mat.emission = Color(0.04, 0.16, 0.85)
    portal_mat.emission_energy_multiplier = 1.6
    var portal := _add_mesh(gate, ring, portal_mat, Vector3(0, 1.7, 0))
    portal.rotation.x = PI * 0.5
    var core := _add_mesh(gate, CylinderMesh.new(), portal_mat, Vector3(0, 1.7, 0))
    core.scale = Vector3(1.15, 0.08, 1.15)
    dungeon_marker = portal
    _create_dungeon_arena()

func _create_dungeon_arena() -> void:
    var arena := Node3D.new()
    arena.position = dungeon_arena_position
    add_child(arena)
    var stone_mat := _mat(Color(0.16, 0.18, 0.24), 0.92, 0.12)
    var floor_mat := _mat(Color(0.11, 0.12, 0.17), 0.95)
    _box(arena, Vector3(22, 0.6, 22), floor_mat, Vector3(0, -0.35, 0))
    for side in [-1.0, 1.0]:
        _box(arena, Vector3(0.8, 6.0, 22), stone_mat, Vector3(side * 11.0, 2.7, 0))
        _box(arena, Vector3(22, 6.0, 0.8), stone_mat, Vector3(0, 2.7, side * 11.0))
        for z in [-7.0, 0.0, 7.0]:
            var pillar := CylinderMesh.new()
            pillar.top_radius = 0.55
            pillar.bottom_radius = 0.8
            pillar.height = 5.2
            _add_mesh(arena, pillar, stone_mat, Vector3(side * 8.7, 2.6, z))
    var exit_mat := _mat(Color(0.08, 0.55, 0.75), 0.25, 0.2)
    exit_mat.emission_enabled = true
    exit_mat.emission = Color(0.03, 0.35, 0.8)
    var exit_ring := TorusMesh.new()
    exit_ring.inner_radius = 0.9
    exit_ring.outer_radius = 1.15
    dungeon_exit_marker = _add_mesh(arena, exit_ring, exit_mat, Vector3(0, 1.5, 8.5))
    dungeon_exit_marker.rotation.x = PI * 0.5

func _enter_dungeon() -> void:
    if dungeon_active or is_dead:
        return
    dungeon_active = true
    dungeon_level = 1
    hero.global_position = dungeon_arena_position + Vector3(0, 0.2, 6)
    if enemy_node and is_instance_valid(enemy_node):
        enemy_node.queue_free()
    _spawn_dungeon_boss()
    _save_progress()
    status_label.text = "DUNGEON • PIANO %d/3" % dungeon_level


func _spawn_dungeon_boss() -> void:
    enemy_hp = 250.0 + float(dungeon_level - 1) * 150.0
    enemy_kind = "guardian"
    _create_enemy(dungeon_arena_position + Vector3(0, 0, -5))
    enemy_node.scale = Vector3.ONE * (1.7 + float(dungeon_level - 1) * 0.12)
    enemy_damage = 16.0 + float(dungeon_level - 1) * 4.0
    enemy_attack_range = 2.35 + float(dungeon_level - 1) * 0.15
    status_label.text = "DUNGEON • PIANO %d/3" % dungeon_level
    quest_label.text = "BOSS: Custode delle Rovine • PIANO %d/3" % dungeon_level

func _exit_dungeon() -> void:
    dungeon_active = false
    dungeon_level = 0
    if enemy_node and is_instance_valid(enemy_node):
        enemy_node.queue_free()
    enemy_node = null
    hero.global_position = Vector3(0, 0.2, -20)
    status_label.text = "DUNGEON COMPLETATO! RICOMPENSA OTTENUTA"
    quest_label.text = "CONTRATTO: creature %d/3 • completati: %d" % [quest_progress, quest_completions]
    _save_progress()
    status_label.text = "DUNGEON COMPLETATO! RICOMPENSA OTTENUTA"

func _create_tree(pos: Vector3, s: float) -> void:
    var tree := Node3D.new()
    tree.position = pos
    tree.scale = Vector3.ONE * s
    add_child(tree)
    var trunk := CylinderMesh.new()
    trunk.top_radius = 0.15
    trunk.bottom_radius = 0.27
    trunk.height = 2.6
    _add_mesh(tree, trunk, _mat(Color(0.20, 0.12, 0.07)), Vector3(0, 1.3, 0))
    for j in range(3):
        var crown := SphereMesh.new()
        crown.radius = 0.95 - j * 0.12
        crown.height = 1.75
        var leaf_color := Color(0.075 + j * 0.012, 0.16 + j * 0.018, 0.095 + j * 0.012)
        var crown_node := _add_mesh(tree, crown, _mat(leaf_color), Vector3(randf_range(-0.35, 0.35), 2.55 + j * 0.43, randf_range(-0.25, 0.25)))
        crown_node.scale = Vector3(randf_range(0.85, 1.25), randf_range(0.85, 1.15), randf_range(0.85, 1.2))
    for k in range(3):
        var small_crown := SphereMesh.new()
        small_crown.radius = 0.72
        small_crown.height = 1.35
        var cluster := _add_mesh(tree, small_crown, _mat(Color(0.07, 0.15, 0.09)), Vector3(randf_range(-0.65, 0.65), randf_range(2.4, 3.8), randf_range(-0.55, 0.55)))
        cluster.scale = Vector3(1.0, 0.9, 1.0)

func _create_ruins() -> void:
    var stone := _mat(Color(0.35, 0.32, 0.29))
    var shadow_stone := _mat(Color(0.20, 0.21, 0.22))
    for side in [-1.0, 1.0]:
        _box(self, Vector3(1.0, 7.0, 1.2), stone, Vector3(side * 8, 3.5, -31))
        _box(self, Vector3(1.4, 0.45, 1.6), shadow_stone, Vector3(side * 8, 7.1, -31))
    _box(self, Vector3(15, 0.8, 1.0), stone, Vector3(0, 5.2, -31))
    _box(self, Vector3(3.2, 4.0, 0.8), shadow_stone, Vector3(0, 2, -31))
    _box(self, Vector3(3.7, 0.4, 1.1), stone, Vector3(0, 4.15, -31))

func _create_player() -> void:
    hero = CharacterBody3D.new()
    hero.name = "Player"
    hero.position = Vector3(0, 0.16, 5)
    var col := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.38
    capsule_shape.height = 1.85
    col.shape = capsule_shape
    col.position.y = 0.95
    hero.add_child(col)
    add_child(hero)

    hero_visual = Node3D.new()
    hero.add_child(hero_visual)
    race_visual = Node3D.new()
    hero_visual.add_child(race_visual)
    armor_material = _mat(Color(0.15, 0.22, 0.34), 0.45, 0.45)
    var armor := armor_material
    var leather := _mat(Color(0.22, 0.12, 0.07))
    skin_material = _mat(Color(0.72, 0.49, 0.34))
    var skin := skin_material
    var gold := _mat(Color(0.75, 0.49, 0.15), 0.3, 0.65)
    var cape_mat := _mat(Color(0.48, 0.07, 0.10))
    var torso := CapsuleMesh.new()
    torso.radius = 0.34
    torso.height = 0.95
    _add_mesh(hero_visual, torso, armor, Vector3(0, 1.25, 0))
    var chest_plate := CapsuleMesh.new()
    chest_plate.radius = 0.245
    chest_plate.height = 0.66
    var chest_node := _add_mesh(hero_visual, chest_plate, _mat(Color(0.25, 0.34, 0.48), 0.32, 0.72), Vector3(0, 1.34, -0.245))
    chest_node.scale = Vector3(1.0, 1.0, 0.34)
    var belt := _box(hero_visual, Vector3(0.62, 0.12, 0.43), leather, Vector3(0, 0.88, 0))
    var belt_buckle := _box(hero_visual, Vector3(0.13, 0.15, 0.06), gold, Vector3(0, 0.89, -0.24))
    var head := SphereMesh.new()
    head.radius = 0.23
    head.height = 0.46
    _add_mesh(hero_visual, head, skin, Vector3(0, 1.98, 0))
    var helm := SphereMesh.new()
    helm.radius = 0.27
    helm.height = 0.25
    var helmet := _add_mesh(hero_visual, helm, gold, Vector3(0, 2.15, 0))
    helmet.scale.y = 0.65
    for side in [-1.0, 1.0]:
        var arm := CapsuleMesh.new()
        arm.radius = 0.13
        arm.height = 0.72
        var an := _add_mesh(hero_visual, arm, armor, Vector3(side * 0.43, 1.28, 0))
        an.rotation.z = side * -0.22
        var leg := CapsuleMesh.new()
        leg.radius = 0.15
        leg.height = 0.72
        var leg_node := _add_mesh(hero_visual, leg, leather, Vector3(side * 0.19, 0.48, 0))
        if side < 0:
            left_arm = an
            left_leg = leg_node
        else:
            right_arm = an
            right_leg = leg_node
        var shoulder := SphereMesh.new()
        shoulder.radius = 0.2
        var shoulder_node := _add_mesh(hero_visual, shoulder, gold, Vector3(side * 0.42, 1.58, 0))
        shoulder_node.scale = Vector3(1.25, 0.78, 1.0)
        var forearm_guard := _box(hero_visual, Vector3(0.22, 0.34, 0.25), _mat(Color(0.18, 0.25, 0.36), 0.38, 0.55), Vector3(side * 0.48, 0.98, -0.02))
        forearm_guard.rotation.z = side * -0.16
        var boot := _box(hero_visual, Vector3(0.32, 0.24, 0.42), leather, Vector3(side * 0.19, 0.16, -0.06))
    var cape := _box(hero_visual, Vector3(0.62, 0.85, 0.09), cape_mat, Vector3(0, 1.15, 0.30))
    cape.rotation.x = -0.12
    var blade := BoxMesh.new()
    blade.size = Vector3(0.075, 0.88, 0.035)
    sword_node = _add_mesh(hero_visual, blade, _mat(Color(0.72, 0.82, 0.91), 0.18, 0.88), Vector3(0.62, 1.34, -0.08))
    sword_node.rotation.z = -0.24
    var sword_guard := BoxMesh.new()
    sword_guard.size = Vector3(0.34, 0.075, 0.09)
    var guard_node := _add_mesh(hero_visual, sword_guard, gold, Vector3(0.62, 0.88, -0.08))
    guard_node.rotation.z = -0.24
    var grip := CylinderMesh.new()
    grip.top_radius = 0.045
    grip.bottom_radius = 0.045
    grip.height = 0.28
    var grip_node := _add_mesh(hero_visual, grip, leather, Vector3(0.62, 0.70, -0.08))
    grip_node.rotation.z = -0.24
    var pommel := SphereMesh.new()
    pommel.radius = 0.075
    _add_mesh(hero_visual, pommel, gold, Vector3(0.62, 0.54, -0.08))

    camera_pivot = Node3D.new()
    camera_pivot.name = "CameraPivot"
    camera_pivot.position = hero.global_position + Vector3(0, 1.45, 0)
    add_child(camera_pivot)
    camera_pivot.rotation.y = camera_yaw
    var camera := Camera3D.new()
    camera.position = Vector3(0, 0, camera_distance)
    camera.rotation.x = camera_pitch
    camera.current = true
    camera.fov = 62
    camera_pivot.add_child(camera)

func _create_enemy(pos: Vector3) -> void:
    enemy_max_hp = maxf(enemy_hp, 1.0)
    if dungeon_active:
        enemy_kind = "guardian"
        enemy_damage = 16.0
        enemy_speed = 1.35
        enemy_attack_range = 2.35
    else:
        var variant := monster_kills % 3
        if variant == 1:
            enemy_kind = "brute"
            enemy_hp = 145.0
            enemy_max_hp = enemy_hp
            enemy_damage = 13.0
            enemy_speed = 1.15
            enemy_attack_range = 2.0
        elif variant == 2:
            enemy_kind = "wraith"
            enemy_hp = 85.0
            enemy_max_hp = enemy_hp
            enemy_damage = 6.0
            enemy_speed = 2.45
            enemy_attack_range = 1.8
        else:
            enemy_kind = "ghoul"
            enemy_damage = 8.0
            enemy_speed = 1.65
            enemy_attack_range = 1.9
    enemy_special_timer = 5.0
    var enemy := Node3D.new()
    enemy_node = enemy
    enemy.position = pos
    add_child(enemy)
    var body := CapsuleMesh.new()
    body.radius = 0.38 if enemy_kind != "brute" else 0.52
    body.height = 1.45 if enemy_kind != "brute" else 1.75
    var body_color := Color(0.20, 0.12, 0.16)
    var head_color := Color(0.62, 0.58, 0.47)
    if enemy_kind == "brute":
        body_color = Color(0.34, 0.12, 0.07)
        head_color = Color(0.72, 0.35, 0.18)
    elif enemy_kind == "wraith":
        body_color = Color(0.08, 0.24, 0.34)
        head_color = Color(0.22, 0.75, 0.88)
    elif enemy_kind == "guardian":
        body_color = Color(0.22, 0.24, 0.32)
        head_color = Color(0.78, 0.58, 0.18)
    _add_mesh(enemy, body, _mat(body_color, 0.6, 0.2), Vector3(0, 0.95, 0))
    var skull := SphereMesh.new()
    skull.radius = 0.28 if enemy_kind != "brute" else 0.36
    skull.height = 0.48
    var head_mat := _mat(head_color, 0.55, 0.25)
    if enemy_kind == "wraith" or enemy_kind == "guardian":
        head_mat.emission_enabled = true
        head_mat.emission = head_color
        head_mat.emission_energy_multiplier = 0.65
    _add_mesh(enemy, skull, head_mat, Vector3(0, 1.9, 0))
    for side in [-1.0, 1.0]:
        var horn := PrismMesh.new()
        horn.size = Vector3(0.18, 0.55, 0.18)
        var hn := _add_mesh(enemy, horn, _mat(head_color, 0.45, 0.3), Vector3(side * 0.2, 2.22, 0))
        hn.rotation.z = side * -0.35
        var eye := SphereMesh.new()
        eye.radius = 0.055
        eye.height = 0.07
        var eye_mat := _mat(Color(1.0, 0.18, 0.035), 0.2, 0.1)
        eye_mat.emission_enabled = true
        eye_mat.emission = Color(1.0, 0.045, 0.008)
        eye_mat.emission_energy_multiplier = 2.2
        _add_mesh(enemy, eye, eye_mat, Vector3(side * 0.105, 1.96, -0.245))
        var shoulder_mesh := SphereMesh.new()
        shoulder_mesh.radius = 0.27 if enemy_kind != "brute" else 0.36
        var shoulder_node := _add_mesh(enemy, shoulder_mesh, _mat(body_color.darkened(0.22), 0.72, 0.18), Vector3(side * 0.43, 1.42, 0))
        shoulder_node.scale = Vector3(1.2, 0.8, 0.95)
        var arm_mesh := CapsuleMesh.new()
        arm_mesh.radius = 0.12 if enemy_kind != "brute" else 0.17
        arm_mesh.height = 0.72
        var arm_node := _add_mesh(enemy, arm_mesh, _mat(body_color.lightened(0.08)), Vector3(side * 0.48, 0.92, 0))
        arm_node.rotation.z = side * -0.22
    var hp_back := BoxMesh.new()
    hp_back.size = Vector3(1.0, 0.09, 0.06)
    _add_mesh(enemy, hp_back, _mat(Color(0.08, 0.04, 0.04)), Vector3(0, 2.62, 0))
    var hp_front := BoxMesh.new()
    hp_front.size = Vector3(0.96, 0.055, 0.07)
    var hp_color := Color(0.72, 0.08, 0.10) if enemy_kind != "wraith" else Color(0.05, 0.72, 0.9)
    enemy_hp_fill = _add_mesh(enemy, hp_front, _mat(hp_color, 0.45), Vector3(0, 2.62, -0.04))
    enemy_hp_fill.scale.x = maxf(0.001, enemy_hp / enemy_max_hp)

func _create_merchant() -> void:
    var merchant := Node3D.new()
    merchant.position = merchant_position
    add_child(merchant)
    var robe := CapsuleMesh.new()
    robe.radius = 0.42
    robe.height = 1.45
    _add_mesh(merchant, robe, _mat(Color(0.28, 0.20, 0.42)), Vector3(0, 0.82, 0))
    var head := SphereMesh.new()
    head.radius = 0.28
    _add_mesh(merchant, head, _mat(Color(0.72, 0.52, 0.38)), Vector3(0, 1.72, 0))
    var hood := SphereMesh.new()
    hood.radius = 0.34
    hood.height = 0.38
    _add_mesh(merchant, hood, _mat(Color(0.12, 0.10, 0.18)), Vector3(0, 1.88, 0.03))
    var sign_mesh := BoxMesh.new()
    sign_mesh.size = Vector3(0.9, 0.55, 0.12)
    _add_mesh(merchant, sign_mesh, _mat(Color(0.48, 0.29, 0.12)), Vector3(0, 2.45, 0))

func _create_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var panel := PanelContainer.new()
    panel.position = Vector2(14, 14)
    panel.size = Vector2(330, 92)
    layer.add_child(panel)
    var vbox := VBoxContainer.new()
    panel.add_child(vbox)
    status_label = Label.new()
    status_label.text = "ETERNAL REALMS  •  AVVENTURA"
    status_label.add_theme_font_size_override("font_size", 17)
    vbox.add_child(status_label)
    var hp := Label.new()
    hp.text = "VITALITÀ"
    hp.add_theme_font_size_override("font_size", 12)
    vbox.add_child(hp)
    var bar_bg := ColorRect.new()
    bar_bg.color = Color(0.12, 0.08, 0.08)
    bar_bg.custom_minimum_size = Vector2(290, 12)
    vbox.add_child(bar_bg)
    health_fill = ColorRect.new()
    health_fill.color = Color(0.68, 0.12, 0.15)
    health_fill.size = Vector2(290, 12)
    bar_bg.add_child(health_fill)
    var attack := Button.new()
    attack.text = "⚔  ATTACCA"
    attack.position = Vector2(380, 1080)
    attack.size = Vector2(160, 100)
    attack.add_theme_font_size_override("font_size", 20)
    attack.pressed.connect(_attack)
    layer.add_child(attack)
    special_button = Button.new()
    special_button.text = "ABILITÀ"
    special_button.position = Vector2(550, 1080)
    special_button.size = Vector2(160, 100)
    special_button.add_theme_font_size_override("font_size", 20)
    special_button.pressed.connect(_use_special_ability)
    layer.add_child(special_button)
    auto_button = Button.new()
    auto_button.text = "AUTO: OFF"
    auto_button.position = Vector2(380, 990)
    auto_button.size = Vector2(160, 64)
    auto_button.add_theme_font_size_override("font_size", 17)
    auto_button.pressed.connect(_toggle_auto_combat)
    layer.add_child(auto_button)
    quest_label = Label.new()
    quest_label.text = "CONTRATTO: creature %d/3 • completati: %d" % [quest_progress, quest_completions]
    quest_label.position = Vector2(14, 136)
    quest_label.add_theme_font_size_override("font_size", 14)
    layer.add_child(quest_label)
    var merchant_button := Button.new()
    merchant_button.text = "MERCANTE"
    merchant_button.position = Vector2(14, 235)
    merchant_button.size = Vector2(130, 58)
    merchant_button.pressed.connect(_buy_potion)
    layer.add_child(merchant_button)
    var save_button := Button.new()
    save_button.text = "SALVA"
    save_button.position = Vector2(155, 170)
    save_button.size = Vector2(130, 58)
    save_button.pressed.connect(_save_progress)
    layer.add_child(save_button)
    var inventory_button := Button.new()
    inventory_button.text = "ZAINO"
    inventory_button.position = Vector2(14, 170)
    inventory_button.size = Vector2(130, 58)
    inventory_button.pressed.connect(_toggle_inventory)
    layer.add_child(inventory_button)
    inventory_panel = PanelContainer.new()
    inventory_panel.position = Vector2(14, 300)
    inventory_panel.size = Vector2(310, 340)
    inventory_panel.visible = false
    layer.add_child(inventory_panel)
    var inventory_box := VBoxContainer.new()
    inventory_panel.add_child(inventory_box)
    inventory_label = Label.new()
    inventory_label.text = "INVENTARIO\\nVuoto"
    inventory_box.add_child(inventory_label)
    var equip_weapon_button := Button.new()
    equip_weapon_button.text = "EQUIPAGGIA ARMA"
    equip_weapon_button.pressed.connect(_equip_weapon)
    inventory_box.add_child(equip_weapon_button)
    var equip_armor_button := Button.new()
    equip_armor_button.text = "EQUIPAGGIA ARMATURA"
    equip_armor_button.pressed.connect(_equip_armor)
    inventory_box.add_child(equip_armor_button)
    var use_potion_button := Button.new()
    use_potion_button.text = "USA POZIONE (+35 HP)"
    use_potion_button.pressed.connect(_use_potion)
    inventory_box.add_child(use_potion_button)
    var buy_weapon_button := Button.new()
    buy_weapon_button.text = "COMPRA SPADA RUNICA (80 ORO)"
    buy_weapon_button.pressed.connect(_buy_rune_sword)
    inventory_box.add_child(buy_weapon_button)
    var buy_armor_button := Button.new()
    buy_armor_button.text = "COMPRA ARMATURA RUNICA (70 ORO)"
    buy_armor_button.pressed.connect(_buy_rune_armor)
    inventory_box.add_child(buy_armor_button)
    var open_chest_button := Button.new()
    open_chest_button.text = "APRI CASSA DEL CACCIATORE"
    open_chest_button.pressed.connect(_open_hunter_chest)
    inventory_box.add_child(open_chest_button)
    xp_label = Label.new()
    xp_label.text = "LIVELLO 1  •  ESPERIENZA 0/100"
    xp_label.position = Vector2(14, 112)
    xp_label.add_theme_font_size_override("font_size", 14)
    layer.add_child(xp_label)
    restart_button = Button.new()
    restart_button.text = "RIPROVA"
    restart_button.position = Vector2(250, 560)
    restart_button.size = Vector2(220, 90)
    restart_button.visible = false
    restart_button.pressed.connect(_restart_game)
    layer.add_child(restart_button)
    var build_panel := PanelContainer.new()
    build_panel.position = Vector2(370, 14)
    build_panel.size = Vector2(330, 180)
    layer.add_child(build_panel)
    var build_box := VBoxContainer.new()
    build_panel.add_child(build_box)
    build_label = Label.new()
    build_label.text = "EROE: UMANO • GUERRIERO"
    build_box.add_child(build_label)
    race_select = OptionButton.new()
    for race in ["Umano", "Elfo", "Elfo oscuro", "Licantropo", "Vampiro", "Non morto"]:
        race_select.add_item(race)
    build_box.add_child(race_select)
    class_select = OptionButton.new()
    for hero_class in ["Guerriero", "Mago", "Paladino", "Assassino", "Druido"]:
        class_select.add_item(hero_class)
    build_box.add_child(class_select)
    var apply_build := Button.new()
    apply_build.text = "APPLICA PERSONAGGIO"
    apply_build.pressed.connect(_apply_character_build)
    build_box.add_child(apply_build)
    var help := Label.new()
    help.text = "TRASCINA A SINISTRA PER MUOVERTI"
    help.position = Vector2(18, 1190)
    help.add_theme_font_size_override("font_size", 12)
    layer.add_child(help)

func _camera_touch_positions() -> Array[Vector2]:
    var positions: Array[Vector2] = []
    var screen_width := get_viewport().get_visible_rect().size.x
    for touch_id in active_touches:
        var p: Vector2 = active_touches[touch_id]
        if p.x >= screen_width * 0.48:
            positions.append(p)
    return positions

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch:
        if event.pressed:
            active_touches[event.index] = event.position
            var screen_width := get_viewport().get_visible_rect().size.x
            if event.position.x < screen_width * 0.48 and move_touch_id < 0:
                move_touch_id = event.index
                touch_origin = event.position
                move_vector = Vector2.ZERO
            elif event.position.x >= screen_width * 0.48 and camera_touch_id < 0:
                camera_touch_id = event.index
                camera_touch_last = event.position
            var right_touches := _camera_touch_positions()
            if right_touches.size() >= 2:
                pinch_active = true
                pinch_last_distance = right_touches[0].distance_to(right_touches[1])
        else:
            active_touches.erase(event.index)
            if event.index == move_touch_id:
                move_touch_id = -1
                move_vector = Vector2.ZERO
            if event.index == camera_touch_id:
                camera_touch_id = -1
            var right_touches := _camera_touch_positions()
            if right_touches.size() < 2:
                pinch_active = false
                pinch_last_distance = 0.0
                if camera_touch_id >= 0 and active_touches.has(camera_touch_id):
                    camera_touch_last = active_touches[camera_touch_id]
    elif event is InputEventScreenDrag:
        active_touches[event.index] = event.position
        var right_touches := _camera_touch_positions()
        if right_touches.size() >= 2:
            pinch_active = true
            var current_distance := right_touches[0].distance_to(right_touches[1])
            if pinch_last_distance > 1.0 and current_distance > 1.0:
                camera_distance = clampf(camera_distance * pinch_last_distance / current_distance, 4.2, 10.5)
                if camera_pivot and camera_pivot.get_child_count() > 0:
                    var zoom_camera := camera_pivot.get_child(0) as Camera3D
                    if zoom_camera:
                        zoom_camera.position.z = camera_distance
            pinch_last_distance = current_distance
        else:
            if pinch_active:
                pinch_active = false
                pinch_last_distance = 0.0
                camera_touch_last = event.position
            if event.index == move_touch_id:
                var d: Vector2 = event.position - touch_origin
                move_vector = Vector2(clampf(d.x / 78.0, -1.0, 1.0), clampf(d.y / 78.0, -1.0, 1.0))
                if move_vector.length() > 1.0:
                    move_vector = move_vector.normalized()
            elif event.index == camera_touch_id and not pinch_active:
                var look_delta: Vector2 = event.position - camera_touch_last
                camera_touch_last = event.position
                camera_yaw = wrapf(camera_yaw - look_delta.x * camera_sensitivity, -PI, PI)
                camera_pitch = clampf(camera_pitch - look_delta.y * 0.0030, -0.62, -0.16)
                if camera_pivot:
                    camera_pivot.rotation.y = camera_yaw
                    var cam := camera_pivot.get_child(0) as Camera3D
                    if cam:
                        cam.rotation.x = camera_pitch
    elif event is InputEventKey and event.pressed and event.keycode == KEY_SPACE:
        _attack()

func _toggle_auto_combat() -> void:
    auto_combat = not auto_combat
    if auto_button:
        auto_button.text = "AUTO: ON" if auto_combat else "AUTO: OFF"
    status_label.text = "COMBATTIMENTO AUTOMATICO ATTIVO" if auto_combat else "COMBATTIMENTO MANUALE"

func _physics_process(delta: float) -> void:
    if is_dead:
        return
    world_time += delta
    dungeon_notice_cooldown = maxf(0.0, dungeon_notice_cooldown - delta)
    if not dungeon_active and hero.global_position.distance_to(Vector3(0, 0, -25)) < 3.0 and dungeon_notice_cooldown <= 0.0:
        dungeon_notice_cooldown = 3.0
        _enter_dungeon()
    if dungeon_active:
        hero.global_position.x = clampf(hero.global_position.x, dungeon_arena_position.x - 9.5, dungeon_arena_position.x + 9.5)
        hero.global_position.z = clampf(hero.global_position.z, dungeon_arena_position.z - 9.5, dungeon_arena_position.z + 9.5)
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    special_cooldown = maxf(0.0, special_cooldown - delta)
    if special_button:
        special_button.disabled = special_cooldown > 0.0
        special_button.text = "ABILITÀ (%.0f)" % special_cooldown if special_cooldown > 0.0 else "ABILITÀ"
    var input_dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
    if move_touch_id >= 0:
        input_dir = move_vector
    if input_dir.length() > 1.0:
        input_dir = input_dir.normalized()
    var direction := Basis(Vector3.UP, camera_yaw) * Vector3(input_dir.x, 0, input_dir.y)
    if auto_combat and move_touch_id < 0 and input_dir.length() < 0.08 and enemy_node and is_instance_valid(enemy_node):
        var target_offset: Vector3 = enemy_node.global_position - hero.global_position
        target_offset.y = 0.0
        var target_distance := target_offset.length()
        if target_distance > 2.45 and target_distance < 18.0:
            direction = target_offset.normalized()
        elif target_distance <= 3.2:
            hero.rotation.y = atan2(target_offset.x, target_offset.z)
    if direction.length() > 0.08:
        direction = direction.normalized()
        var target_yaw := atan2(direction.x, direction.z)
        hero.rotation.y = lerp_angle(hero.rotation.y, target_yaw, minf(1.0, 14.0 * delta))
        hero.velocity.x = move_toward(hero.velocity.x, direction.x * hero_speed, 24.0 * delta)
        hero.velocity.z = move_toward(hero.velocity.z, direction.z * hero_speed, 24.0 * delta)
        hero_visual.position.y = 0.03 + absf(sin(world_time * 10.0)) * 0.035
        left_arm.rotation.x = sin(world_time * 10.0) * 0.48
        right_arm.rotation.x = -sin(world_time * 10.0) * 0.48
        left_leg.rotation.x = -sin(world_time * 10.0) * 0.42
        right_leg.rotation.x = sin(world_time * 10.0) * 0.42
    else:
        hero.velocity.x = move_toward(hero.velocity.x, 0.0, 28.0 * delta)
        hero.velocity.z = move_toward(hero.velocity.z, 0.0, 28.0 * delta)
        hero_visual.position.y = sin(world_time * 1.8) * 0.015
        left_arm.rotation.x = sin(world_time * 1.8) * 0.035
        right_arm.rotation.x = -sin(world_time * 1.8) * 0.035
        left_leg.rotation.x = 0.0
        right_leg.rotation.x = 0.0
    hero.velocity.y -= 20.0 * delta
    hero.move_and_slide()
    if camera_pivot:
        var camera_target := hero.global_position + Vector3(0, 1.45, 0)
        camera_pivot.global_position = camera_pivot.global_position.lerp(camera_target, 1.0 - exp(-12.0 * delta))

    auto_attack_timer = maxf(0.0, auto_attack_timer - delta)
    if auto_combat and enemy_node and is_instance_valid(enemy_node) and auto_attack_timer <= 0.0 and hero.global_position.distance_to(enemy_node.global_position) <= 3.2:
        _attack()
        auto_attack_timer = 0.65

    if attack_anim > 0.0:
        attack_anim = maxf(0.0, attack_anim - delta)
        if sword_node:
            sword_node.rotation.z = lerpf(-0.24, -2.0, 1.0 - attack_anim / 0.28)
    elif sword_node:
        sword_node.rotation.z = lerpf(sword_node.rotation.z, -0.24, delta * 12.0)

    if enemy_node and is_instance_valid(enemy_node):
        var to_hero := hero.global_position - enemy_node.global_position
        var distance := to_hero.length()
        if distance > 1.65 and distance < 15.0:
            var chase := Vector3(to_hero.x, 0, to_hero.z).normalized()
            enemy_node.position += chase * delta * enemy_speed
            if dungeon_active:
                enemy_node.position.x = clampf(enemy_node.position.x, dungeon_arena_position.x - 9.0, dungeon_arena_position.x + 9.0)
                enemy_node.position.z = clampf(enemy_node.position.z, dungeon_arena_position.z - 9.0, dungeon_arena_position.z + 9.0)
            enemy_node.rotation.y = atan2(chase.x, chase.z)
        enemy_attack_timer = maxf(0.0, enemy_attack_timer - delta)
        enemy_special_timer = maxf(0.0, enemy_special_timer - delta)
        if distance < enemy_attack_range and enemy_attack_timer <= 0.0:
            enemy_attack_timer = 1.75 if enemy_kind == "brute" else 1.35
            var incoming_damage := enemy_damage
            if enemy_kind == "guardian" and enemy_special_timer <= 0.0:
                incoming_damage = 24.0
                enemy_special_timer = 6.0
                status_label.text = "IL CUSTODE PREPARA UN COLPO DEVASTANTE!"
            elif enemy_kind == "wraith":
                incoming_damage = 5.0
                hero_hp = minf(100.0, hero_hp + 3.0)
                status_label.text = "SPIRITO: ASSALTO RAPIDO"
            elif enemy_kind == "brute":
                status_label.text = "BRUTO: COLPO PESANTE!"
            else:
                status_label.text = "ATTENZIONE! IL NEMICO TI ATTACCA"
            hero_hp = maxf(0.0, hero_hp - maxf(1.0, incoming_damage - armor_reduction))
            if health_fill:
                health_fill.size.x = 290.0 * hero_hp / 100.0
            if hero_hp <= 0.0:
                is_dead = true
                status_label.text = "SEI STATO SCONFITTO"
                restart_button.visible = true
        if enemy_hp_fill:
            enemy_hp_fill.scale.x = maxf(0.001, enemy_hp / enemy_max_hp)
        if enemy_hp <= 0.0:
            enemy_node.queue_free()
            enemy_node = null
            xp += 50
            if xp >= 100:
                xp -= 100
                hero_level += 1
                hero_hp = 100.0
                if health_fill:
                    health_fill.size.x = 290.0
                status_label.text = "LIVELLO AUMENTATO!"
            else:
                status_label.text = "NEMICO SCONFITTO! +50 XP"
            xp_label.text = "LIVELLO %d  •  ESPERIENZA %d/100" % [hero_level, xp]
            _grant_monster_rewards()

func _apply_character_build() -> void:
    var race := race_select.get_item_text(race_select.selected)
    var hero_class := class_select.get_item_text(class_select.selected)
    var race_colors := {
        "Umano": Color(0.72, 0.49, 0.34),
        "Elfo": Color(0.48, 0.68, 0.52),
        "Elfo oscuro": Color(0.30, 0.24, 0.42),
        "Licantropo": Color(0.48, 0.34, 0.25),
        "Vampiro": Color(0.78, 0.72, 0.70),
        "Non morto": Color(0.48, 0.58, 0.43)
    }
    var armor_colors := {
        "Guerriero": Color(0.15, 0.22, 0.34),
        "Mago": Color(0.22, 0.12, 0.42),
        "Paladino": Color(0.58, 0.48, 0.20),
        "Assassino": Color(0.12, 0.14, 0.18),
        "Druido": Color(0.16, 0.32, 0.18)
    }
    skin_material.albedo_color = race_colors[race]
    armor_material.albedo_color = armor_colors[hero_class]
    hero_class_name = hero_class
    for child in race_visual.get_children():
        child.queue_free()
    var feature_mat := _mat(race_colors[race], 0.65)
    if race == "Elfo" or race == "Elfo oscuro":
        for side in [-1.0, 1.0]:
            var ear := PrismMesh.new()
            ear.size = Vector3(0.32, 0.13, 0.12)
            var ear_node := _add_mesh(race_visual, ear, feature_mat, Vector3(side * 0.29, 1.98, 0))
            ear_node.rotation.z = side * -0.22
    elif race == "Licantropo":
        for side in [-1.0, 1.0]:
            var claw := PrismMesh.new()
            claw.size = Vector3(0.13, 0.34, 0.13)
            var claw_node := _add_mesh(race_visual, claw, feature_mat, Vector3(side * 0.46, 1.02, -0.06))
            claw_node.rotation.z = side * 0.18
    elif race == "Vampiro":
        var collar := _box(race_visual, Vector3(0.56, 0.52, 0.12), _mat(Color(0.28, 0.015, 0.035)), Vector3(0, 1.54, 0.29))
        collar.rotation.x = -0.18
    elif race == "Non morto":
        var eye_mat := _mat(Color(0.15, 0.85, 0.35), 0.25)
        eye_mat.emission_enabled = true
        eye_mat.emission = Color(0.05, 0.6, 0.15)
        for side in [-1.0, 1.0]:
            var eye := SphereMesh.new()
            eye.radius = 0.045
            _add_mesh(race_visual, eye, eye_mat, Vector3(side * 0.09, 2.0, -0.205))
    hero_speed = 4.8
    hero_damage = 34.0
    match hero_class:
        "Guerriero":
            hero_damage = 42.0
        "Mago":
            hero_damage = 50.0
            hero_speed = 4.4
        "Paladino":
            hero_hp = minf(120.0, hero_hp + 20.0)
        "Assassino":
            hero_speed = 5.8
            hero_damage = 30.0
        "Druido":
            hero_hp = minf(120.0, hero_hp + 10.0)
            hero_speed = 5.0
    base_hero_damage = hero_damage
    _apply_equipment_stats()
    build_label.text = "EROE: %s • %s" % [race.to_upper(), hero_class.to_upper()]
    status_label.text = "PERSONAGGIO AGGIORNATO"
    if health_fill:
        health_fill.size.x = 290.0 * minf(hero_hp, 100.0) / 100.0

func _use_special_ability() -> void:
    if is_dead or special_cooldown > 0.0:
        return
    special_cooldown = 12.0
    match hero_class_name:
        "Mago":
            if enemy_node and is_instance_valid(enemy_node) and hero.global_position.distance_to(enemy_node.global_position) < 8.0:
                enemy_hp = maxf(0.0, enemy_hp - 65.0)
                status_label.text = "ESPLOSIONE ARCANA!"
            else:
                status_label.text = "ENERGIA ARCANA RICARICATA"
        "Paladino":
            hero_hp = minf(100.0, hero_hp + 35.0)
            status_label.text = "LUCE SACRA: +35 VITALITÀ"
        "Assassino":
            var forward := -hero.global_transform.basis.z
            hero.global_position += forward * 3.2
            status_label.text = "SCATTO OMBRA!"
        "Druido":
            hero_hp = minf(100.0, hero_hp + 25.0)
            if enemy_node and is_instance_valid(enemy_node) and hero.global_position.distance_to(enemy_node.global_position) < 7.0:
                enemy_hp = maxf(0.0, enemy_hp - 25.0)
            status_label.text = "RADICI VITALI!"
        _:
            if enemy_node and is_instance_valid(enemy_node) and hero.global_position.distance_to(enemy_node.global_position) < 4.0:
                enemy_hp = maxf(0.0, enemy_hp - 55.0)
            status_label.text = "COLPO DEVASTANTE!"
    if health_fill:
        health_fill.size.x = 290.0 * hero_hp / 100.0
    if enemy_hp_fill and enemy_node and is_instance_valid(enemy_node):
        enemy_hp_fill.scale.x = maxf(0.001, enemy_hp / enemy_max_hp)
    if enemy_node and is_instance_valid(enemy_node) and enemy_hp <= 0.0:
        enemy_node.queue_free()
        enemy_node = null
        xp += 50
        if xp >= 100:
            xp -= 100
            hero_level += 1
        xp_label.text = "LIVELLO %d  •  ESPERIENZA %d/100" % [hero_level, xp]
        _grant_monster_rewards()

func _grant_monster_rewards() -> void:
    if dungeon_active:
        if dungeon_level < 3:
            gold_coins += 35
            inventory_items.append("Frammento runico")
            dungeon_level += 1
            _spawn_dungeon_boss()
            status_label.text = "PIANO SUPERATO! +35 ORO • PIANO %d/3" % (dungeon_level - 1)
            _refresh_inventory()
            _save_progress()
            return
        gold_coins += 150
        inventory_items.append("Reliquia del Custode")
        inventory_items.append("Cassa del cacciatore")
        _refresh_inventory()
        _save_progress()
        _exit_dungeon()
        return
    monster_kills += 1
    quest_progress += 1
    gold_coins += 10
    inventory_items.append("Pozione minore")
    if monster_kills == 1 and not inventory_items.has("Spada del viandante"):
        inventory_items.append("Spada del viandante")
    elif monster_kills == 2 and not inventory_items.has("Corazza rinforzata"):
        inventory_items.append("Corazza rinforzata")
    if quest_progress >= 3:
        quest_progress = 0
        quest_completions += 1
        gold_coins += 30
        inventory_items.append("Cassa del cacciatore")
        quest_label.text = "CONTRATTO COMPLETATO! +30 ORO • CASSA"
        status_label.text = "NUOVO CONTRATTO DISPONIBILE"
    else:
        quest_label.text = "CONTRATTO: creature %d/3 • completati: %d" % [quest_progress, quest_completions]
        status_label.text = "NUOVA CREATURA INDIVIDUATA"
    enemy_hp = 100.0
    var spawn_side := -3.8 if monster_kills % 2 == 1 else 3.8
    _create_enemy(Vector3(spawn_side, 0, -12.0 - float(monster_kills % 5) * 2.0))
    _refresh_inventory()
    _save_progress()

func _save_progress() -> void:
    var data := {
        "hero_level": hero_level,
        "xp": xp,
        "gold_coins": gold_coins,
        "monster_kills": monster_kills,
        "quest_progress": quest_progress,
        "quest_completions": quest_completions,
        "dungeon_level": dungeon_level,
        "dungeon_active": dungeon_active,
        "hero_hp": hero_hp,
        "race": race_select.get_item_text(race_select.selected) if race_select else "Umano",
        "hero_class": class_select.get_item_text(class_select.selected) if class_select else "Guerriero",
        "inventory_items": inventory_items,
        "equipped_weapon": equipped_weapon,
        "equipped_armor": equipped_armor
    }
    var file := FileAccess.open("user://eternal_realms_save.json", FileAccess.WRITE)
    if file:
        file.store_string(JSON.stringify(data))
        status_label.text = "PROGRESSI SALVATI"
    else:
        status_label.text = "ERRORE NEL SALVATAGGIO"

func _load_progress() -> void:
    if not FileAccess.file_exists("user://eternal_realms_save.json"):
        return
    var file := FileAccess.open("user://eternal_realms_save.json", FileAccess.READ)
    if not file:
        return
    var parsed = JSON.parse_string(file.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    hero_level = int(parsed.get("hero_level", 1))
    xp = int(parsed.get("xp", 0))
    gold_coins = int(parsed.get("gold_coins", 0))
    monster_kills = int(parsed.get("monster_kills", 0))
    quest_progress = int(parsed.get("quest_progress", monster_kills % 3))
    quest_completions = int(parsed.get("quest_completions", int(monster_kills / 3)))
    dungeon_level = int(parsed.get("dungeon_level", 0))
    var resume_dungeon := bool(parsed.get("dungeon_active", false)) and dungeon_level > 0
    if resume_dungeon:
        dungeon_level = clampi(dungeon_level, 1, 3)
    else:
        dungeon_level = 0
    hero_hp = clampf(float(parsed.get("hero_hp", 100.0)), 1.0, 100.0)
    var saved_race := str(parsed.get("race", "Umano"))
    var saved_class := str(parsed.get("hero_class", "Guerriero"))
    for i in range(race_select.item_count):
        if race_select.get_item_text(i) == saved_race:
            race_select.select(i)
    for i in range(class_select.item_count):
        if class_select.get_item_text(i) == saved_class:
            class_select.select(i)
    inventory_items.clear()
    for item in parsed.get("inventory_items", []):
        inventory_items.append(str(item))
    equipped_weapon = str(parsed.get("equipped_weapon", ""))
    equipped_armor = str(parsed.get("equipped_armor", ""))
    _apply_character_build()
    _apply_equipment_stats()
    hero_hp = clampf(float(parsed.get("hero_hp", 100.0)), 1.0, 100.0)
    if health_fill:
        health_fill.size.x = 290.0 * hero_hp / 100.0
    xp_label.text = "LIVELLO %d  •  ESPERIENZA %d/100" % [hero_level, xp]
    quest_label.text = "MISSIONE: sconfiggi 3 creature (%d/3)" % mini(monster_kills, 3)
    _refresh_inventory()
    if resume_dungeon:
        dungeon_active = true
        hero.global_position = dungeon_arena_position + Vector3(0, 0.2, 6)
        if enemy_node and is_instance_valid(enemy_node):
            enemy_node.queue_free()
        enemy_node = null
        _spawn_dungeon_boss()
        status_label.text = "DUNGEON RIPRESO • PIANO %d/3" % dungeon_level
    else:
        dungeon_active = false
        status_label.text = "PROGRESSI RIPRISTINATI"

func _apply_equipment_stats() -> void:
    weapon_bonus = 0.0
    if equipped_weapon == "Spada del viandante":
        weapon_bonus = 12.0
    elif equipped_weapon == "Spada runica":
        weapon_bonus = 22.0
    armor_reduction = 0.0
    if equipped_armor == "Corazza rinforzata":
        armor_reduction = 4.0
    elif equipped_armor == "Armatura runica":
        armor_reduction = 7.0
    hero_damage = base_hero_damage + weapon_bonus

func _buy_potion() -> void:
    if dungeon_active or hero.global_position.distance_to(merchant_position) > 4.5:
        status_label.text = "AVVICINATI AL MERCANTE PER COMPRARE"
        return
    if gold_coins < 25:
        status_label.text = "ORO INSUFFICIENTE: SERVONO 25 MONETE"
        return
    gold_coins -= 25
    inventory_items.append("Pozione minore")
    status_label.text = "POZIONE ACQUISTATA: -25 ORO"
    _refresh_inventory()
    _save_progress()

func _buy_rune_sword() -> void:
    if dungeon_active or hero.global_position.distance_to(merchant_position) > 4.5:
        status_label.text = "AVVICINATI AL MERCANTE PER COMPRARE"
        return
    if inventory_items.has("Spada runica"):
        status_label.text = "POSSIEDI GIÀ LA SPADA RUNICA"
        return
    if gold_coins < 80:
        status_label.text = "ORO INSUFFICIENTE: SERVONO 80 MONETE"
        return
    gold_coins -= 80
    inventory_items.append("Spada runica")
    status_label.text = "SPADA RUNICA ACQUISTATA"
    _refresh_inventory()
    _save_progress()

func _buy_rune_armor() -> void:
    if dungeon_active or hero.global_position.distance_to(merchant_position) > 4.5:
        status_label.text = "AVVICINATI AL MERCANTE PER COMPRARE"
        return
    if inventory_items.has("Armatura runica"):
        status_label.text = "POSSIEDI GIÀ L'ARMATURA RUNICA"
        return
    if gold_coins < 70:
        status_label.text = "ORO INSUFFICIENTE: SERVONO 70 MONETE"
        return
    gold_coins -= 70
    inventory_items.append("Armatura runica")
    status_label.text = "ARMATURA RUNICA ACQUISTATA"
    _refresh_inventory()
    _save_progress()

func _use_potion() -> void:
    if not inventory_items.has("Pozione minore"):
        status_label.text = "NON HAI POZIONI"
        return
    if hero_hp >= 100.0:
        status_label.text = "VITALITÀ GIÀ AL MASSIMO"
        return
    inventory_items.erase("Pozione minore")
    hero_hp = minf(100.0, hero_hp + 35.0)
    if health_fill:
        health_fill.size.x = 290.0 * hero_hp / 100.0
    status_label.text = "POZIONE USATA: +35 VITALITÀ"
    _refresh_inventory()
    _save_progress()

func _equip_weapon() -> void:
    if inventory_items.has("Spada runica"):
        equipped_weapon = "Spada runica"
        status_label.text = "SPADA RUNICA EQUIPAGGIATA: +22 DANNO"
    elif inventory_items.has("Spada del viandante"):
        equipped_weapon = "Spada del viandante"
        status_label.text = "SPADA DEL VIANDANTE EQUIPAGGIATA: +12 DANNO"
    else:
        status_label.text = "NON POSSIEDI UN'ARMA EQUIPAGGIABILE"
        return
    _apply_equipment_stats()
    _refresh_inventory()
    _save_progress()

func _equip_armor() -> void:
    if inventory_items.has("Armatura runica"):
        equipped_armor = "Armatura runica"
        status_label.text = "ARMATURA RUNICA EQUIPAGGIATA: -7 DANNO SUBITO"
    elif inventory_items.has("Corazza rinforzata"):
        equipped_armor = "Corazza rinforzata"
        status_label.text = "CORAZZA RINFORZATA: -4 DANNO SUBITO"
    else:
        status_label.text = "NON POSSIEDI UN'ARMATURA EQUIPAGGIABILE"
        return
    _apply_equipment_stats()
    _refresh_inventory()
    _save_progress()

func _open_hunter_chest() -> void:
    if not inventory_items.has("Cassa del cacciatore"):
        status_label.text = "NON HAI CASSE DA APRIRE"
        return
    inventory_items.erase("Cassa del cacciatore")
    var reward := randi_range(0, 4)
    match reward:
        0:
            gold_coins += 45
            status_label.text = "CASSA: TROVATE 45 MONETE D'ORO"
        1:
            inventory_items.append("Pozione minore")
            status_label.text = "CASSA: TROVATA UNA POZIONE"
        2:
            inventory_items.append("Frammento runico")
            status_label.text = "CASSA: TROVATO UN FRAMMENTO RUNICO"
        3:
            if not inventory_items.has("Spada runica"):
                inventory_items.append("Spada runica")
                status_label.text = "CASSA RARA: SPADA RUNICA!"
            else:
                gold_coins += 60
                status_label.text = "CASSA: 60 ORO (DOPPIONE CONVERTITO)"
        4:
            if not inventory_items.has("Armatura runica"):
                inventory_items.append("Armatura runica")
                status_label.text = "CASSA RARA: ARMATURA RUNICA!"
            else:
                gold_coins += 60
                status_label.text = "CASSA: 60 ORO (DOPPIONE CONVERTITO)"
    _refresh_inventory()
    _save_progress()

func _refresh_inventory() -> void:
    if inventory_label:
        var contents := "INVENTARIO\\nOro: %d\\nArma: %s\\nArmatura: %s\\n" % [gold_coins, equipped_weapon if equipped_weapon != "" else "Nessuna", equipped_armor if equipped_armor != "" else "Nessuna"]
        for item in inventory_items:
            contents += "• %s\\n" % item
        inventory_label.text = contents

func _toggle_inventory() -> void:
    inventory_panel.visible = not inventory_panel.visible
    _refresh_inventory()

func _restart_game() -> void:
    hero_hp = 100.0
    enemy_hp = 100.0
    dungeon_active = false
    dungeon_level = 0
    is_dead = false
    if health_fill:
        health_fill.size.x = 290.0
    if enemy_node and is_instance_valid(enemy_node):
        enemy_node.queue_free()
    _create_enemy(Vector3(3.8, 0, -12))
    restart_button.visible = false
    status_label.text = "ETERNAL REALMS  •  RITORNO ALL'AVVENTURA"
    hero.global_position = Vector3(0, 0.16, 5)
    hero.velocity = Vector3.ZERO

func _spawn_hit_effect(world_position: Vector3) -> void:
    var spark_mesh := SphereMesh.new()
    spark_mesh.radius = 0.16
    spark_mesh.height = 0.32
    var spark_material := _mat(Color(1.0, 0.42, 0.08), 0.25, 0.15)
    spark_material.emission_enabled = true
    spark_material.emission = Color(1.0, 0.16, 0.025)
    spark_material.emission_energy_multiplier = 2.5
    var spark := _add_mesh(self, spark_mesh, spark_material, world_position)
    spark.scale = Vector3(0.35, 0.35, 0.35)
    var effect_tween := create_tween()
    effect_tween.tween_property(spark, "scale", Vector3(2.0, 2.0, 2.0), 0.16)
    effect_tween.tween_callback(spark.queue_free)


func _attack() -> void:
    if is_dead:
        return
    if attack_cooldown > 0.0:
        return
    attack_cooldown = 0.55
    attack_anim = 0.28
    status_label.text = "ETERNAL REALMS  •  ATTACCO!"
    if enemy_node and is_instance_valid(enemy_node) and hero.global_position.distance_to(enemy_node.global_position) < 3.2:
        enemy_hp = maxf(0.0, enemy_hp - hero_damage)
        _spawn_hit_effect(enemy_node.global_position + Vector3(0, 1.05, 0))
        var hit_tween := enemy_node.create_tween()
        hit_tween.tween_property(enemy_node, "scale", Vector3(1.13, 0.92, 1.13), 0.07)
        hit_tween.tween_property(enemy_node, "scale", Vector3.ONE, 0.12)
        if enemy_hp_fill:
            enemy_hp_fill.scale.x = maxf(0.001, enemy_hp / enemy_max_hp)
        if enemy_hp <= 0.0:
            status_label.text = "NEMICO SCONFITTO!"
    var base_rotation := hero_visual.rotation.y
    var tween := create_tween()
    tween.tween_property(hero_visual, "rotation:y", base_rotation + 0.65, 0.12)
    tween.tween_property(hero_visual, "rotation:y", base_rotation, 0.18)