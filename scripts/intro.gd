extends Control
# Logo intro: fade in -> hold -> fade out -> main menu. Click / any key skips.

const NEXT_SCENE := "res://scenes/main_menu.tscn"
const LOGO_SIZE := 560.0

var going := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := get_viewport_rect().size

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = vp
	add_child(bg)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.size = Vector2(LOGO_SIZE, LOGO_SIZE)
	logo.position = (vp - logo.size) / 2.0
	logo.pivot_offset = logo.size / 2.0
	logo.modulate.a = 0.0
	logo.scale = Vector2(0.9, 0.9)
	add_child(logo)

	var tw := create_tween()
	tw.tween_property(logo, "modulate:a", 1.0, 1.1)
	tw.tween_interval(1.3)
	tw.tween_property(logo, "modulate:a", 0.0, 0.9)
	tw.tween_interval(0.35)
	tw.tween_callback(_go_next)

	var tw2 := create_tween()
	tw2.tween_property(logo, "scale", Vector2.ONE, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _unhandled_input(event: InputEvent) -> void:
	if (event is InputEventKey or event is InputEventMouseButton) and event.is_pressed():
		_go_next()

func _go_next() -> void:
	if going:
		return
	going = true
	get_tree().change_scene_to_file(NEXT_SCENE)
