extends Node2D

# Eternal Realms — nuova base 2D mobile.
# Il vecchio prototipo 3D resta nel repository come riferimento.

var player_pos := Vector2.ZERO
var player_facing := Vector2.RIGHT
var player_speed := 245.0
var player_hp := 100.0
var player_max_hp := 100.0
var enemy_pos := Vector2(180, -90)
var enemy_hp := 100.0
var enemy_max_hp := 100.0
var enemy_speed := 82.0
var enemy_attack_timer := 0.0
var attack_timer := 0.0
var skill_timer := 0.0
var spawn_timer := 0.0
var hit_flash := 0.0
var camera_shake_timer := 0.0
var attack_anim_timer := 0.0
var skill_anim_timer := 0.0
var enemy_hit_flash := 0.0
var enemy_attack_anim := 0.0
var enemy_variant := 0
var enemy_damage := 9.0
var enemy_attack_interval := 1.15
var enemy_attack_range := 43.0
var xp := 0
var level := 1
var gold := 0
var kills := 0
var quest_progress := 0
var quest_completions := 0
var is_dead := false
var move_touch_id := -1
var touch_origin := Vector2.ZERO
var move_vector := Vector2.ZERO
var world_clock := 0.0
var floating_text := ""
var floating_timer := 0.0
var menu_open := false
var menu_tab := 0
var potion_count := 3
var sword_equipped := false
var sword_owned := false

const JOYSTICK_RADIUS := 76.0
const ATTACK_RADIUS := 58.0
const SKILL_RADIUS := 48.0
const HERO_SPRITE: Texture2D = preload("res://Assets/hero_ranger.svg")
const TREE_SPRITE: Texture2D = preload("res://Assets/tree_oak.svg")
const ENEMY_SPRITES: Array[Texture2D] = [
    preload("res://Assets/enemy_mossling.svg"),
    preload("res://Assets/enemy_crystal_guardian.svg"),
    preload("res://Assets/enemy_ember_stalker.svg")
]

func _ready() -> void:
    get_viewport().size_changed.connect(queue_redraw)
    set_process(true)
    _load_progress()
    _spawn_enemy()
    queue_redraw()

func _process(delta: float) -> void:
    world_clock += delta
    attack_timer = maxf(0.0, attack_timer - delta)
    skill_timer = maxf(0.0, skill_timer - delta)
    hit_flash = maxf(0.0, hit_flash - delta)
    camera_shake_timer = maxf(0.0, camera_shake_timer - delta)
    attack_anim_timer = maxf(0.0, attack_anim_timer - delta)
    skill_anim_timer = maxf(0.0, skill_anim_timer - delta)
    enemy_hit_flash = maxf(0.0, enemy_hit_flash - delta)
    enemy_attack_anim = maxf(0.0, enemy_attack_anim - delta)
    floating_timer = maxf(0.0, floating_timer - delta)
    spawn_timer = maxf(0.0, spawn_timer - delta)

    if not is_dead and not menu_open:
        var keyboard := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
        var direction := move_vector if move_touch_id >= 0 else keyboard
        var movement_strength := clampf(direction.length(), 0.0, 1.0)
        if movement_strength > 0.12:
            direction = direction.normalized()
            player_facing = direction
            player_pos += direction * player_speed * movement_strength * delta

        if enemy_hp > 0.0:
            var to_player := player_pos - enemy_pos
            var distance := to_player.length()
            if distance > enemy_attack_range:
                enemy_pos += to_player.normalized() * enemy_speed * delta
            elif enemy_attack_timer <= 0.0:
                enemy_attack_timer = enemy_attack_interval
                enemy_attack_anim = 0.28
                player_hp = maxf(0.0, player_hp - enemy_damage)
                _save_progress()
                hit_flash = 0.18
                camera_shake_timer = 0.18
                _float_text("-%d VITA" % int(enemy_damage), Color(1.0, 0.32, 0.28))
                if player_hp <= 0.0:
                    is_dead = true
                    _float_text("EROE SCONFITTO", Color(1.0, 0.45, 0.32))
        else:
            if spawn_timer <= 0.0:
                _spawn_enemy()
    else:
        if Input.is_action_just_pressed("ui_accept"):
            _restart()

    if not menu_open and not is_dead:
        if Input.is_action_just_pressed("ui_select"):
            _attack()
        if Input.is_action_just_pressed("ui_focus_next"):
            _use_skill()

    queue_redraw()

func _input(event: InputEvent) -> void:
    var size := get_viewport_rect().size
    var joy_center := Vector2(size.x * 0.19, size.y * 0.83)
    var attack_center := Vector2(size.x * 0.72, size.y * 0.84)
    var skill_center := Vector2(size.x * 0.89, size.y * 0.74)

    if event is InputEventScreenTouch:
        if event.pressed:
            var menu_button := Rect2(18, 142, 52, 46)
            if menu_open:
                var panel := Rect2(size.x * 0.12, size.y * 0.20, size.x * 0.76, size.y * 0.60)
                if not panel.has_point(event.position):
                    menu_open = false
                    queue_redraw()
                    return
                var tab_y := size.y * 0.29
                if event.position.y >= tab_y - 24 and event.position.y <= tab_y + 24:
                    if event.position.x < size.x * 0.39:
                        menu_tab = 0
                    elif event.position.x < size.x * 0.62:
                        menu_tab = 1
                    else:
                        menu_tab = 2
                elif event.position.y > size.y * 0.58 and event.position.y < size.y * 0.72:
                    if menu_tab == 1:
                        if event.position.x < size.x * 0.39:
                            if potion_count > 0 and player_hp < player_max_hp:
                                potion_count -= 1
                                player_hp = minf(player_max_hp, player_hp + 45.0)
                                _float_text("POZIONE +45 VITA", Color("#72e6a1"))
                            else:
                                _float_text("NESSUNA POZIONE O VITA PIENA", Color("#e6c58d"))
                        elif event.position.x < size.x * 0.63:
                            if not sword_owned and gold >= 60:
                                gold -= 60
                                sword_owned = true
                                sword_equipped = true
                                _float_text("SPADA D'ACCIAIO ACQUISTATA", Color("#f0c86c"))
                            elif sword_owned:
                                sword_equipped = not sword_equipped
                                _float_text("SPADA EQUIPAGGIATA" if sword_equipped else "SPADA RIPOSTA", Color("#f0c86c"))
                            else:
                                _float_text("SERVONO 60 MONETE", Color("#e6a0a0"))
                        else:
                            if gold >= 15:
                                gold -= 15
                                potion_count += 1
                                _float_text("POZIONE ACQUISTATA", Color("#72e6a1"))
                            else:
                                _float_text("SERVONO 15 MONETE", Color("#e6a0a0"))
                    elif menu_tab == 2:
                        skill_timer = 0.0
                    _save_progress()
                queue_redraw()
                return
            if menu_button.has_point(event.position):
                menu_open = true
                menu_tab = 0
                queue_redraw()
                return
            if is_dead:
                _restart()
                return
            var potion_center := Vector2(size.x * 0.54, 76)
            if event.position.distance_to(potion_center) <= 29.0:
                _use_potion()
            elif event.position.distance_to(skill_center) <= SKILL_RADIUS * 1.55:
                _use_skill()
            elif event.position.distance_to(attack_center) <= ATTACK_RADIUS * 1.5:
                _attack()
            elif event.position.x < size.x * 0.46 and event.position.y > size.y * 0.52:
                move_touch_id = event.index
                touch_origin = event.position
                move_vector = Vector2.ZERO
        elif event.index == move_touch_id:
            move_touch_id = -1
            move_vector = Vector2.ZERO
    elif event is InputEventScreenDrag and event.index == move_touch_id:
        var delta_pos: Vector2 = event.position - touch_origin
        var raw_vector: Vector2 = delta_pos / JOYSTICK_RADIUS
        var strength: float = raw_vector.length()
        if strength <= 0.16:
            move_vector = Vector2.ZERO
        else:
            var adjusted_strength: float = clampf((strength - 0.16) / 0.84, 0.0, 1.0)
            move_vector = raw_vector.normalized() * adjusted_strength
        if move_vector.length() > 0.12:
            player_facing = move_vector.normalized()

func _attack() -> void:
    if is_dead or attack_timer > 0.0:
        return
    attack_timer = 0.42
    attack_anim_timer = 0.24
    var distance := player_pos.distance_to(enemy_pos)
    if enemy_hp > 0.0 and distance < 112.0:
        enemy_hp = maxf(0.0, enemy_hp - (44.0 if sword_equipped else 34.0))
        enemy_hit_flash = 0.16
        _float_text("−%d" % (44 if sword_equipped else 34), Color(1.0, 0.83, 0.45))
        if enemy_hp <= 0.0:
            _defeat_enemy()
    else:
        _float_text("FUORI PORTATA", Color(0.78, 0.82, 0.91))

func _use_skill() -> void:
    if is_dead or skill_timer > 0.0:
        return
    skill_timer = 8.0
    skill_anim_timer = 0.55
    if enemy_hp > 0.0 and player_pos.distance_to(enemy_pos) < 190.0:
        enemy_hp = maxf(0.0, enemy_hp - 65.0)
        enemy_hit_flash = 0.22
        _float_text("COLPO ARCANO −65", Color(0.42, 0.82, 1.0))
        if enemy_hp <= 0.0:
            _defeat_enemy()
    else:
        var healed := minf(22.0, player_max_hp - player_hp)
        player_hp = minf(player_max_hp, player_hp + 22.0)
        _float_text("RIGENERAZIONE +%.0f" % healed, Color(0.42, 1.0, 0.68))
        _save_progress()

func _use_potion() -> void:
    if is_dead:
        return
    if potion_count <= 0:
        _float_text("NESSUNA POZIONE", Color("#e6a0a0"))
        return
    if player_hp >= player_max_hp:
        _float_text("VITA GIA' AL MASSIMO", Color("#e6c58d"))
        return
    potion_count -= 1
    var healed := minf(45.0, player_max_hp - player_hp)
    player_hp += healed
    _float_text("POZIONE +%.0f VITA" % healed, Color("#72e6a1"))
    _save_progress()

func _defeat_enemy() -> void:
    kills += 1
    xp += 50
    gold += 10
    quest_progress += 1
    floating_text = "NEMICO SCONFITTO  +50 XP  +10 ORO"
    floating_timer = 1.8
    var found_potion := kills % 4 == 0
    if found_potion:
        potion_count += 1
    while xp >= 100:
        xp -= 100
        level += 1
        player_max_hp += 5.0
        player_hp = player_max_hp
        floating_text = "LIVELLO %d!" % level
    if quest_progress >= 3:
        quest_progress = 0
        quest_completions += 1
        gold += 30
        floating_text = "CONTRATTO COMPLETATO  +30 ORO"
    if found_potion:
        floating_text = "POZIONE TROVATA!  +1"
    spawn_timer = 1.5
    _save_progress()

func _spawn_enemy() -> void:
    var angle := randf() * TAU
    enemy_pos = player_pos + Vector2(cos(angle), sin(angle)) * 300.0
    enemy_variant = kills % 3
    enemy_max_hp = 100.0 + float(kills % 3) * 25.0
    enemy_hp = enemy_max_hp
    enemy_speed = 78.0
    enemy_damage = 9.0
    enemy_attack_interval = 1.15
    enemy_attack_range = 43.0
    if enemy_variant == 1:
        enemy_speed = 66.0
        enemy_damage = 14.0
        enemy_attack_interval = 1.45
        enemy_attack_range = 50.0
    elif enemy_variant == 2:
        enemy_speed = 112.0
        enemy_damage = 7.0
        enemy_attack_interval = 0.78
        enemy_attack_range = 39.0
    enemy_attack_timer = 0.7

func _float_text(message: String, color: Color) -> void:
    floating_text = message
    floating_timer = 1.15
    floating_color = color

var floating_color := Color.WHITE

func _restart() -> void:
    player_hp = player_max_hp
    is_dead = false
    player_pos = Vector2.ZERO
    enemy_attack_timer = 0.7
    _spawn_enemy()
    _save_progress()

func _save_progress() -> void:
    var data := {
        "level": level,
        "xp": xp,
        "gold": gold,
        "kills": kills,
        "quest_progress": quest_progress,
        "quest_completions": quest_completions,
        "player_hp": player_hp,
        "player_max_hp": player_max_hp,
        "potion_count": potion_count,
        "sword_equipped": sword_equipped,
        "sword_owned": sword_owned
    }
    var file := FileAccess.open("user://eternal_realms_2d_save.json", FileAccess.WRITE)
    if file != null:
        file.store_string(JSON.stringify(data))
        file.close()

func _load_progress() -> void:
    if not FileAccess.file_exists("user://eternal_realms_2d_save.json"):
        return
    var file := FileAccess.open("user://eternal_realms_2d_save.json", FileAccess.READ)
    if file == null:
        return
    var data = JSON.parse_string(file.get_as_text())
    file.close()
    if data is Dictionary:
        level = int(data.get("level", 1))
        xp = int(data.get("xp", 0))
        gold = int(data.get("gold", 0))
        kills = int(data.get("kills", 0))
        quest_progress = int(data.get("quest_progress", 0))
        quest_completions = int(data.get("quest_completions", 0))
        player_max_hp = float(data.get("player_max_hp", 100.0))
        player_hp = clampf(float(data.get("player_hp", player_max_hp)), 1.0, player_max_hp)
        potion_count = int(data.get("potion_count", 3))
        sword_equipped = bool(data.get("sword_equipped", false))
        sword_owned = bool(data.get("sword_owned", sword_equipped))

func _draw() -> void:
    var size := get_viewport_rect().size
    var center := size * 0.5
    var shake_offset := Vector2.ZERO
    if camera_shake_timer > 0.0:
        shake_offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * camera_shake_timer * 34.0
    var camera_offset := center - player_pos + shake_offset

    # Terreno illustrato più luminoso, con radure e sentiero sinuoso.
    _draw_ground(size, camera_offset)
    _draw_path(size, camera_offset)
    _draw_trees(size, camera_offset)
    _draw_crystals(size, camera_offset)
    _draw_landmarks(size, camera_offset)
    _draw_forest_details(size, camera_offset)
    _draw_ambient_lights(size, camera_offset)

    if enemy_hp > 0.0:
        _draw_enemy(center + enemy_pos - player_pos)
    _draw_player(center)

    # HUD fantasy compatto: ritratto, progressione, risorse e minimappa.
    draw_circle(Vector2(62, 66), 48, Color("#24352f", 0.96))
    draw_arc(Vector2(62, 66), 47, 0, TAU, 56, Color("#d9c18a"), 4.0)
    draw_circle(Vector2(62, 62), 35, Color("#718c79"))
    draw_circle(Vector2(62, 56), 20, Color("#d6b18b"))
    draw_arc(Vector2(62, 54), 21, PI, TAU, 28, Color("#e8d6a8"), 7.0)
    draw_string(ThemeDB.fallback_font, Vector2(118, 43), "AVVENTURIERO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f3e5bd"))
    draw_string(ThemeDB.fallback_font, Vector2(118, 65), "LIV. %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#fff1c9"))
    draw_rect(Rect2(118, 75, 142, 11), Color("#392d32"), true, 5.0)
    draw_rect(Rect2(119, 76, 140.0 * player_hp / player_max_hp, 9), Color("#d66b65"), true, 4.0)
    draw_rect(Rect2(118, 91, 142, 7), Color("#26394a"), true, 4.0)
    draw_rect(Rect2(119, 92, 140.0 * float(xp) / 100.0, 5), Color("#e6c46f"), true, 3.0)
    draw_string(ThemeDB.fallback_font, Vector2(118, 117), "%d / %d PV" % [int(player_hp), int(player_max_hp)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f0ddd0"))
    draw_circle(Vector2(size.x - 42, 91), 69, Color("#263c4b", 0.96))
    draw_circle(Vector2(size.x - 42, 91), 64, Color("#527b68"))
    _draw_minimap(Vector2(size.x - 42, 91), 59.0)
    draw_arc(Vector2(size.x - 42, 91), 69, 0, TAU, 64, Color("#d7c18b"), 4.0)
    draw_circle(Vector2(size.x * 0.54, 35), 19, Color("#6a4b39"))
    draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.54 - 7, 41), "✦", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#ffe4a0"))
    draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.54 + 20, 40), "%d" % gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f5e3b2"))
    var potion_center := Vector2(size.x * 0.54, 76)
    var potion_ready := potion_count > 0 and player_hp < player_max_hp
    draw_circle(potion_center, 22, Color("#203b3a", 0.96))
    draw_circle(potion_center, 17, Color("#3d7960") if potion_ready else Color("#34434a"))
    draw_arc(potion_center, 22, 0, TAU, 40, Color("#a8e8c1") if potion_ready else Color("#71818a"), 2.5)
    draw_string(ThemeDB.fallback_font, potion_center + Vector2(-7, 6), "✚", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#d8ffe7") if potion_ready else Color("#a0a9ad"))
    draw_string(ThemeDB.fallback_font, potion_center + Vector2(25, 5), "%d" % potion_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#e5f0d8"))
    draw_string(ThemeDB.fallback_font, potion_center + Vector2(-24, 34), "CURA", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("#d6e8d8"))
    draw_rect(Rect2(18, 142, 52, 46), Color("#344b43", 0.94), true, 14.0)
    draw_arc(Rect2(18, 142, 52, 46).get_center(), 22, 0, TAU, 40, Color("#d8c18c"), 2.0)
    draw_string(ThemeDB.fallback_font, Vector2(34, 173), "☰", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("#f4e4bd"))
    # Obiettivo e valuta nella fascia inferiore sinistra.
    draw_rect(Rect2(18, size.y - 420, 232, 66), Color("#263c34", 0.88), true, 13.0)
    draw_string(ThemeDB.fallback_font, Vector2(30, size.y - 393), "CONTRATTO DI CACCIA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f0d59a"))
    draw_string(ThemeDB.fallback_font, Vector2(30, size.y - 370), "Sconfiggi nemici  %d/3" % quest_progress, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#e5eee0"))
    draw_string(ThemeDB.fallback_font, Vector2(30, size.y - 333), "Oro: %d   •   Pozioni: %d" % [gold, potion_count], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#f0d59a"))
    # Comandi mobili: joystick sempre visibile e due pulsanti separati.
    var joy_center := Vector2(size.x * 0.19, size.y * 0.83)
    var joystick_base := touch_origin if move_touch_id >= 0 else joy_center
    draw_circle(joystick_base, JOYSTICK_RADIUS, Color("#233c35", 0.38))
    draw_circle(joystick_base, JOYSTICK_RADIUS - 8.0, Color("#9bb49a", 0.10))
    draw_arc(joystick_base, JOYSTICK_RADIUS, 0, TAU, 56, Color("#e1d3a6", 0.62), 3.0)
    draw_arc(joystick_base, JOYSTICK_RADIUS - 17.0, 0, TAU, 56, Color("#d5e0c2", 0.22), 2.0)
    draw_circle(joystick_base + move_vector * 42.0, 28.0, Color("#e1c995", 0.92))
    draw_arc(joystick_base + move_vector * 42.0, 27.0, 0, TAU, 40, Color("#fff0c8", 0.85), 2.0)
    var attack_center := Vector2(size.x * 0.72, size.y * 0.84)
    draw_circle(attack_center, ATTACK_RADIUS, Color("#783b35", 0.92))
    draw_arc(attack_center, ATTACK_RADIUS, 0, TAU, 48, Color("#e6b987"), 3.0)
    draw_string(ThemeDB.fallback_font, attack_center + Vector2(-13, 12), "⚔", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("#fff0d0"))
    var skill_center := Vector2(size.x * 0.89, size.y * 0.74)
    draw_circle(skill_center, SKILL_RADIUS, Color("#315b83", 0.94))
    draw_arc(skill_center, SKILL_RADIUS, 0, TAU, 48, Color("#a9d8ed"), 3.0)
    draw_string(ThemeDB.fallback_font, skill_center + Vector2(-12, 8), "✧", HORIZONTAL_ALIGNMENT_LEFT, -1, 27, Color("#e5f5ff"))
    if skill_timer > 0.0:
        draw_arc(skill_center, SKILL_RADIUS - 5.0, -PI * 0.5, -PI * 0.5 + TAU * (skill_timer / 8.0), 40, Color("#d7edff"), 4.0)
        draw_string(ThemeDB.fallback_font, skill_center + Vector2(-5, 37), "%.0f" % skill_timer, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
    if attack_timer > 0.0:
        draw_arc(attack_center, ATTACK_RADIUS - 5.0, -PI * 0.5, -PI * 0.5 + TAU * (attack_timer / 0.42), 40, Color("#f3d9b3", 0.9), 4.0)

    if menu_open:
        var panel_rect := Rect2(size.x * 0.12, size.y * 0.20, size.x * 0.76, size.y * 0.60)
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.005, 0.01, 0.018, 0.72))
        draw_rect(panel_rect, Color("#172631", 0.98), true, 18.0)
        draw_rect(Rect2(panel_rect.position, Vector2(panel_rect.size.x, 5)), Color("#c8a66e"), true, 3.0)
        draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(22, 38), "AVVENTURIERO", HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Color("#f0d7a0"))
        var tab_y := size.y * 0.29
        var tab_labels := ["PERSONAGGIO", "INVENTARIO", "ABILITA"]
        var tab_xs := [size.x * 0.17, size.x * 0.405, size.x * 0.65]
        for i in range(3):
            var tab_color := Color("#a77d49") if menu_tab == i else Color("#40515a")
            draw_rect(Rect2(tab_xs[i], tab_y - 20, size.x * 0.21, 40), tab_color, true, 8.0)
            draw_string(ThemeDB.fallback_font, Vector2(tab_xs[i] + 8, tab_y + 5), tab_labels[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
        if menu_tab == 0:
            draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 112), "Livello: %d" % level, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
            draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 145), "Vita: %.0f / %.0f" % [player_hp, player_max_hp], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#e8a0a0"))
            draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 178), "Attacco: %d" % (44 if sword_equipped else 34), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#e8d2a0"))
            draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 211), "Oro: %d    Nemici sconfitti: %d" % [gold, kills], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#d3dce2"))
        elif menu_tab == 1:
            draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 112), "Pozioni: %d   (cura 45 punti)" % potion_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#a8e8c1"))
            draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 145), "Monete: %d" % gold, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#f0d7a0"))
            draw_rect(Rect2(size.x * 0.145, size.y * 0.59, size.x * 0.235, 48), Color("#32664d"), true, 9.0)
            draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.16, size.y * 0.62 + 17), "USA POZIONE", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
            draw_rect(Rect2(size.x * 0.39, size.y * 0.59, size.x * 0.235, 48), Color("#705638"), true, 9.0)
            var sword_label := ("RIPONI SPADA" if sword_equipped else "EQUIP. SPADA") if sword_owned else "SPADA 60 ORO"
            draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.405, size.y * 0.62 + 17), sword_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
            draw_rect(Rect2(size.x * 0.635, size.y * 0.59, size.x * 0.22, 48), Color("#315b83"), true, 9.0)
            draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.65, size.y * 0.62 + 17), "COMPRA 15 ORO", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)
        else:
            draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 112), "COLPO ARCANO", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#9bdcf5"))
            draw_string(ThemeDB.fallback_font, panel_rect.position + Vector2(24, 145), "Danno: 65   •   Ricarica: 8 secondi", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
            draw_rect(Rect2(size.x * 0.30, size.y * 0.59, size.x * 0.40, 48), Color("#315b83"), true, 9.0)
            draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.39, size.y * 0.62 + 17), "RICARICA ABILITA", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(panel_rect.position.x + 18, panel_rect.end.y - 16), "TOCCA FUORI DAL PANNELLO PER CHIUDERE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#b9c5cc"))

    if floating_timer > 0.0:
        draw_string(ThemeDB.fallback_font, Vector2(20, size.y * 0.22), floating_text, HORIZONTAL_ALIGNMENT_LEFT, size.x - 40, 16, floating_color)
    if is_dead:
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.015, 0.025, 0.72))
        draw_string(ThemeDB.fallback_font, Vector2(0, size.y * 0.46), "EROE SCONFITTO", HORIZONTAL_ALIGNMENT_CENTER, size.x, 30, Color("#f0c4a0"))
        draw_string(ThemeDB.fallback_font, Vector2(0, size.y * 0.52), "TOCCA PER RIPROVARE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, Color.WHITE)

func _draw_forest_details(size: Vector2, camera_offset: Vector2) -> void:
    # Ciuffi, fiori, pietre e funghi danno varietà al terreno senza appesantire il rendering.
    for i in range(54):
        var seed := float(i)
        var raw := Vector2(fposmod(seed * 173.0, 1180.0) - 590.0, fposmod(seed * 257.0, 1680.0) - 840.0)
        var p := raw + camera_offset
        if p.x < -24.0 or p.x > size.x + 24.0 or p.y < -24.0 or p.y > size.y + 24.0:
            continue
        if absf(raw.x) < 105.0:
            continue
        var tuft := 3.0 + fposmod(seed * 1.7, 4.0)
        draw_line(p, p + Vector2(-tuft, -tuft * 1.8), Color("#a0ad73", 0.72), 1.5)
        draw_line(p + Vector2(2, 1), p + Vector2(tuft, -tuft * 1.5), Color("#849b67", 0.72), 1.5)
        if i % 4 == 0:
            draw_circle(p + Vector2(4, -3), 3.0, Color("#e7d5a5"))
            draw_circle(p + Vector2(7, -5), 1.6, Color("#fff0ce"))
        elif i % 7 == 0:
            draw_circle(p + Vector2(0, 0), 6.0, Color("#b77c55"))
            draw_line(p, p + Vector2(0, -7), Color("#e2d5b3"), 2.0)
    for i in range(18):
        var seed := float(i)
        var raw := Vector2(fposmod(seed * 311.0, 1120.0) - 560.0, fposmod(seed * 419.0, 1600.0) - 800.0)
        var p := raw + camera_offset
        if p.x < -35.0 or p.x > size.x + 35.0 or p.y < -35.0 or p.y > size.y + 35.0:
            continue
        var stone_size := 5.0 + fposmod(seed * 2.3, 7.0)
        draw_circle(p + Vector2(2, 3), stone_size, Color("#343d34", 0.35))
        draw_circle(p, stone_size, Color("#8b927d"))
        draw_arc(p + Vector2(-1, -1), stone_size - 1.0, PI, TAU, 16, Color("#c0b99a", 0.65), 1.5)

func _path_curve_x(world_y: float) -> float:
    return sin(world_y * 0.00155) * 82.0 + sin(world_y * 0.00057) * 38.0

func _draw_ground(size: Vector2, camera_offset: Vector2) -> void:
    draw_rect(Rect2(Vector2.ZERO, size), Color("#78966b"))
    for i in range(115):
        var seed := float(i)
        var world := Vector2(fposmod(seed * 197.3, 1500.0) - 750.0, fposmod(seed * 283.7, 2100.0) - 1050.0)
        var p := world + camera_offset
        if p.x < -130.0 or p.x > size.x + 130.0 or p.y < -130.0 or p.y > size.y + 130.0:
            continue
        var radius := 34.0 + fposmod(seed * 7.31, 52.0)
        var tint := Color("#88a777") if int(i) % 3 == 0 else Color("#66895f")
        if int(i) % 5 == 0:
            tint = Color("#a0ad79")
        draw_circle(p, radius, Color(tint.r, tint.g, tint.b, 0.20))
        draw_circle(p + Vector2(radius * 0.25, -radius * 0.18), radius * 0.52, Color("#c0bd8b", 0.09))
    for i in range(170):
        var seed := float(i)
        var world := Vector2(fposmod(seed * 131.7, 1420.0) - 710.0, fposmod(seed * 227.9, 2040.0) - 1020.0)
        var p := world + camera_offset
        if p.x < -12.0 or p.x > size.x + 12.0 or p.y < -12.0 or p.y > size.y + 12.0:
            continue
        var h := 4.0 + fposmod(seed * 1.91, 8.0)
        draw_line(p, p + Vector2(-3, -h), Color("#526f4d", 0.72), 1.5)
        draw_line(p + Vector2(2, 1), p + Vector2(4, -h * 0.72), Color("#a8b77c", 0.70), 1.5)
        if int(i) % 13 == 0:
            draw_circle(p + Vector2(3, -3), 2.7, Color("#f0d7a1"))
            draw_circle(p + Vector2(7, -5), 1.8, Color("#f4b7a3"))

func _draw_path(size: Vector2, camera_offset: Vector2) -> void:
    var left_edge := PackedVector2Array()
    var right_edge := PackedVector2Array()
    var center_points := PackedVector2Array()
    for i in range(-36, 37):
        var world_y := float(i) * 48.0
        var world_x := _path_curve_x(world_y)
        var p := Vector2(world_x, world_y) + camera_offset
        var tangent := Vector2(_path_curve_x(world_y + 3.0) - _path_curve_x(world_y - 3.0), 6.0).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        left_edge.append(p + normal * 49.0)
        right_edge.append(p - normal * 49.0)
        center_points.append(p)
    var road := PackedVector2Array()
    for p in left_edge:
        road.append(p)
    for i in range(right_edge.size() - 1, -1, -1):
        road.append(right_edge[i])
    draw_colored_polygon(road, Color("#75684e"))
    var inner_left := PackedVector2Array()
    var inner_right := PackedVector2Array()
    for p in center_points:
        var world_y := p.y - camera_offset.y
        var tangent := Vector2(_path_curve_x(world_y + 3.0) - _path_curve_x(world_y - 3.0), 6.0).normalized()
        var normal := Vector2(-tangent.y, tangent.x)
        inner_left.append(p + normal * 42.0)
        inner_right.append(p - normal * 42.0)
    var inner_road := PackedVector2Array()
    for p in inner_left:
        inner_road.append(p)
    for i in range(inner_right.size() - 1, -1, -1):
        inner_road.append(inner_right[i])
    draw_colored_polygon(inner_road, Color("#a08b68"))
    draw_polyline(center_points, Color("#c0aa7e", 0.22), 2.0, true)
    for i in range(-28, 29):
        var world_y := float(i) * 62.0 + fposmod(float(i * 19), 23.0)
        var side := -1.0 if i % 2 == 0 else 1.0
        var world_x := _path_curve_x(world_y) + side * (55.0 + fposmod(float(i * 7), 24.0))
        var p := Vector2(world_x, world_y) + camera_offset
        if p.x > -20.0 and p.x < size.x + 20.0 and p.y > -20.0 and p.y < size.y + 20.0:
            draw_circle(p + Vector2(2, 3), 5.0, Color("#4c5946", 0.35))
            draw_circle(p, 4.0 + fposmod(float(i * 3), 3.0), Color("#b5aa88"))

func _draw_trees(size: Vector2, camera_offset: Vector2) -> void:
    for side in [-1.0, 1.0]:
        for row in range(-12, 13):
            for column in range(4):
                var seed := float(row * 17 + column * 31 + int(side) * 13)
                var world_y := float(row) * 142.0 + sin(seed * 1.73) * 28.0
                var distance_from_road := 145.0 + float(column) * 145.0 + sin(seed * 2.17) * 34.0
                var world_x: float = _path_curve_x(world_y) + side * distance_from_road
                var p := Vector2(world_x, world_y) + camera_offset + Vector2(0, 20)
                if p.x < -100.0 or p.x > size.x + 100.0 or p.y < -110.0 or p.y > size.y + 110.0:
                    continue
                var scale_factor := 0.78 + fposmod(absf(seed * 0.37), 5.0) * 0.075
                var tree_size := Vector2(118, 126) * scale_factor
                draw_texture_rect(TREE_SPRITE, Rect2(p - tree_size * 0.5, tree_size), false)
    for i in range(48):
        var seed := float(i)
        var world_y := fposmod(seed * 173.0, 1740.0) - 870.0
        var side := -1.0 if i % 2 == 0 else 1.0
        var world_x := _path_curve_x(world_y) + side * (112.0 + fposmod(seed * 11.0, 80.0))
        var p := Vector2(world_x, world_y) + camera_offset
        if p.x < -40.0 or p.x > size.x + 40.0 or p.y < -40.0 or p.y > size.y + 40.0:
            continue
        draw_circle(p + Vector2(3, 6), 18.0, Color("#425c43", 0.35))
        draw_circle(p + Vector2(-7, 0), 13.0, Color("#527b50"))
        draw_circle(p + Vector2(8, -5), 15.0, Color("#668d59"))
        draw_circle(p + Vector2(1, -10), 8.0, Color("#8da96a"))

func _draw_crystals(size: Vector2, camera_offset: Vector2) -> void:
    for raw in [Vector2(-330, -250), Vector2(340, 210), Vector2(-370, 340), Vector2(390, -380)]:
        var p: Vector2 = raw + camera_offset
        if p.x < -40 or p.x > size.x + 40 or p.y < -40 or p.y > size.y + 40:
            continue
        var gem := PackedVector2Array([p + Vector2(0, -23), p + Vector2(13, 0), p + Vector2(0, 26), p + Vector2(-13, 0)])
        draw_colored_polygon(gem, Color("#36a9c5"))
        draw_line(p + Vector2(0, -18), p + Vector2(0, 20), Color("#a7f0ee"), 3.0)

func _draw_landmarks(size: Vector2, camera_offset: Vector2) -> void:
    # Piccoli punti di interesse per spezzare la ripetizione della radura.
    var shrine := Vector2(520, -360) + camera_offset
    if shrine.x > -100 and shrine.x < size.x + 100 and shrine.y > -100 and shrine.y < size.y + 100:
        draw_circle(shrine + Vector2(0, 12), 42, Color(0.01, 0.02, 0.02, 0.35))
        draw_circle(shrine, 34, Color("#514b48"))
        draw_circle(shrine, 25, Color("#777064"))
        draw_arc(shrine, 30, 0, TAU, 48, Color("#b99b6a"), 4.0)
        draw_circle(shrine + Vector2(0, -7), 8 + sin(world_clock * 2.2) * 2.0, Color("#79d6d2", 0.85))
    var camp := Vector2(-510, 420) + camera_offset
    if camp.x > -100 and camp.x < size.x + 100 and camp.y > -100 and camp.y < size.y + 100:
        draw_circle(camp + Vector2(0, 9), 28, Color(0.01, 0.02, 0.02, 0.35))
        for i in range(7):
            var a := TAU * float(i) / 7.0
            draw_circle(camp + Vector2(cos(a), sin(a)) * 20.0, 5.0, Color("#77736a"))
        draw_line(camp + Vector2(-12, 4), camp + Vector2(12, -4), Color("#70472e"), 6.0)
        draw_line(camp + Vector2(-10, -5), camp + Vector2(11, 6), Color("#875334"), 5.0)
        var flame := 0.75 + sin(world_clock * 12.0) * 0.18
        draw_circle(camp + Vector2(0, -5), 10.0 * flame, Color("#e47a36", 0.9))
        draw_circle(camp + Vector2(0, -7), 5.0 * flame, Color("#ffd27a", 0.95))

func _draw_player(p: Vector2) -> void:
    var bob := sin(world_clock * 7.0) * 2.0
    var sprite_position := p + Vector2(0, bob)
    var shadow_scale := 1.0 + sin(world_clock * 7.0) * 0.035
    draw_set_transform(p + Vector2(0, 25), 0.0, Vector2(shadow_scale, 1.0))
    draw_circle(Vector2.ZERO, 27, Color(0.02, 0.03, 0.03, 0.48))
    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
    if skill_anim_timer > 0.0:
        var pulse := 1.0 - skill_anim_timer / 0.55
        draw_arc(p, 42.0 + pulse * 48.0, 0, TAU, 56, Color("#65d9ee", 0.8 - pulse * 0.5), 5.0)
        draw_arc(p, 55.0 + pulse * 48.0, 0, TAU, 56, Color("#b5a0ff", 0.55 - pulse * 0.35), 2.0)
    draw_texture_rect(HERO_SPRITE, Rect2(sprite_position + Vector2(-42, -51), Vector2(84, 102)), false, Color("#ffaaa0") if hit_flash > 0.0 else Color.WHITE)
    if attack_anim_timer > 0.0:
        var swing := (1.0 - attack_anim_timer / 0.24) * 1.35 - 0.55
        var blade_dir := player_facing.rotated(swing)
        var blade_end := p + blade_dir * 66.0 + Vector2(0, -4)
        draw_line(p + blade_dir * 15.0, blade_end, Color("#69452e"), 8.0)
        draw_line(p + blade_dir * 15.0, blade_end, Color("#f0d18a") if sword_equipped else Color("#e5edf0"), 4.5)
        draw_arc(p + player_facing * 30.0, 39.0, player_facing.angle() - 0.8, player_facing.angle() + 0.8, 24, Color("#f6dfaa", 0.9), 4.0)
    if hit_flash > 0.0:
        draw_arc(p, 39.0, 0, TAU, 36, Color("#ff766e", 0.9), 4.0)

func _draw_enemy(p: Vector2) -> void:
    var enemy_bob := sin(world_clock * 5.5) * 1.8
    var sprite := ENEMY_SPRITES[clampi(enemy_variant, 0, ENEMY_SPRITES.size() - 1)]
    draw_circle(p + Vector2(0, 23), 27, Color(0.01, 0.015, 0.02, 0.45))
    var tint := Color("#ffc0b0") if enemy_hit_flash > 0.0 else Color.WHITE
    draw_texture_rect(sprite, Rect2(p + Vector2(-45, -54 + enemy_bob), Vector2(90, 100)), false, tint)
    if enemy_attack_anim > 0.0:
        var impact_progress := 1.0 - enemy_attack_anim / 0.28
        draw_arc(p, 39.0 + impact_progress * 22.0, 0.2, 2.7, 24, Color("#ff8b72", 0.9 - impact_progress * 0.35), 4.0)
    elif enemy_hp > 0.0 and enemy_attack_timer < 0.38 and player_pos.distance_to(enemy_pos) <= enemy_attack_range + 12.0:
        var warning_strength := 0.45 + (sin(world_clock * 22.0) + 1.0) * 0.22
        draw_arc(p, 43.0 + sin(world_clock * 16.0) * 3.0, 0.0, TAU, 40, Color(1.0, 0.28, 0.22, warning_strength), 3.5)
        draw_circle(p, 5.0, Color(1.0, 0.35, 0.25, warning_strength * 0.45))
    draw_rect(Rect2(p + Vector2(-31, -59), Vector2(62, 7)), Color("#211b20"), true, 3.0)
    draw_rect(Rect2(p + Vector2(-30, -58), Vector2(60.0 * enemy_hp / enemy_max_hp, 5)), Color("#c84c55"), true, 2.0)

func _draw_minimap(center: Vector2, radius: float) -> void:
    # Mini-mappa stilizzata: radura, sentieri, acqua e posizione dell'eroe.
    draw_circle(center, radius, Color("#6d9877"))
    draw_circle(center + Vector2(-24, -23), 17, Color("#3d6c65"))
    draw_circle(center + Vector2(28, 22), 21, Color("#456f59"))
    draw_circle(center + Vector2(22, -32), 12, Color("#345e50"))
    draw_line(center + Vector2(-radius, 8), center + Vector2(-12, 3), Color("#b5aa7d"), 10.0)
    draw_line(center + Vector2(-12, 3), center + Vector2(13, -12), Color("#c9bd91"), 10.0)
    draw_line(center + Vector2(13, -12), center + Vector2(radius, -24), Color("#c9bd91"), 10.0)
    draw_line(center + Vector2(-8, radius), center + Vector2(5, 14), Color("#b9b08a"), 7.0)
    draw_circle(center + Vector2(0, 0), 5.5, Color("#fff1b1"))
    draw_circle(center + Vector2(0, 0), 2.5, Color("#f4a95c"))
    if enemy_hp > 0.0:
        var enemy_delta: Vector2 = (enemy_pos - player_pos) / 5.0
        if enemy_delta.length() < radius - 8.0:
            draw_circle(center + enemy_delta, 4.0, Color("#e66c64"))


func _draw_ambient_lights(size: Vector2, camera_offset: Vector2) -> void:
    # Lucciole e pulviscolo magico: piccoli dettagli animati, economici da renderizzare.
    for i in range(24):
        var seed := float(i)
        var base := Vector2(
            fposmod(seed * 197.0, 1080.0) - 540.0,
            fposmod(seed * 283.0, 1540.0) - 770.0
        )
        var drift := Vector2(
            sin(world_clock * 0.72 + seed * 1.7) * 13.0,
            cos(world_clock * 0.58 + seed * 2.1) * 17.0
        )
        var p := base + drift + camera_offset
        if p.x < -18.0 or p.x > size.x + 18.0 or p.y < -18.0 or p.y > size.y + 18.0:
            continue
        if absf(base.x) < 112.0 and absf(base.y) < 105.0:
            continue
        var pulse := 0.35 + (sin(world_clock * 2.4 + seed * 2.7) + 1.0) * 0.30
        var glow_color := Color("#b7e9a1", pulse)
        if i % 3 == 0:
            glow_color = Color("#a6dcf2", pulse * 0.9)
        draw_circle(p, 5.0 + pulse * 2.0, Color(glow_color.r, glow_color.g, glow_color.b, pulse * 0.12))
        draw_circle(p, 1.4 + pulse, glow_color)
        draw_circle(p + Vector2(-1, -1), 0.8, Color(1.0, 0.96, 0.76, pulse))
    # Riflessi magici attorno ai cristalli.
    for raw in [Vector2(-330, -250), Vector2(340, 210), Vector2(-370, 340), Vector2(390, -380)]:
        var p: Vector2 = raw + camera_offset
        if p.x < -55.0 or p.x > size.x + 55.0 or p.y < -55.0 or p.y > size.y + 55.0:
            continue
        var glow := 0.16 + (sin(world_clock * 2.0 + raw.x * 0.01) + 1.0) * 0.10
        draw_circle(p, 29.0 + sin(world_clock * 1.8) * 3.0, Color(0.20, 0.72, 0.86, glow * 0.22))
        draw_arc(p, 20.0 + sin(world_clock * 2.4) * 2.0, world_clock * 0.35, world_clock * 0.35 + PI * 1.25, 28, Color(0.54, 0.91, 0.95, glow), 1.5)
