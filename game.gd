extends Node3D
# Ako Si Ronnel - endless runner (stages 1-3).
# Everything is built in code. Tweak the values in the TWEAK ME block.

# ======================= TWEAK ME =======================
const LANE_X: Array = [-2.0, 0.0, 2.0]
const GROUND_Y := 0.5            # road surface height
const SIDEWALK_Y := 0.52         # same height as the road: no gap, houses stand on it
const CHUNK_LEN := 14.0          # one slice of street (2 houses per side)
const NUM_CHUNKS := 14
const SPAWN_Z := -170.0          # obstacles appear way down the road, far enough to be a speck
const DESPAWN_Z := 10.0

const START_SPEED := 11.0
const ACCEL := 6.0               # how fast speed catches up to the stage speed
const HIT_SLOW := 0.4            # speed multiplier when bumping an obstacle
const LANE_STIFF := 420.0        # lane-change spring (higher = snappier)
const LANE_DAMP := 38.0          # lane-change damping (higher = less overshoot)
const KNOCK_DIST := 1.8          # how far Ronnel is shoved back when he bumps something
const KNOCK_RECOVER := 2.2       # how fast he runs back into place
const PAT_SPEED := 6.0           # stage 4: forward speed while W is held
const PAT_STRAFE := 5.0          # stage 4: sideways speed while A/D is held
const PAT_GAP := 16.0            # stage 4: distance between patintero lines
const PAT_SPAWN_Z := -110.0
const PAT_BACK_SPEED := 9.0      # stage 4: pushed back when tagged
const PAT_BACK_DIST := 3.0
const RETRO_SCALE := 0.55        # 3D render resolution (PS2 look). 1.0 = sharp, lower = chunkier
const MAX_LIVES := 3
const COINS_PER_HEART := 25      # every 25 coins gives back a lost heart (0 = off)
const INVULN_TIME := 1.6         # flashing / invincible time after a hit
const GRAVITY := 26.0
const JUMP_VELOCITY := 9.0       # peak ~1.56 units: clears trash bag/poop, not bins

# length = meters, speed_from/to = speed at start/end of the stage,
# gap = distance between obstacle rows, two_chance = chance of 2 obstacles in a row
var STAGES: Array = [
	{"length": 200.0, "speed_from": 11.0, "speed_to": 15.0, "gap": Vector2(13, 19),
	 "events": {"single": 30, "coins": 25, "slalom": 20, "jumpchain": 15, "double": 10},
	 "types": ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]},
	{"length": 250.0, "speed_from": 15.0, "speed_to": 19.0, "gap": Vector2(12, 17),
	 "events": {"single": 25, "coins": 15, "slalom": 20, "jumpchain": 20, "double": 20},
	 "types": ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]},
	{"length": 300.0, "speed_from": 19.0, "speed_to": 24.0, "gap": Vector2(12, 16),
	 "events": {"single": 20, "coins": 10, "slalom": 20, "jumpchain": 20, "double": 30},
	 "types": ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]},
]

# model scale / sideways position / y, taken from your floor.tscn
var HOUSES := {
	"smallHouse01": {"scale": 0.7, "x": 8.1},
	"smallHouse02": {"scale": 0.7, "x": 8.1},
	"tallHouse1": {"scale": 0.45, "x": 7.72},
	"tallHouse2": {"scale": 0.45, "x": 7.72},
	"tallHouse3": {"scale": 0.45, "x": 7.72},
}
const HOUSE_Y := 2.31

# model = .glb name, h = height in world units (auto-fitted), jumpable = can be jumped over
var OBSTACLES := {
	"bin_red": {"model": "trashbin01", "h": 1.7, "jumpable": false, "yaw": 180.0, "look": ""},
	"bin_green": {"model": "trashbin02", "h": 1.7, "jumpable": false, "yaw": 180.0, "look": ""},
	"bin_orange": {"model": "trashbin03", "h": 1.7, "jumpable": false, "yaw": 180.0, "look": ""},
	"trashbag": {"model": "trash", "h": 1.0, "jumpable": true, "look": "trash"},
	"poop": {"model": "poop", "h": 0.75, "jumpable": true, "look": "poop"},
}
# ========================================================

enum State { FADE, TEXT, PLAY, OVER, CUTSCENE }

class Obs extends RefCounted:
	var node: Node3D
	var half_w: float = 0.5
	var half_d: float = 0.5
	var height: float = 1.0
	var jumpable: bool = false
	var hit: bool = false
	var kind: String = ""
	var kid_speed: float = 0.0
	var kid_dir: float = 1.0

var state: State = State.FADE
var models := {}
var chunks: Array = []
var obstacles: Array = []
var coins: Array = []

var speed := START_SPEED
var dist := 0.0
var stage_idx := 0
var lives := MAX_LIVES
var coin_count := 0
var lane := 1
var jump_y := 0.0
var jump_v := 0.0
var invuln := 0.0
var shake := 0.0
var anim_t := 0.0
var spawning := false
var next_row_z := 0.0

var player: Node3D
var sprite: Sprite3D
var shadow: MeshInstance3D
var cam: Camera3D
var env: Environment
var cam_base := Vector3(0, 4.6, 7.2)   # higher, looking down the road over Ronnel's head

var fade: ColorRect
var bilis: TextureRect
var banner: Label
var stage_label: Label
var coin_label: Label
var over_label: Label
var hearts: Array = []
var heart_full: Texture2D
var heart_broken: Texture2D

var road_mat: StandardMaterial3D
var sidewalk_l_mat: StandardMaterial3D
var sidewalk_r_mat: StandardMaterial3D
var grass_mat: StandardMaterial3D
var tex_trash: Texture2D
var tex_poop: Texture2D
var tree_tex: Array = []
var mountain_mats: Array = []
var cam_pos := Vector3(0, 4.6, 7.2)
var cam_x := 0.0
var cam_y := 4.6
var fov_cur := 64.0
var vel_x := 0.0
var knock := 0.0
var squash := 0.0
var jump_buffer := 0.0
var body: Node3D
var ui_font: Font
var splat_layer: CanvasLayer
var total_len := 0.0
var pat_mode := false
var pat_x := 0.0
var pat_back := 0.0
var pat_line_idx := 0
var pat_phase := 1               # 1 = the patintero court, 2 = scattered obstacles after it
var pat_last_line: Node3D
var props: Array = []
var kid_tex: Array = []
var clouds: Array = []
var coin_mesh: CylinderMesh
var coin_mesh_inner: CylinderMesh
var coin_mat: StandardMaterial3D
var coin_mat_inner: StandardMaterial3D
var gossip_tex: Array = []

# ---------------------------------------------------------------- setup
func _ready() -> void:
	randomize()
	for st in STAGES:
		total_len += float(st["length"])
	_load_assets()
	_build_environment()
	_build_street()
	_build_player()
	_build_hud()
	_build_retro_filter()
	_intro_sequence()

func _load_assets() -> void:
	for key in ["smallHouse01", "smallHouse02", "tallHouse1", "tallHouse2", "tallHouse3", "electrictPost",
			"trashbin01", "trashbin02", "trashbin03", "trash", "poop"]:
		models[key] = load("res://assets/models/%s.glb" % key)
	gossip_tex = [load("res://assets/obstacles/gossip1.png"), load("res://assets/obstacles/gossip2.png")]
	heart_full = load("res://assets/ui/heart_full.png")
	heart_broken = load("res://assets/ui/heart_broken.png")
	ui_font = load("res://assets/fonts/ronnel_pixel.ttf")
	kid_tex = [load("res://assets/obstacles/kid1.png"), load("res://assets/obstacles/kid2.png"), load("res://assets/obstacles/kid3.png")]
	for key in models.keys():
		if models[key] is PackedScene:
			var tmp := (models[key] as PackedScene).instantiate()
			_retro(tmp)
			tmp.free()
	tex_trash = load("res://assets/textures/environment_tex.png")    # trash bag UVs point into this atlas
	tex_poop = load("res://assets/textures/obstacles_tex.png")       # poop UVs point into this atlas
	tree_tex = [load("res://assets/environment/tree1.png"), load("res://assets/environment/tree2.png")]
	for col in [Color(0.36, 0.62, 0.38), Color(0.30, 0.56, 0.46), Color(0.46, 0.69, 0.40), Color(0.36, 0.54, 0.62)]:
		mountain_mats.append(_mat(col))

func _inst(key: String) -> Node3D:
	var ps = models.get(key)
	if ps is PackedScene:
		return (ps as PackedScene).instantiate() as Node3D
	# fallback so the game still runs if a model failed to import
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(2, 2, 2)
	m.mesh = b
	return m

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	return m

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.52, 0.95)
	sky_mat.sky_horizon_color = Color(0.74, 0.90, 1.0)
	sky_mat.ground_horizon_color = Color(0.74, 0.90, 1.0)
	sky_mat.ground_bottom_color = Color(0.55, 0.78, 0.65)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.97, 0.92)
	env.ambient_light_energy = 0.95
	env.fog_enabled = false
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	sun.light_color = Color(1.0, 0.96, 0.86)
	sun.light_energy = 1.4
	add_child(sun)

	cam = Camera3D.new()
	cam.position = cam_pos
	cam.rotation_degrees = Vector3(-17.5, 0, 0)
	cam.fov = 64.0
	cam.far = 420.0
	cam.near = 0.3
	add_child(cam)
	cam.current = true

	var ground := MeshInstance3D.new()
	var gp := PlaneMesh.new()
	gp.size = Vector2(500, 500)
	ground.mesh = gp
	ground.material_override = _mat(Color(0.40, 0.62, 0.30))
	ground.position = Vector3(0, GROUND_Y - 0.15, -100)
	add_child(ground)

	# road keeps going to the horizon past the last street chunk
	var far_road := MeshInstance3D.new()
	var frm := PlaneMesh.new()
	frm.size = Vector2(6.0, 220.0)
	far_road.mesh = frm
	far_road.material_override = _tex_mat("res://assets/environment/road.png", Vector3(6.0 / (CHUNK_LEN / 3.0), 220.0 / (CHUNK_LEN / 3.0), 1.0))
	far_road.position = Vector3(0, GROUND_Y - 0.07, -295)
	add_child(far_road)

	# far mountains on the horizon (static, pale like they are far away)
	var far_a := _mat(Color(0.52, 0.72, 0.80))
	var far_b := _mat(Color(0.62, 0.80, 0.90))
	for i in 7:
		_add_mountain(self, Vector3(-150 + i * 50 + randf_range(-10, 10), SIDEWALK_Y - 2.0, -215), randf_range(16, 32), randf_range(50, 80), far_a)
	for i in 6:
		_add_mountain(self, Vector3(-170 + i * 66 + randf_range(-10, 10), SIDEWALK_Y - 2.0, -265), randf_range(26, 40), randf_range(60, 90), far_b)

	# the sun, with a soft halo
	var sun_mat := StandardMaterial3D.new()
	sun_mat.albedo_color = Color(1.0, 0.95, 0.6)
	sun_mat.emission_enabled = true
	sun_mat.emission = Color(1.0, 0.9, 0.5)
	sun_mat.emission_energy_multiplier = 3.0
	var halo_mat := StandardMaterial3D.new()
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.albedo_color = Color(1.0, 0.95, 0.6, 0.25)
	var sun_pos := Vector3(70, 55, -335)
	var sun_parts: Array = [[12.0, sun_mat], [22.0, halo_mat]]
	for k in sun_parts:
		var sm := MeshInstance3D.new()
		var sph := SphereMesh.new()
		sph.radius = float(k[0])
		sph.height = float(k[0]) * 2.0
		sm.mesh = sph
		sm.material_override = k[1]
		sm.position = sun_pos
		add_child(sm)

	_build_clouds()

func _build_clouds() -> void:
	var cm := _mat(Color(1, 1, 1))
	cm.emission_enabled = true
	cm.emission = Color(0.55, 0.58, 0.62)
	for i in 16:
		var c := Node3D.new()
		for j in randi_range(4, 7):
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(randf_range(6, 14), randf_range(3, 5), randf_range(5, 9))
			mi.mesh = bm
			mi.material_override = cm
			mi.position = Vector3(randf_range(-9, 9), randf_range(-1, 3), randf_range(-3, 3))
			c.add_child(mi)
		c.position = Vector3(randf_range(-160, 160), randf_range(18, 42), randf_range(-290, -120))
		add_child(c)
		clouds.append(c)

func _update_clouds(delta: float) -> void:
	for c in clouds:
		c.position.x += 1.5 * delta
		c.position.z += (speed * 0.1 + 1.0) * delta     # drift toward the camera
		if c.position.z > -60.0 or c.position.x > 180.0:
			c.position = Vector3(randf_range(-160, 160), randf_range(18, 42), -290.0)

func _add_mountain(parent: Node3D, base: Vector3, h: float, r: float, mat: Material = null) -> void:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.0
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 7
	cm.rings = 1
	m.mesh = cm
	if mat != null:
		m.material_override = mat
	else:
		m.material_override = mountain_mats[randi() % mountain_mats.size()]
	m.position = base + Vector3(0, h * 0.5, 0)
	m.rotation_degrees.y = randf() * 360.0
	parent.add_child(m)

func _add_tree(parent: Node3D, pos: Vector3) -> void:
	var s := Sprite3D.new()
	s.texture = tree_tex[randi() % tree_tex.size()]
	s.pixel_size = 0.07 * randf_range(0.9, 1.25)
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = false
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.position = Vector3(pos.x, SIDEWALK_Y + 55.0 * s.pixel_size, pos.z)   # trunk base on the ground
	parent.add_child(s)

func _tex_mat(path: String, uv: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(path)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_scale = uv
	m.roughness = 1.0
	return m

func _build_street() -> void:
	var tile := CHUNK_LEN / 3.0
	road_mat = _tex_mat("res://assets/environment/road.png", Vector3(6.0 / tile, 3.0, 1.0))
	# the curb is on the right edge of sidewalk.png: left side as-is, right side mirrored
	sidewalk_l_mat = _tex_mat("res://assets/environment/sidewalk.png", Vector3(1.0, 3.0, 1.0))
	grass_mat = _tex_mat("res://assets/environment/grass.png", Vector3(32.0 / tile, 3.0, 1.0))
	sidewalk_r_mat = _tex_mat("res://assets/environment/sidewalk.png", Vector3(-1.0, 3.0, 1.0))

	for i in NUM_CHUNKS:
		var c := Node3D.new()
		c.position.z = CHUNK_LEN * 0.5 - CHUNK_LEN * i
		add_child(c)

		var road := MeshInstance3D.new()
		var rm := PlaneMesh.new()
		rm.size = Vector2(6.0, CHUNK_LEN + 0.04)
		road.mesh = rm
		road.material_override = road_mat
		road.position.y = GROUND_Y + 0.02
		c.add_child(road)

		for side in [-1, 1]:
			var sw := MeshInstance3D.new()
			var sm := PlaneMesh.new()
			sm.size = Vector2(5.0, CHUNK_LEN + 0.04)
			sw.mesh = sm
			sw.material_override = sidewalk_l_mat if side < 0 else sidewalk_r_mat
			sw.position = Vector3(side * 5.5, SIDEWALK_Y, 0)
			c.add_child(sw)

		# grass behind the sidewalk so every house has ground to stand on
		for side in [-1, 1]:
			var gr := MeshInstance3D.new()
			var gm := PlaneMesh.new()
			gm.size = Vector2(32.0, CHUNK_LEN + 0.04)
			gr.mesh = gm
			gr.material_override = grass_mat
			gr.position = Vector3(side * 24.0, SIDEWALK_Y, 0)
			c.add_child(gr)

		# cement post on the left sidewalk
		var post := _inst("electrictPost")
		post.scale = Vector3.ONE * 0.3
		post.position = Vector3(-3.58, 6.33, 0)
		c.add_child(post)

		var houses := Node3D.new()
		houses.name = "Houses"
		c.add_child(houses)
		_populate_houses(c)
		chunks.append(c)

func _populate_houses(chunk: Node3D) -> void:
	var holder: Node3D = chunk.get_node("Houses")
	for ch in holder.get_children():
		ch.queue_free()
	var keys: Array = HOUSES.keys()
	for side in [-1, 1]:
		for slot in 2:
			var z: float = (slot * 2 - 1) * CHUNK_LEN * 0.25 + randf_range(-0.3, 0.3)
			if randf() < 0.08:
				_add_tree(holder, Vector3(side * randf_range(6.5, 9.0), 0, z))   # empty lot gets a tree
				continue
			var key: String = keys[randi() % keys.size()]
			var info: Dictionary = HOUSES[key]
			var h := _inst(key)
			h.scale = Vector3.ONE * float(info["scale"])
			h.rotation_degrees.y = 90.0 * side   # houses face the road
			h.position = Vector3(side * (float(info["x"]) + randf_range(-0.2, 0.3)), HOUSE_Y, z)
			holder.add_child(h)
		for i in 3:
			_add_tree(holder, Vector3(side * randf_range(11.5, 30.0), 0, randf_range(-CHUNK_LEN * 0.5, CHUNK_LEN * 0.5)))
		_add_mountain(holder, Vector3(side * randf_range(40.0, 68.0), SIDEWALK_Y - 1.0, randf_range(-6.0, 6.0)), randf_range(14.0, 30.0), randf_range(14.0, 24.0))

func _build_player() -> void:
	player = Node3D.new()
	player.position = Vector3(LANE_X[lane], GROUND_Y, 0)
	add_child(player)

	sprite = Sprite3D.new()
	sprite.texture = load("res://assets/character/ronnel_run.png")
	sprite.hframes = 6
	sprite.pixel_size = 0.07
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = false
	sprite.position.y = 16.0 * 0.07   # feet on the ground
	body = Node3D.new()               # pivot at the feet
	player.add_child(body)
	body.add_child(sprite)

	shadow = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.5
	cm.bottom_radius = 0.5
	cm.height = 0.01
	shadow.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.35)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = sm
	add_child(shadow)

const RETRO_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
const float LEVELS = 31.0;
const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	int ix = int(mod(FRAGCOORD.x, 4.0));
	int iy = int(mod(FRAGCOORD.y, 4.0));
	float d = BAYER[ix + iy * 4] / 16.0 - 0.5;
	c += d / LEVELS;
	c = floor(c * LEVELS + 0.5) / LEVELS;
	float g = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(g), c, 1.18);
	c = (c - 0.5) * 1.06 + 0.5;
	vec2 q = SCREEN_UV - 0.5;
	c *= 1.0 - dot(q, q) * 0.55;
	COLOR = vec4(c, 1.0);
}
"""

func _build_retro_filter() -> void:
	# 1) render the 3D world at a lower resolution and stretch it up (soft + jaggy, like a PS2)
	var vp := get_viewport()
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = RETRO_SCALE
	# 2) 16-bit colour + dithering + a little saturation and vignette
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	var rect := ColorRect.new()
	rect.size = vp.get_visible_rect().size
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = RETRO_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	layer.add_child(rect)

func _exit_tree() -> void:
	get_viewport().scaling_3d_scale = 1.0

func _retro(n: Node) -> void:
	# crisp, un-blurred textures on the imported models
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh != null:
			for s in mi.mesh.get_surface_count():
				var m := mi.get_active_material(s) as StandardMaterial3D
				if m != null:
					m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	for c in n.get_children():
		_retro(c)

func _style_label(l: Label, size: int) -> void:
	if ui_font != null:
		l.add_theme_font_override("font", ui_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", maxi(4, int(size / 8.0)))

func _build_hud() -> void:
	var vp := get_viewport().get_visible_rect().size
	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	splat_layer = CanvasLayer.new()    # poop splats go here
	splat_layer.layer = 6
	add_child(splat_layer)

	for i in MAX_LIVES:
		var h := TextureRect.new()
		h.texture = heart_full
		h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		h.stretch_mode = TextureRect.STRETCH_SCALE
		h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.size = Vector2(72, 72)
		h.position = Vector2(20 + i * 80, 16)
		h.pivot_offset = Vector2(36, 36)
		hud.add_child(h)
		hearts.append(h)

	stage_label = Label.new()
	stage_label.text = "0 M"
	_style_label(stage_label, 35)
	stage_label.size = Vector2(400, 50)
	stage_label.position = Vector2((vp.x - 400) / 2.0, 18)
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(stage_label)

	coin_label = Label.new()
	coin_label.text = "0"
	_style_label(coin_label, 35)
	coin_label.size = Vector2(220, 56)
	coin_label.position = Vector2(vp.x - 300, 16)
	coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	coin_label.pivot_offset = Vector2(220, 28)
	hud.add_child(coin_label)
	var coin_icon := TextureRect.new()      # little coin symbol next to the number
	coin_icon.texture = _make_coin_icon()
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_SCALE
	coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_icon.size = Vector2(52, 52)
	coin_icon.position = Vector2(vp.x - 72, 14)
	hud.add_child(coin_icon)

	banner = Label.new()
	_style_label(banner, 28)
	banner.size = Vector2(vp.x, 120)
	banner.position = Vector2(0, vp.y * 0.3)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.pivot_offset = Vector2(vp.x / 2.0, 60)
	banner.modulate.a = 0.0
	hud.add_child(banner)

	over_label = Label.new()
	over_label.text = "GAME OVER\nPRESS R TO RETRY - ESC: MENU"
	_style_label(over_label, 42)
	over_label.size = Vector2(vp.x, 200)
	over_label.position = Vector2(0, vp.y * 0.35)
	over_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_label.visible = false
	hud.add_child(over_label)

	# "BILIS!" start text (80x32 sprite at 8x)
	bilis = TextureRect.new()
	bilis.texture = load("res://assets/ui/bilis.png")
	bilis.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bilis.stretch_mode = TextureRect.STRETCH_SCALE
	bilis.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bilis.size = Vector2(640, 256)
	bilis.position = (vp - bilis.size) / 2.0
	bilis.pivot_offset = bilis.size / 2.0
	bilis.visible = false
	hud.add_child(bilis)

	# black fade (topmost)
	var fl := CanvasLayer.new()
	fl.layer = 10
	add_child(fl)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.size = vp
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fl.add_child(fade)

# ---------------------------------------------------------------- start sequence
func _intro_sequence() -> void:
	# rows start far down the road during the fade, so the first one reaches Ronnel ~1.5 s after the text is gone
	spawning = true
	next_row_z = -(speed * 4.25 + 1.0)
	# 1) fade in from black while Ronnel is already running
	var t1 := create_tween()
	t1.tween_property(fade, "color:a", 0.0, 1.0)
	await t1.finished
	state = State.TEXT

	# 2) "BILIS!" pops in
	bilis.visible = true
	bilis.scale = Vector2(0.4, 0.4)
	bilis.modulate.a = 0.0
	var t2 := create_tween().set_parallel(true)
	t2.tween_property(bilis, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t2.tween_property(bilis, "modulate:a", 1.0, 0.2)
	await t2.finished
	await get_tree().create_timer(0.9).timeout

	# 3) exit = zoom in + fade
	var t3 := create_tween().set_parallel(true)
	t3.tween_property(bilis, "scale", Vector2(3.4, 3.4), 0.5).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t3.tween_property(bilis, "modulate:a", 0.0, 0.35).set_delay(0.15)
	await t3.finished
	bilis.visible = false

	# 4) first obstacle reaches Ronnel ~1.5 s after the text is gone
	state = State.PLAY

# ---------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	var e := event as InputEventKey
	if e == null or not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
		KEY_R, KEY_ENTER:
			if state == State.OVER:
				get_tree().reload_current_scene()
		KEY_A, KEY_LEFT:
			if state != State.OVER and not pat_mode:
				lane = maxi(lane - 1, 0)
		KEY_D, KEY_RIGHT:
			if state != State.OVER and not pat_mode:
				lane = mini(lane + 1, 2)
		KEY_W, KEY_UP, KEY_SPACE:
			if state != State.OVER and (not pat_mode or pat_phase == 2):
				jump_buffer = 0.14      # an early press still counts when you land
		KEY_S, KEY_DOWN:
			if state != State.OVER and jump_y > 0.01:
				jump_v = -18.0          # slam down

# ---------------------------------------------------------------- main loop
func _process(delta: float) -> void:
	anim_t += delta

	# speed + stage
	if state == State.OVER:
		speed = move_toward(speed, 0.0, 18.0 * delta)
	elif state == State.CUTSCENE:
		speed = move_toward(speed, 0.0, 14.0 * delta)
	elif pat_mode:
		_patintero_speed(delta)
	else:
		speed = move_toward(speed, _update_stage(), ACCEL * delta)
	var dz := speed * delta
	dist += dz

	# Stage 4: the street turns into a game of patintero
	if not pat_mode and state == State.PLAY and dist >= total_len:
		_start_patintero()
	if pat_mode and state == State.PLAY:
		var dir := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			dir += 1.0
		pat_x = clampf(pat_x + dir * PAT_STRAFE * delta, -2.7, 2.7)
		if pat_phase == 1 and is_instance_valid(pat_last_line) and pat_last_line.position.z > 3.0:
			pat_phase = 2                                  # passed the last kid!
			next_row_z = pat_last_line.position.z - 26.0
			banner.text = "NICE! WATCH OUT - SPACE TO JUMP"
			var tbn := create_tween()
			tbn.tween_property(banner, "modulate:a", 1.0, 0.3)
			tbn.tween_interval(2.5)
			tbn.tween_property(banner, "modulate:a", 0.0, 0.5)

	_update_player(delta)
	_update_clouds(delta)
	_scroll(dz, delta)

	if spawning and state != State.OVER:
		next_row_z += dz
		if pat_mode:
			if pat_phase == 2:
				while next_row_z > PAT_SPAWN_Z:
					_spawn_scatter(next_row_z)
					next_row_z -= randf_range(11.0, 17.0)
		else:
			while next_row_z > SPAWN_Z:
				var used := _spawn_event(next_row_z)
				var gap_range: Vector2 = STAGES[stage_idx]["gap"]
				next_row_z -= used + randf_range(gap_range.x, gap_range.y)

	if state == State.PLAY:
		_check_collisions()

	# camera: gentle - only follows half of Ronnel's sideways movement, no roll, tiny FOV change
	cam_x = lerpf(cam_x, player.position.x * 0.5, 1.0 - exp(-5.0 * delta))
	cam_y = lerpf(cam_y, cam_base.y + jump_y * 0.3, 1.0 - exp(-6.0 * delta))
	cam.position = Vector3(cam_x, cam_y, cam_base.z)
	cam.rotation.y = 0.0
	cam.rotation.z = 0.0
	fov_cur = lerpf(fov_cur, 64.0 + clampf((speed - 8.0) * 0.3, 0.0, 4.0), 1.0 - exp(-2.0 * delta))
	cam.fov = fov_cur

	stage_label.text = "%d M" % int(dist)

func _update_stage() -> float:
	var start := 0.0
	var idx := STAGES.size() - 1
	for i in STAGES.size():
		var seg: float = STAGES[i]["length"]
		if dist < start + seg:
			idx = i
			break
		start += seg
	var st: Dictionary = STAGES[idx]
	var p: float = clampf((dist - start) / float(st["length"]), 0.0, 1.0)
	if idx != stage_idx:
		stage_idx = idx
		_on_stage_changed()
	return lerpf(float(st["speed_from"]), float(st["speed_to"]), p)

func _on_stage_changed() -> void:
	pass   # no stage popups any more

func _update_player(delta: float) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	# lane change = soft spring: eases in and out instead of snapping
	var tx: float = pat_x if pat_mode else LANE_X[lane]
	vel_x += ((tx - player.position.x) * LANE_STIFF - vel_x * LANE_DAMP) * dt
	player.position.x += vel_x * dt

	# jump (with input buffer)
	jump_buffer -= dt
	if jump_buffer > 0.0 and jump_y <= 0.01 and state != State.OVER:
		jump_v = JUMP_VELOCITY
		jump_buffer = 0.0
		squash = -0.2
	var was_air := jump_y > 0.01
	jump_v -= GRAVITY * dt
	jump_y += jump_v * dt
	if jump_y <= 0.0:
		if was_air and jump_v < -6.0:
			squash = 0.22
		jump_y = 0.0
		jump_v = 0.0
	player.position.y = GROUND_Y + jump_y

	# knocked back after a hit, then runs back into place
	knock = move_toward(knock, 0.0, dt * KNOCK_RECOVER)
	player.position.z = knock

	# lean into lane changes, squash & stretch, tilt back when bumped
	squash = lerpf(squash, 0.0, 1.0 - exp(-12.0 * dt))
	body.scale = Vector3(1.0 + squash, 1.0 - squash, 1.0)
	body.rotation.z = lerpf(body.rotation.z, clampf(-vel_x * 0.03, -0.25, 0.25), 1.0 - exp(-14.0 * dt))
	body.rotation.x = lerpf(body.rotation.x, -knock * 0.22, 1.0 - exp(-14.0 * dt))

	shadow.position = Vector3(player.position.x, GROUND_Y + 0.04, player.position.z)
	var ss := clampf(1.0 - jump_y * 0.3, 0.5, 1.0)
	shadow.scale = Vector3(ss, 1, ss)

	# run animation (faster legs when faster speed)
	if state != State.OVER:
		if absf(speed) < 0.5:
			sprite.frame = 0                # standing still
		else:
			var fps := 9.0 if pat_mode else clampf(absf(speed) * 1.1, 4.0, 20.0)
			sprite.frame = int(anim_t * fps) % 6

	# flash after a hit - works on top of the run animation
	if state == State.OVER:
		sprite.modulate = Color(1, 0.5, 0.5, 1)
	elif invuln > 0.0:
		invuln -= delta
		if invuln <= 0.0:
			sprite.modulate = Color.WHITE
		else:
			var on := int(invuln * 14.0) % 2 == 0
			sprite.modulate = Color(1, 0.55, 0.55, 1) if on else Color(1, 1, 1, 0.15)

func _scroll(dz: float, delta: float) -> void:
	for c in chunks:
		c.position.z += dz
		if c.position.z > CHUNK_LEN * 1.1:
			c.position.z -= CHUNK_LEN * NUM_CHUNKS
			_populate_houses(c)

	for o in obstacles.duplicate():
		o.node.position.z += dz
		if o.node.position.z > DESPAWN_Z:
			o.node.queue_free()
			obstacles.erase(o)
		elif o.node.has_meta("frames"):
			var spr: Sprite3D = o.node.get_child(0) as Sprite3D
			spr.frame = int(anim_t * 5.0 + float(o.node.get_meta("phase"))) % 4
		elif o.kid_speed > 0.0:
			# patintero guard: patrols his line from left to right and back
			var kn: Node3D = o.node
			kn.position.x += o.kid_dir * o.kid_speed * delta
			if kn.position.x > 2.9:
				kn.position.x = 2.9
				o.kid_dir = -1.0
			elif kn.position.x < -2.9:
				kn.position.x = -2.9
				o.kid_dir = 1.0
			(kn.get_child(0) as Sprite3D).position.y = 16.0 * 0.07 + absf(sin(anim_t * 9.0 + kn.position.z)) * 0.12

	for pr in props.duplicate():
		pr.position.z += dz
		if pr.position.z - float(pr.get_meta("half", 0.0)) > DESPAWN_Z:
			pr.queue_free()
			props.erase(pr)

	for k in coins.duplicate():
		k.position.z += dz
		k.rotation.y += 4.0 * delta
		if k.position.z > DESPAWN_Z:
			k.queue_free()
			coins.erase(k)

# ---------------------------------------------------------------- spawning
func _spawn_row(z: float) -> void:
	var st: Dictionary = STAGES[stage_idx]
	var lanes: Array = [0, 1, 2]
	lanes.shuffle()                      # random lanes, one lane always stays free
	var n: int = 2 if randf() < float(st["two_chance"]) else 1
	var types: Array = st["types"]
	for i in n:
		var type_name: String = types[randi() % types.size()]
		_spawn_obstacle(type_name, int(lanes[i]), z)
		if OBSTACLES.has(type_name) and bool(OBSTACLES[type_name]["jumpable"]) and randf() < 0.6:
			_spawn_coin_arc(int(lanes[i]), z)

func _spawn_obstacle(type_name: String, lane_i: int, z: float, x_pos: float = 999.0) -> void:
	var o := Obs.new()
	o.kind = type_name
	var holder := Node3D.new()
	if type_name == "chismosa":
		var spr := Sprite3D.new()
		spr.texture = gossip_tex[randi() % gossip_tex.size()]
		spr.hframes = 4
		spr.pixel_size = 0.055
		spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		spr.shaded = false
		spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		spr.position.y = 16.0 * 0.055
		holder.add_child(spr)
		holder.set_meta("frames", 4)
		holder.set_meta("phase", randf() * 4.0)
		o.half_w = 1.1
		o.half_d = 0.4
		o.height = 1.76
		o.jumpable = false
	else:
		var d: Dictionary = OBSTACLES[type_name]
		var model := _inst(String(d["model"]))
		_apply_look(model, String(d["look"]))
		var box := _model_aabb(model)
		var s: float = float(d["h"]) / maxf(box.size.y, 0.001)
		model.scale = Vector3.ONE * s
		var c := box.get_center()
		model.position = Vector3(-c.x * s, -box.position.y * s, -c.z * s)   # centered, sitting on the ground
		holder.add_child(model)
		holder.rotation_degrees.y = float(d["yaw"]) if d.has("yaw") else randf_range(-15.0, 15.0)
		o.half_w = box.size.x * s * 0.5
		o.half_d = box.size.z * s * 0.5
		o.height = float(d["h"])
		o.jumpable = bool(d["jumpable"])
	var ox: float = LANE_X[lane_i] if x_pos > 100.0 else x_pos
	holder.position = Vector3(ox, GROUND_Y, z)
	add_child(holder)
	holder.scale = Vector3.ONE * 0.05    # small pop-in so far-away spawns don't just blink on
	create_tween().tween_property(holder, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	o.node = holder
	obstacles.append(o)

func _apply_look(n: Node, look: String) -> void:
	if look == "":
		return
	if n is MeshInstance3D:
		var m := StandardMaterial3D.new()
		var tex: Texture2D = tex_trash if look == "trash" else tex_poop
		if tex != null:
			m.albedo_texture = tex
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		elif look == "trash":
			m.albedo_color = Color(0.13, 0.13, 0.15)       # greyish black
		else:
			var pal: Array = [Color(0.25, 0.14, 0.07), Color(0.40, 0.24, 0.10), Color(0.30, 0.34, 0.12), Color(0.55, 0.45, 0.12)]
			m.albedo_color = pal[randi() % pal.size()]      # brown / dark brown / green / yellow
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		(n as MeshInstance3D).material_override = m
	for c in n.get_children():
		_apply_look(c, look)

func _model_aabb(model: Node3D) -> AABB:
	var acc: Array = [null]
	_collect_aabb(model, Transform3D.IDENTITY, acc)
	if acc[0] == null:
		return AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	return acc[0] as AABB

func _collect_aabb(n: Node, xf: Transform3D, acc: Array) -> void:
	if n is MeshInstance3D:
		var box: AABB = xf * (n as MeshInstance3D).get_aabb()
		if acc[0] == null:
			acc[0] = box
		else:
			acc[0] = (acc[0] as AABB).merge(box)
	for c in n.get_children():
		if c is Node3D:
			_collect_aabb(c, xf * (c as Node3D).transform, acc)

func _init_coin_assets() -> void:
	if coin_mesh != null:
		return
	coin_mesh = CylinderMesh.new()
	coin_mesh.top_radius = 0.38
	coin_mesh.bottom_radius = 0.38
	coin_mesh.height = 0.09
	coin_mesh_inner = CylinderMesh.new()
	coin_mesh_inner.top_radius = 0.27
	coin_mesh_inner.bottom_radius = 0.27
	coin_mesh_inner.height = 0.11
	coin_mat = _mat(Color(1.0, 0.82, 0.15))
	coin_mat.metallic = 0.7
	coin_mat.roughness = 0.35
	coin_mat_inner = _mat(Color(0.85, 0.62, 0.05))
	coin_mat_inner.metallic = 0.7
	coin_mat_inner.roughness = 0.4

func _make_coin(pos: Vector3) -> void:
	_init_coin_assets()
	var holder := Node3D.new()
	var outer := MeshInstance3D.new()
	outer.mesh = coin_mesh
	outer.material_override = coin_mat
	outer.rotation_degrees.x = 90.0
	holder.add_child(outer)
	var inner := MeshInstance3D.new()
	inner.mesh = coin_mesh_inner
	inner.material_override = coin_mat_inner
	inner.rotation_degrees.x = 90.0
	holder.add_child(inner)
	holder.position = pos
	add_child(holder)
	coins.append(holder)

func _spawn_coin_line(z_center: float) -> void:
	var lane_i := randi() % 3
	for i in 5:
		_make_coin(Vector3(LANE_X[lane_i], GROUND_Y + 1.1, z_center + (i - 2) * 1.5))

func _spawn_coin_arc(lane_i: int, z_center: float) -> void:
	# a coin arch over a jumpable obstacle: only a jump collects the top ones
	for i in 5:
		var hgt := 1.1 + 1.5 * sin(PI * float(i) / 4.0)
		_make_coin(Vector3(LANE_X[lane_i], GROUND_Y + hgt, z_center + (i - 2) * 1.4))

# ---------------------------------------------------------------- gameplay
func _check_collisions() -> void:
	var px := player.position.x
	# coins
	for k in coins.duplicate():
		if absf(k.position.x - px) < 0.8 and absf(k.position.z - player.position.z) < 0.9 and (k.position.y - GROUND_Y) > jump_y - 0.3 and (k.position.y - GROUND_Y) < jump_y + 2.1:
			coins.erase(k)
			k.queue_free()
			coin_count += 1
			coin_label.text = "%d" % coin_count
			if COINS_PER_HEART > 0 and coin_count % COINS_PER_HEART == 0 and lives < MAX_LIVES and lives > 0:
				lives += 1                                      # a lost heart comes back
				for hi in hearts.size():
					hearts[hi].texture = heart_full if hi < lives else heart_broken
			var tw := create_tween()
			tw.tween_property(coin_label, "scale", Vector2(1.25, 1.25), 0.06)
			tw.tween_property(coin_label, "scale", Vector2.ONE, 0.1)
	# obstacles
	if invuln > 0.0:
		return
	for o in obstacles:
		if o.hit:
			continue
		if absf(o.node.position.z - player.position.z) > o.half_d + 0.3:
			continue
		if absf(o.node.position.x - px) > o.half_w * 0.85 + 0.3:
			continue
		if o.jumpable and jump_y > o.height * 0.8:
			continue   # jumped over it
		if o.kid_speed <= 0.0:
			o.hit = true
		_on_hit(o)
		return

func _on_hit(o: Obs) -> void:
	lives -= 1
	invuln = INVULN_TIME
	knock = KNOCK_DIST                 # shoved back toward the camera...
	squash = 0.25
	for i in hearts.size():
		hearts[i].texture = heart_full if i < lives else heart_broken
	if lives >= 0 and lives < hearts.size():
		var h: TextureRect = hearts[lives]
		var tw := create_tween()
		tw.tween_property(h, "scale", Vector2(1.4, 1.4), 0.08)
		tw.tween_property(h, "scale", Vector2.ONE, 0.15)
	if o.kind == "kid":
		pat_back = PAT_BACK_DIST       # tagged! pushed back down the road
	else:
		speed *= HIT_SLOW
		if jump_y <= 0.01:
			jump_v = 5.0               # ...with a little stumble-hop
		# the obstacle gets knocked away instead of ghosting through Ronnel
		var n: Node3D = o.node
		var side := 1.0 if n.position.x >= player.position.x else -1.0
		var tw0 := create_tween().set_parallel(true)
		tw0.tween_property(n, "position:y", n.position.y + 2.2, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw0.tween_property(n, "position:x", n.position.x + side * 3.0, 0.6)
		tw0.tween_property(n, "rotation_degrees:z", -side * 300.0, 0.6)
		tw0.chain().tween_property(n, "scale", Vector3.ONE * 0.01, 0.15)
		if o.kind == "poop":
			_splat_poop()
	if lives <= 0:
		state = State.OVER
		over_label.visible = true

func _splat_poop() -> void:
	# brown bits splattered all over the screen, then they drip down and fade
	var vp := get_viewport().get_visible_rect().size
	var pal: Array = [Color(0.22, 0.12, 0.05), Color(0.36, 0.20, 0.08), Color(0.46, 0.28, 0.10), Color(0.30, 0.34, 0.12), Color(0.58, 0.46, 0.14)]
	for i in 48:
		var r := ColorRect.new()
		var s: float = snappedf(randf_range(6.0, 28.0), 4.0)
		if randf() < 0.12:
			s = snappedf(randf_range(40.0, 72.0), 4.0)    # a few big chunks
		r.size = Vector2(s, snappedf(s * randf_range(0.6, 1.2), 4.0))
		r.color = pal[randi() % pal.size()]
		r.pivot_offset = r.size / 2.0
		r.position = Vector2(randf_range(0.0, vp.x), randf_range(0.0, vp.y))
		r.scale = Vector2.ZERO
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		splat_layer.add_child(r)
		var tw := create_tween()
		tw.tween_property(r, "scale", Vector2.ONE, 0.1).set_delay(randf() * 0.12)
		tw.tween_property(r, "position:y", r.position.y + randf_range(30.0, 160.0), randf_range(1.8, 2.6)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(r, "modulate:a", 0.0, 0.8).set_delay(1.4)
		tw.tween_callback(r.queue_free)

func _make_coin_icon() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x - 7.5, y - 7.5).length()
			var c := Color(0, 0, 0, 0)
			if d <= 7.6:
				c = Color(0.55, 0.33, 0.03)           # dark rim
				if d <= 6.5:
					c = Color(1.0, 0.82, 0.16)        # gold face
				if d >= 3.8 and d <= 4.8:
					c = Color(0.88, 0.66, 0.08)       # inner ring
			img.set_pixel(x, y, c)
	for pt in [Vector2i(4, 4), Vector2i(5, 3), Vector2i(3, 5), Vector2i(4, 5), Vector2i(5, 4)]:
		img.set_pixelv(pt, Color(1.0, 0.96, 0.7))     # shine
	return ImageTexture.create_from_image(img)

# ---------------------------------------------------------------- stage 4: patintero
func _patintero_speed(delta: float) -> void:
	if pat_back > 0.0:
		speed = -PAT_BACK_SPEED
		pat_back -= PAT_BACK_SPEED * delta
		return
	var want := 0.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		want = PAT_SPEED
	speed = move_toward(speed, want, 22.0 * delta)

func _start_patintero() -> void:
	state = State.CUTSCENE
	spawning = false
	var vp := get_viewport().get_visible_rect().size
	await get_tree().create_timer(0.7).timeout           # let Ronnel slow to a stop

	# fade to black, then play the cover animation
	var t0 := create_tween()
	t0.tween_property(fade, "color:a", 1.0, 0.4)
	await t0.finished

	var cl := CanvasLayer.new()
	cl.layer = 8
	add_child(cl)
	var cbg := ColorRect.new()
	cbg.color = Color.BLACK
	cbg.size = vp
	cl.add_child(cbg)
	var sheet: Texture2D = load("res://assets/ui/patintero_cover_sheet.png")
	var frames := maxi(int(round(sheet.get_width() / 120.0)), 1)
	var fw := float(sheet.get_width()) / float(frames)
	var fh := float(sheet.get_height())
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(0, 0, fw, fh)
	var pic := TextureRect.new()
	pic.texture = atlas
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pic.size = vp
	cl.add_child(pic)

	var t1 := create_tween()
	t1.tween_property(fade, "color:a", 0.0, 0.3)
	await t1.finished
	for i in frames:
		atlas.region = Rect2(fw * i, 0.0, fw, fh)
		await get_tree().create_timer(0.14).timeout       # ~7 frames per second
	await get_tree().create_timer(0.9).timeout            # hold the last frame
	var t2 := create_tween()
	t2.tween_property(fade, "color:a", 1.0, 0.5)
	await t2.finished
	cl.queue_free()

	# under the black: clear the old street objects and switch to patintero mode
	for o in obstacles:
		o.node.queue_free()
	obstacles.clear()
	for k in coins:
		k.queue_free()
	coins.clear()
	pat_mode = true
	pat_x = 0.0
	player.position.x = 0.0
	vel_x = 0.0
	speed = 0.0
	jump_y = 0.0
	jump_v = 0.0
	pat_line_idx = 0
	pat_phase = 1
	_spawn_patintero_court(-PAT_GAP * 1.4)
	spawning = true
	next_row_z = -9999.0               # nothing else spawns until the court is finished
	state = State.PLAY

	var t3 := create_tween()
	t3.tween_property(fade, "color:a", 0.0, 0.8)
	await t3.finished
	banner.text = "W - RUN FORWARD     A / D - MOVE SIDEWAYS"
	banner.scale = Vector2.ONE
	var tb := create_tween()
	tb.tween_property(banner, "modulate:a", 1.0, 0.3)
	tb.tween_interval(4.0)
	tb.tween_property(banner, "modulate:a", 0.0, 0.6)

func _spawn_patintero_court(z0: float) -> void:
	# 5 white lines across the road joined by side lines, one guard per line (kid 1 nearest, kid 5 last)
	var count := 5
	var last_z := z0 - PAT_GAP * float(count - 1)
	var white := _mat(Color(0.95, 0.95, 0.9))
	for i in count:
		var z := z0 - PAT_GAP * float(i)
		var line := MeshInstance3D.new()
		var lm := PlaneMesh.new()
		lm.size = Vector2(6.0, 0.35)
		line.mesh = lm
		line.material_override = white
		line.position = Vector3(0, GROUND_Y + 0.05, z)
		add_child(line)
		props.append(line)
		if i == count - 1:
			pat_last_line = line
		_spawn_kid(z, i)
	var len_z := absf(z0 - last_z) + 0.35
	for sx in [-2.85, 2.85]:
		var sl := MeshInstance3D.new()
		var sm := PlaneMesh.new()
		sm.size = Vector2(0.3, len_z)
		sl.mesh = sm
		sl.material_override = white
		sl.position = Vector3(sx, GROUND_Y + 0.05, (z0 + last_z) * 0.5)
		sl.set_meta("half", len_z * 0.5)
		add_child(sl)
		props.append(sl)

func _spawn_kid(z: float, idx: int) -> void:
	var o := Obs.new()
	o.kind = "kid"
	var holder := Node3D.new()
	var spr := Sprite3D.new()
	spr.texture = kid_tex[idx % kid_tex.size()]
	spr.pixel_size = 0.07
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.shaded = false
	spr.position.y = 16.0 * 0.07
	holder.add_child(spr)
	holder.position = Vector3(randf_range(-2.5, 2.5), GROUND_Y, z)
	add_child(holder)
	o.node = holder
	o.half_w = 0.75
	o.half_d = 0.45
	o.height = 2.0
	o.jumpable = false
	o.kid_speed = 2.8 + float(idx) * 0.55      # kid 1 is the slowest, kid 5 the fastest
	o.kid_dir = 1.0 if randf() < 0.5 else -1.0
	obstacles.append(o)

func _spawn_scatter(z: float) -> void:
	# after the court: trash bins, trash bags and poop scattered at random spots on the road
	var types: Array = ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]
	var xs: Array = []
	for i in randi_range(2, 3):
		var x := randf_range(-2.5, 2.5)
		var free := true
		for ox in xs:
			if absf(x - float(ox)) < 1.8:
				free = false
		if free:
			xs.append(x)
			_spawn_obstacle(types[randi() % types.size()], 0, z + randf_range(-4.0, 4.0), x)
	_spawn_coin_line(z - 8.0)

# ---------------------------------------------------------------- run events (patterns)
func _spawn_event(z: float) -> float:
	# picks a pattern of obstacles + coins, returns how much road it used
	var st: Dictionary = STAGES[stage_idx]
	var weights: Dictionary = st["events"]
	var types: Array = st["types"]
	var total := 0.0
	for k in weights:
		total += float(weights[k])
	var roll := randf() * total
	var pick := "single"
	for k in weights:
		roll -= float(weights[k])
		if roll <= 0.0:
			pick = String(k)
			break
	var bins: Array = ["bin_orange", "bin_red", "bin_green"]
	var low: Array = ["trashbag", "poop"]
	match pick:
		"coins":
			# a weaving trail of coins: a breather that makes you swerve
			var ph := randf() * TAU
			for i in 10:
				_make_coin(Vector3(2.0 * sin(ph + float(i) * 0.55), GROUND_Y + 1.1, z - float(i) * 1.5))
			return 15.0
		"double":
			# two lanes blocked, coins in the free one
			var lanes: Array = [0, 1, 2]
			lanes.shuffle()
			_spawn_obstacle(types[randi() % types.size()], int(lanes[0]), z)
			_spawn_obstacle(types[randi() % types.size()], int(lanes[1]), z)
			_spawn_coin_line_in_lane(int(lanes[2]), z)
			return 0.0
		"slalom":
			# three bins in different lanes, coins weaving through the gaps
			var seq: Array = [randi() % 3]
			for i in 2:
				var nxt := randi() % 3
				while nxt == int(seq[seq.size() - 1]):
					nxt = randi() % 3
				seq.append(nxt)
			for i in 3:
				var zi := z - 9.0 * float(i)
				_spawn_obstacle(bins[randi() % 3], int(seq[i]), zi)
				if i < 2:
					var safe := 0
					for c in 3:
						if c != int(seq[i]) and c != int(seq[i + 1]):
							safe = c
					_spawn_coin_line_in_lane(safe, zi - 4.5)
			return 18.0
		"jumpchain":
			# a row of low obstacles with coin arches: jump, jump, jump
			var jl := randi() % 3
			for i in 3:
				var zj := z - 6.0 * float(i)
				_spawn_obstacle(low[randi() % 2], jl, zj)
				_spawn_coin_arc(jl, zj)
			return 12.0
	# "single"
	var sl := randi() % 3
	var tname: String = types[randi() % types.size()]
	_spawn_obstacle(tname, sl, z)
	if bool(OBSTACLES[tname]["jumpable"]) and randf() < 0.6:
		_spawn_coin_arc(sl, z)
	return 0.0

func _spawn_coin_line_in_lane(lane_i: int, z_center: float) -> void:
	for i in 5:
		_make_coin(Vector3(LANE_X[lane_i], GROUND_Y + 1.1, z_center + (i - 2) * 1.5))
