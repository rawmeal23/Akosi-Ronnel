extends CanvasLayer
# GAME OVER screen. Shown when Ronnel runs out of lives.
#   background : Game Over Cover.png (a dark see-through cover, it fades in over the frozen game, stays still)
#   continue   : Gamemode Continue Button.png  -> play again from the very start
#   back       : Back Button.png / Back Button-export.png (darkened, shown on hover) -> home screen
# The buttons drop / slide in and then float, same as the home screen.

signal revealed
signal continue_chosen
signal back_chosen

const PixelButton := preload("res://scripts/pixel_button.gd")
const BTN_SIZE := Vector2(120, 96)    # G button: 40x32 sprite at 3x (smaller than before)

# the first file that exists is used (so the original file names work too)
const COVER_FILES := ["res://assets/ui/game_over_cover.png", "res://assets/ui/Game Over Cover.png", "res://assets/ui/Game_Over_Cover.png"]
const CONT_FILES := ["res://assets/ui/continue_button.png", "res://assets/ui/Gamemode Continue Button.png", "res://assets/ui/Gamemode_Continue_Button.png"]
const CONT_HOVER_FILES := ["res://assets/ui/continue_button_hover.png", "res://assets/ui/Gamemode Continue Button-export.png"]
const BACK_FILES := ["res://assets/ui/back_button.png", "res://assets/ui/Back Button.png", "res://assets/ui/Back_Button.png"]
const BACK_HOVER_FILES := ["res://assets/ui/back_button_hover.png", "res://assets/ui/Back Button-export.png", "res://assets/ui/Back_Button-export.png"]

var bg: TextureRect
var black: ColorRect
var cont: Control
var back: Control
var back_size := BTN_SIZE
var cont_rest := Vector2.ZERO
var back_rest := Vector2.ZERO
var floating := false
var ready_for_input := false
var busy := false
var choice := ""
var t := 0.0

func _ready() -> void:
	layer = 30
	var vp := get_viewport().get_visible_rect().size
	var root := Control.new()
	root.size = vp
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# background cover (static: no zoom, no wiggle)
	bg = TextureRect.new()
	bg.texture = _tex(COVER_FILES)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.size = vp
	bg.modulate.a = 0.0
	root.add_child(bg)

	# continue button
	var cont_tex := _tex(CONT_FILES)
	var pb := PixelButton.new()
	pb.setup(cont_tex, _hover(CONT_HOVER_FILES, cont_tex), BTN_SIZE)
	pb.pressed.connect(press_continue)
	cont = pb
	root.add_child(cont)

	# back button: uses your Back Button files. If they are not in assets/ui yet, a plain text button stands in.
	var back_tex := _tex(BACK_FILES)
	if back_tex != null:
		back_size = back_tex.get_size() * 4.0                                # pixel art at 4x, keeps its own shape
		var pb2 := PixelButton.new()
		pb2.setup(back_tex, _hover(BACK_HOVER_FILES, back_tex), back_size)
		pb2.pressed.connect(press_back)
		back = pb2
	else:
		var tb := Button.new()
		tb.text = "BACK"
		tb.size = BTN_SIZE
		back_size = BTN_SIZE
		tb.add_theme_font_override("font", load("res://assets/fonts/ronnel_pixel.ttf"))
		tb.add_theme_font_size_override("font_size", 40)
		tb.pressed.connect(press_back)
		back = tb
	root.add_child(back)

	# both buttons in the middle at the bottom: CONTINUE on top, BACK under it
	back_rest = Vector2((vp.x - back_size.x) * 0.5, vp.y - back_size.y - 20.0)
	cont_rest = Vector2((vp.x - BTN_SIZE.x) * 0.5, back_rest.y - BTN_SIZE.y - 32.0)   # clear gap between the two
	cont.position = Vector2(cont_rest.x, -BTN_SIZE.y - 40.0)                  # waits above the screen
	back.position = Vector2(-back_size.x - 60.0, back_rest.y)                  # waits left of the screen

	black = ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.size = vp
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(black)

	var tw := create_tween()
	tw.tween_interval(0.8)                 # let the hit play out first
	tw.tween_callback(_reveal)

func _process(delta: float) -> void:
	t += delta
	if floating and not busy:
		cont.position.y = cont_rest.y + sin(t * 2.2) * 5.0
		back.position.y = back_rest.y + sin(t * 2.2 + 1.6) * 5.0

func _reveal() -> void:
	revealed.emit()
	create_tween().tween_property(bg, "modulate:a", 1.0, 0.6)      # cover fades in over the game
	# CONTINUE drops from above with a bounce, BACK slides in with an overshoot, then both float
	var t1 := create_tween()
	t1.tween_interval(0.5)
	t1.tween_property(cont, "position", cont_rest, 0.9).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	var t2 := create_tween()
	t2.tween_interval(0.9)
	t2.tween_property(back, "position", back_rest, 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_callback(_buttons_ready)

func _buttons_ready() -> void:
	floating = true
	ready_for_input = true

func press_continue() -> void:
	if busy or not ready_for_input:
		return
	choice = "continue"
	_leave()

func press_back() -> void:
	if busy or not ready_for_input:
		return
	choice = "back"
	_leave()

func _leave() -> void:
	busy = true
	floating = false
	var tw := create_tween().set_parallel(true)
	tw.tween_property(cont, "position:y", -BTN_SIZE.y - 60.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(back, "position:x", -back_size.x - 80.0, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(black, "color:a", 1.0, 0.6).set_delay(0.3)          # fade to black, then home screen / new game
	tw.chain().tween_callback(_done)

func _done() -> void:
	if choice == "back":
		back_chosen.emit()
	else:
		continue_chosen.emit()

# ---------------------------------------------------------------- helpers
func _tex(paths: Array) -> Texture2D:
	for p in paths:
		if ResourceLoader.exists(p):
			return load(p) as Texture2D
		if FileAccess.file_exists(p):               # not imported yet: read the png directly
			var img := Image.load_from_file(p)
			if img != null:
				return ImageTexture.create_from_image(img)
	return null

func _hover(paths: Array, normal: Texture2D) -> Texture2D:
	# the darkened picture shown on hover: your "-export" file if it exists, otherwise the normal one made darker
	var f := _tex(paths)
	if f != null:
		return f
	var img := normal.get_image()
	if img == null:
		return normal
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(c.r * 0.72, c.g * 0.72, c.b * 0.72, c.a))
	return ImageTexture.create_from_image(img)
