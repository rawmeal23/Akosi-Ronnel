extends Control
# Loading screen: shows the thumbnail while the game scene and models load in the background.

const GAME_SCENE := "res://scenes/game.tscn"
const MIN_TIME := 2.0
const IMAGES := [
	{"path": "res://assets/ui/loading.png", "pixel": false},
	{"path": "res://assets/ui/patintero_cover.png", "pixel": true},
]
const FONT_PATH := "res://assets/fonts/ArchivoBlack-Regular.ttf"
const PRELOAD := [
	"res://assets/models/smallHouse01.glb", "res://assets/models/smallHouse02.glb",
	"res://assets/models/tallHouse1.glb", "res://assets/models/tallHouse2.glb", "res://assets/models/tallHouse3.glb",
	"res://assets/models/electrictPost.glb", "res://assets/models/trashbin01.glb", "res://assets/models/trashbin02.glb",
	"res://assets/models/trashbin03.glb", "res://assets/models/trash.glb", "res://assets/models/poop.glb",
	"res://assets/textures/environment_tex.png", "res://assets/textures/obstacles_tex.png",
	"res://assets/environment/road.png", "res://assets/environment/sidewalk.png", "res://assets/environment/grass.png",
	"res://assets/environment/tree1.png", "res://assets/environment/tree2.png",
	"res://assets/character/ronnel_run.png", "res://assets/ui/bilis.png",
	"res://assets/ui/heart_full.png", "res://assets/ui/heart_broken.png",
	"res://assets/obstacles/kid1.png", "res://assets/obstacles/kid2.png", "res://assets/obstacles/kid3.png",
	"res://assets/ui/patintero_cover_sheet.png", FONT_PATH,
]

static var held: Array = []
static var last_pick := -1    # so the same loading image never shows twice in a row   # keeps loaded resources alive so the game scene gets them instantly

var paths: Array = []
var elapsed := 0.0
var finishing := false
var bar: ProgressBar
var label: Label
var fade: ColorRect

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vp := get_viewport_rect().size

	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.size = vp
	add_child(bg)

	var pick := randi() % IMAGES.size()
	if IMAGES.size() > 1 and pick == last_pick:
		pick = (pick + 1) % IMAGES.size()
	last_pick = pick
	var img := TextureRect.new()
	img.texture = load(IMAGES[pick]["path"])
	if IMAGES[pick]["pixel"]:
		img.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # keep pixel art crisp
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.size = vp
	add_child(img)

	label = Label.new()
	label.text = "LOADING"
	label.add_theme_font_override("font", load(FONT_PATH))
	label.add_theme_font_size_override("font_size", 35)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.size = Vector2(380, 54)
	label.position = Vector2((vp.x - 300) / 2.0, vp.y - 112)
	add_child(label)

	bar = ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.show_percentage = false
	bar.size = Vector2(520, 14)
	bar.position = Vector2((vp.x - 520) / 2.0, vp.y - 52)
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0, 0, 0, 0.65)
	back.set_corner_radius_all(7)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.25, 0.15)
	fill.set_corner_radius_all(7)
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	add_child(bar)

	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.size = vp
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 0.5)

	paths = PRELOAD.duplicate()
	paths.append(GAME_SCENE)
	for p in paths:
		ResourceLoader.load_threaded_request(p)

func _process(delta: float) -> void:
	elapsed += delta
	var total := 0.0
	var all_done := true
	for p in paths:
		var prog: Array = []
		var st := ResourceLoader.load_threaded_get_status(p, prog)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			all_done = false
			if prog.size() > 0:
				total += float(prog[0])
		else:
			total += 1.0
	var target := total / float(paths.size()) * 100.0
	bar.value = lerpf(bar.value, target, 1.0 - exp(-8.0 * delta))
	label.text = "LOADING" + ".".repeat(int(elapsed * 3.0) % 4)
	if all_done and elapsed >= MIN_TIME and not finishing:
		finishing = true
		_finish()

func _finish() -> void:
	held.clear()
	var packed: PackedScene = null
	for p in paths:
		if ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED:
			var res = ResourceLoader.load_threaded_get(p)
			held.append(res)
			if p == GAME_SCENE:
				packed = res as PackedScene
	bar.value = 100.0
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.4)
	await tw.finished
	if packed != null:
		get_tree().change_scene_to_packed(packed)
	else:
		get_tree().change_scene_to_file(GAME_SCENE)
