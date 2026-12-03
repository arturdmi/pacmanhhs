class_name Hud
extends CanvasLayer
## Minimal functional HUD for a 640×360 base resolution (scaled ×3 to 1920×1080).
## Layout: info panel left, maze in the middle, level/controls panel right.
## Built in code so the backend is playable right away; Artist 3 / Developer 3 can
## restyle or replace it — the GameManager only calls the public set_*/show_* methods.
## Messe rules: big text, high contrast, always say how to start / leave.

const PANEL_WIDTH := 160.0
const FONT_SIZE := 14
const SMALL_SIZE := 10
const MESSAGE_SIZE := 20
const REPORT_SIZE := 13
const ACCENT := Color(1.0, 0.85, 0.2)

var _score: Label
var _average: Label
var _lives: Label
var _combo: Label
var _hp: ProgressBar
var _title: Label
var _remaining: Label
var _dim: ColorRect
var _message_box: PanelContainer
var _message: Label


func _ready() -> void:
	layer = 10
	var left := _panel(Control.PRESET_LEFT_WIDE)
	_score = _label(left, "Score 0", FONT_SIZE)
	_average = _label(left, "Schnitt –", FONT_SIZE)
	_label(left, "HP", SMALL_SIZE)
	_hp = ProgressBar.new()
	_hp.custom_minimum_size = Vector2(0, 10)
	_hp.max_value = GameSession.MAX_HEALTH
	_hp.value = GameSession.MAX_HEALTH
	_hp.show_percentage = false
	left.add_child(_hp)
	_lives = _label(left, "", FONT_SIZE)
	_lives.add_theme_color_override("font_color", Color(1, 0.35, 0.4))
	_combo = _label(left, "", FONT_SIZE)
	_combo.add_theme_color_override("font_color", ACCENT)

	var right := _panel(Control.PRESET_RIGHT_WIDE)
	_title = _label(right, "", FONT_SIZE)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_remaining = _label(right, "", FONT_SIZE)
	_remaining.add_theme_color_override("font_color", Color(0.4, 1, 0.45))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(spacer)
	var hint := _label(right, "Pfeiltasten / WASD: laufen\nP: Pause\nEsc: Spielauswahl", SMALL_SIZE)
	hint.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))

	# Full-screen dimmer + centered box: readable on top of the busy maze.
	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.65)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_message_box = PanelContainer.new()
	_message_box.add_theme_stylebox_override("panel", _box_style())
	center.add_child(_message_box)
	_message = Label.new()
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.add_theme_color_override("font_color", Color.WHITE)
	_message_box.add_child(_message)
	hide_message()


func set_score(score: int) -> void:
	_score.text = "Score %d" % score


func set_average(average: float) -> void:
	_average.text = "Schnitt –" if average <= 0.0 else "Schnitt %.1f" % average


func set_health(health: int, max_health: int) -> void:
	_hp.max_value = max_health
	_hp.value = health
	var ratio := float(health) / max_health
	_hp.modulate = Color(0.3, 1, 0.3) if ratio > 0.5 else (Color(1, 0.8, 0.2) if ratio > 0.25 else Color(1, 0.3, 0.3))


func set_lives(lives: int) -> void:
	_lives.text = "Leben " + "♥".repeat(lives)


func set_combo(multiplier: int) -> void:
	_combo.text = "x%d Combo!" % multiplier if multiplier > 1 else ""


func set_level_title(text: String) -> void:
	_title.text = text


func set_remaining(good_grades: int) -> void:
	_remaining.text = "Noch %d × 1.0" % good_grades


## dim = darken the whole screen behind the box (pause, game over).
func show_message(text: String, font_size := MESSAGE_SIZE, dim := false) -> void:
	_message.text = text
	_message.add_theme_font_size_override("font_size", font_size)
	_message_box.visible = true
	_dim.visible = dim


func hide_message() -> void:
	_message_box.visible = false
	_dim.visible = false


func message_text() -> String:
	return _message.text if _message_box.visible else ""


func is_dimmed() -> bool:
	return _dim.visible


func show_game_over(score: int, average: float, verdict: String, rank: int, top: Array[Dictionary]) -> void:
	var lines := PackedStringArray(["— ZEUGNIS —", "", "Score: %d" % score])
	lines.append("Notenschnitt: %s" % ("–" if average <= 0.0 else "%.1f" % average))
	lines.append(verdict)
	if rank > 0:
		lines.append("NEUER HIGHSCORE – Platz %d!" % rank)
	lines.append("")
	lines.append("Bestenliste")
	for i in top.size():
		lines.append("%d.  %d" % [i + 1, int(top[i]["score"])])
	lines.append("")
	lines.append("Enter: nochmal    Esc: Spielauswahl")
	show_message("\n".join(lines), REPORT_SIZE, true)


func _panel(preset: Control.LayoutPreset) -> VBoxContainer:
	var bg := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.75)
	style.set_content_margin_all(8)
	bg.add_theme_stylebox_override("panel", style)
	bg.set_anchors_preset(preset)
	if preset == Control.PRESET_RIGHT_WIDE:
		bg.offset_left = -PANEL_WIDTH
	else:
		bg.offset_right = PANEL_WIDTH
	add_child(bg)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	bg.add_child(box)
	return box


func _box_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.03, 0.09, 0.96)
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style


func _label(parent: Node, text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	parent.add_child(l)
	return l
