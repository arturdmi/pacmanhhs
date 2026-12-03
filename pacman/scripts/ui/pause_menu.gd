class_name PauseMenu
extends CanvasLayer
## Pause screen with three big buttons. Keyboard: ↑/↓ choose, Enter confirm, P resume.

signal resume_pressed
signal restart_pressed
signal exit_pressed

var resume_button: Button


func _ready() -> void:
	layer = 15
	var center := UiStyle.screen_root(self)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	col.add_child(UiStyle.label("PAUSE", 26, UiStyle.YELLOW))
	resume_button = _add(col, "Weiter (P)", resume_pressed)
	_add(col, "Neu starten", restart_pressed)
	_add(col, "Zur Spielauswahl (Esc)", exit_pressed)
	hide()


func open() -> void:
	show()
	resume_button.grab_focus()


func close() -> void:
	hide()


func _add(parent: Node, text: String, sig: Signal) -> Button:
	var b := UiStyle.button(text)
	b.pressed.connect(func() -> void: sig.emit())
	parent.add_child(b)
	return b
