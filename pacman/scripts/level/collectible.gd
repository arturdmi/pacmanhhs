class_name Collectible
extends Node2D
## One item in the maze. No physics: the Level hands items out by cell when the
## player enters it (deterministic, no "teleport pickup" bugs).
##   GOOD         1.0 – points (combo for quick chains)
##   BAD          5.0 – costs HP
##   CHEAT_SHEET  Spickzettel – teachers get scared and can be caught
##   SANDWICH     Pausenbrot – heals HP
## Placeholder drawing until Artist 1/2 deliver sprites.
## Own graphics: collectible.tscn has an AnimatedSprite2D named "Sprite". Add an animation
## named "good", "bad", "cheat_sheet" or "sandwich" (one frame is enough) and that kind uses it.
## Kinds without an animation keep the placeholder drawing.

var kind: LevelData.Item = LevelData.Item.GOOD
var cell := Vector2i.ZERO
var tile := 16
var _time := 0.0
var _has_art := false


const ANIMATIONS := {
	LevelData.Item.GOOD: "good",
	LevelData.Item.BAD: "bad",
	LevelData.Item.CHEAT_SHEET: "cheat_sheet",
	LevelData.Item.SANDWICH: "sandwich",
}


func _ready() -> void:
	var anim := get_node_or_null("Sprite") as AnimatedSprite2D
	_has_art = anim != null and anim.sprite_frames != null and anim.sprite_frames.has_animation(ANIMATIONS[kind])
	if _has_art:
		anim.play(ANIMATIONS[kind])
	elif anim:
		anim.visible = false  # no art for this kind yet → placeholder


func has_art() -> bool:
	return _has_art


func _process(delta: float) -> void:
	if kind == LevelData.Item.CHEAT_SHEET:  # Spickzettel blinks so guests notice it
		_time += delta
		visible = fmod(_time, 0.5) < 0.35


func _draw() -> void:
	if _has_art:
		return
	match kind:
		LevelData.Item.GOOD:
			_draw_label("1.0", Color(0.35, 0.95, 0.4))
		LevelData.Item.BAD:
			_draw_label("5.0", Color(1.0, 0.3, 0.3))
		LevelData.Item.CHEAT_SHEET:
			var r := Rect2(-tile * 0.3, -tile * 0.4, tile * 0.6, tile * 0.8)
			draw_rect(r, Color(1, 1, 0.85))
			for i in 3:
				var y := r.position.y + r.size.y * (0.3 + 0.2 * i)
				draw_line(Vector2(r.position.x + 2, y), Vector2(r.end.x - 2, y), Color(0.2, 0.3, 0.8), 1.0)
		LevelData.Item.SANDWICH:
			draw_circle(Vector2.ZERO, tile * 0.35, Color(0.85, 0.6, 0.3))
			draw_circle(Vector2.ZERO, tile * 0.2, Color(0.95, 0.85, 0.6))


func _draw_label(text: String, color: Color) -> void:
	var font := ThemeDB.fallback_font
	var size := maxi(roundi(tile * 0.45), 6)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	draw_string(font, Vector2(-width * 0.5, size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
