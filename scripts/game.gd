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

const START_SPEED := 10.0
const ACCEL := 6.0               # how fast speed catches up to the stage speed
const HIT_SLOW := 0.4            # speed multiplier when bumping an obstacle
const LANE_STIFF := 420.0        # lane-change spring (higher = snappier)
const LANE_DAMP := 38.0          # lane-change damping (higher = less overshoot)
const KNOCK_DIST := 1.8          # how far Ronnel is shoved back when he bumps something
const KNOCK_RECOVER := 2.2       # how fast he runs back into place
const PAT_SPEED := 10.0           # stage 4: forward speed while W is held
const PAT_STRAFE := 8.0          # stage 4: sideways speed while A/D is held
const PAT_GAP := 16.0            # stage 4: distance between patintero lines
const PAT_SPAWN_Z := -110.0
const PAT_BACK_SPEED := 9.0      # stage 4: pushed back when tagged
const PAT_BACK_DIST := 3.0
const RETRO_SCALE := 0.55        # 3D render resolution (PS2 look). 1.0 = sharp, lower = chunkier
const MAX_LIVES := 3
const LTO_NEAR := 2.3            # stage 7: how close the LTO rides behind Ronnel after a stumble
const CLEAR_ROAD := 205.0         # no new obstacles this many meters before a stage ends: the road is empty when the next scene starts
const GAS_SPUTTER := 3.2          # stage 8: seconds the motorcycle coughs and slows before it dies
const LTO_STOP := 3.4             # stage 7 intro: Ronnel brakes this far behind the LTO officer
const LTO_FAR := 6.6             # stage 7: where he falls back to (out of sight) when Ronnel rides clean
const LTO_HEAT := 12.0           # stage 7: seconds he stays close after a stumble (a 2nd stumble = busted)
const COINS_PER_HEART := 0       # (off) hearts now come from heart pickups
const INVULN_TIME := 1.6         # flashing / invincible time after a hit
const GRAVITY := 26.0
const JUMP_VELOCITY := 9.0       # peak ~1.56 units: clears trash bag/poop, not bins

# length = meters, speed_from/to = speed at start/end of the stage,
# gap = distance between obstacle rows, two_chance = chance of 2 obstacles in a row
var STAGES: Array = [
	{"length": 200.0, "speed_from": 10.0, "speed_to": 13.0, "gap": Vector2(16, 22), "aim": 0.3, "twist": 1.35,
	 "events": {"single": 28, "coins": 22, "slalom": 14, "jumpchain": 12, "double": 10, "heart": 5, "slider": 5, "tip": 4},
	 "types": ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]},
	{"length": 250.0, "speed_from": 13.0, "speed_to": 16.0, "gap": Vector2(14, 19), "aim": 0.4, "twist": 1.1,
	 "events": {"single": 20, "coins": 16, "slalom": 14, "jumpchain": 14, "double": 14, "heart": 5, "slider": 8, "tip": 8, "ambush": 4},
	 "types": ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]},
	{"length": 300.0, "speed_from": 16.0, "speed_to": 19.0, "gap": Vector2(13, 17), "aim": 0.5, "twist": 0.9,
	 "events": {"single": 14, "coins": 12, "slalom": 14, "jumpchain": 14, "double": 16, "heart": 5, "slider": 10, "tip": 10, "ambush": 8},
	 "types": ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]},
]

# STAGE 5 = the run after the patintero. It starts at the starting speed again and builds up.
var STAGE5: Dictionary = {"length": 300.0, "speed_from": 10.0, "speed_to": 18.0, "gap": Vector2(12, 16), "aim": 0.5, "twist": 0.85,
	"events": {"single": 10, "coins": 10, "slalom": 14, "jumpchain": 14, "double": 16, "heart": 4, "slider": 12, "tip": 12, "ambush": 10},
	"types": ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]}

# STAGE 6 = motorcycle time. No jumping; he rams through poop and trash bags, only the bins stop him.
# (every pattern always leaves a lane that is empty or rammable: see _ensure_moto_path)
var STAGE6: Dictionary = {"length": 500.0, "speed_from": 14.0, "speed_to": 22.0, "gap": Vector2(13, 18), "aim": 0.5, "twist": 0.9,
	"events": {"single": 20, "coins": 14, "slalom": 18, "double": 16, "heart": 4, "slider": 12, "tip": 12, "jumpchain": 6, "ambush": 6},
	"types": ["bin_orange", "bin_red", "bin_green", "bin_orange", "bin_red", "bin_green", "trashbag", "trashbag", "trashbag", "poop", "poop"]}

# STAGE 7 = the LTO chases Ronnel like the guard in Subway Surfers. Still on the motorcycle.
var STAGE7: Dictionary = {"length": 500.0, "speed_from": 16.0, "speed_to": 24.0, "gap": Vector2(12, 17), "aim": 0.5, "twist": 0.85,
	"events": {"single": 18, "coins": 14, "slalom": 18, "double": 18, "heart": 5, "slider": 12, "tip": 12, "jumpchain": 4, "ambush": 5},
	"types": ["bin_orange", "bin_red", "bin_green", "bin_orange", "bin_red", "bin_green", "trashbag", "trashbag", "trashbag", "poop", "poop"]}

# STAGE 8 = NO MORE GAS. The motorcycle dies, Ronnel runs again (jumping is back) and there are MORE obstacles.
var STAGE8: Dictionary = {"length": 500.0, "speed_from": 12.0, "speed_to": 21.0, "gap": Vector2(8, 12), "aim": 0.55, "twist": 0.8,
	"events": {"single": 8, "coins": 6, "slalom": 16, "jumpchain": 14, "double": 22, "heart": 5, "slider": 12, "tip": 14, "ambush": 12},
	"types": ["bin_orange", "bin_red", "bin_green", "trashbag", "poop"]}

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
	var kid_timer: float = 1.0
	var kid_twitch: bool = false
	var armed: bool = true            # false while a falling bin is still in the air
	var trigger: String = ""          # "fall" or "slide": a twist that fires when Ronnel gets close
	var trigger_z: float = -30.0
	var fired: bool = false
	var marker: Node3D = null         # warning circle on the road
	var extra_x: float = 999.0        # a second lane this obstacle covers (bin that falls sideways)
	var cx_off: float = 0.0           # collision center offset (lying bins)
	var cz_off: float = 0.0
	var twist_time: float = 1.0       # the twist fires this many seconds before it reaches Ronnel
	var kid_off: float = 0.0
	var kid_bias: float = 0.0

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
var run_phase := 0.0
var finale_bins: Array = []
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
var mountain_cols: Array = []          # colours of the low-poly mountains
var mtn_cache := {}
var mtn_mat: StandardMaterial3D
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
var pat_done := false
var finale_spawned := false
var stage5_start := 0.0
var moto_mode := false
var moto_started := false
var stage6_start := 0.0
var moto_tex: Texture2D
var heart_glow_tex: Texture2D
var gas_started := false           # stage 8: the motorcycle ran out of gas
var gas_phase := 0                 # 0 = no, 1 = coughing + slowing down, 2 = smoke poof
var gas_t := 0.0
var gas_v0 := 0.0
var gas_puff_t := 0.0
var stage8_on := false
var stage8_start := 0.0
var run_tex: Texture2D
var smoke_meshes: Array = []
var lto_started := false
var lto_intro := false            # the LTO officer waits on the road ahead; Ronnel rides up to him before the cutscene
var lto_mode := false
var stage7_start := 0.0
var lto_tex: Texture2D
var lto: Node3D
var lto_sprite: Sprite3D
var lto_gap := 6.6
var lto_x := 0.0
var lto_phase := 0.0
var lto_heat := 0.0               # seconds the LTO stays right behind Ronnel after a stumble
var lane_soft := 0.0              # while > 0 the lane spring is soft (glide instead of snap)
var hud_layer: CanvasLayer
var go: CanvasLayer                  # the game over screen (scenes/game_over.tscn)
var dash_mat: StandardMaterial3D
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
	ui_font = load("res://assets/fonts/ArchivoBlack-Regular.ttf")
	moto_tex = load("res://assets/character/ronnel_motor.png")
	lto_tex = load("res://assets/character/lto_rider.png")
	heart_glow_tex = load("res://assets/environment/heart_glow.png")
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
		mountain_cols.append(col)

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
	var sky_mat := ShaderMaterial.new()
	var sky_sh := Shader.new()
	sky_sh.code = SKY_SHADER
	sky_mat.shader = sky_sh
	sky_mat.set_shader_parameter("top_col", Color(0.22, 0.52, 0.95))
	sky_mat.set_shader_parameter("hor_col", Color(0.74, 0.90, 1.0))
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
	far_road.material_override = _tex_mat("res://assets/environment/asphalt.png", Vector3(6.0 / (CHUNK_LEN / 3.0), 220.0 / (CHUNK_LEN / 3.0), 1.0))
	far_road.position = Vector3(0, GROUND_Y - 0.07, -295)
	add_child(far_road)

	# far mountains on the horizon (low-poly, pale like they are far away)
	var far_a := Color(0.52, 0.72, 0.80)
	var far_b := Color(0.62, 0.80, 0.90)
	for i in 7:
		_add_mountain(self, Vector3(-150 + i * 50 + randf_range(-10, 10), SIDEWALK_Y - 2.0, -215), randf_range(16, 32), randf_range(50, 80), far_a)
	for i in 6:
		_add_mountain(self, Vector3(-170 + i * 66 + randf_range(-10, 10), SIDEWALK_Y - 2.0, -265), randf_range(26, 40), randf_range(60, 90), far_b)

	_build_clouds()

func _vc_mat() -> StandardMaterial3D:
	# one shared unshaded material for the low-poly pieces (the light is baked into the vertex colours)
	if mtn_mat == null:
		mtn_mat = StandardMaterial3D.new()
		mtn_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mtn_mat.vertex_color_use_as_albedo = true
		mtn_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mtn_mat

func _lowpoly_puff_mesh(seed_v: int, squash: float = 0.6, shadow: Color = Color(0.62, 0.72, 0.90)) -> ArrayMesh:
	# a chunky low-poly blob (7 sides, 4 rings, squashed) with flat 3-tone faces: white on top, blue-grey underneath
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var seg := 7
	var rings := 4
	var pts: Array = []
	for r in rings + 1:
		var phi := PI * float(r) / float(rings)
		var row: Array = []
		var pole_rad := 1.0 + rng.randf_range(-0.1, 0.1)
		for s in seg:
			var th := TAU * float(s) / float(seg)
			var rad := pole_rad if (r == 0 or r == rings) else 1.0 + rng.randf_range(-0.14, 0.14)
			row.append(Vector3(sin(phi) * cos(th), cos(phi) * squash, sin(phi) * sin(th)) * rad)
		pts.append(row)
	var tris: Array = []
	for r in rings:
		for s in seg:
			var s2 := (s + 1) % seg
			var a: Vector3 = pts[r][s]
			var b: Vector3 = pts[r][s2]
			var c: Vector3 = pts[r + 1][s]
			var d: Vector3 = pts[r + 1][s2]
			if r == 0:
				tris.append([a, c, d])
			elif r == rings - 1:
				tris.append([a, b, c])
			else:
				tris.append([a, c, d])
				tris.append([a, d, b])
	var light := Vector3(0.3, 0.9, 0.35).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var nrm := (b - a).cross(c - a).normalized()
		var mid := (a + b + c) / 3.0
		if nrm.dot(mid) < 0.0:
			nrm = -nrm
		var lit := clampf(nrm.dot(light) * 0.5 + 0.55, 0.0, 1.0)
		lit = floorf(lit * 3.0 + 0.5) / 3.0                  # 3 flat tones, no smooth gradient
		var col := shadow.lerp(Color(1.0, 1.0, 1.0), lit)
		for v in [a, b, c]:
			st.set_color(col)
			st.set_normal(nrm)
			st.add_vertex(v)
	return st.commit()

func _cloud_pos(z: float) -> Vector3:
	# keeps a cloud 6-12 degrees above the horizon as seen from the camera = inside the visible strip of sky
	var d := absf(z - 7.2)
	return Vector3(randf_range(-170.0, 170.0), 4.6 + d * randf_range(0.11, 0.2), z)

func _build_clouds() -> void:
	var puffs: Array = []
	for sd in 4:
		puffs.append(_lowpoly_puff_mesh(7 + sd * 13))
	for i in 11:
		var c := Node3D.new()
		var n := randi_range(3, 5)
		var w := randf_range(7.0, 11.0)
		for j in n:
			var t := float(j) / float(n - 1) - 0.5
			var rad := w * (1.0 - absf(t) * 0.8) * randf_range(0.85, 1.1)
			var mi := MeshInstance3D.new()
			mi.mesh = puffs[randi() % puffs.size()]
			mi.material_override = _vc_mat()
			mi.scale = Vector3(rad, rad, rad)
			mi.position = Vector3(t * w * 3.0, rad * 0.5, randf_range(-2.0, 2.0))
			mi.rotation_degrees.y = randf() * 360.0
			c.add_child(mi)
		c.position = _cloud_pos(randf_range(-300.0, -130.0))
		add_child(c)
		clouds.append(c)

func _update_clouds(delta: float) -> void:
	for c in clouds:
		c.position.x += 1.5 * delta
		c.position.z += (speed * 0.1 + 1.0) * delta     # drift toward the camera
		if c.position.z > -120.0 or c.position.x > 190.0:
			c.position = _cloud_pos(-300.0)

func _lowpoly_mountain_mesh(base: Color, seed_v: int) -> ArrayMesh:
	# faceted PS2-style mountain: 2 jittered rings + a peak, flat per-face colours (baked light), no smoothing
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var n := 7
	var ring0: Array = []
	var ring1: Array = []
	for i in n:
		var a := TAU * float(i) / float(n) + rng.randf_range(-0.25, 0.25)
		var r0 := rng.randf_range(0.85, 1.0)
		ring0.append(Vector3(cos(a) * r0, 0.0, sin(a) * r0))
		var a1 := a + rng.randf_range(-0.2, 0.2)
		var r1 := rng.randf_range(0.36, 0.55)
		ring1.append(Vector3(cos(a1) * r1, rng.randf_range(0.48, 0.66), sin(a1) * r1))
	var peak := Vector3(rng.randf_range(-0.1, 0.1), 1.0, rng.randf_range(-0.1, 0.1))
	var light := Vector3(0.5, 0.7, 0.6).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris: Array = []
	for i in n:
		var j := (i + 1) % n
		tris.append([ring0[i], ring0[j], ring1[j]])
		tris.append([ring0[i], ring1[j], ring1[i]])
		tris.append([ring1[i], ring1[j], peak])
	for t in tris:
		var a: Vector3 = t[0]
		var b: Vector3 = t[1]
		var c: Vector3 = t[2]
		var nrm := (b - a).cross(c - a).normalized()
		var mid := (a + b + c) / 3.0
		if nrm.dot(Vector3(mid.x, 0.0, mid.z)) < 0.0:
			nrm = -nrm
		var shade := 0.62 + 0.5 * maxf(nrm.dot(light), 0.0)
		var col := base.lerp(Color(0.86, 0.95, 0.84), clampf((mid.y - 0.55) * 1.4, 0.0, 0.5))   # lighter near the top
		col = Color(col.r * shade, col.g * shade, col.b * shade)
		for v in [a, b, c]:
			st.set_color(col)
			st.set_normal(nrm)
			st.add_vertex(v)
	return st.commit()

func _add_mountain(parent: Node3D, base: Vector3, h: float, r: float, col: Color = Color(0, 0, 0, 0)) -> void:
	if col.a == 0.0:
		col = mountain_cols[randi() % mountain_cols.size()]
	var seed_i := randi() % 5
	var key := "%d_%s" % [seed_i, col.to_html()]
	if not mtn_cache.has(key):
		mtn_cache[key] = _lowpoly_mountain_mesh(col, 100 + seed_i * 31)
	var m := MeshInstance3D.new()
	m.mesh = mtn_cache[key]
	m.material_override = _vc_mat()
	m.scale = Vector3(r, h, r)
	m.position = base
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
	road_mat = _tex_mat("res://assets/environment/asphalt.png", Vector3(6.0 / tile, 3.0, 1.0))
	# the curb is on the right edge of sidewalk.png: left side as-is, right side mirrored
	sidewalk_l_mat = _tex_mat("res://assets/environment/sidewalk.png", Vector3(1.0, 3.0, 1.0))
	grass_mat = _tex_mat("res://assets/environment/grass.png", Vector3(32.0 / tile, 3.0, 1.0))
	dash_mat = _tex_mat("res://assets/environment/lane_dash.png", Vector3(1.0, 4.0, 1.0))
	dash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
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
		for lx in [-1.0, 1.0]:                       # dashed lane lines
			var dash := MeshInstance3D.new()
			var dm := PlaneMesh.new()
			dm.size = Vector2(0.16, CHUNK_LEN)
			dash.mesh = dm
			dash.material_override = dash_mat
			dash.position = Vector3(lx, GROUND_Y + 0.045, 0)
			c.add_child(dash)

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

		# cement post on the left sidewalk only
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
	run_tex = load("res://assets/character/ronnel_run.png")
	sprite.texture = run_tex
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

const SKY_SHADER := """
shader_type sky;
uniform vec3 top_col : source_color = vec3(0.22, 0.52, 0.95);
uniform vec3 hor_col : source_color = vec3(0.74, 0.90, 1.0);
void sky() {
	float t = clamp(EYEDIR.y, 0.0, 1.0);
	t = pow(t, 0.55);
	COLOR = mix(hor_col, top_col, t);
}
"""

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
	hud_layer = hud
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
		KEY_R:
			if state == State.OVER:
				get_tree().reload_current_scene()      # start over from the beginning
		KEY_ENTER:
			if state == State.OVER:
				if go != null:
					go.press_continue()
		KEY_A, KEY_LEFT:
			if state != State.OVER and not pat_mode:
				lane = maxi(lane - 1, 0)
		KEY_D, KEY_RIGHT:
			if state != State.OVER and not pat_mode:
				lane = mini(lane + 1, 2)
		KEY_W, KEY_UP, KEY_SPACE:
			if state != State.OVER and (not pat_mode or pat_phase == 2) and not moto_mode:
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
	elif gas_phase == 1:
		speed = _gas_speed(delta)
	elif gas_phase == 2:
		speed = move_toward(speed, 2.0, 6.0 * delta)
	elif state == State.CUTSCENE:
		if lto_intro and lto != null:
			# ride up to the LTO officer and brake smoothly so Ronnel stops right behind him
			var left := player.position.z - lto.position.z - LTO_STOP
			var target := clampf(sqrt(maxf(2.0 * 9.0 * left, 0.0)), 0.0, 14.0)
			speed = move_toward(speed, target, 30.0 * delta)
		else:
			speed = move_toward(speed, 0.0, 14.0 * delta)
	elif pat_mode:
		_patintero_speed(delta)
	else:
		speed = move_toward(speed, _update_stage(), ACCEL * delta)
	var dz := speed * delta
	dist += dz

	# Stage 4: the street turns into a game of patintero
	if not pat_mode and not pat_done and state == State.PLAY and finale_spawned and _finale_passed():
		_start_patintero()
	if pat_done and not moto_started and state == State.PLAY and dist - stage5_start >= float(STAGE5["length"]):
		_start_motor()
	if moto_mode and not lto_started and state == State.PLAY and dist - stage6_start >= float(STAGE6["length"]):
		_start_lto()
	# the LTO officer shows up far down the road while the last bins pass, so Ronnel reaches him at the end of the stage
	if moto_mode and not lto_started and not lto_intro and state == State.PLAY and dist - stage6_start >= float(STAGE6["length"]) - 115.0:
		_show_lto_officer(player.position.z - 170.0)
	# end of the chase: the motorcycle runs out of gas
	if lto_mode and not gas_started and state == State.PLAY and dist - stage7_start >= float(STAGE7["length"]):
		_start_gas_out()
	if pat_mode and state == State.PLAY:
		var dir := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			dir -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			dir += 1.0
		pat_x = clampf(pat_x + dir * PAT_STRAFE * delta, -2.7, 2.7)
		if pat_phase == 1 and is_instance_valid(pat_last_line) and pat_last_line.position.z > 3.0:
			_finish_patintero()

	_update_player(delta)
	_update_clouds(delta)
	_update_lto(delta)
	_scroll(dz, delta)

	# the last stretch of a stage has no new obstacles: the road is clear when the next scene begins
	var stop_spawn := false
	if moto_mode and not lto_mode and not lto_started:
		stop_spawn = dist - stage6_start >= float(STAGE6["length"]) - CLEAR_ROAD
	elif lto_mode and not gas_started:
		stop_spawn = dist - stage7_start >= float(STAGE7["length"]) - CLEAR_ROAD
	if spawning and state != State.OVER and not stop_spawn:
		next_row_z += dz
		if pat_mode:
			if pat_phase == 2:
				while next_row_z > PAT_SPAWN_Z:
					_spawn_scatter(next_row_z)
					next_row_z -= randf_range(11.0, 17.0)
		else:
			while next_row_z > SPAWN_Z:
				if not finale_spawned and not pat_done and dist - next_row_z >= total_len - 18.0:
					finale_spawned = true
					_spawn_finale(next_row_z)
				if finale_spawned and not pat_done:
					break                  # the finale is the last obstacle before the patintero
				var n_before := obstacles.size()
				var used := _spawn_event(next_row_z)
				if moto_mode or lto_mode:
					_ensure_moto_path(n_before)
				var gap_range: Vector2 = _cfg()["gap"]
				next_row_z -= used + randf_range(gap_range.x, gap_range.y)

	if state == State.PLAY or state == State.CUTSCENE:
		_check_collisions(state == State.PLAY)    # coins still count during a transition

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
	if stage8_on:
		var p8: float = clampf((dist - stage8_start) / float(STAGE8["length"]), 0.0, 1.0)
		return lerpf(float(STAGE8["speed_from"]), float(STAGE8["speed_to"]), p8)
	if lto_mode:
		var p7: float = clampf((dist - stage7_start) / float(STAGE7["length"]), 0.0, 1.0)
		return lerpf(float(STAGE7["speed_from"]), float(STAGE7["speed_to"]), p7)
	if moto_mode:
		var p6: float = clampf((dist - stage6_start) / float(STAGE6["length"]), 0.0, 1.0)
		return lerpf(float(STAGE6["speed_from"]), float(STAGE6["speed_to"]), p6)
	if pat_done:
		var p5: float = clampf((dist - stage5_start) / float(STAGE5["length"]), 0.0, 1.0)
		return lerpf(float(STAGE5["speed_from"]), float(STAGE5["speed_to"]), p5)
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
	var stiff := LANE_STIFF
	var damp := LANE_DAMP
	if lane_soft > 0.0:
		lane_soft -= dt
		stiff = 60.0
		damp = 15.0
	vel_x += ((tx - player.position.x) * stiff - vel_x * damp) * dt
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
			# steady legs: the animation speed grows only a little with speed, and the frame is
			# accumulated (not anim_t * fps) so it never jumps when the speed changes
			var fps := 9.0 if pat_mode else clampf(6.0 + absf(speed) * 0.35, 6.0, 12.0)
			run_phase += fps * dt
			sprite.frame = int(run_phase) % sprite.hframes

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
		if o.trigger != "" and not o.fired and o.node.position.z > -(maxf(speed, 6.0) * o.twist_time):
			o.fired = true
			_fire_twist(o)
		if o.marker != null and is_instance_valid(o.marker):
			o.marker.position.z = o.node.position.z
		if o.node.position.z > DESPAWN_Z:
			if o.marker != null and is_instance_valid(o.marker):
				o.marker.queue_free()
			o.node.queue_free()
			obstacles.erase(o)
		elif o.node.has_meta("frames"):
			var spr: Sprite3D = o.node.get_child(0) as Sprite3D
			spr.frame = int(anim_t * 5.0 + float(o.node.get_meta("phase"))) % 4
		elif o.kid_speed > 0.0:
			# patintero guard: patrols his line, but CHASES Ronnel once he gets close
			var kn: Node3D = o.node
			var dzp := absf(kn.position.z - player.position.z)
			if dzp > 14.0:
				kn.position.x += o.kid_dir * o.kid_speed * 0.6 * delta
				if kn.position.x > 2.9:
					kn.position.x = 2.9
					o.kid_dir = -1.0
				elif kn.position.x < -2.9:
					kn.position.x = -2.9
					o.kid_dir = 1.0
			else:
				o.kid_timer -= delta
				if o.kid_timer <= 0.0:
					o.kid_timer = randf_range(0.5, 1.0)
					o.kid_bias = randf_range(-1.4, 1.4)       # a bit off target, so he can be fooled
				var spd: float = o.kid_speed * (1.15 if dzp < 6.0 else 1.0)
				var aim: float = clampf(player.position.x + o.kid_bias, -2.9, 2.9)
				kn.position.x += clampf(aim - kn.position.x, -spd * delta, spd * delta)
			# steps forward off his line toward the runner
			var want_off: float = 0.8 if dzp < 6.0 else 0.0
			var step: float = clampf(want_off - o.kid_off, -2.0 * delta, 2.0 * delta)
			o.kid_off += step
			kn.position.z += step
			(kn.get_child(0) as Sprite3D).position.y = 16.0 * 0.07 + absf(sin(anim_t * 9.0 + kn.position.x)) * 0.12

	for pr in props.duplicate():
		pr.position.z += dz
		if pr.position.z - float(pr.get_meta("half", 0.0)) > DESPAWN_Z:
			pr.queue_free()
			props.erase(pr)

	for k in coins.duplicate():
		k.position.z += dz
		k.rotation.y += 4.0 * delta
		if k.has_meta("heart"):
			k.position.y = float(k.get_meta("by")) + sin(anim_t * 3.0) * 0.15
			var gl := k.get_node_or_null("Glow") as MeshInstance3D
			if gl != null:
				var pulse := 0.5 + 0.5 * sin(anim_t * 4.0)
				gl.scale = Vector3.ONE * (1.0 + 0.2 * pulse)
				(gl.material_override as StandardMaterial3D).albedo_color = Color(1.0, 1.0, 1.0, 0.5 + 0.5 * pulse)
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

func _spawn_obstacle(type_name: String, lane_i: int, z: float, x_pos: float = 999.0) -> Obs:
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
		var yaw_node := Node3D.new()      # the yaw lives on its own node so the obstacle can tip over cleanly
		yaw_node.rotation_degrees.y = float(d["yaw"]) if d.has("yaw") else randf_range(-15.0, 15.0)
		yaw_node.add_child(model)
		holder.add_child(yaw_node)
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
	_clear_coins_for(o)
	return o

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
	for ob in obstacles:
		if _blocks(ob, pos):
			return                  # never put a coin where you can't reach it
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
	for i in 4:
		_make_coin(Vector3(LANE_X[lane_i], GROUND_Y + 1.1, z_center + (float(i) - 1.5) * 1.5))

func _spawn_coin_arc(lane_i: int, z_center: float) -> void:
	# a coin arch over a jumpable obstacle: only a jump collects the top ones
	if moto_mode:
		for j in 5:
			_make_coin(Vector3(LANE_X[lane_i], GROUND_Y + 1.1, z_center + (j - 2) * 1.4))   # no jumping on a motorcycle: flat line
		return
	for i in 5:
		var hgt := 1.1 + 1.5 * sin(PI * float(i) / 4.0)
		_make_coin(Vector3(LANE_X[lane_i], GROUND_Y + hgt, z_center + (i - 2) * 1.4))

# ---------------------------------------------------------------- gameplay
func _check_collisions(with_obstacles: bool = true) -> void:
	var px := player.position.x
	# coins
	for k in coins.duplicate():
		if absf(k.position.x - px) < 0.8 and absf(k.position.z - player.position.z) < 0.9 and (k.position.y - GROUND_Y) > jump_y - 0.3 and (k.position.y - GROUND_Y) < jump_y + 2.1:
			coins.erase(k)
			k.queue_free()
			if k.has_meta("heart"):
				_heal()
				continue
			coin_count += 1
			coin_label.text = "%d" % coin_count
			if COINS_PER_HEART > 0 and coin_count % COINS_PER_HEART == 0 and lives < MAX_LIVES and lives > 0:
				lives += 1                                      # a lost heart comes back
				for hi in hearts.size():
					hearts[hi].texture = heart_full if hi < lives else heart_broken
			var tw := create_tween()
			tw.tween_property(coin_label, "scale", Vector2(1.25, 1.25), 0.06)
			tw.tween_property(coin_label, "scale", Vector2.ONE, 0.1)
	if not with_obstacles:
		return
	# obstacles
	for o in obstacles:
		if o.hit or not o.armed:
			continue
		if absf(o.node.position.z + o.cz_off - player.position.z) > o.half_d + 0.3:
			continue
		if absf(o.node.position.x + o.cx_off - px) > o.half_w * 0.85 + 0.3:
			continue
		if o.jumpable and jump_y > o.height * 0.8:
			continue   # jumped over it
		if moto_mode and (o.kind == "poop" or o.kind == "trashbag"):
			o.hit = true                   # on the motorcycle he just plows through poop AND trash
			_barge(o)
			continue
		if invuln > 0.0:
			continue
		if o.kid_speed <= 0.0:
			o.hit = true
		_on_hit(o)
		return

func _on_hit(o: Obs) -> void:
	lives -= 1
	invuln = INVULN_TIME
	if lto_mode:
		if lto_heat > 0.0:
			_busted()                  # stumbled again while the LTO is right behind: caught!
		else:
			lto_heat = LTO_HEAT        # the LTO catches up and stays close for a while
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
		_show_game_over()

# ---------------------------------------------------------------- game over screen
func _show_game_over() -> void:
	if go != null:
		return
	go = load("res://scenes/game_over.tscn").instantiate()
	add_child(go)
	go.revealed.connect(_on_go_revealed)
	go.continue_chosen.connect(_on_go_continue)
	go.back_chosen.connect(_on_go_back)

func _on_go_revealed() -> void:
	hud_layer.visible = false

func _on_go_continue() -> void:
	get_tree().reload_current_scene()          # G = play again from the very start

func _on_go_back() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

# ---------------------------------------------------------------- stage 8: no more gas
func _start_gas_out() -> void:
	gas_started = true
	gas_phase = 1
	gas_t = 0.0
	gas_v0 = speed
	gas_puff_t = 0.0
	spawning = false
	lto_heat = 0.0                         # the chase is over: the LTO drops back out of sight
	_say("OUT OF GAS!")

func _gas_speed(delta: float) -> float:
	# the engine coughs and the motorcycle slows down to a crawl
	gas_t += delta
	var k := clampf(gas_t / GAS_SPUTTER, 0.0, 1.0)
	var base := lerpf(gas_v0, 2.0, k * k)
	var cough := 1.0 - 0.28 * absf(sin(gas_t * 11.0)) if k < 0.95 else 1.0
	gas_puff_t -= delta
	if gas_puff_t <= 0.0 and k < 0.95:
		gas_puff_t = 0.4
		_smoke_burst(3, Vector3(0.3, 0.12, 0.15), Vector2(0.22, 0.4), 0.15, 0.5, Vector3(0.0, 0.5, 0.35))   # little exhaust puffs
	if k >= 1.0:
		gas_phase = 2
		_gas_poof()
	return base * cough

func _gas_poof() -> void:
	# like a kagebunshin: a big low-poly smoke poof swallows him, the motorcycle is gone and he comes out running
	gas_phase = 2
	_smoke_burst(16, Vector3(0.75, 0.7, 0.35), Vector2(0.5, 0.85), 0.85, 0.75, Vector3(0.0, 1.15, 0.7))
	await get_tree().create_timer(0.35).timeout           # the smoke now covers him completely
	sprite.texture = run_tex
	sprite.hframes = 6
	sprite.frame = 0
	moto_mode = false
	lto_mode = false
	if lto != null:
		lto.queue_free()
		lto = null
		lto_sprite = null
	stage8_on = true
	stage8_start = dist
	next_row_z = -175.0                                    # new obstacles start far away again
	spawning = true
	gas_phase = 0
	await get_tree().create_timer(0.9).timeout            # the smoke clears
	_say("NOW RUN!")

func _smoke_mesh() -> ArrayMesh:
	if smoke_meshes.is_empty():
		for sd in 3:
			smoke_meshes.append(_lowpoly_puff_mesh(41 + sd * 17, 1.0, Color(0.5, 0.52, 0.58)))
	return smoke_meshes[randi() % smoke_meshes.size()]

func _smoke_burst(count: int, spread: Vector3, size: Vector2, hold: float, fade: float, center: Vector3) -> void:
	# a burst of chunky low-poly smoke puffs around Ronnel: they pop out, billow, drift up and fade away
	var cont := Node3D.new()
	cont.position = center
	player.add_child(cont)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in count:
		var pf := MeshInstance3D.new()
		pf.mesh = _smoke_mesh()
		pf.material_override = mat
		var sz := randf_range(size.x, size.y)
		pf.position = Vector3(randf_range(-1.0, 1.0) * spread.x, randf_range(-1.0, 1.0) * spread.y, randf_range(-1.0, 1.0) * spread.z)
		pf.rotation_degrees.y = randf() * 360.0
		pf.scale = Vector3.ZERO
		cont.add_child(pf)
		var delay := randf() * 0.1
		var tw := pf.create_tween()
		tw.tween_interval(delay)
		tw.tween_property(pf, "scale", Vector3.ONE * sz, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(pf, "position:y", pf.position.y + 0.7, hold + fade)
		var tw2 := pf.create_tween()                          # keeps billowing while it hangs in the air
		tw2.tween_interval(delay + 0.28)
		tw2.tween_property(pf, "scale", Vector3.ONE * sz * 1.3, hold + fade)
	var fw := create_tween()
	fw.tween_interval(hold)
	fw.tween_property(mat, "albedo_color:a", 0.0, fade)
	fw.tween_callback(cont.queue_free)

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
	t0.tween_property(fade, "color:a", 1.0, 0.8)
	await t0.finished

	await _play_cover("res://assets/ui/patintero_cover_sheet.png", 120.0, 1.4, 1.0)

	# under the black: clear the old street objects and switch to patintero mode
	for o in obstacles:
		if o.marker != null and is_instance_valid(o.marker):
			o.marker.queue_free()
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
	t3.tween_property(fade, "color:a", 0.0, 1.0)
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
	o.half_w = 0.6
	o.half_d = 0.45
	o.height = 2.0
	o.jumpable = false
	o.kid_speed = 2.6 + float(idx) * 0.4      # kid 1 is the slowest, kid 5 the fastest
	o.kid_twitch = idx >= 2                    # kids 3-5 suddenly change direction
	o.kid_timer = randf_range(0.6, 1.5)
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
	var st: Dictionary = _cfg()
	var weights: Dictionary = st["events"]
	var types: Array = st["types"]
	var twist_t: float = float(st["twist"])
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
	var lanes: Array = [0, 1, 2]
	lanes.shuffle()
	if randf() < float(st["aim"]):
		lanes.erase(lane)               # aim at the lane Ronnel is in right now,
		lanes.push_front(lane)          # so standing still gets you bumped
	match pick:
		"coins":
			# coin trail that moves lane to lane, with a gap in between to switch lanes
			var cur := randi() % 3
			var zc := z
			for seg in 3:
				for i in 3:
					_make_coin(Vector3(LANE_X[cur], GROUND_Y + 1.1, zc))
					zc -= 1.5
				zc -= 1.5
				cur = clampi(cur + (1 if randf() < 0.5 else -1), 0, 2)
			return z - zc
		"heart":
			if lives < MAX_LIVES:
				_spawn_heart(int(lanes[1]), z)
				return 0.0
		"double":
			_spawn_obstacle(types[randi() % types.size()], int(lanes[0]), z)
			_spawn_obstacle(types[randi() % types.size()], int(lanes[1]), z)
			_spawn_coin_line_in_lane(int(lanes[2]), z)
			return 0.0
		"slalom":
			# three bins in different lanes, lots of room between them, coins in the safe lane
			var seq: Array = [int(lanes[0])]
			for i in 2:
				var nxt := randi() % 3
				while nxt == int(seq[seq.size() - 1]):
					nxt = randi() % 3
				seq.append(nxt)
			for i in 3:
				var zi := z - 14.0 * float(i)
				_spawn_obstacle(bins[randi() % 3], int(seq[i]), zi)
				if i < 2:
					var safe := 0
					for c in 3:
						if c != int(seq[i]) and c != int(seq[i + 1]):
							safe = c
					_spawn_coin_line_in_lane(safe, zi - 7.0)
			return 28.0
		"jumpchain":
			# low obstacles with coin arches, enough room to land and jump again
			var jl := int(lanes[0])
			for i in 3:
				var zj := z - 10.0 * float(i)
				_spawn_obstacle(low[randi() % 2], jl, zj)
				_spawn_coin_arc(jl, zj)
			return 20.0
		"ambush":
			# poop | bin | empty lane. When Ronnel gets close a bin DROPS into the empty lane,
			# so every lane is blocked and the only way through is to jump the poop.
			_spawn_obstacle("poop", int(lanes[0]), z)
			_spawn_coin_arc(int(lanes[0]), z)
			_spawn_obstacle(bins[randi() % 3], int(lanes[1]), z)
			var fb := _spawn_obstacle(bins[randi() % 3], int(lanes[2]), z)
			fb.trigger = "fall"
			fb.twist_time = twist_t
			fb.armed = false
			fb.node.visible = false
			fb.node.position.y = GROUND_Y + 9.0
			fb.marker = _make_marker(fb.node.position.x, z)
			_clear_coins_for(fb)
			return 0.0
		"slider":
			# a bin that slides sideways into Ronnel's lane at the last moment (only into a FREE lane)
			var sb := _spawn_obstacle(bins[randi() % 3], int(lanes[1]), z)
			sb.trigger = "slide"
			sb.twist_time = twist_t
			_spawn_obstacle(low[randi() % 2], int(lanes[2]), z)
			_clear_coins_for(sb)
			return 0.0
		"tip":
			# a bin with an empty lane beside it: it falls sideways and covers BOTH lanes.
			var pairs: Array = [[0, 1], [1, 0], [1, 2], [2, 1]]
			var pair: Array = pairs[randi() % 4]
			var xl: int = int(pair[0])
			var yl: int = int(pair[1])
			var third: int = 3 - xl - yl
			var tb := _spawn_obstacle(bins[randi() % 3], xl, z)
			tb.trigger = "tip"
			tb.twist_time = twist_t
			tb.extra_x = float(LANE_X[yl])
			if randf() < 0.5:
				_spawn_obstacle(low[randi() % 2], third, z)    # third lane blocked too: jump!
			_clear_coins_for(tb)
			return 0.0
	# "single"
	var tname: String = types[randi() % types.size()]
	_spawn_obstacle(tname, int(lanes[0]), z)
	if bool(OBSTACLES[tname]["jumpable"]) and randf() < 0.6:
		_spawn_coin_arc(int(lanes[0]), z)
	return 0.0

func _is_wall(o: Obs) -> bool:
	# on the motorcycle only the bins are walls (poop / trash bags get rammed)
	return o.kind.begins_with("bin") and not o.hit

func _nearest_lane(x: float) -> int:
	var best := 0
	for i in 3:
		if absf(float(LANE_X[i]) - x) < absf(float(LANE_X[best]) - x):
			best = i
	return best

func _wall_lanes(o: Obs) -> Array:
	var res: Array = [_nearest_lane(o.node.position.x)]
	if o.extra_x < 900.0:                      # a bin that will tip over covers a second lane
		var l2 := _nearest_lane(o.extra_x)
		if not res.has(l2):
			res.append(l2)
	return res

func _ensure_moto_path(from_idx: int) -> void:
	# the motorcycle can't jump: at every spot of the road at least one lane must be empty or hold only
	# rammable stuff. If a pattern ever walls off all 3 lanes with bins, one of those bins is removed.
	for o in obstacles.slice(from_idx):
		if not _is_wall(o):
			continue
		var hit_lanes: Array = []
		var group: Array = []
		for p in obstacles:
			if _is_wall(p) and absf(p.node.position.z - o.node.position.z) < 3.0:
				group.append(p)
				for li in _wall_lanes(p):
					if not hit_lanes.has(li):
						hit_lanes.append(li)
		if hit_lanes.size() >= 3:
			var victim: Obs = group[group.size() - 1]
			for p in group:
				if p.trigger == "":
					victim = p
			if victim.marker != null and is_instance_valid(victim.marker):
				victim.marker.queue_free()
			victim.node.queue_free()
			obstacles.erase(victim)

func _make_marker(x: float, z: float) -> Node3D:
	# red warning circle on the road where something is about to land
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.95
	cm.bottom_radius = 0.95
	cm.height = 0.02
	m.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(1.0, 0.15, 0.1, 0.45)
	m.material_override = mat
	m.position = Vector3(x, GROUND_Y + 0.06, z)
	add_child(m)
	return m

func _fire_twist(o: Obs) -> void:
	var n: Node3D = o.node
	if o.trigger == "fall":
		n.visible = true
		var tw := create_tween()
		tw.tween_property(n, "position:y", GROUND_Y, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_callback(_land_twist.bind(o))
	elif o.trigger == "slide":
		_slide_twist(o)
	elif o.trigger == "tip":
		# falls sideways toward the empty lane
		var dir := 1.0 if o.extra_x > n.position.x else -1.0
		var tw2 := create_tween().set_parallel(true)
		tw2.tween_property(n, "position:x", n.position.x + dir * 0.15, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw2.tween_property(n, "position:y", GROUND_Y + 0.57, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw2.tween_property(n, "rotation_degrees:z", -dir * 90.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw2.chain().tween_callback(_land_twist.bind(o))
	elif o.trigger == "finale":
		# falls FORWARD, toward Ronnel
		var tw3 := create_tween().set_parallel(true)
		tw3.tween_property(n, "position:y", GROUND_Y + 0.57, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw3.tween_property(n, "rotation_degrees:x", 90.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw3.chain().tween_callback(_land_twist.bind(o))

func _land_twist(o: Obs) -> void:
	o.armed = true
	if o.marker != null and is_instance_valid(o.marker):
		o.marker.queue_free()
	o.marker = null
	if o.trigger == "tip":
		var dir := 1.0 if o.extra_x > o.node.position.x else -1.0
		o.cx_off = dir * 0.85            # the lying bin is centered between the two lanes
		o.half_w = 1.5
		o.half_d = 0.6
		o.height = 1.0
		o.jumpable = true                # lying down, it can be jumped
	elif o.trigger == "finale":
		o.cz_off = 0.85                  # lying along the road toward Ronnel
		o.half_w = 0.7
		o.half_d = 0.85
		o.height = 1.0
		o.jumpable = true

func _lane_taken(x: float, z: float, ignore: Obs) -> bool:
	# is there already an obstacle in that lane around that spot?
	for p in obstacles:
		if p == ignore or p.kind == "kid":
			continue
		if absf(p.node.position.x + p.cx_off - x) < p.half_w + 0.9 and absf(p.node.position.z + p.cz_off - z) < p.half_d + 2.5:
			return true
		if p.extra_x < 900.0 and absf(p.extra_x - x) < p.half_w + 0.9 and absf(p.node.position.z - z) < p.half_d + 2.5:
			return true
	return false

func _slide_twist(o: Obs) -> void:
	var n: Node3D = o.node
	var order: Array = [lane]
	for i in 3:
		if i != lane:
			order.append(i)
	for li in order:
		var tx: float = LANE_X[int(li)]
		if absf(tx - n.position.x) < 0.5:
			return                         # already in that lane: it just stays there
		if not _lane_taken(tx, n.position.z, o):
			var tw := create_tween()
			tw.tween_property(n, "position:x", tx, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			return

# ---------------------------------------------------------------- after the patintero court
func _finish_patintero() -> void:
	pat_phase = 2
	pat_mode = false                    # back to the automatic run + lane controls
	pat_done = true
	var best := 0
	for i in 3:
		if absf(float(LANE_X[i]) - player.position.x) < absf(float(LANE_X[best]) - player.position.x):
			best = i
	lane = best
	speed = float(STAGE5["speed_from"])   # start slow again, like the beginning of the game
	stage5_start = dist
	next_row_z = -80.0                  # normal obstacles start again down the road
	spawning = true
	lane_soft = 1.2                     # glide into the lane instead of snapping to it
	banner.text = "NICE! KEEP RUNNING!"
	var tbn := create_tween()
	tbn.tween_property(banner, "modulate:a", 1.0, 0.3)
	tbn.tween_interval(2.0)
	tbn.tween_property(banner, "modulate:a", 0.0, 0.5)

func _spawn_coin_line_in_lane(lane_i: int, z_center: float) -> void:
	for i in 4:
		_make_coin(Vector3(LANE_X[lane_i], GROUND_Y + 1.1, z_center + (float(i) - 1.5) * 1.5))

func _cfg() -> Dictionary:
	# the settings of the part of the game we are in (stage 1-3, or stage 5 after the patintero)
	if stage8_on:
		return STAGE8
	if lto_mode:
		return STAGE7
	if moto_mode:
		return STAGE6
	if pat_done:
		return STAGE5
	return STAGES[stage_idx]

func _blocks(o: Obs, pos: Vector3) -> bool:
	# would a coin at this spot be inside (or unreachable because of) this obstacle?
	if o.kind == "kid":
		return false
	if moto_mode and (o.kind == "poop" or o.kind == "trashbag"):
		return false                      # he barges through these, so coins on them are fine
	var dz := absf(pos.z - (o.node.position.z + o.cz_off))
	var near_z := o.half_d + 0.8
	if o.trigger == "slide":
		near_z = 4.0                      # it can slide into any lane
	if dz > near_z:
		return false
	var h := pos.y - GROUND_Y
	if o.jumpable and h > o.height + 0.6:
		return false                      # a coin arch above a low obstacle is fine
	if o.trigger == "slide":
		return true
	if absf(pos.x - (o.node.position.x + o.cx_off)) < o.half_w + 0.8:
		return true
	if o.extra_x < 900.0 and absf(pos.x - o.extra_x) < o.half_w + 0.8:
		return true
	return false

func _clear_coins_for(o: Obs) -> void:
	# remove coins that ended up where this obstacle is
	for k in coins.duplicate():
		if _blocks(o, k.position):
			coins.erase(k)
			k.queue_free()

func _spawn_heart(lane_i: int, z: float) -> void:
	# collectible heart: gives back ONE lost heart
	var pos := Vector3(LANE_X[lane_i], GROUND_Y + 1.3, z)
	for ob in obstacles:
		if _blocks(ob, pos):
			return
	var h := Sprite3D.new()
	h.texture = heart_full
	h.pixel_size = 0.045
	h.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	h.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	h.shaded = false
	h.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	h.position = pos
	h.set_meta("heart", true)
	h.set_meta("by", pos.y)
	# glow: only the red heart glows (this texture was made from the red pixels only, not the hands)
	var glow := MeshInstance3D.new()
	glow.name = "Glow"
	var gq := QuadMesh.new()
	gq.size = Vector2(48.0 * h.pixel_size, 48.0 * h.pixel_size)
	glow.mesh = gq
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	gm.albedo_texture = heart_glow_tex
	gm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	gm.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.material_override = gm
	glow.position = Vector3(0, 0, 0.03)
	h.add_child(glow)
	add_child(h)
	coins.append(h)

func _heal() -> void:
	if lives >= MAX_LIVES or lives <= 0:
		return
	lives += 1
	for i in hearts.size():
		hearts[i].texture = heart_full if i < lives else heart_broken
	var h: TextureRect = hearts[lives - 1]
	var tw := create_tween()
	tw.tween_property(h, "scale", Vector2(1.5, 1.5), 0.1)
	tw.tween_property(h, "scale", Vector2.ONE, 0.15)

func _spawn_finale(z: float) -> void:
	# the last obstacle before the patintero: a bin in EVERY lane, and they all topple forward
	var bins: Array = ["bin_orange", "bin_red", "bin_green"]
	for i in 3:
		var fb := _spawn_obstacle(bins[i], i, z)
		fb.trigger = "finale"
		fb.twist_time = 1.0
		finale_bins.append(fb)

const COVER_FRAME_TIME := 0.1     # seconds per frame of the cover animations (smooth, 10 fps)

func _play_cover(path: String, frame_w: float, first_hold: float, last_hold: float, frame_time: float = COVER_FRAME_TIME) -> void:
	# Full-screen sprite-sheet cover (the black fade must already be on). The WHOLE frame is shown
	# (no zoom / crop). It fades in, holds the FIRST frame, plays smoothly (frames blend into each
	# other), holds the very LAST frame, fades out and leaves the screen black.
	var vp := get_viewport().get_visible_rect().size
	var cl := CanvasLayer.new()
	cl.layer = 8
	add_child(cl)
	var cbg := ColorRect.new()
	cbg.color = Color.BLACK
	cbg.size = vp
	cl.add_child(cbg)
	var sheet: Texture2D = load(path)
	var frames := maxi(int(round(sheet.get_width() / frame_w)), 1)
	var fw := float(sheet.get_width()) / float(frames)
	var fh := float(sheet.get_height())
	var atlas_a := AtlasTexture.new()
	atlas_a.atlas = sheet
	atlas_a.region = Rect2(0, 0, fw, fh)
	var atlas_b := AtlasTexture.new()
	atlas_b.atlas = sheet
	atlas_b.region = Rect2(0, 0, fw, fh)
	var pic := Control.new()
	pic.size = vp
	cl.add_child(pic)
	var ra := TextureRect.new()
	var rb := TextureRect.new()
	for pair in [[ra, atlas_a], [rb, atlas_b]]:
		var rect_node: TextureRect = pair[0]
		rect_node.texture = pair[1]
		rect_node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		rect_node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED   # fits inside the screen, nothing cropped
		rect_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		rect_node.size = vp
		pic.add_child(rect_node)
	rb.modulate.a = 0.0
	pic.modulate.a = 0.0

	var tin := create_tween().set_parallel(true)          # fade in from black
	tin.tween_property(fade, "color:a", 0.0, 0.8)
	tin.tween_property(pic, "modulate:a", 1.0, 0.8)
	await tin.finished
	await get_tree().create_timer(first_hold).timeout     # pause on the first frame
	var tplay := create_tween()
	tplay.tween_method(_cover_step.bind(atlas_a, atlas_b, rb, fw, fh, frames), 0.0, float(frames - 1), float(frames - 1) * frame_time)
	await tplay.finished
	await get_tree().create_timer(last_hold).timeout      # pause on the very last frame
	var tout := create_tween()                            # fade out to black
	tout.tween_property(pic, "modulate:a", 0.0, 0.8)
	await tout.finished
	fade.color.a = 1.0
	cl.queue_free()

func _cover_step(v: float, atlas_a: AtlasTexture, atlas_b: AtlasTexture, rb: TextureRect, fw: float, fh: float, frames: int) -> void:
	# v is the animation position in frames (e.g. 3.4 = 40% of the way from frame 3 to frame 4)
	var i := mini(int(floor(v)), frames - 1)
	atlas_a.region = Rect2(fw * float(i), 0.0, fw, fh)
	atlas_b.region = Rect2(fw * float(mini(i + 1, frames - 1)), 0.0, fw, fh)
	rb.modulate.a = v - floor(v)

func _finale_passed() -> bool:
	# true once Ronnel has gotten past the last set of bins (the ones that fall forward)
	if finale_bins.is_empty():
		return false
	for b in finale_bins:
		if is_instance_valid(b.node) and b.node.position.z < 3.0:
			return false
	return true

# ---------------------------------------------------------------- stage 6: motorcycle time
func _start_motor() -> void:
	moto_started = true
	state = State.CUTSCENE
	spawning = false
	await get_tree().create_timer(0.7).timeout           # let Ronnel slow down
	var t0 := create_tween()
	t0.tween_property(fade, "color:a", 1.0, 0.8)
	await t0.finished
	await _play_cover("res://assets/ui/lto_cover_sheet.png", 120.0, 0.3, 2.4)

	# under the black: clear the street and put Ronnel on the motorcycle
	for o in obstacles:
		if o.marker != null and is_instance_valid(o.marker):
			o.marker.queue_free()
		o.node.queue_free()
	obstacles.clear()
	for k in coins:
		k.queue_free()
	coins.clear()
	moto_mode = true
	stage6_start = dist
	sprite.texture = moto_tex
	sprite.hframes = 8
	sprite.frame = 0
	jump_y = 0.0
	jump_v = 0.0
	jump_buffer = 0.0
	speed = float(STAGE6["speed_from"])
	next_row_z = -80.0
	spawning = true
	state = State.PLAY

	var t3 := create_tween()
	t3.tween_property(fade, "color:a", 0.0, 1.0)
	await t3.finished
	banner.text = "RAM THROUGH POOP AND TRASH - AVOID THE BINS!"
	banner.scale = Vector2.ONE
	var tb := create_tween()
	tb.tween_property(banner, "modulate:a", 1.0, 0.3)
	tb.tween_interval(3.5)
	tb.tween_property(banner, "modulate:a", 0.0, 0.6)

func _barge(o: Obs) -> void:
	# on the motorcycle poop and trash don't hurt: he plows through and the screen gets splashed
	if o.kind == "poop":
		_splat_poop()
	else:
		_splat_trash()
	_knock_away(o)

func _knock_away(o: Obs) -> void:
	var n: Node3D = o.node
	var side := 1.0 if n.position.x >= player.position.x else -1.0
	var tw0 := create_tween().set_parallel(true)
	tw0.tween_property(n, "position:y", n.position.y + 2.2, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw0.tween_property(n, "position:x", n.position.x + side * 3.0, 0.6)
	tw0.tween_property(n, "rotation_degrees:z", -side * 300.0, 0.6)
	tw0.chain().tween_property(n, "scale", Vector3.ONE * 0.01, 0.15)

func _splat_trash() -> void:
	# pieces of trash in all kinds of colors and shapes scattered over the screen
	var vp := get_viewport().get_visible_rect().size
	var cols: Array = [Color(0.95, 0.95, 0.92), Color(0.9, 0.2, 0.2), Color(0.2, 0.5, 0.95), Color(0.25, 0.75, 0.35), Color(1.0, 0.82, 0.15), Color(1.0, 0.5, 0.1), Color(0.55, 0.55, 0.6), Color(0.95, 0.45, 0.75), Color(0.2, 0.2, 0.22)]
	for i in 56:
		var poly := Polygon2D.new()
		var pts := PackedVector2Array()
		var r := randf_range(10.0, 34.0)
		if randf() < 0.35:
			var sw := r * randf_range(1.6, 2.4)         # a thin wrapper / strip
			var sh := r * randf_range(0.35, 0.6)
			pts.append(Vector2(-sw, -sh))
			pts.append(Vector2(sw, -sh))
			pts.append(Vector2(sw, sh))
			pts.append(Vector2(-sw, sh))
		else:
			var corners := randi_range(3, 6)            # crumpled bits with 3-6 corners
			for j in corners:
				var ang := TAU * float(j) / float(corners) + randf_range(-0.3, 0.3)
				pts.append(Vector2(cos(ang), sin(ang)) * r * randf_range(0.5, 1.0))
		poly.polygon = pts
		poly.color = cols[randi() % cols.size()]
		poly.position = Vector2(randf_range(0.0, vp.x), randf_range(0.0, vp.y))
		poly.rotation = randf() * TAU
		poly.scale = Vector2.ZERO
		splat_layer.add_child(poly)
		var tw := create_tween()
		tw.tween_property(poly, "scale", Vector2.ONE, 0.1).set_delay(randf() * 0.15)
		tw.tween_property(poly, "position:y", poly.position.y + randf_range(40.0, 180.0), randf_range(1.6, 2.4)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(poly, "rotation", poly.rotation + randf_range(-2.0, 2.0), 2.0)
		tw.parallel().tween_property(poly, "modulate:a", 0.0, 0.8).set_delay(1.3)
		tw.tween_callback(poly.queue_free)

# ---------------------------------------------------------------- stage 7: the LTO chases Ronnel (like the guard in Subway Surfers)
func _start_lto() -> void:
	lto_started = true
	state = State.CUTSCENE
	spawning = false
	# the officer is normally already on the road (see _show_lto_officer); make sure he is there
	if not lto_intro:
		_show_lto_officer(player.position.z - 55.0)
	# Ronnel rides up to him and stops right behind him
	var waited := 0.0
	while (speed > 0.25 or waited < 1.0) and waited < 9.0:
		waited += get_process_delta_time()
		await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout           # a beat: Ronnel and the LTO face to face
	var t0 := create_tween()
	t0.tween_property(fade, "color:a", 1.0, 0.8)
	await t0.finished
	# slow eye animation: first frame held, frames blend slowly, last frame held, then fade out
	await _play_cover("res://assets/ui/lto_cover3_sheet.png", 120.0, 0.8, 2.6, 0.3)

	# under the black: clear the street and bring in the LTO
	for o in obstacles:
		if o.marker != null and is_instance_valid(o.marker):
			o.marker.queue_free()
		o.node.queue_free()
	obstacles.clear()
	for k in coins:
		k.queue_free()
	coins.clear()
	lto_intro = false
	lto_mode = true
	stage7_start = dist
	lto_gap = 4.0                        # he starts just behind, then falls back out of sight
	lto_heat = 0.0
	speed = float(STAGE7["speed_from"])
	next_row_z = -80.0
	spawning = true
	state = State.PLAY

	var t3 := create_tween()
	t3.tween_property(fade, "color:a", 0.0, 1.0)
	await t3.finished
	banner.add_theme_font_size_override("font_size", 28)
	banner.text = "THE LTO IS CHASING! STUMBLE TWICE AND YOU'RE BUSTED!"
	banner.scale = Vector2.ONE
	var tb := create_tween()
	tb.tween_property(banner, "modulate:a", 1.0, 0.3)
	tb.tween_interval(3.5)
	tb.tween_property(banner, "modulate:a", 0.0, 0.6)

func _show_lto_officer(z: float) -> void:
	# the LTO officer waits on the road ahead with his lights flashing (he stays put in the world)
	_build_lto()
	lto_x = player.position.x
	lto.position = Vector3(lto_x, GROUND_Y, z)
	lto_intro = true

func _build_lto() -> void:
	lto = Node3D.new()
	lto_sprite = Sprite3D.new()
	lto_sprite.texture = lto_tex
	lto_sprite.hframes = 9
	lto_sprite.pixel_size = 0.07
	lto_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	lto_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	lto_sprite.shaded = false
	lto_sprite.position.y = 16.0 * 0.07
	lto.add_child(lto_sprite)
	var sh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.55
	cm.height = 0.01
	sh.mesh = cm
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.35)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sh.material_override = sm
	sh.position.y = 0.04
	lto.add_child(sh)
	lto_x = player.position.x
	lto.position = Vector3(lto_x, GROUND_Y, player.position.z + 4.0)
	add_child(lto)

func _update_lto(delta: float) -> void:
	if lto_intro and lto != null:
		# waiting on the road: he stays put in the world (so he comes closer as Ronnel rides), lights flashing
		lto.position.z += speed * delta
		lto_x = lerpf(lto_x, player.position.x, 1.0 - exp(-1.5 * delta))
		lto.position.x = lto_x
		lto_phase += 3.0 * delta
		lto_sprite.frame = int(lto_phase) % lto_sprite.hframes
		lto_sprite.modulate = Color(1.0, 0.7, 0.7) if int(anim_t * 6.0) % 2 == 0 else Color(0.7, 0.8, 1.0)
		return
	if not lto_mode:
		return
	var dt := minf(delta, 1.0 / 30.0)
	if state == State.PLAY and lto_heat > 0.0:
		lto_heat -= dt
	# right behind Ronnel after a stumble, falling back out of sight when he rides clean
	var target := LTO_NEAR if lto_heat > 0.0 else LTO_FAR
	lto_gap = lerpf(lto_gap, target, 1.0 - exp(-1.6 * dt))
	lto_x = lerpf(lto_x, player.position.x, 1.0 - exp(-3.5 * dt))
	lto.position = Vector3(lto_x, GROUND_Y, player.position.z + lto_gap)
	lto.visible = lto_gap < 5.8
	lto_phase += clampf(6.0 + absf(speed) * 0.35, 6.0, 12.0) * dt
	lto_sprite.frame = int(lto_phase) % lto_sprite.hframes
	# siren flicker while he is close
	if lto_heat > 0.0:
		lto_sprite.modulate = Color(1.0, 0.7, 0.7) if int(anim_t * 6.0) % 2 == 0 else Color(0.7, 0.8, 1.0)
	else:
		lto_sprite.modulate = Color.WHITE

func _busted() -> void:
	# stumbled again while the LTO is right behind: caught! (the rest of _on_hit ends the run)
	lives = 0
	_say("BUSTED!")

func _say(text: String) -> void:
	# short big message in the middle of the screen
	banner.add_theme_font_size_override("font_size", 56)
	banner.text = text
	banner.scale = Vector2.ONE
	var tw := create_tween()
	tw.tween_property(banner, "modulate:a", 1.0, 0.15)
	tw.tween_interval(0.9)
	tw.tween_property(banner, "modulate:a", 0.0, 0.4)
