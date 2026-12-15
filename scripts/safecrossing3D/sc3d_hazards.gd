extends RefCounted
## Hazard and street-life builders for Safe Crossing 3D: running child + ball, cow, dog,
## standing people and tree planters (grass bed + hedge).
##
## Sprites come from assets/safecrossing3D/v3/sprites/hazards/ (Codex-generated, see
## image_manifest.json there). All sheets face RIGHT on screen. The camera looks down +Z,
## so screen-right is world -X: anything moving +X is mirrored (flip_h).

const Street := preload("res://scripts/safecrossing3D/sc3d_street.gd")
const DIR := "res://assets/safecrossing3D/v3/sprites/hazards/"

## Animated crossers. size is in metres along `axis` ("h" = height, "w" = body length);
## fill is the fraction of a frame that size occupies; speed is the nominal crossing
## speed (m/s); half_w / half_d are collision half-extents across / along the road.
const KINDS := {
	"walker": {"speed": 1.4, "half_w": 0.3,  "half_d": 0.3},   # uses Street.make_walker
	"child":  {"sheet": "run_child.png", "frames": 8, "fps": 14.0, "size": 1.2, "axis": "h",
			   "fill": 0.70, "speed": 3.0, "half_w": 0.3,  "half_d": 0.3},
	"cow":    {"sheet": "cow_walk.png",  "frames": 8, "fps": 6.0,  "size": 2.3, "axis": "w",
			   "fill": 0.90, "speed": 1.1, "half_w": 1.15, "half_d": 0.45},
	"dog":    {"sheet": "dog_run.png",   "frames": 8, "fps": 14.0, "size": 1.0, "axis": "w",
			   "fill": 0.85, "speed": 4.5, "half_w": 0.5,  "half_d": 0.25},
}
const IDLE_COUNT   := 6
const IDLE_H       := 1.65
const BALL_D       := 0.24
const BASELINE_PX  := 8.0      # feet/paws sit this many px above the bottom of a frame

const HEDGE_H      := 0.9      # quad height; the hedge itself fills the lower ~80%
const HEDGE_REPEAT := 3.6      # metres per texture repeat (texture is 4:1)
const GRASS_REPEAT := 2.0

static var _cache := {}

static func _sprite(tex2d: Texture2D, hframes: int, pixel_size: float, frame_h: float) -> Sprite3D:
	var spr := Sprite3D.new()
	spr.name        = "Sprite"
	spr.texture     = tex2d
	spr.hframes     = hframes
	spr.billboard   = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.alpha_cut   = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.shaded      = false
	spr.modulate    = Color(0.93, 0.93, 0.93)
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.pixel_size  = pixel_size
	spr.offset      = Vector2(0.0, frame_h * 0.5 - BASELINE_PX)
	return spr

## A crosser of the given kind, origin at its feet, facing travel direction dir_x (±1).
## Animate with Street.animate_walker-compatible metadata via animate().
static func make_crosser(kind: String, dir_x: float) -> Node3D:
	if kind == "walker":
		var w := Street.make_walker(randi() % Street.WALKER_COUNT)
		(w.get_node("Sprite") as Sprite3D).flip_h = dir_x > 0.0
		w.set_meta("fps", Street.WALK_FPS)
		return w
	var spec : Dictionary = KINDS[kind]
	var tex2d : Texture2D = load(DIR + spec["sheet"])
	var frames : int = spec["frames"]
	var fw := float(tex2d.get_width()) / frames
	var fh := float(tex2d.get_height())
	var px_len : float = (fh if spec["axis"] == "h" else fw) * float(spec["fill"])
	var spr := _sprite(tex2d, frames, float(spec["size"]) / px_len, fh)
	spr.flip_h = dir_x > 0.0
	spr.frame  = randi() % frames
	var root := Node3D.new()
	root.add_child(spr)
	var shadow_w : float = maxf(float(spec["half_w"]) * 2.2, 0.7)
	root.add_child(Street.contact_shadow(Vector2(shadow_w, 0.7)))
	root.set_meta("anim_t", randf())
	root.set_meta("fps", spec["fps"])
	return root

static func animate(node: Node3D, delta: float) -> void:
	var spr := node.get_node_or_null("Sprite") as Sprite3D
	if spr == null:
		return
	var t : float = node.get_meta("anim_t", 0.0) + delta
	node.set_meta("anim_t", t)
	spr.frame = int(t * float(node.get_meta("fps", 10.0))) % spr.hframes

static func make_ball() -> Node3D:
	var tex2d : Texture2D = load(DIR + "ball.png")
	var h := float(tex2d.get_height())
	var spr := _sprite(tex2d, 1, BALL_D / (h * 0.9), h)
	spr.offset = Vector2(0.0, h * 0.5)
	var root := Node3D.new()
	root.add_child(spr)
	root.add_child(Street.contact_shadow(Vector2(0.4, 0.4)))
	return root

## Standing person (front-facing photo cut-out), origin at the feet.
static func make_idle(index: int) -> Node3D:
	var tex2d : Texture2D = load(DIR + "idle_%02d.png" % (1 + index % IDLE_COUNT))
	var h := float(tex2d.get_height())
	var spr := _sprite(tex2d, 1, IDLE_H / (h * 0.95), h)
	spr.offset = Vector2(0.0, h * 0.5 - 4.0)
	spr.flip_h = index % 2 == 1
	var root := Node3D.new()
	root.add_child(spr)
	root.add_child(Street.contact_shadow(Vector2(0.8, 0.6)))
	return root

# ==================================================================
# Tree planter: grass bed with a low flowering hedge on the road side
# ==================================================================
static func _hedge_mat() -> StandardMaterial3D:
	if _cache.has("hedge"):
		return _cache["hedge"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(DIR + "hedge.png")
	m.transparency   = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode      = BaseMaterial3D.CULL_DISABLED
	m.roughness      = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_cache["hedge"] = m
	return m

static func _grass_mat() -> StandardMaterial3D:
	if _cache.has("grass"):
		return _cache["grass"]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(DIR + "grass.png")
	m.albedo_color   = Color(0.9, 0.92, 0.88)
	m.roughness      = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache["grass"] = m
	return m

## Planter centred on the origin, `width` across X and `length` along Z. road_side is the
## sign of X that faces the carriageway (the hedge runs along that edge).
static func make_planter(width: float, length: float, road_side: float) -> Node3D:
	var root := Node3D.new()
	var bed := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(width, length)
	var gm := _grass_mat().duplicate() as StandardMaterial3D
	gm.uv1_scale = Vector3(width / GRASS_REPEAT, length / GRASS_REPEAT, 1.0)
	pm.material = gm
	bed.mesh = pm
	bed.position.y = 0.012
	bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(bed)

	var hm := _hedge_mat().duplicate() as StandardMaterial3D
	hm.uv1_scale = Vector3(length / HEDGE_REPEAT, 1.0, 1.0)
	var q := QuadMesh.new()
	q.size = Vector2(length, HEDGE_H)
	q.material = hm
	var hedge := MeshInstance3D.new()
	hedge.mesh = q
	hedge.rotation_degrees.y = 90.0
	hedge.position = Vector3(road_side * (width * 0.5 - 0.15), HEDGE_H * 0.5, 0.0)
	root.add_child(hedge)
	return root
