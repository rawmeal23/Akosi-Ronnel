extends Control
# Main menu: Cover BG with a slow zoom, buttons drop / slide in, then float gently.

const GAME_SCENE := "res://scenes/loading.tscn"   # menu -> loading screen -> game
const PixelButton := preload("res://scripts/pixel_button.gd")
const BTN_SIZE := Vector2(320, 128)   # 80x32 sprite at 4x

var start_btn   # PixelButton
var exit_btn    # PixelButton
var start_rest := Vector2.ZERO
var exit_rest := Vector2.ZERO
var fade: ColorRect
var floating := false
var busy := false
var t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := get_viewport_rect().size

	# Background
	var bg := TextureRect.new()
	bg.texture = load("res://assets/ui/cover_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.size = vp
	bg.pivot_offset = vp / 2.0
	add_child(bg)
	var zoom := create_tween().set_loops()
	zoom.tween_property(bg, "scale", Vector2(1.07, 1.07), 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	zoom.tween_property(bg, "scale", Vector2.ONE, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Buttons
	start_btn = PixelButton.new()
	start_btn.setup(load("res://assets/ui/start_button.png"), load("res://assets/ui/start_button_hover.png"), BTN_SIZE)
	start_btn.pressed.connect(_on_start)
	add_child(start_btn)

	exit_btn = PixelButton.new()
	exit_btn.setup(load("res://assets/ui/exit_button.png"), load("res://assets/ui/exit_button_hover.png"), BTN_SIZE)
	exit_btn.pressed.connect(_on_exit)
	add_child(exit_btn)

	start_rest = Vector2((vp.x - BTN_SIZE.x) / 2.0, 400.0)
	exit_rest = Vector2((vp.x - BTN_SIZE.x) / 2.0, 550.0)

	# Start button DROPS from above with a bounce
	start_btn.position = Vector2(start_rest.x, -BTN_SIZE.y - 40.0)
	var tw1 := create_tween()
	tw1.tween_interval(0.5)
	tw1.tween_property(start_btn, "position", start_rest, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

	# Exit button SLIDES in from the right with overshoot
	exit_btn.position = Vector2(vp.x + 60.0, exit_rest.y)
	var tw2 := create_tween()
	tw2.tween_interval(0.9)
	tw2.tween_property(exit_btn, "position", exit_rest, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.tween_callback(func(): floating = true)

	# Fade in from black (continues from the logo intro)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.size = vp
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 0.7)

func _process(delta: float) -> void:
	t += delta
	if floating and not busy:
		start_btn.position.y = start_rest.y + sin(t * 2.2) * 5.0
		exit_btn.position.y = exit_rest.y + sin(t * 2.2 + 1.6) * 5.0

func _on_start() -> void:
	if busy:
		return
	busy = true
	var vp := get_viewport_rect().size
	var tw := create_tween().set_parallel(true)
	tw.tween_property(start_btn, "position:y", -BTN_SIZE.y - 60.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(exit_btn, "position:x", vp.x + 80.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(fade, "color:a", 1.0, 0.6).set_delay(0.3)
	tw.chain().tween_callback(func(): get_tree().change_scene_to_file(GAME_SCENE))

func _on_exit() -> void:
	if busy:
		return
	busy = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(exit_btn, "position:y", get_viewport_rect().size.y + 80.0, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(fade, "color:a", 1.0, 0.5)
	tw.chain().tween_callback(func(): get_tree().quit())
