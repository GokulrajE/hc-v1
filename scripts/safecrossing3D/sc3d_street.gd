extends RefCounted
## Street builders for Safe Crossing 3D: road segments, junction surface, buildings,
## contact shadows and sprite-sheet pedestrians.
##
## Textures and sprites come from assets/safecrossing3D/v3/ (Codex-generated, realistic).

const V3_TEX     := "res://assets/safecrossing3D/v3/textures/"
const V3_SPRITES := "res://assets/safecrossing3D/v3/sprites/"
const V3_MODELS  := "res://assets/safecrossing3D/v3/models/"

# ------------------------------------------------------------------
# Road cross-section (metres). Car drives along +Z at x = 0.
# ------------------------------------------------------------------
const CARRIAGE_HALF := 6.0     # asphalt from -6 to +6
const KERB_W        := 0.25
const KERB_H        := 0.15    # pavement top height
const PAVE_INNER    := CARRIAGE_HALF + KERB_W
const PAVE_OUTER    := 206.0   # pavement runs out past the buildings to the fog
const SEG_LEN       := 10.0
const SEG_ORIGIN    := 5.0     # segments start at z = SEG_ORIGIN + k * SEG_LEN
const SIDE_ROAD_HALF := 5.0    # junction side road spans z ±5 (one segment exactly)

# Texture repeat lengths chosen so every segment boundary lands on a whole repeat
# (no seams): 10 / 5, 10 / 2.5 and 10 / 0.625 are all integers, and SEG_ORIGIN is too.
const ASPHALT_REPEAT := 5.0
const PAVING_REPEAT  := 2.5
const KERB_REPEAT    := 0.625

# Buildings
const SHOP_H       := 4.5      # ground floor (one shopfront texture repeat tall)
const SHOP_REPEAT  := 9.0      # shopfront textures are 2:1
const FLOOR_PAIR_H := 7.0      # one upper texture repeat = two storeys
const FLOORS       := [1, 2, 3, 4, 2, 3, 1, 4]   # upper texture repeats per building

# Pedestrian sprite sheets
const WALK_FRAMES  := 8
const WALK_FPS     := 10.0
const WALKER_H     := 1.7      # metres, top of head
const WALKER_COUNT := 6

static var _cache := {}

# ==================================================================
# Loading helpers
# ==================================================================
static func tex(file_name: String) -> Texture2D:
	return load(V3_TEX + file_name)

static func _mat(key: String, albedo: Texture2D, color: Color, roughness := 0.95) -> StandardMaterial3D:
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = albedo
	m.albedo_color   = color
	m.roughness      = roughness
	m.cull_mode      = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m

static func asphalt_mat() -> StandardMaterial3D:
	return _mat("asphalt", tex("asphalt.png"), Color.WHITE)

static func paving_mat() -> StandardMaterial3D:
	return _mat("paving", tex("paving.png"), Color.WHITE)

static func kerb_mat() -> StandardMaterial3D:
	return _mat("kerb", tex("kerb.png"), Color.WHITE)

static func paint_mat() -> StandardMaterial3D:
	return _mat("paint", null, Color(0.93, 0.93, 0.9), 0.8)

# ==================================================================
# Mesh building
# ==================================================================
# Quad corners in order a-b-c-d around the edge; uvs match. Normal is explicit.
static func _quad(st: SurfaceTool, p: Array, uv: Array, n: Vector3) -> void:
	for idx in [0, 1, 2, 0, 2, 3]:
		st.set_normal(n)
		st.set_uv(uv[idx])
		st.add_vertex(p[idx])

# Horizontal rectangle x0..x1, z0..z1 at height y; UV = world-aligned / repeat.
static func _flat(st: SurfaceTool, x0: float, x1: float, z0: float, z1: float, y: float,
		repeat: float, uv_z_off := 0.0) -> void:
	_quad(st,
		[Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x1, y, z1), Vector3(x0, y, z1)],
		[Vector2(x0, z0 + uv_z_off) / repeat, Vector2(x1, z0 + uv_z_off) / repeat,
		 Vector2(x1, z1 + uv_z_off) / repeat, Vector2(x0, z1 + uv_z_off) / repeat],
		Vector3.UP)

static func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

## One road segment (z = 0 .. SEG_LEN): asphalt, both kerbs, both pavements, edge
## lines and one centre dash. All segments share this mesh.
static func road_segment_mesh() -> ArrayMesh:
	if _cache.has("seg_mesh"):
		return _cache["seg_mesh"]
	var mesh := ArrayMesh.new()
	var L := SEG_LEN

	var st := _begin()
	_flat(st, -CARRIAGE_HALF, CARRIAGE_HALF, 0.0, L, 0.0, ASPHALT_REPEAT)
	st.commit(mesh)
	mesh.surface_set_material(0, asphalt_mat())

	st = _begin()
	for s in [-1.0, 1.0]:
		var a : float = s * PAVE_INNER
		var b : float = s * PAVE_OUTER
		_flat(st, minf(a, b), maxf(a, b), 0.0, L, KERB_H, PAVING_REPEAT)
	st.commit(mesh)
	mesh.surface_set_material(1, paving_mat())

	st = _begin()
	for s in [-1.0, 1.0]:
		var xf : float = s * CARRIAGE_HALF      # kerb face, looking at the road
		var xt : float = s * PAVE_INNER
		_quad(st,
			[Vector3(xf, 0.0, 0.0), Vector3(xf, 0.0, L), Vector3(xf, KERB_H, L), Vector3(xf, KERB_H, 0.0)],
			[Vector2(0.0, 1.0), Vector2(L / KERB_REPEAT, 1.0), Vector2(L / KERB_REPEAT, 0.0), Vector2(0.0, 0.0)],
			Vector3(-s, 0.0, 0.0))
		_quad(st,
			[Vector3(xf, KERB_H, 0.0), Vector3(xf, KERB_H, L), Vector3(xt, KERB_H, L), Vector3(xt, KERB_H, 0.0)],
			[Vector2(0.0, 0.0), Vector2(L / KERB_REPEAT, 0.0), Vector2(L / KERB_REPEAT, 0.25), Vector2(0.0, 0.25)],
			Vector3.UP)
	st.commit(mesh)
	mesh.surface_set_material(2, kerb_mat())

	st = _begin()
	for s in [-1.0, 1.0]:
		var e0 : float = s * (CARRIAGE_HALF - 0.45)
		var e1 : float = s * (CARRIAGE_HALF - 0.30)
		_flat(st, minf(e0, e1), maxf(e0, e1), 0.0, L, 0.006, 1.0)
	_flat(st, -0.08, 0.08, 1.0, 4.0, 0.006, 1.0)
	st.commit(mesh)
	mesh.surface_set_material(3, paint_mat())

	_cache["seg_mesh"] = mesh
	return mesh

## Junction surface, local to the junction centre: asphalt across the full width for
## the side road (z ±SIDE_ROAD_HALF), kerb faces along the side road and centre dashes.
## jz is the junction's world z, used to keep asphalt UVs continuous with the segments.
static func junction_mesh(jz: float) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var h := SIDE_ROAD_HALF

	var st := _begin()
	_flat(st, -PAVE_OUTER, PAVE_OUTER, -h, h, 0.0, ASPHALT_REPEAT, jz)
	st.commit(mesh)
	mesh.surface_set_material(0, asphalt_mat())

	st = _begin()
	for s in [-1.0, 1.0]:
		var x0 : float = s * CARRIAGE_HALF
		var x1 : float = s * PAVE_OUTER
		for side_z in [-h, h]:
			var face_n := Vector3(0.0, 0.0, -signf(side_z))
			var u1 := absf(x1 - x0) / KERB_REPEAT
			_quad(st,
				[Vector3(x0, 0.0, side_z), Vector3(x1, 0.0, side_z), Vector3(x1, KERB_H, side_z), Vector3(x0, KERB_H, side_z)],
				[Vector2(0.0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0), Vector2(0.0, 0.0)],
				face_n)
	st.commit(mesh)
	mesh.surface_set_material(1, kerb_mat())

	st = _begin()
	# Side-road centre dashes (3 m paint, 3 m gap) beyond the main carriageway
	var x := CARRIAGE_HALF + 2.0
	while x < 90.0:
		for s in [-1.0, 1.0]:
			var a : float = s * x
			var b : float = s * (x + 3.0)
			_flat(st, minf(a, b), maxf(a, b), -0.08, 0.08, 0.006, 1.0)
		x += 6.0
	# Stop line across the player's approach, just before the junction
	_flat(st, -CARRIAGE_HALF + 0.3, CARRIAGE_HALF - 0.3, -h - 0.6, -h - 0.3, 0.006, 1.0)
	# Cross-traffic stop lines, 1.5 m before the main carriageway, across each lane
	# (stream +X drives in z < 0 approaching from -X; stream -X is the mirror image)
	_flat(st, -CARRIAGE_HALF - 1.8, -CARRIAGE_HALF - 1.5, -h + 0.3, -0.15, 0.006, 1.0)
	_flat(st, CARRIAGE_HALF + 1.5, CARRIAGE_HALF + 1.8, 0.15, h - 0.3, 0.006, 1.0)
	st.commit(mesh)
	mesh.surface_set_material(2, paint_mat())
	return mesh

## True when the segment starting at z0 lies in a junction's side road.
static func is_junction_segment(z0: float, first_junction_z: float, period: float) -> bool:
	var start := first_junction_z - SIDE_ROAD_HALF
	if z0 < start - 0.01:
		return false
	return absf(fposmod(z0 - start, period)) < 0.01

# ==================================================================
# Buildings
# ==================================================================
# Axis-aligned box from y = 0 to size.y, centred in X/Z. Each face gets UVs that tile
# by u_len horizontally and v_len vertically from the top down.
static func _box(st: SurfaceTool, size: Vector3, y0: float, u_len: float, v_len: float) -> void:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var y1 := y0 + size.y
	var vb := size.y / v_len
	# ±X faces (u runs along Z)
	for s in [-1.0, 1.0]:
		var x : float = s * hx
		_quad(st,
			[Vector3(x, y1, -hz), Vector3(x, y1, hz), Vector3(x, y0, hz), Vector3(x, y0, -hz)],
			[Vector2(0.0, 0.0), Vector2(size.z / u_len, 0.0), Vector2(size.z / u_len, vb), Vector2(0.0, vb)],
			Vector3(s, 0.0, 0.0))
	# ±Z faces (u runs along X)
	for s in [-1.0, 1.0]:
		var z : float = s * hz
		_quad(st,
			[Vector3(-hx, y1, z), Vector3(hx, y1, z), Vector3(hx, y0, z), Vector3(-hx, y0, z)],
			[Vector2(0.0, 0.0), Vector2(size.x / u_len, 0.0), Vector2(size.x / u_len, vb), Vector2(0.0, vb)],
			Vector3(0.0, 0.0, s))

static func _solid_box(size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	return mi

static func shop_mats() -> Array:
	if _cache.has("shop_mats"):
		return _cache["shop_mats"]
	var out := []
	for i in 3:
		var t := tex("shopfront_%s.png" % ["a", "b", "c"][i])
		out.append(_mat("shop%d" % i, t, Color.WHITE, 0.85))
	_cache["shop_mats"] = out
	return out

static func upper_mats() -> Array:
	if _cache.has("upper_mats"):
		return _cache["upper_mats"]
	var out := []
	for i in 3:
		var t := tex("upper_%s.png" % ["a", "b", "c"][i])
		out.append(_mat("upper%d" % i, t, Color.WHITE, 0.85))
	_cache["upper_mats"] = out
	return out

## A city block: shopfront ground floor, upper floors, a concrete canopy (chajja)
## over the shops on the road side, and a parapet. road_dir is -1 when the road is
## on the block's -X side (right-hand blocks), +1 for left-hand blocks.
static func make_building(index: int, depth: float, length: float, road_dir: float) -> Node3D:
	var root := Node3D.new()
	var shops : Array = shop_mats()
	var uppers : Array = upper_mats()
	var n_pairs : int = FLOORS[index % FLOORS.size()]
	var upper_h := n_pairs * FLOOR_PAIR_H
	var total_h := SHOP_H + upper_h

	var mesh := ArrayMesh.new()
	var st := _begin()
	_box(st, Vector3(depth, SHOP_H, length), 0.0, SHOP_REPEAT, SHOP_H)
	st.commit(mesh)
	mesh.surface_set_material(0, shops[index % shops.size()])
	st = _begin()
	_box(st, Vector3(depth, upper_h, length), SHOP_H, FLOOR_PAIR_H, FLOOR_PAIR_H)
	st.commit(mesh)
	mesh.surface_set_material(1, uppers[(index * 2 + 1) % uppers.size()])
	var body := MeshInstance3D.new()
	body.mesh = mesh
	root.add_child(body)

	var trim := _mat("trim", null, Color(0.78, 0.77, 0.74), 0.9)
	var roof := _mat("roof", null, Color(0.45, 0.46, 0.48), 0.95)
	# Roof slab + parapet
	var cap := _solid_box(Vector3(depth + 0.4, 0.9, length + 0.4), Vector3(0.0, total_h + 0.45, 0.0), trim)
	cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(cap)
	root.add_child(_solid_box(Vector3(depth - 0.6, 0.1, length - 0.6), Vector3(0.0, total_h + 0.92, 0.0), roof))
	# Canopy over the shopfronts, facing the road
	var cx := road_dir * (depth * 0.5 + 0.55)
	root.add_child(_solid_box(Vector3(1.1, 0.14, length), Vector3(cx, SHOP_H - 0.25, 0.0), trim))
	return root

# ==================================================================
# Contact shadows
# ==================================================================
static func shadow_mat() -> StandardMaterial3D:
	if _cache.has("shadow"):
		return _cache["shadow"]
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.55))
	g.set_color(1, Color(0, 0, 0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient  = g
	gt.fill      = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to   = Vector2(1.0, 0.5)
	gt.width  = 128
	gt.height = 128
	var m := StandardMaterial3D.new()
	m.albedo_texture = gt
	m.transparency   = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode   = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_receive_shadows = true
	m.render_priority = -1
	_cache["shadow"] = m
	return m

## Soft dark ellipse on the ground under an object (fakes ambient occlusion).
static func contact_shadow(size: Vector2, y := 0.015) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = size
	pm.material = shadow_mat()
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position.y = y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# ==================================================================
# Pedestrians (sprite-sheet walkers)
# ==================================================================
## Billboard walker using walk_NN.png (8 frames in one row, facing right). Root origin
## is at the feet. The sprite child is named "Sprite"; call animate_walker each frame.
static func make_walker(index: int) -> Node3D:
	var n := 1 + index % WALKER_COUNT
	var path := V3_SPRITES + "walk_%02d.png" % n
	if not ResourceLoader.exists(path):
		path = V3_SPRITES + "walk_01.png"
	var tex2d : Texture2D = load(path)
	var frame_h := float(tex2d.get_height())
	var spr := Sprite3D.new()
	spr.name        = "Sprite"
	spr.texture     = tex2d
	spr.hframes     = WALK_FRAMES
	spr.billboard   = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.alpha_cut   = SpriteBase3D.ALPHA_CUT_DISCARD
	spr.shaded      = false
	spr.modulate    = Color(0.93, 0.93, 0.93)
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	spr.pixel_size  = WALKER_H / (frame_h * 0.97)
	spr.offset      = Vector2(0.0, frame_h * 0.5)
	# Sheets face right on screen; the camera looks down +Z so screen-right is -X.
	# Walkers move +X (screen-left), so mirror them.
	spr.flip_h      = true
	spr.frame       = randi() % WALK_FRAMES
	var root := Node3D.new()
	root.add_child(spr)
	root.add_child(contact_shadow(Vector2(0.9, 0.6)))
	root.set_meta("anim_t", randf())
	return root

static func animate_walker(walker: Node3D, delta: float) -> void:
	var spr := walker.get_node_or_null("Sprite") as Sprite3D
	if spr == null:
		return
	var t : float = walker.get_meta("anim_t", 0.0) + delta
	walker.set_meta("anim_t", t)
	spr.frame = int(t * WALK_FPS) % WALK_FRAMES

# ==================================================================
# Trees (photo billboards)
# ==================================================================
const TREES := [   # file, height in metres
	["tree_neem.png", 7.5],
	["tree_rain.png", 7.0],
	["tree_gulmohar.png", 6.5],
	["tree_palm.png", 9.0],
]

const TREE_SHADER := preload("res://scripts/safecrossing3D/tree_sway.gdshader")

## Upright billboard tree (always faces the camera around Y and sways gently in the
## wind, see tree_sway.gdshader), trunk base at the origin. Quads and materials are
## shared per variant.
static func make_tree(index: int) -> Node3D:
	var variant := index % TREES.size()
	var flip := index % 2 == 1                     # cheap variety
	var key := "tree_%d_%s" % [variant, flip]
	if not _cache.has(key):
		var spec : Array = TREES[variant]
		var tex2d : Texture2D = load(V3_SPRITES + spec[0])
		var height := float(spec[1]) / 0.9            # tree fills ~90% of the image height
		var q := QuadMesh.new()
		q.size = Vector2(height * tex2d.get_width() / float(tex2d.get_height()), height)
		q.center_offset = Vector3(0.0, height * 0.5, 0.0)
		var m := ShaderMaterial.new()
		m.shader = TREE_SHADER
		m.set_shader_parameter("tex", tex2d)
		m.set_shader_parameter("flip", flip)
		m.set_shader_parameter("sway_amount", 0.02 * height)   # ~2% of the height at the top
		q.material = m
		_cache[key] = q
	var mi := MeshInstance3D.new()
	mi.mesh = _cache[key]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Billboarded in the shader: give culling room for any facing direction
	mi.extra_cull_margin = (_cache[key] as QuadMesh).size.x
	var root := Node3D.new()
	root.add_child(mi)
	return root
