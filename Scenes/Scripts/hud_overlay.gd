extends Node2D

# Layer grafico del menu: mantiene intatta la logica di gioco in main_2d.gd.
func _process(_delta: float) -> void:
    queue_redraw()

func _draw() -> void:
    var game := get_parent().get_parent()
    if game == null or not game.get("menu_open"):
        return
    var s := get_viewport_rect().size
    draw_rect(Rect2(Vector2.ZERO, s), Color(0.015, 0.025, 0.035, 0.78))
    var panel := Rect2(s.x * 0.075, s.y * 0.145, s.x * 0.85, s.y * 0.70)
    draw_rect(panel, Color("#101d27"), true, 24.0)
    draw_rect(Rect2(panel.position, Vector2(panel.size.x, 5)), Color("#d5b77b"), true, 3.0)
    draw_rect(Rect2(panel.position + Vector2(8, 8), panel.size - Vector2(16, 16)), Color("#657b79"), false, 1.5)
    _txt("EROE", panel.position + Vector2(24, 43), 25, Color("#f4dfb2"))
    _txt("Le tue avventure", panel.position + Vector2(25, 66), 12, Color("#9fb3b0"))
    _txt("✦  %d" % int(game.get("gold")), panel.position + Vector2(panel.size.x - 112, 43), 17, Color("#f2d18a"))
    var tab_y := s.y * 0.29
    var labels := ["PERSONAGGIO", "INVENTARIO", "ABILITÀ"]
    var tab_x := [s.x * 0.115, s.x * 0.385, s.x * 0.655]
    for i in range(3):
        var active := int(game.get("menu_tab")) == i
        var r := Rect2(tab_x[i], tab_y - 20, s.x * 0.23, 42)
        draw_rect(r, Color("#9a7445") if active else Color("#263944"), true, 10.0)
        if active:
            draw_rect(Rect2(r.position + Vector2(8, r.size.y - 4), Vector2(r.size.x - 16, 2)), Color("#f0d7a0"), true, 1.0)
        _txt(labels[i], Vector2(r.position.x + 8, tab_y + 6), 11, Color("#fff1d2") if active else Color("#b7c5c4"))
    var content_y := panel.position.y + 174
    var content_x := panel.position.x + 24
    var content_w := panel.size.x - 48
    match int(game.get("menu_tab")):
        0:
            _character_panel(game, content_x, content_y, content_w)
        1:
            _inventory_panel(game, content_x, content_y, content_w)
        _:
            _skills_panel(game, content_x, content_y, content_w)
    if int(game.get("menu_tab")) == 1:
        _action_button(Rect2(s.x * 0.145, s.y * 0.59, s.x * 0.235, 48), "USA POZIONE", "#32664d")
        _action_button(Rect2(s.x * 0.39, s.y * 0.59, s.x * 0.235, 48), "SPADA / EQUIP.", "#705638")
        _action_button(Rect2(s.x * 0.635, s.y * 0.59, s.x * 0.22, 48), "COMPRA 15 ORO", "#315b83")
    elif int(game.get("menu_tab")) == 2:
        _action_button(Rect2(s.x * 0.30, s.y * 0.59, s.x * 0.40, 48), "ATTIVA COLPO ARCANO", "#315b83")
    _txt("TOCCA FUORI DAL PANNELLO PER CHIUDERE", Vector2(panel.position.x + 22, panel.end.y - 18), 10, Color("#8fa3a5"))

func _action_button(r: Rect2, label: String, tint: String) -> void:
    draw_rect(r, Color(tint), true, 10.0)
    draw_rect(r, Color("#d8c18c"), false, 1.4)
    var font := ThemeDB.fallback_font
    var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
    draw_string(font, Vector2(r.position.x + (r.size.x - width) * 0.5, r.position.y + 30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color.WHITE)


func _character_panel(game: Node, x: float, y: float, w: float) -> void:
    var portrait := Rect2(x, y, 104, 132)
    draw_rect(portrait, Color("#263b3b"), true, 14.0)
    draw_rect(portrait, Color("#c6a46e"), false, 14.0, 2.0)
    draw_circle(Vector2(x + 52, y + 49), 28, Color("#b68e70"))
    draw_arc(Vector2(x + 52, y + 45), 29, PI, TAU, 28, Color("#d8c49b"), 9.0)
    draw_rect(Rect2(x + 22, y + 79, 60, 38), Color("#536e59"), true, 12.0)
    _txt("RANGER", Vector2(x + 17, y + 126), 11, Color("#f1d7a1"))
    var tx := x + 126
    _txt("AVVENTURIERO", Vector2(tx, y + 22), 17, Color("#f1dfb8"))
    _txt("Livello %d  •  %d nemici sconfitti" % [int(game.get("level")), int(game.get("kills"))], Vector2(tx, y + 47), 12, Color("#b6c8c2"))
    _stat_bar(tx, y + 68, w - 136, "VITA", float(game.get("player_hp")) / maxf(1.0, float(game.get("player_max_hp"))), Color("#bd625e"))
    _stat_bar(tx, y + 101, w - 136, "ESPERIENZA", float(game.get("xp")) / 100.0, Color("#d5b66d"))
    var row_y := y + 151
    _info_card(x, row_y, w * 0.48, 62, "ATTACCO", "%d danni" % (44 if bool(game.get("sword_equipped")) else 34), "#b98c57")
    _info_card(x + w * 0.52, row_y, w * 0.48, 62, "DIFESA", "Rigenerazione arcana", "#588b91")

func _inventory_panel(game: Node, x: float, y: float, w: float) -> void:
    _txt("EQUIPAGGIAMENTO", Vector2(x, y + 16), 14, Color("#e8d2a4"))
    var slot_w := (w - 24) / 3.0
    for i in range(3):
        var r := Rect2(x + i * (slot_w + 12), y + 30, slot_w, 76)
        draw_rect(r, Color("#263944"), true, 12.0)
        draw_rect(r, Color("#667d79"), false, 12.0, 1.5)
        var symbol := ["⚔", "◇", "✚"][i]
        _txt(symbol, Vector2(r.position.x + r.size.x * 0.5 - 8, r.position.y + 34), 25, Color("#e6c88d"))
        _txt(["ARMA", "ARMATURA", "CONSUMABILI"][i], Vector2(r.position.x + 7, r.position.y + 61), 9, Color("#c4d0c8"))
    var yy := y + 130
    _info_card(x, yy, w * 0.48, 58, "POZIONI", "%d disponibili" % int(game.get("potion_count")), "#4d8c69")
    var sword := "Equipaggiata" if bool(game.get("sword_equipped")) else ("Posseduta" if bool(game.get("sword_owned")) else "Non posseduta")
    _info_card(x + w * 0.52, yy, w * 0.48, 58, "SPADA D'ACCIAIO", sword, "#a17b4b")
    _txt("Usa i pulsanti qui sotto per consumare o acquistare oggetti.", Vector2(x, yy + 88), 11, Color("#aebdb7"))

func _skills_panel(game: Node, x: float, y: float, w: float) -> void:
    _txt("ABILITÀ ATTIVE", Vector2(x, y + 15), 14, Color("#e8d2a4"))
    _info_card(x, y + 30, w, 62, "COLPO ARCANO", "65 danni • ricarica 8 secondi", "#4d83a4")
    _info_card(x, y + 104, w, 62, "RIGENERAZIONE", "Cura fino a 22 punti vita", "#4d8c69")
    var remaining := float(game.get("skill_timer"))
    _txt("PRONTA" if remaining <= 0.0 else "RICARICA: %.1f s" % remaining, Vector2(x + 8, y + 196), 13, Color("#a8d9ed"))

func _stat_bar(x: float, y: float, w: float, label: String, value: float, color: Color) -> void:
    _txt(label, Vector2(x, y + 11), 9, Color("#aebfba"))
    draw_rect(Rect2(x + 75, y, w - 75, 12), Color("#29343b"), true, 5.0)
    draw_rect(Rect2(x + 76, y + 1, maxf(0.0, (w - 77) * clampf(value, 0.0, 1.0)), 10), color, true, 4.0)

func _info_card(x: float, y: float, w: float, h: float, heading: String, value: String, tint: String) -> void:
    var r := Rect2(x, y, w, h)
    draw_rect(r, Color("#21323a"), true, 11.0)
    draw_rect(Rect2(r.position, Vector2(3, h)), Color(tint), true, 1.0)
    _txt(heading, Vector2(x + 12, y + 22), 10, Color("#d6bd8b"))
    _txt(value, Vector2(x + 12, y + 43), 12, Color("#e1e9df"))

func _txt(value: String, at: Vector2, size: int, color: Color) -> void:
    draw_string(ThemeDB.fallback_font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
