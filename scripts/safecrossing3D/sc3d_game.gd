class_name SC3DGame
extends Node3D

# ============================================================
# ASSET PATHS
# ============================================================
## Road, buildings, contact shadows and sprite walkers (v3 art with v2 fallback)
const Street := preload("res://scripts/safecrossing3D/sc3d_street.gd")
const P_STREET_LAMP := "res://assets/safecrossing3D/v3/models/StreetLamp.glb"

# v2 streetscape (see assets/safecrossing3D/v2/README.md)
const P_ZEBRA          := "res://assets/safecrossing3D/v2/models/zebra_overlay.glb"
const P_PED_SIGNAL     := "res://assets/safecrossing3D/v2/models/ped_signal.glb"
const P_TRAFFIC_SIGNAL := "res://assets/safecrossing3D/v2/models/traffic_signal.glb"
const P_SIGN_CROSSING  := "res://assets/safecrossing3D/v2/models/sign_ped_crossing.glb"
const P_BENCH    := "res://assets/safecrossing3D/v2/models/bench.glb"
const P_BOLLARD  := "res://assets/safecrossing3D/v2/models/bollard.glb"
const P_BUS_STOP := "res://assets/safecrossing3D/v2/models/bus_stop.glb"


const TrafficVehicle := preload("res://scripts/safecrossing3D/traffic_vehicle.gd")
## Hazard sprites (child + ball, cow, dog), standing people and planters
const Hazards := preload("res://scripts/safecrossing3D/sc3d_hazards.gd")

# Codex-generated player hatchback with a full right-hand-drive cockpit
const P_PLAYER_CAR := "res://assets/safecrossing3D/v3/models/PlayerHatchback.glb"

# ============================================================
# TUNING — Camera (TPP / FPP)
# ============================================================
enum CamView { TPP, FPP }
# Fallback positions (local to CarPivot) used when the car model has no Cam_* markers
const CAM_TPP_POS      := Vector3(0.0, 2.6, -6.0)
const CAM_FPP_POS      := Vector3(0.0, 1.15, 0.2)
const CAM_TPP_LOOK     := Vector3(0.0, 1.0, 8.0)    # look-at point for TPP
const CAM_FPP_LOOK_Z   := 25.0                      # FPP looks straight ahead to this Z
const CAM_FPP_LOOK_Y   := 1.0
const CAM_TPP_FOV      := 50.0
const CAM_FPP_FOV      := 68.0
const CAM_SPEED_FOV    := 4.0     # extra FOV at full speed (sense of speed)
const CAM_BLEND_RATE   := 6.0     # higher = faster TPP/FPP transition
# Driving feel — kept subtle on purpose (patients; avoid motion sickness)
const BRAKE_PITCH_DEG  := 2.5     # nose dip under full braking
const ACCEL_PITCH_DEG  := 1.0     # nose lift under acceleration
const PITCH_RATE       := 5.0
const WHEEL_RADIUS     := 0.33
const SPEEDO_MAX_KMH   := 60.0
const SPEEDO_SWEEP_DEG := 240.0
const BRAKE_LIGHT_ENERGY := 3.0

# Remembered across scene reloads during this run (therapist's choice sticks)
static var _saved_view : CamView = CamView.TPP

# ============================================================
# TUNING — Player / Road
# ============================================================
const DEFAULT_DIFFICULTY := "normal"   # used when the scene is run directly (no mode select)
const PLAYER_X    := 2.7      # left lane (+X is screen-left; India drives on the left)
const ACCEL       := 7.0
const BRAKE       := 24.0
const SEG_COUNT   := 36       # road segments (Street.SEG_LEN each) kept ahead of the car
const EVENT_GAP   := 85.0     # = GameDefs.SafeCrossing3D.EVENT_GAP (junction layout depends on it)
const FIRST_EVENT := 55.0
const PED_SPEED   := 1.8
const PED_COUNT   := 3
const PED_SIDE_L  := -6.0
const PED_SIDE_R  :=  6.0
const PED_SPREAD  := 1.5
const GAME_DURATION := 60.0
const RESULT_PAUSE  := 1.5

# ============================================================
# TUNING — Street hazards (one may appear midway between main events)
# ============================================================
const HAZARD_KINDS    := ["walker", "child", "cow", "dog", "false_alarm", "lead", "pullout"]
const HAZARD_LOOKAHEAD := 75.0   # spawn (standing on the pavement) this far ahead
const HAZARD_CUE_LEAD := 1.5     # Easy: warning marker this many seconds before it moves
const BALL_LEAD       := 0.8     # the ball rolls out this long before the child runs
const BALL_SPEED      := 4.5
const NEAR_MISS       := 1.5     # stopped closer than this (m) = "Close call"
const FALSE_ALARM_X   := 6.75    # waits right at the kerb edge, never crosses
const FALSE_ALARM_BRAKE := 0.35  # braking longer than this (s) near it = unnecessary stop
const FALSE_ALARM_ZONE := 30.0   # ...within this distance before reaching it

# ============================================================
# TUNING — Main-road traffic (oncoming lane + two-wheelers overtaking on the right)
# ============================================================
const ONCOMING_X      := -3.2
const ONCOMING_COUNT  := 4
const ONCOMING_SPEED  := 11.0
const ONCOMING_AHEAD  := 150.0   # respawn distance ahead of the player
const OVERTAKE_X      := 0.6     # between the player and the centre line (an auto is 1.6 m wide)
const OVERTAKE_EXTRA  := 4.0     # m/s faster than the player
const OVERTAKE_EVERY  := Vector2(9.0, 16.0)   # seconds between overtakers (random)
const OVERTAKE_FLEET  := [3, 5]  # Scooter, AutoRickshaw (TrafficVehicle.FLEET indices)
const CROSSER_STOP    := 3.5     # main-road vehicles stop this far before someone crossing

# ============================================================
# TUNING — Vehicle hazards
# ============================================================
# "lead": a vehicle ahead in the player's lane brakes hard (picking up a passenger),
# waits, then pulls over to the kerb. "pullout": a parked car flashes its indicator and
# pulls out into the player's lane, then drives on as ordinary traffic.
# Only vehicles up to 2.12 m wide (with mirrors) fit at the kerb beside the player's lane
const LEAD_FLEET      := [5, 0, 4]      # AutoRickshaw, Hatchback, Sedan
const PARKED_FLEET    := [0, 4, 5]      # Hatchback, Sedan, AutoRickshaw
const LEAD_SPEED_FRAC := 0.7     # of cruise, so the player closes in
const LEAD_EXTRA      := 8.0     # spawn this much further than its braking distance
const LEAD_STOP_DIST  := 6.0     # brakes to a stop within this many metres
const LEAD_WAIT       := 2.5
const PULL_OVER_TIME  := 2.0
const KERB_CLEAR      := 0.1     # gap between a kerb-side vehicle and the kerb
const PULLOUT_TIME    := 2.6     # seconds to merge from the kerb into the lane
const PULLOUT_SPEED   := 6.0     # m/s while merging (TrafficVehicle.ACCEL gets it there)
const PULLOUT_SETTLE  := 2.0     # seconds after merging without a bump = success
const BLINK_HZ        := 1.25

# ============================================================
# AUDIO (synthesized, see assets/safecrossing3D/v3/audio/README.md)
# ============================================================
const AUD            := "res://assets/safecrossing3D/v3/audio/"
const MUSIC_DB       := -16.0    # background music is turned down under the street sounds
const HONK_EVERY     := Vector2(8.0, 18.0)
const BELL_EVERY     := 0.85
const BALL_HOP       := 0.4      # seconds per ball bounce

# Collision radii
const COLL_X_PED     := 1.4   # ped X distance from the player car centre that triggers a hit
const COLL_Z_PED     := 2.5   # car–ped Z distance triggers hit

# ============================================================
# TUNING — Traffic / Junction
# ============================================================
const TRAFFIC_SPEED  := 12.0
const TRAFFIC_COUNT  := 4      # cars per stream
const TRAFFIC_GAP    := 35.0   # gap between consecutive cars in a stream
const TRAFFIC_LANE   := 3.0    # Z offset of each lane from junction centre
# Derived (hardcoded to avoid const-eval quirks)
const TRAFFIC_X_HALF := 70.0   # = TRAFFIC_COUNT * TRAFFIC_GAP / 2
const TRAFFIC_LOOP   := 140.0  # = TRAFFIC_COUNT * TRAFFIC_GAP
const JUNCTION_HALF  := 7.5    # player is "in" the junction within this Z distance

# ============================================================
# TUNING — Traffic lights
# ============================================================
# Cycle: cross traffic GO → AMBER → all-red → player GO → AMBER → all-red → …
enum Phase { CROSS_GO, CROSS_AMBER, ALL_RED_A, MAIN_GO, MAIN_AMBER, ALL_RED_B }
const PHASE_TIME := [6.0, 2.0, 1.2, 8.0, 2.5, 1.2]   # seconds, indexed by Phase (MAIN_GO set by difficulty)
enum Light { GREEN, AMBER, RED }
const PLAYER_HALF_LEN   := 2.0    # player car bumper distance from its pivot
const PLAYER_HALF_W     := 1.0
const CROSS_STOP_P      := -(6.0 + 1.5)  # cross-traffic stop line, in progress coords (1.5 m before the carriageway)
const QUEUE_GAP         := 2.5    # bumper-to-bumper gap when queuing

# ============================================================
# TUNING — City pool
# ============================================================
const BLD_SPACING    := 40.0
const LIGHT_SPACING  := 25.0
const BLD_POOL_SIZE   := 8
const LIGHT_POOL_SIZE := 14
const BLD_X_R   :=  18.0
const BLD_X_L   := -18.0
const LIGHT_X   :=   6.6      # lamp poles stand just behind the kerb

# ============================================================
# TUNING — Environment
# ============================================================
const SIDEWALK_Y     := Street.KERB_H   # pavement top
const BLD_DEPTH      := 14.0    # X size; front face sits at |x| = BLD_X - BLD_DEPTH/2 = 11 m
const BLD_LENGTH     := 34.0    # Z size; BLD_SPACING leaves a 6 m gap between blocks
const ZEBRA_X_SCALE  := 0.8     # zebra overlay is modelled for a 15 m road; carriageway is 12 m
const PROP_SPACING   := 25.0
const PROP_POOL_SIZE := 12
const TREE_X         := 9.6
const PLANTER_W      := 2.0     # grass bed across X, centred on TREE_X
const PLANTER_LEN    := 8.0
const BENCH_X        := 10.4
const SKYLINE_H      := 90.0
const SKYLINE_DIST   := 420.0
const LAMP_ENERGY    := 2.5
const JUNCTION_CLEAR := 7.5     # city objects hidden this far either side of a junction (side road + pavement);
								# the junction event adds its own corner and side-street blocks

# ============================================================
# SCENE NODES
# ============================================================
@onready var _car_pivot         : Node3D = $CarPivot
@onready var _camera            : Camera3D = $CarPivot/Camera3D
@onready var _road_container    : Node3D = $RoadContainer
@onready var _cx_container      : Node3D = $CrossingContainer
@onready var _ped_container     : Node3D = $PedContainer
@onready var _traffic_container : Node3D = $TrafficContainer
@onready var _city_container    : Node3D = $City

@onready var _lbl_score   : Label   = $UI/HUD/ScoreLabel
@onready var _lbl_timer   : Label   = $UI/HUD/TimerLabel
@onready var _lbl_status  : Label   = $UI/HUD/StatusLabel
@onready var _panel_start : Control = $UI/HUD/StartPanel
@onready var _panel_over  : Control = $UI/HUD/GameOverPanel
@onready var _lbl_over    : Label   = $UI/HUD/GameOverPanel/GameOverLabel
@onready var _btn_menu    : Button  = $UI/HUD/GameOverPanel/MenuButton

# ============================================================
# STATE
# ============================================================
enum State     { WAITING, DRIVING, PEDESTRIAN, JUNCTION, SUCCESS, FAILURE, DONE }
enum EventType { CROSSING, JUNCTION }

var _state           : State     = State.WAITING
var _next_event_type : EventType = EventType.CROSSING

var _car_speed    : float = 0.0
var _car_z        : float = 5.0
var _score        : int   = 0
var _time_left    : float = GAME_DURATION
var _result_timer : float = 0.0

var _next_event_z : float = FIRST_EVENT
var _cur_event_z  : float = 0.0
var _event_active : bool  = false
var _event_tile   : Node3D = null

var _peds         : Array[Node3D] = []
var _traffic_cars : Array[TrafficVehicle] = []
var _road_cars    : Array[TrafficVehicle] = []   # oncoming + overtaking (drive along Z)
var _overtake_t   : float = 0.0

# Difficulty (set in _start_game)
var _difficulty    : String = DEFAULT_DIFFICULTY
var _cruise        : float  = 11.0
var _hazard_chance : float  = 0.8
var _cue_enabled   : bool   = false
var _react_window  : float  = 3.5
var _phase_time    : Array  = PHASE_TIME.duplicate()

# Street hazard (at most one at a time; empty dictionary when none)
var _hz            : Dictionary = {}
var _next_hazard_z : float = FIRST_EVENT + EVENT_GAP * 0.5

# Trial bookkeeping
var _game_t      : float = 0.0
var _targets     : int   = 0
var _successes   : int   = 0
var _failures    : int   = 0
var _rts         : Array[float] = []
var _event_log   : Array = []        # rows for the -events.csv file
var _trial_on    : bool  = false
var _brake_prev  : bool  = false

# Audio
var _streams     : Dictionary = {}
var _engine_snd  : AudioStreamPlayer
var _brake_snd   : AudioStreamPlayer
var _amb_snd     : AudioStreamPlayer
var _honk_t      : float = 6.0
var _music_db    : float = 0.0

var _road_pool    : Array[Node3D] = []
var _tile_front_z : float = 0.0

var _bld_r         : Array[Node3D] = []
var _bld_l         : Array[Node3D] = []
var _light_r       : Array[Node3D] = []
var _light_l       : Array[Node3D] = []
var _bld_front_z   : float = 0.0
var _light_front_z : float = 0.0
var _props         : Array[Node3D] = []
var _prop_front_z  : float = 0.0
var _followers     : Array[Node3D] = []   # sidewalks + skyline: keep a fixed Z offset from the car
var _event_lamps   : Dictionary = {}      # material name -> per-event emissive copy (player-facing signals)
var _cross_lamps   : Dictionary = {}      # same, for the signals facing the cross traffic
var _signals_on    : bool  = false        # a signalled junction is active
var _phase         : int   = Phase.CROSS_GO
var _phase_t       : float = 0.0
var _stop_line_checked : bool = false

# Camera / car feel
var _cam_view      : CamView = CamView.TPP
var _cam_tpp_xf    : Transform3D
var _cam_fpp_xf    : Transform3D
var _player_car    : Node3D = null      # visual model under CarPivot
var _car_base_xf   : Transform3D
var _has_cockpit   : bool = false
var _braking       : bool = false
var _prev_speed    : float = 0.0
var _pitch         : float = 0.0
var _wheels        : Array[Node3D] = []
var _speedo        : Node3D = null
var _speedo_base_xf: Transform3D
var _brake_mats    : Array[StandardMaterial3D] = []
var _view_btn      : Button = null

# ============================================================
# READY
# ============================================================
func _ready() -> void:
	_build_road_pool()
	_build_environment()
	_build_city_pool()
	_build_prop_pool()
	_btn_menu.pressed.connect(_go_menu)
	_car_pivot.position = Vector3(PLAYER_X, 0.0, _car_z)
	_apply_difficulty()
	_spawn_oncoming_initial()
	_setup_audio()
	_setup_player_car()
	_setup_camera_targets()
	_create_view_button()
	_set_view(_saved_view, true)

func _exit_tree() -> void:
	ScAudioManager._music_player.volume_db = _music_db

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and event.keycode == KEY_C:
		_toggle_view()

# ============================================================
# MAIN LOOP
# ============================================================
func _process(delta: float) -> void:
	_update_car_feel(delta)
	_update_camera(delta)
	_update_audio()

	match _state:
		State.WAITING:
			if Input.is_action_just_pressed("ui_select"):
				_start_game()
			return
		State.DONE:
			return

	# Countdown
	_game_t   += delta
	_time_left = maxf(_time_left - delta, 0.0)
	_lbl_timer.text = "Time: %d" % ceili(_time_left)
	if _time_left <= 0.0:
		_end_game()
		return

	# Car always moves — braking slows it, releasing accelerates
	var braking := _brake_pressed()
	if braking and not _brake_prev:
		_on_brake_onset()
	_brake_prev = braking
	_braking = braking
	if braking:
		_car_speed = maxf(_car_speed - BRAKE * delta, 0.0)
	else:
		_car_speed = minf(_car_speed + ACCEL * delta, _cruise)
	_car_z += _car_speed * delta
	_car_pivot.position.z = _car_z

	_recycle_road()
	_recycle_city()
	_update_environment()

	if _signals_on:
		_update_signals(delta)
		_move_traffic(delta)
	_update_hazard(delta)
	_move_road_traffic(delta)
	_check_lane_traffic()
	_log_context()

	# Result pause — car already moved above, just wait then clear
	if _state == State.SUCCESS or _state == State.FAILURE:
		_result_timer -= delta
		if _result_timer <= 0.0:
			_clear_event()
			_state = State.DRIVING
		return

	# Spawn next event when car is close enough
	if not _event_active and _car_z + 60.0 >= _next_event_z:
		if _next_event_type == EventType.CROSSING:
			_spawn_crossing()
		else:
			_spawn_junction()

	# Active event logic
	match _state:
		State.PEDESTRIAN:
			_check_ped_collision()
			_move_peds(delta)
		State.JUNCTION:
			_check_red_light()
			_check_traffic_collision()
			if _state == State.JUNCTION and _car_z > _cur_event_z + JUNCTION_HALF:
				_trigger_result(true)

# ============================================================
# PLAYER CAR + CAMERA (TPP / FPP)
# ============================================================
func _setup_player_car() -> void:
	_player_car = (load(P_PLAYER_CAR) as PackedScene).instantiate()
	_car_pivot.add_child(_player_car)
	_has_cockpit = _player_car.find_child("Interior", true, false) != null
	_car_base_xf = _player_car.transform
	_car_pivot.add_child(Street.contact_shadow(Vector2(2.4, 4.8)))

	for n in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var w := _player_car.find_child(n, true, false) as Node3D
		if w:
			_wheels.append(w)
	_speedo = _player_car.find_child("SpeedoNeedle", true, false) as Node3D
	if _speedo:
		_speedo_base_xf = _speedo.transform
	_collect_brake_materials(_player_car)

# Duplicates every surface material named "BrakeLight" as a per-instance override
# so emission can be toggled without touching the imported resource.
func _collect_brake_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
				if mat and mat.resource_name == "BrakeLight":
					var copy := mat.duplicate() as StandardMaterial3D
					copy.emission_enabled = true
					copy.emission = Color(1.0, 0.1, 0.05)
					copy.emission_energy_multiplier = 0.0
					mi.set_surface_override_material(s, copy)
					_brake_mats.append(copy)
	for c in node.get_children():
		_collect_brake_materials(c)

# Camera targets are local to CarPivot. Only marker POSITIONS are used;
# orientation is computed here so marker axis conventions don't matter.
func _setup_camera_targets() -> void:
	var tpp_pos := CAM_TPP_POS
	var fpp_pos := CAM_FPP_POS
	if _player_car:
		var inv := _car_pivot.global_transform.affine_inverse()
		var m := _player_car.find_child("Cam_TPP", true, false) as Node3D
		if m:
			tpp_pos = inv * m.global_position
		m = _player_car.find_child("Cam_FPP", true, false) as Node3D
		if m and _has_cockpit:
			fpp_pos = inv * m.global_position
	_cam_tpp_xf = Transform3D(Basis(), tpp_pos).looking_at(CAM_TPP_LOOK, Vector3.UP)
	_cam_fpp_xf = Transform3D(Basis(), fpp_pos).looking_at(
		Vector3(fpp_pos.x, CAM_FPP_LOOK_Y, CAM_FPP_LOOK_Z), Vector3.UP)
	_camera.near = 0.05

func _create_view_button() -> void:
	var hud := $UI/HUD as Control
	_view_btn = Button.new()
	_view_btn.focus_mode = Control.FOCUS_NONE   # SPACE (brake) must never press it
	_view_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_view_btn.offset_left   = -400.0
	_view_btn.offset_right  = -24.0
	_view_btn.offset_top    = 24.0
	_view_btn.offset_bottom = 84.0
	_view_btn.add_theme_font_size_override("font_size", 26)
	_view_btn.add_theme_stylebox_override("normal", _btn_menu.get_theme_stylebox("normal"))
	_view_btn.add_theme_stylebox_override("hover", _btn_menu.get_theme_stylebox("hover"))
	_view_btn.add_theme_stylebox_override("pressed", _btn_menu.get_theme_stylebox("hover"))
	_view_btn.pressed.connect(_toggle_view)
	hud.add_child(_view_btn)

func _toggle_view() -> void:
	_set_view(CamView.FPP if _cam_view == CamView.TPP else CamView.TPP)

func _set_view(v: CamView, snap: bool = false) -> void:
	_cam_view   = v
	_saved_view = v
	# Without a cockpit the camera would sit inside an empty shell — hide the car in FPP
	if _player_car and not _has_cockpit:
		_player_car.visible = (v == CamView.TPP)
	if _view_btn:
		_view_btn.text = "View: Behind Car  [C]" if v == CamView.TPP else "View: Driver Seat  [C]"
	if snap:
		_camera.transform = _cam_target_xf()
		_camera.fov       = _cam_target_fov()

func _cam_target_xf() -> Transform3D:
	if _cam_view == CamView.TPP:
		return _cam_tpp_xf
	# In FPP the driver's head dips with the car body
	return _cam_fpp_xf.rotated_local(Vector3.RIGHT, -_pitch)

func _cam_target_fov() -> float:
	var base := CAM_TPP_FOV if _cam_view == CamView.TPP else CAM_FPP_FOV
	return base + CAM_SPEED_FOV * clampf(_car_speed / maxf(_cruise, 1.0), 0.0, 1.0)

func _update_camera(delta: float) -> void:
	var t := 1.0 - exp(-CAM_BLEND_RATE * delta)
	_camera.transform = _camera.transform.interpolate_with(_cam_target_xf(), t)
	_camera.fov       = lerpf(_camera.fov, _cam_target_fov(), t)

# Body pitch, wheel spin, speedometer and brake lights.
func _update_car_feel(delta: float) -> void:
	var accel := (_car_speed - _prev_speed) / maxf(delta, 0.0001)
	_prev_speed = _car_speed

	var target_pitch := 0.0
	if accel < -0.5:
		target_pitch = deg_to_rad(BRAKE_PITCH_DEG) * clampf(-accel / BRAKE, 0.0, 1.0)
	elif accel > 0.5:
		target_pitch = -deg_to_rad(ACCEL_PITCH_DEG) * clampf(accel / ACCEL, 0.0, 1.0)
	_pitch = lerpf(_pitch, target_pitch, 1.0 - exp(-PITCH_RATE * delta))

	if _player_car and is_instance_valid(_player_car):
		# +X rotation tips the nose (+Z) down
		_player_car.transform = _car_base_xf.rotated_local(Vector3.RIGHT, _pitch)
	for w in _wheels:
		w.rotate_object_local(Vector3.RIGHT, _car_speed / WHEEL_RADIUS * delta)
	if _speedo:
		var frac := clampf(_car_speed * 3.6 / SPEEDO_MAX_KMH, 0.0, 1.0)
		_speedo.transform = _speedo_base_xf.rotated_local(Vector3.BACK, -deg_to_rad(SPEEDO_SWEEP_DEG) * frac)
	var glow := BRAKE_LIGHT_ENERGY if _braking else 0.0
	for m in _brake_mats:
		m.emission_energy_multiplier = glow

# ============================================================
# ROAD (code-built segments: asphalt, kerbs, pavements, markings)
# ============================================================
func _build_road_pool() -> void:
	var mesh := Street.road_segment_mesh()
	for i in SEG_COUNT:
		var seg := MeshInstance3D.new()
		seg.mesh = mesh
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_road_container.add_child(seg)
		_road_pool.append(seg)
		_place_segment(seg, Street.SEG_ORIGIN + float(i - 2) * Street.SEG_LEN)
	_tile_front_z = Street.SEG_ORIGIN + float(SEG_COUNT - 3) * Street.SEG_LEN

func _recycle_road() -> void:
	for seg in _road_pool:
		if seg.position.z + Street.SEG_LEN < _car_z - 20.0:
			_tile_front_z += Street.SEG_LEN
			_place_segment(seg, _tile_front_z)

# Junction segments are hidden: the junction event supplies its own surface there.
func _place_segment(seg: Node3D, z0: float) -> void:
	seg.position.z = z0
	seg.visible = not Street.is_junction_segment(z0, FIRST_EVENT + EVENT_GAP, EVENT_GAP * 2.0)

# ============================================================
# CITY POOL
# ============================================================
func _build_city_pool() -> void:
	var lamp_packed : PackedScene = load(P_STREET_LAMP)

	for i in BLD_POOL_SIZE:
		var z : float = float(i) * BLD_SPACING
		var br := Street.make_building(i, BLD_DEPTH, BLD_LENGTH, -1.0)
		br.position = Vector3(BLD_X_R, 0.0, z)
		_city_container.add_child(br)
		_bld_r.append(br)

		var bl := Street.make_building(i + 3, BLD_DEPTH, BLD_LENGTH, 1.0)
		bl.position = Vector3(BLD_X_L, 0.0, z)
		_city_container.add_child(bl)
		_bld_l.append(bl)
		_place_pair(br, bl, z, BLD_LENGTH * 0.5)

	_bld_front_z = float(BLD_POOL_SIZE - 1) * BLD_SPACING

	for i in LIGHT_POOL_SIZE:
		var z : float = float(i) * LIGHT_SPACING
		var lr : Node3D = lamp_packed.instantiate()
		var ll : Node3D = lamp_packed.instantiate()
		# Arm reaches local +X: left lamp as modelled, right lamp mirrored
		lr.scale = Vector3(-1.0, 1.0, 1.0)
		lr.position = Vector3( LIGHT_X, SIDEWALK_Y, z)
		ll.position = Vector3(-LIGHT_X, SIDEWALK_Y, z)
		_city_container.add_child(lr)
		_city_container.add_child(ll)
		_light_r.append(lr)
		_light_l.append(ll)
		_place_pair(lr, ll, z, 1.0)

	_light_front_z = float(LIGHT_POOL_SIZE - 1) * LIGHT_SPACING

func _recycle_city() -> void:
	for i in _bld_r.size():
		if _bld_r[i].position.z < _car_z - BLD_SPACING:
			_bld_front_z += BLD_SPACING
			_place_pair(_bld_r[i], _bld_l[i], _bld_front_z, BLD_LENGTH * 0.5)

	for i in _light_r.size():
		if _light_r[i].position.z < _car_z - LIGHT_SPACING:
			_light_front_z += LIGHT_SPACING
			_place_pair(_light_r[i], _light_l[i], _light_front_z, 1.0)

	for p in _props:
		if p.position.z < _car_z - PROP_SPACING:
			_prop_front_z += PROP_SPACING
			_place_pair(p, null, _prop_front_z, 8.0)

# Moves a left/right pair to z and hides it if it would sit in a junction's side road.
func _place_pair(a: Node3D, b: Node3D, z: float, half_len: float) -> void:
	var vis := not _overlaps_junction(z - half_len, z + half_len)
	a.position.z = z
	a.visible    = vis
	if b:
		b.position.z = z
		b.visible    = vis

# Events alternate CROSSING, JUNCTION from FIRST_EVENT every EVENT_GAP, so junction
# positions are known in advance: FIRST_EVENT + EVENT_GAP * (2m + 1).
func _overlaps_junction(z0: float, z1: float) -> bool:
	var period := EVENT_GAP * 2.0
	var first  := FIRST_EVENT + EVENT_GAP
	var lo := z0 - JUNCTION_CLEAR
	var hi := z1 + JUNCTION_CLEAR
	var m := maxf(ceilf((lo - first) / period), 0.0)
	return first + m * period <= hi

# ============================================================
# STREET PROPS (trees, benches, bus stops)
# ============================================================
func _build_prop_pool() -> void:
	for i in PROP_POOL_SIZE:
		var slot := Node3D.new()
		slot.position.y = SIDEWALK_Y
		# A planter per pavement (grass bed, hedge on the road side) with two trees in it.
		# Tree variants alternate so the two pavements don't mirror each other.
		for side in [1.0, -1.0]:
			var pl := Hazards.make_planter(PLANTER_W, PLANTER_LEN, -side)
			pl.position.x = side * TREE_X
			slot.add_child(pl)
			for k in 2:
				var tree := Street.make_tree(i * 4 + k * 2 + (0 if side > 0.0 else 1))
				var tz := (float(k) - 0.5) * PLANTER_LEN * 0.55
				tree.position = Vector3(side * TREE_X, 0.0, tz)
				slot.add_child(tree)
				var sh := Street.contact_shadow(Vector2(3.4, 3.4))
				sh.position = Vector3(side * TREE_X, 0.0, tz)
				slot.add_child(sh)
		# People standing about (they never step into the road)
		for spot in [[1.0, 9.5], [-1.0, -9.5], [1.0, -10.0]]:
			if randf() < 0.6:
				var person := Hazards.make_idle(randi())
				person.position = Vector3(spot[0] * randf_range(7.2, 8.0), 0.0, spot[1])
				slot.add_child(person)
		# Benches and the bus stop face the road (their seats face local −Z)
		if i % 6 == 0:
			_add_prop(slot, P_BUS_STOP, Vector3(BENCH_X - 0.3, 0.0, 7.0), 90.0)
		elif i % 3 == 1:
			_add_prop(slot, P_BENCH, Vector3(BENCH_X, 0.0, 6.0), 90.0)
		elif i % 3 == 2:
			_add_prop(slot, P_BENCH, Vector3(-BENCH_X, 0.0, -6.0), -90.0)
		_city_container.add_child(slot)
		_props.append(slot)
		_place_pair(slot, null, PROP_SPACING * 0.5 + float(i) * PROP_SPACING, 8.0)
	_prop_front_z = PROP_SPACING * 0.5 + float(PROP_POOL_SIZE - 1) * PROP_SPACING

func _add_prop(parent: Node3D, path: String, pos: Vector3, rot_y_deg: float) -> Node3D:
	var n := _inst(path)
	n.position = pos
	n.rotation_degrees.y = rot_y_deg
	parent.add_child(n)
	return n

func _inst(path: String) -> Node3D:
	return (load(path) as PackedScene).instantiate() as Node3D

# ============================================================
# ENVIRONMENT — sky + distant skyline (follows the car in Z)
# ============================================================
func _build_environment() -> void:
	# Skyline cut-out: front strip plus one each side. Repeats keep its 4:1 aspect.
	var tex : Texture2D = Street.tex("skyline_far.png")
	_add_skyline(tex, 4, Vector3(0.0, 0.0, SKYLINE_DIST), 180.0)
	_add_skyline(tex, 3, Vector3( SKYLINE_DIST * 0.95, 0.0, 150.0), -90.0)
	_add_skyline(tex, 3, Vector3(-SKYLINE_DIST * 0.95, 0.0, 150.0),  90.0)
	_update_environment()

func _add_skyline(tex: Texture2D, repeats: int, offset: Vector3, rot_y_deg: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture   = tex
	mat.transparency     = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode     = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode        = BaseMaterial3D.CULL_DISABLED
	mat.disable_fog      = true
	mat.disable_receive_shadows = true
	mat.uv1_scale        = Vector3(float(repeats), 1.0, 1.0)
	var quad := QuadMesh.new()
	quad.size     = Vector2(SKYLINE_H * 4.0 * float(repeats), SKYLINE_H)
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(offset.x, SKYLINE_H * 0.5 - 2.0, 0.0)
	mi.rotation_degrees.y = rot_y_deg
	mi.set_meta("dz", offset.z)
	_city_container.add_child(mi)
	_followers.append(mi)

func _update_environment() -> void:
	for f in _followers:
		f.position.z = _car_z + float(f.get_meta("dz"))

# ============================================================
# SIGNAL LAMPS
# ============================================================
# Gives every surface whose material is named in `names` a per-event emissive copy.
# Copies are shared through `out`, so both heads of one signal (and both signals of
# one event) switch together.
func _collect_lamp_mats(node: Node, names: Array, out: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
				if mat == null or not (mat.resource_name in names):
					continue
				if not out.has(mat.resource_name):
					var copy := mat.duplicate() as StandardMaterial3D
					copy.emission_enabled = true
					copy.emission = mat.albedo_color
					copy.set_meta("base", mat.albedo_color)
					out[mat.resource_name] = copy
				mi.set_surface_override_material(s, out[mat.resource_name])
	for c in node.get_children():
		_collect_lamp_mats(c, names, out)

func _set_lamp(mat: StandardMaterial3D, on: bool) -> void:
	if mat == null:
		return
	var base : Color = mat.get_meta("base")
	mat.albedo_color = base if on else base.darkened(0.75)
	mat.emission_energy_multiplier = LAMP_ENERGY if on else 0.0

# ============================================================
# CROSSING EVENT
# ============================================================
func _spawn_crossing() -> void:
	_cur_event_z     = _next_event_z
	_next_event_z   += EVENT_GAP
	_next_event_type = EventType.JUNCTION
	_event_active    = true

	_event_tile = _build_crossing_props()
	_event_tile.position = Vector3(0.0, 0.0, _cur_event_z)
	_cx_container.add_child(_event_tile)
	# Pedestrians have the green man while they cross
	_set_lamp(_event_lamps.get("Ped_Walk"), true)
	_set_lamp(_event_lamps.get("Ped_Stop"), false)

	var first_walker := randi() % Street.WALKER_COUNT
	for i in PED_COUNT:
		var ped := Street.make_walker(first_walker + i)
		ped.position = Vector3(PED_SIDE_L, 0.0, _cur_event_z + (float(i) - 1.0) * PED_SPREAD)
		ped.set_meta("done", false)
		_ped_container.add_child(ped)
		_peds.append(ped)

	_state = State.PEDESTRIAN

# Zebra paint, a pedestrian signal and crossing sign on each pavement, and bollards
# at the kerb. Signals and signs face −Z (the approaching car); the stop line is on
# the approach side.
func _build_crossing_props() -> Node3D:
	var root := Node3D.new()
	var zebra := _inst(P_ZEBRA)
	zebra.position.y = 0.002
	zebra.scale.x    = ZEBRA_X_SCALE
	root.add_child(zebra)
	for side in [-1.0, 1.0]:
		var sig := _inst(P_PED_SIGNAL)
		sig.position = Vector3(side * 7.0, SIDEWALK_Y, -2.6)
		root.add_child(sig)
		_collect_lamp_mats(sig, ["Ped_Walk", "Ped_Stop"], _event_lamps)
		var plate := _inst(P_SIGN_CROSSING)
		plate.position = Vector3(side * 7.0, SIDEWALK_Y, -14.0)
		root.add_child(plate)
		for dz in [-3.2, 3.2]:
			var b := _inst(P_BOLLARD)
			b.position = Vector3(side * 6.55, SIDEWALK_Y, dz)
			root.add_child(b)
	return root

func _check_ped_collision() -> void:
	for ped in _peds:
		if ped.get_meta("done"):
			continue
		if abs(ped.position.x - PLAYER_X) < COLL_X_PED and abs(_car_z - ped.position.z) < COLL_Z_PED:
			_trigger_result(false)
			return

func _move_peds(delta: float) -> void:
	var all_done := true
	for ped in _peds:
		if ped.get_meta("done"):
			continue
		all_done = false
		ped.position.x += PED_SPEED * delta
		Street.animate_walker(ped, delta)
		if ped.position.x >= PED_SIDE_R:
			ped.set_meta("done", true)
	if all_done:
		_trigger_result(true)

# ============================================================
# JUNCTION EVENT
# ============================================================
func _spawn_junction() -> void:
	_cur_event_z     = _next_event_z
	_next_event_z   += EVENT_GAP
	_next_event_type = EventType.CROSSING
	_event_active    = true

	_event_tile = _build_junction_props()
	_event_tile.position = Vector3(0.0, 0.0, _cur_event_z)
	_cx_container.add_child(_event_tile)
	# The player arrives ~4–5 s after spawning, so starting on the cross-traffic green
	# means they usually meet a red and have to stop and wait (the therapy goal).
	_signals_on        = true
	_stop_line_checked = false
	_set_phase(Phase.CROSS_GO)
	_phase_t = randf() * 2.0

	_spawn_traffic()
	_state = State.JUNCTION

func _spawn_traffic() -> void:
	for i in TRAFFIC_COUNT:
		for travel in [1.0, -1.0]:
			var index := i if travel > 0.0 else i + TRAFFIC_COUNT
			var vehicle := TrafficVehicle.new(index, travel)
			vehicle.speed = TRAFFIC_SPEED
			vehicle.position = Vector3(travel * (i * TRAFFIC_GAP - TRAFFIC_X_HALF),
					0.0, _cur_event_z - travel * TRAFFIC_LANE)
			var b := vehicle.bounds
			var sh := Street.contact_shadow(Vector2(b.size.x + 0.5, b.size.z + 0.6))
			sh.position = Vector3(b.get_center().x, 0.015, b.get_center().z)
			vehicle.add_child(sh)
			_traffic_container.add_child(vehicle)
			_traffic_cars.append(vehicle)

# Side-road surface across the whole street (the road segment here is hidden and city
# blocks are hidden by _overlaps_junction), and a traffic signal on each near corner.
func _build_junction_props() -> Node3D:
	var root := Node3D.new()
	var surface := MeshInstance3D.new()
	surface.mesh = Street.junction_mesh(_cur_event_z)
	surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(surface)

	# Corner blocks continue the main street wall up to the side road (set 0.3 m back so
	# they never z-fight a pooled block that overlaps them), and blocks line the side road.
	var side_front := Street.SIDE_ROAD_HALF + 2.5   # side-road pavement is 2.5 m wide
	var k := 0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var corner := Street.make_building(11 + k, BLD_DEPTH, 40.0, -sx)
			corner.position = Vector3(sx * (BLD_X_R + 0.3), 0.0, sz * (side_front + 20.0))
			root.add_child(corner)
			for j in 2:
				# Rotated 90°: local -X faces world +Z, so road_dir = sz faces the side road
				var blk := Street.make_building(5 + k * 2 + j, 12.0, 30.0, sz)
				blk.rotation_degrees.y = 90.0
				blk.position = Vector3(sx * (41.5 + 32.0 * j), 0.0, sz * (side_front + 6.0))
				root.add_child(blk)
			k += 1

	# The signal's pole is at local x = -1.735 with the arm reaching +X. The right-hand
	# copy is mirrored (scale.x = -1) so both arms reach over the road.
	const POLE_LOCAL_X := 1.735
	const POLE_X       := 7.0
	for side in [-1.0, 1.0]:
		var sig := _inst(P_TRAFFIC_SIGNAL)
		sig.scale    = Vector3(-side, 1.0, 1.0)
		sig.position = Vector3(side * (POLE_X - POLE_LOCAL_X), SIDEWALK_Y, -(JUNCTION_HALF + 1.2))
		root.add_child(sig)
		_collect_lamp_mats(sig, ["Lamp_Red", "Lamp_Amber", "Lamp_Green"], _event_lamps)

	# One signal per cross stream, on the near-side corner, facing the oncoming
	# vehicles with the arm (mirrored) reaching over their lane. Stream +X uses lane
	# z = -TRAFFIC_LANE and approaches from -X; stream -X is the mirror image.
	for travel in [1.0, -1.0]:
		var sig := _inst(P_TRAFFIC_SIGNAL)
		sig.rotation_degrees.y = 90.0 * travel           # face toward -travel·X
		sig.scale = Vector3(-1.0, 1.0, 1.0)              # arm toward the lane
		var pole := Vector3(-travel * 7.2, SIDEWALK_Y, -travel * (Street.SIDE_ROAD_HALF + 1.2))
		sig.position = pole + Vector3(0.0, 0.0, travel * POLE_LOCAL_X)
		root.add_child(sig)
		_collect_lamp_mats(sig, ["Lamp_Red", "Lamp_Amber", "Lamp_Green"], _cross_lamps)
	return root

# ============================================================
# TRAFFIC LIGHTS
# ============================================================
func _set_phase(p: int) -> void:
	_phase   = p
	_phase_t = 0.0
	_show_lights(_event_lamps, _player_light())
	_show_lights(_cross_lamps, _cross_light())

func _update_signals(delta: float) -> void:
	_phase_t += delta
	if _phase_t >= _phase_time[_phase]:
		_set_phase((_phase + 1) % _phase_time.size())

func _player_light() -> Light:
	match _phase:
		Phase.MAIN_GO:    return Light.GREEN
		Phase.MAIN_AMBER: return Light.AMBER
	return Light.RED

func _cross_light() -> Light:
	match _phase:
		Phase.CROSS_GO:    return Light.GREEN
		Phase.CROSS_AMBER: return Light.AMBER
	return Light.RED

func _show_lights(lamps: Dictionary, light: Light) -> void:
	_set_lamp(lamps.get("Lamp_Green"), light == Light.GREEN)
	_set_lamp(lamps.get("Lamp_Amber"), light == Light.AMBER)
	_set_lamp(lamps.get("Lamp_Red"),   light == Light.RED)

# The player must not cross the stop line (painted just before the side road) on red.
# Amber is forgiven: at 12 m/s the car often cannot stop in time.
func _check_red_light() -> void:
	if _stop_line_checked:
		return
	var stop_z := _cur_event_z - Street.SIDE_ROAD_HALF - 0.3
	if _car_z + PLAYER_HALF_LEN < stop_z:
		return
	_stop_line_checked = true
	if _player_light() == Light.RED:
		_trigger_result(false, false)
		_lbl_status.text = "Red Light! Stop and wait for green"

# ============================================================
# TRAFFIC MOVEMENT (signals, queues, yielding)
# ============================================================
# Each vehicle drives at TRAFFIC_SPEED but limits its speed so it can stop within the
# nearest of: its stop line (red, or amber when it can stop comfortably), the rear of
# the vehicle ahead in its lane, and the player's car if that is blocking its lane.
func _move_traffic(delta: float) -> void:
	var light := _cross_light()
	for car in _traffic_cars:
		var gap := INF
		var front := car.front()

		# Stop line (only while the vehicle has not yet crossed it)
		if front <= CROSS_STOP_P + 0.3:
			var to_line := CROSS_STOP_P - front
			if light == Light.RED:
				gap = minf(gap, to_line)
			elif light == Light.AMBER:
				var need := car.speed * car.speed / (2.0 * TrafficVehicle.DECEL)
				if to_line > need * 0.8:
					gap = minf(gap, to_line)

		# Vehicle ahead in the same stream
		var p := car.progress()
		for other in _traffic_cars:
			if other == car or other.direction != car.direction:
				continue
			if other.progress() > p:
				gap = minf(gap, other.rear() - front - QUEUE_GAP)

		# Yield to the player's car and to main-road vehicles in (or entering) this lane.
		# Occupants are Vector4(x, z, half_width, half_length).
		var lane_z := car.position.z
		var lane_half := car.bounds.size.x * 0.5
		for occ in _main_road_occupants():
			if absf(occ.y - lane_z) < occ.w + lane_half + 0.5:
				var edge : float = car.direction * occ.x - occ.z - 0.8
				if front < edge:
					gap = minf(gap, edge - front - 0.5)

		car.drive(delta, TRAFFIC_SPEED, gap)

		# Seamless loop — subtract/add one full period when exiting
		if car.direction > 0.0 and car.position.x > TRAFFIC_X_HALF:
			car.position.x -= TRAFFIC_LOOP
		elif car.direction < 0.0 and car.position.x < -TRAFFIC_X_HALF:
			car.position.x += TRAFFIC_LOOP

func _check_traffic_collision() -> void:
	if abs(_car_z - _cur_event_z) > JUNCTION_HALF:
		return   # player not yet inside the junction tile
	for car in _traffic_cars:
		if car.overlaps_player(_car_z, PLAYER_X):
			_trigger_result(false)
			return

# ============================================================
# SHARED RESULT / CLEAR
# ============================================================
## crash: false for a red-light failure (nothing was hit).
func _trigger_result(success: bool, crash := true) -> void:
	if _state == State.SUCCESS or _state == State.FAILURE:
		return
	if not success and crash:
		_play_crash()
	var event := "crossing" if _state == State.PEDESTRIAN else "junction"
	if success:
		_show_status("Safe!" if event == "crossing" else "Junction Clear!", true)
		_state = State.SUCCESS
	else:
		_show_status("Watch Out!" if event == "crossing" else "Collision!", false)
		_state = State.FAILURE
	_count_result(success, event)
	_result_timer = RESULT_PAUSE
	# Crossing finished: pedestrian signal back to the red man
	_set_lamp(_event_lamps.get("Ped_Walk"), false)
	_set_lamp(_event_lamps.get("Ped_Stop"), true)

## Every crossing, junction and street hazard is one target.
func _count_result(success: bool, event: String, rt := -1.0, min_gap := INF) -> void:
	_targets += 1
	if success:
		_successes += 1
		_score     += 1
		_lbl_score.text = "Score: %d" % _score
		ScAudioManager.play_cg_success()
	else:
		_failures += 1
		ScAudioManager.play_cg_miss()
	if rt > 0.0:
		_rts.append(rt)
	_event_log.append(["%.2f" % _game_t, event, "success" if success else "fail",
		"%.3f" % rt if rt >= 0.0 else "", "%.2f" % min_gap if min_gap < INF else "", _difficulty])

var _status_t : float = 0.0

func _show_status(text: String, good: bool) -> void:
	_lbl_status.text     = text
	_lbl_status.modulate = Color(0.3, 1.0, 0.4) if good else Color(1.0, 0.25, 0.25)
	_status_t            = RESULT_PAUSE

func _clear_event() -> void:
	for ped in _peds:
		ped.queue_free()
	_peds.clear()
	for car in _traffic_cars:
		car.queue_free()
	_traffic_cars.clear()
	if is_instance_valid(_event_tile):
		_event_tile.queue_free()
		_event_tile = null
	_event_lamps         = {}
	_cross_lamps         = {}
	_signals_on          = false
	_event_active        = false
	_lbl_status.text     = ""
	_lbl_status.modulate = Color.WHITE

# ============================================================
# STREET HAZARDS (jaywalker, child + ball, cow, dog, false alarm)
# ============================================================
# One hazard may sit midway between two main events. It waits on the pavement until
# the car is close enough, then crosses so that it reaches the middle of the player's
# lane just as an unbraked car would: the player has `_react_window` seconds (from the
# assessment) between the first movement and the collision point.
func _update_hazard(delta: float) -> void:
	_maybe_spawn_hazard()
	if _status_t > 0.0:
		_status_t -= delta
		if _status_t <= 0.0 and _state != State.SUCCESS and _state != State.FAILURE:
			_lbl_status.text = ""
	if _hz.is_empty():
		return

	var h := _hz
	var node : Node3D = h.node
	var front := _car_z + PLAYER_HALF_LEN
	var d : float = h.z - front                       # car front bumper to the hazard
	var v_eff := maxf(_car_speed, _cruise * 0.5)

	if h.kind == "false_alarm":
		_update_false_alarm(h, d, delta)
	elif h.kind == "lead":
		_update_lead(h, delta)
	elif h.kind == "pullout":
		_update_pullout(h, delta)
	else:
		if h.phase == "wait":
			var trigger : float = v_eff * h.t_in
			if h.cue and d <= trigger + v_eff * HAZARD_CUE_LEAD:
				h.cue.visible = true
			if d <= trigger:
				_start_hazard(h)
		elif h.phase == "move":
			if h.delay > 0.0:
				h.delay -= delta
			else:
				h.x += h.dir * h.speed * delta
				Hazards.animate(node, delta)
				_hazard_sounds(h, delta)
			node.position.x = h.x
			node.position.y = SIDEWALK_Y if absf(h.x) > Street.PAVE_INNER else 0.0
			if not h.resolved:
				_check_hazard(h)
		if h.ball and absf(h.ball.position.x) < 10.5:
			_move_ball(h, delta)
		if h.cue and h.cue.visible:
			h.cue.position.y = h.cue_y + 0.12 * sin(_game_t * 6.0)
			if h.phase == "move" and absf(h.x) < Street.CARRIAGE_HALF:
				h.cue.visible = false

	# Gone behind the car: tidy up (never left unresolved)
	if _car_z - 25.0 > h.z:
		if not h.resolved:
			_resolve_hazard(h, true, "Safe!")
		_clear_hazard()

func _maybe_spawn_hazard() -> void:
	if _car_z + HAZARD_LOOKAHEAD < _next_hazard_z:
		return
	if not _hz.is_empty():
		# Previous hazard still around: skip this slot rather than spawning it late
		if _car_z + 40.0 > _next_hazard_z:
			_next_hazard_z += EVENT_GAP
		return
	var z := _next_hazard_z
	_next_hazard_z += EVENT_GAP
	if randf() < _hazard_chance:
		_spawn_hazard(HAZARD_KINDS[randi() % HAZARD_KINDS.size()], z)

func _spawn_hazard(kind: String, z: float) -> void:
	if kind == "lead" or kind == "pullout":
		_spawn_vehicle_hazard(kind, z)
		return
	var h := {"kind": kind, "z": z, "phase": "wait", "resolved": false, "rt": -1.0,
		"t0": 0.0, "delay": 0.0, "min_gap": INF, "brake_t": 0.0,
		"ball": null, "cue": null, "cue_y": 0.0}
	var node : Node3D
	if kind == "false_alarm":
		# Waits at the kerb edge on the player's side, looking at the road
		h.x = FALSE_ALARM_X
		h.dir = -1.0
		h.speed = 0.0
		h.half_w = 0.3
		h.half_d = 0.3
		node = Hazards.make_idle(randi())
	else:
		var spec : Dictionary = Hazards.KINDS[kind]
		# Child and cow step out from the player's own kerb (+X): sudden and close.
		# Walker and dog come from the far side, crossing the oncoming lane first.
		var from_kerb := kind == "child" or kind == "cow"
		h.dir = -1.0 if from_kerb else 1.0
		match kind:
			"child":  h.x = 8.4
			"cow":    h.x = 8.0
			"walker": h.x = -7.0
			_:        h.x = -7.5
		h.half_w = spec["half_w"]
		h.half_d = spec["half_d"]
		var dist_in := absf(PLAYER_X - float(h.x))
		var lead := BALL_LEAD if kind == "child" else 0.0
		var nominal : float = spec["speed"]
		h.speed = clampf(dist_in / maxf(_react_window - lead, 0.6), nominal * 0.6, nominal * 1.4)
		h.t_in  = lead + dist_in / float(h.speed)
		node = Hazards.make_crosser(kind, h.dir)
		if _cue_enabled:
			var cue := Label3D.new()
			cue.text = "!"
			cue.font_size = 220
			cue.outline_size = 36
			cue.modulate = Color(1.0, 0.85, 0.1)
			cue.outline_modulate = Color(0.25, 0.1, 0.0)
			cue.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			cue.no_depth_test = true
			cue.pixel_size = 0.004
			h.cue_y = 2.6 if kind == "cow" else 2.3
			cue.position.y = h.cue_y
			cue.visible = false
			node.add_child(cue)
			h.cue = cue
	node.position = Vector3(h.x, SIDEWALK_Y, z)
	_ped_container.add_child(node)
	h.node = node
	_hz = h

func _start_hazard(h: Dictionary) -> void:
	h.phase = "move"
	_begin_rt(h)
	match h.kind:
		"dog":
			_sfx3d("dog_bark.wav", h.node, 2.0, randf_range(0.95, 1.08))
			h.bark_t = 0.9
		"cow":
			_sfx3d("cow_moo.wav", h.node, 0.0, randf_range(0.95, 1.05))
			h.bell_t = 0.3
	if h.kind == "child":
		h.delay = BALL_LEAD
		var ball := Hazards.make_ball()
		ball.position = Vector3(h.x + 0.6 * h.dir, SIDEWALK_Y, h.z + 0.4)
		_ped_container.add_child(ball)
		h.ball = ball
		h.ball_t = 0.0
		h.hops = 0

## The ball rolls out ahead of the child, bouncing lower each time (thump per landing).
func _move_ball(h: Dictionary, delta: float) -> void:
	var ball : Node3D = h.ball
	h.ball_t += delta
	ball.position.x += h.dir * BALL_SPEED * delta
	var base := SIDEWALK_Y if absf(ball.position.x) > Street.PAVE_INNER else 0.0
	var t : float = h.ball_t
	ball.position.y = base + 0.45 * absf(sin(PI * t / BALL_HOP)) * exp(-t * 0.9)
	var hop := int(t / BALL_HOP)
	if hop > h.hops:
		h.hops = hop
		if hop < 6:
			_sfx3d("ball_bounce.wav", ball, -2.0 - 3.0 * hop)

## Extra sounds while a hazard crosses: a second bark, the cow's bell on each stride.
func _hazard_sounds(h: Dictionary, delta: float) -> void:
	if h.kind == "dog" and h.bark_t > 0.0:
		h.bark_t -= delta
		if h.bark_t <= 0.0:
			_sfx3d("dog_bark.wav", h.node, 0.0, randf_range(1.0, 1.1))
	elif h.kind == "cow":
		h.bell_t -= delta
		if h.bell_t <= 0.0:
			h.bell_t = BELL_EVERY
			_sfx3d("cow_bell.wav", h.node, -8.0, randf_range(0.97, 1.03))

func _begin_rt(h: Dictionary) -> void:
	h.rt_live = true
	h.t0      = _game_t
	if _braking:
		h.rt = 0.0          # already braking: anticipated, no reaction time to measure

## Collision, closest approach and success for a moving hazard.
func _check_hazard(h: Dictionary) -> void:
	var in_lane : bool = absf(h.x - PLAYER_X) < h.half_w + PLAYER_HALF_W
	var gap : float = (h.z - h.half_d) - (_car_z + PLAYER_HALF_LEN)
	var behind : bool = _car_z - PLAYER_HALF_LEN > h.z + h.half_d
	if in_lane and not behind and gap < 0.0:
		_car_speed = 0.0
		h.node.visible = false
		_play_crash()
		_resolve_hazard(h, false, "Collision! Watch the road")
		return
	if in_lane and gap >= 0.0:
		h.min_gap = minf(h.min_gap, gap)
	var cleared : bool = (h.x + h.half_w < PLAYER_X - PLAYER_HALF_W - 0.2) if h.dir < 0.0 \
		else (h.x - h.half_w > PLAYER_X + PLAYER_HALF_W + 0.2)
	if cleared or behind:
		var msg := "Close call!" if h.min_gap < NEAR_MISS else "Well stopped!"
		if h.min_gap == INF:
			msg = "Safe!"
		_resolve_hazard(h, true, msg)

## Go / no-go: someone waits at the kerb but does not cross. Braking near them for more
## than FALSE_ALARM_BRAKE seconds counts as an unnecessary stop.
func _update_false_alarm(h: Dictionary, d: float, delta: float) -> void:
	if h.resolved:
		return
	if d <= FALSE_ALARM_ZONE and _braking:
		h.brake_t += delta
	if d < -PLAYER_HALF_LEN * 2.0:
		if h.brake_t > FALSE_ALARM_BRAKE:
			_resolve_hazard(h, false, "No need to stop - they were waiting")
		else:
			_resolve_hazard(h, true, "Good - they were only waiting")

func _resolve_hazard(h: Dictionary, success: bool, msg: String) -> void:
	h.resolved = true
	if h.get("cue"):
		h.cue.visible = false
	if is_instance_valid(h.node) and h.node.has_meta("hazard"):
		h.node.remove_meta("hazard")      # now ordinary traffic (rear-end rule applies)
	_show_status(msg, success)
	_count_result(success, h.kind, h.rt, h.min_gap)

## First press of the brake after a hazard starts moving = reaction time.
func _on_brake_onset() -> void:
	if _car_speed > 6.0:
		_brake_snd.volume_db = -16.0 + 8.0 * clampf(_car_speed / maxf(_cruise, 1.0), 0.0, 1.0)
		_brake_snd.play()
	if _hz.is_empty() or not _hz.get("rt_live", false) or _hz.resolved or _hz.rt >= 0.0:
		return
	_hz.rt = _game_t - float(_hz.t0)

func _clear_hazard() -> void:
	if _hz.is_empty():
		return
	if _hz.has("owned"):
		# Vehicle hazard: free what it still owns (a merged car now belongs to traffic)
		for v in _hz.owned:
			if is_instance_valid(v) and not _road_cars.has(v):
				v.queue_free()
	elif is_instance_valid(_hz.node):
		_hz.node.queue_free()
	if _hz.get("ball") and is_instance_valid(_hz.ball):
		_hz.ball.queue_free()
	_hz = {}

# ============================================================
# VEHICLE HAZARDS (vehicle ahead brakes / parked car pulls out)
# ============================================================
func _spawn_vehicle_hazard(kind: String, z: float) -> void:
	var h := {"kind": kind, "z": z, "slot": z, "resolved": false, "rt": -1.0,
		"rt_live": false, "t0": 0.0, "min_gap": INF, "timer": 0.0, "owned": [], "dir": 1.0}
	var v : TrafficVehicle
	if kind == "lead":
		h.phase = "approach"
		v = _make_vehicle(LEAD_FLEET[randi() % LEAD_FLEET.size()], 1.0, PLAYER_X, 0.0)
		v.position.x -= v.bounds.get_center().x
		# Brakes once the gap to the player is what an unbraked car closes in the
		# reaction window; it spawns a little further out than that.
		h.gap = maxf(8.0, maxf(_car_speed, _cruise * 0.7) * _react_window - LEAD_STOP_DIST)
		v.position.z = _car_z + PLAYER_HALF_LEN + h.gap + LEAD_EXTRA - v.bounds.position.z
		v.speed = _cruise * LEAD_SPEED_FRAC
	else:
		h.phase = "parked"
		v = _make_vehicle(PARKED_FLEET[randi() % PARKED_FLEET.size()], 1.0, 0.0, 0.0)
		v.position = Vector3(_kerb_x(v), 0.0, z - v.bounds.get_center().z)
		# Another parked car behind it, so it isn't obvious which one will move
		var other := _make_vehicle(PARKED_FLEET[randi() % PARKED_FLEET.size()], 1.0, 0.0, 0.0)
		other.position = Vector3(_kerb_x(other), 0.0,
			v.position.z + v.bounds.position.z - 2.5 - other.bounds.end.z)
		h.owned.append(other)
		_add_indicators(v, h)
	v.set_meta("hazard", true)
	h.owned.append(v)
	h.node = v
	h.x = v.position.x
	_hz = h

## Pivot X that puts a vehicle's kerb-side edge KERB_CLEAR from the kerb.
func _kerb_x(v: TrafficVehicle) -> float:
	return Street.CARRIAGE_HALF - KERB_CLEAR - v.bounds.size.x * 0.5 - v.bounds.get_center().x

## Two amber blinkers on the road side (-X) of a vehicle facing +Z, plus the relay tick.
func _add_indicators(v: TrafficVehicle, h: Dictionary) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.55, 0.05)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.5, 0.0)
	# Side repeater near the front, and a rear lamp on the back corner (seen by the player)
	var b := v.bounds
	var lamps := [[Vector3(0.08, 0.14, 0.32), Vector3(b.position.x + 0.2, 0.75, b.end.z - 0.5)],
		[Vector3(0.34, 0.16, 0.08), Vector3(b.position.x + 0.42, 0.9, b.position.z + 0.02)]]
	for spec in lamps:
		var lamp := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = spec[0]
		box.material = mat
		lamp.mesh = box
		lamp.position = spec[1]
		v.add_child(lamp)
	h.ind_mat = mat
	h.ind_snd = _sfx3d("indicator_loop.wav", v, -4.0, 1.0, true)

func _blink(h: Dictionary, on: bool) -> void:
	var lit := on and fmod(_game_t * BLINK_HZ, 1.0) < 0.5
	h.ind_mat.emission_energy_multiplier = 4.0 if lit else 0.0
	h.ind_mat.albedo_color = Color(1.0, 0.55, 0.05) if lit else Color(0.45, 0.25, 0.05)

func _update_lead(h: Dictionary, delta: float) -> void:
	if not is_instance_valid(h.node):
		return
	var v : TrafficVehicle = h.node
	var rear := v.position.z + v.bounds.position.z
	match h.phase:
		"approach":
			v.drive(delta, _cruise * LEAD_SPEED_FRAC, INF)
			if rear - (_car_z + PLAYER_HALF_LEN) <= h.gap or v.front() >= h.slot + 15.0:
				h.phase  = "brake"
				h.stop_p = v.front() + LEAD_STOP_DIST
				_begin_rt(h)
				_sfx3d("brake_squeal.wav", v, -2.0, 0.9)
		"brake":
			v.drive(delta, _cruise, h.stop_p - v.front())
			if v.speed <= 0.01:
				h.phase = "wait"
				h.timer = LEAD_WAIT
		"wait":
			v.drive(delta, 0.0, 0.0)          # stays stopped, brake lights on
			h.timer -= delta
			if h.timer <= 0.0:
				h.phase  = "pull"
				h.timer  = 0.0
				h.from_x = v.position.x
		"pull":
			h.timer += delta
			var u := clampf(h.timer / PULL_OVER_TIME, 0.0, 1.0)
			v.position.x = lerpf(h.from_x, _kerb_x(v), smoothstep(0.0, 1.0, u))
			v.advance(1.5 * delta)
			if u >= 1.0:
				h.phase = "parked"
		"parked":
			v.drive(delta, 0.0, 0.0)
	h.x = v.position.x
	h.z = v.position.z
	if not h.resolved:
		_check_vehicle_hazard(h, v)

func _update_pullout(h: Dictionary, delta: float) -> void:
	if not is_instance_valid(h.node):
		return          # merged and later recycled by the traffic logic
	var v : TrafficVehicle = h.node
	match h.phase:
		"parked":
			_blink(h, true)
			# Pulls out so that an unbraked player would reach its rear just about when
			# the reaction window runs out.
			var d := v.position.z + v.bounds.position.z - (_car_z + PLAYER_HALF_LEN)
			var t := _react_window
			var moved := 1.5 * t * t if t <= 2.0 else 6.0 + PULLOUT_SPEED * (t - 2.0)
			if d <= maxf(8.0, maxf(_car_speed, _cruise * 0.5) * t - moved):
				h.phase  = "merge"
				h.timer  = 0.0
				h.from_x = v.position.x
				_begin_rt(h)
		"merge":
			_blink(h, true)
			h.timer += delta
			var u := clampf(h.timer / PULLOUT_TIME, 0.0, 1.0)
			v.position.x = lerpf(h.from_x, PLAYER_X - v.bounds.get_center().x, smoothstep(0.0, 1.0, u))
			v.drive(delta, PULLOUT_SPEED, INF)
			if u >= 1.0:
				h.phase = "drive"
				h.timer = 0.0
				_blink(h, false)
				if is_instance_valid(h.ind_snd):
					h.ind_snd.queue_free()
				h.owned.erase(v)                  # traffic logic drives it from now on
				_add_road_car(v, PLAYER_X, PULLOUT_SPEED)
		"drive":
			h.timer += delta
			if h.timer > 1.0:
				v.set_meta("max", _cruise + 1.0)   # then pulls away
	h.x = v.position.x
	if not h.resolved:
		_check_vehicle_hazard(h, v)

## Rear-end check and success for a vehicle hazard.
func _check_vehicle_hazard(h: Dictionary, v: TrafficVehicle) -> void:
	var b := v.bounds
	var in_lane := absf(v.position.x + b.get_center().x - PLAYER_X) < b.size.x * 0.5 + PLAYER_HALF_W - 0.05
	var rear  := v.position.z + b.position.z
	var front := v.position.z + b.end.z
	var p_front := _car_z + PLAYER_HALF_LEN
	var p_rear  := _car_z - PLAYER_HALF_LEN
	if in_lane and p_front > rear and p_rear < front:
		_car_speed = 0.0
		v.set_meta("hit", true)
		_play_crash()
		_resolve_hazard(h, false, "Too close! Keep a safe distance")
		return
	if in_lane and p_front <= rear and h.rt_live:
		h.min_gap = minf(h.min_gap, rear - p_front)
	var ok := false
	if h.kind == "lead":
		ok = not in_lane and (h.phase == "pull" or h.phase == "parked")
	else:
		ok = h.phase == "drive" and h.timer >= PULLOUT_SETTLE
	if ok:
		var msg := "Close call!" if h.min_gap < NEAR_MISS else \
			("Well stopped!" if h.kind == "lead" else "Gave way well!")
		_resolve_hazard(h, true, msg)

## Ordinary traffic in the player's lane (e.g. a car that pulled out earlier): driving
## into its back is a failure.
func _check_lane_traffic() -> void:
	var p_front := _car_z + PLAYER_HALF_LEN
	var p_rear  := _car_z - PLAYER_HALF_LEN
	for car in _road_cars:
		if car.has_meta("hit") or car.has_meta("hazard") \
				or absf(float(car.get_meta("lane")) - PLAYER_X) > 0.5:
			continue
		if p_front > car.position.z + car.bounds.position.z and p_rear < car.position.z + car.bounds.end.z:
			car.set_meta("hit", true)
			_car_speed = 0.0
			_play_crash()
			_show_status("Too close! Keep a safe distance", false)
			_count_result(false, "rear_end")

# ============================================================
# AUDIO
# ============================================================
func _stream(file: String, loop := false) -> AudioStream:
	var key := file + ("#loop" if loop else "")
	if not _streams.has(key):
		var s := load(AUD + file) as AudioStreamWAV
		if loop:
			s = s.duplicate() as AudioStreamWAV
			s.loop_mode  = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end   = int(round(s.get_length() * s.mix_rate))
		_streams[key] = s
	return _streams[key]

func _player2d(file: String, db: float, loop := false) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream    = _stream(file, loop)
	p.volume_db = db
	add_child(p)
	return p

## Positional one-shot (or loop) attached to `at`; freed with it or when it finishes.
func _sfx3d(file: String, at: Node3D, db := 0.0, pitch := 1.0, loop := false) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream       = _stream(file, loop)
	p.volume_db    = db
	p.pitch_scale  = pitch
	p.unit_size    = 10.0
	p.max_distance = 160.0
	at.add_child(p)
	p.play()
	if not loop:
		p.finished.connect(p.queue_free)
	return p

func _setup_audio() -> void:
	_amb_snd    = _player2d("ambience_loop.wav", -14.0, true)
	_engine_snd = _player2d("engine_loop.wav", -18.0, true)
	_brake_snd  = _player2d("brake_squeal.wav", -12.0)
	_amb_snd.play()
	_engine_snd.play()
	_music_db = ScAudioManager._music_player.volume_db

## Engine pitch and loudness follow the car's speed; the squeal stops with the brake.
func _update_audio() -> void:
	if _state == State.DONE:
		return
	var f := clampf(_car_speed / maxf(_cruise, 1.0), 0.0, 1.0)
	_engine_snd.pitch_scale = 0.7 + 0.8 * f
	_engine_snd.volume_db   = -18.0 + 7.0 * f + (2.0 if not _braking and f < 0.95 and _state != State.WAITING else 0.0)
	if _brake_snd.playing and (not _braking or _car_speed < 0.5):
		_brake_snd.stop()

func _honk(v: TrafficVehicle) -> void:
	if not is_instance_valid(v):
		return
	match int(v.get_meta("fleet", 0)):
		3: _sfx3d("horn_scooter.wav", v, 0.0, randf_range(0.95, 1.05))
		5: _sfx3d("horn_auto.wav", v, 0.0, randf_range(0.95, 1.05))
		1: _sfx3d("horn_car.wav", v, 2.0, 0.75)                    # bus: deeper
		_: _sfx3d("horn_car.wav", v, 0.0, randf_range(0.92, 1.08))

func _play_crash() -> void:
	var p := _player2d("crash.wav", -6.0)
	p.finished.connect(p.queue_free)
	p.play()

# ============================================================
# MAIN-ROAD TRAFFIC (oncoming lane + overtaking two-wheelers)
# ============================================================
## A vehicle that drives along the main road, with its contact shadow.
func _make_vehicle(index: int, dir: float, x: float, z: float) -> TrafficVehicle:
	var v := TrafficVehicle.new(index, dir, true)
	v.position = Vector3(x, 0.0, z)
	v.set_meta("fleet", index % TrafficVehicle.FLEET.size())
	var b := v.bounds
	var sh := Street.contact_shadow(Vector2(b.size.x + 0.5, b.size.z + 0.6))
	sh.position = Vector3(b.get_center().x, 0.015, b.get_center().z)
	v.add_child(sh)
	_traffic_container.add_child(v)
	return v

## Hands a vehicle to the main-road traffic logic (gaps, signals, crossers, recycling).
func _add_road_car(v: TrafficVehicle, lane_x: float, max_speed: float) -> void:
	v.set_meta("lane", lane_x)
	v.set_meta("max", max_speed)
	_road_cars.append(v)

func _spawn_road_car(index: int, dir: float, lane_x: float, z: float, speed: float,
		max_speed: float) -> TrafficVehicle:
	var v := _make_vehicle(index, dir, lane_x, z)
	v.speed = speed
	_add_road_car(v, lane_x, max_speed)
	return v

func _spawn_oncoming_initial() -> void:
	var step := (ONCOMING_AHEAD - 30.0) / float(ONCOMING_COUNT)
	for i in ONCOMING_COUNT:
		_spawn_road_car(randi(), -1.0, ONCOMING_X, _car_z + 30.0 + step * (i + randf() * 0.5),
			ONCOMING_SPEED, ONCOMING_SPEED)

func _move_road_traffic(delta: float) -> void:
	var crossers := _crossers()
	for car in _road_cars.duplicate():
		car.drive(delta, float(car.get_meta("max")), _road_gap(car, crossers))
		if car.direction < 0.0:
			if car.position.z < _car_z - 30.0:
				var far := _car_z + ONCOMING_AHEAD
				for o in _road_cars:
					if o != car and o.direction < 0.0:
						far = maxf(far, o.position.z + 25.0)
				_remove_road_car(car)
				_spawn_road_car(randi(), -1.0, ONCOMING_X, far + randf() * 20.0,
					ONCOMING_SPEED, ONCOMING_SPEED)
		elif car.position.z > _car_z + 90.0 or car.position.z < _car_z - 60.0:
			_remove_road_car(car)

	_overtake_t -= delta
	if _overtake_t <= 0.0:
		_overtake_t = randf_range(OVERTAKE_EVERY.x, OVERTAKE_EVERY.y)
		var n := 0
		for car in _road_cars:
			if car.direction > 0.0:
				n += 1
		if _car_speed > 4.0 and n < 2:
			var ot := _spawn_road_car(OVERTAKE_FLEET[randi() % OVERTAKE_FLEET.size()], 1.0,
				OVERTAKE_X, _car_z - 25.0, _car_speed + OVERTAKE_EXTRA, _cruise + OVERTAKE_EXTRA)
			_honk(ot)          # a toot while overtaking, as on Indian roads

	# Now and then a vehicle nearby sounds its horn
	_honk_t -= delta
	if _honk_t <= 0.0:
		_honk_t = randf_range(HONK_EVERY.x, HONK_EVERY.y)
		var near : Array[TrafficVehicle] = []
		for car in _road_cars + _traffic_cars:
			if absf(car.position.z - _car_z) < 60.0:
				near.append(car)
		if not near.is_empty():
			_honk(near[randi() % near.size()])

func _remove_road_car(car: TrafficVehicle) -> void:
	_road_cars.erase(car)
	car.queue_free()

## Distance a main-road vehicle may still drive: the vehicle ahead in its lane, the
## stop line while the player's signal is red (or amber and it can stop), and anyone
## crossing the carriageway ahead of it.
func _road_gap(car: TrafficVehicle, crossers: Array[Vector2]) -> float:
	var gap   := INF
	var front := car.front()
	var p     := car.progress()
	var lane  : float = car.get_meta("lane")
	for o in _road_cars:
		if o == car or o.direction != car.direction or absf(float(o.get_meta("lane")) - lane) > 0.5:
			continue
		if o.progress() > p:
			gap = minf(gap, o.rear() - front - QUEUE_GAP)
	if _signals_on:
		var stop_p := car.direction * (_cur_event_z - car.direction * (Street.SIDE_ROAD_HALF + 0.3))
		if front <= stop_p + 0.3:
			var to_line := stop_p - front
			var light := _player_light()
			if light == Light.RED:
				gap = minf(gap, to_line)
			elif light == Light.AMBER:
				var need := car.speed * car.speed / (2.0 * TrafficVehicle.DECEL)
				if to_line > need * 0.8:
					gap = minf(gap, to_line)
	for c in crossers:
		var cp := car.direction * c.y
		if cp > front - 0.5 and cp - front < 40.0:
			gap = minf(gap, cp - front - CROSSER_STOP)
	return gap

## People and animals currently on the carriageway, as Vector2(x, z).
func _crossers() -> Array[Vector2]:
	var out : Array[Vector2] = []
	for ped in _peds:
		if not ped.get_meta("done") and absf(ped.position.x) < Street.PAVE_INNER:
			out.append(Vector2(ped.position.x, ped.position.z))
	if not _hz.is_empty() and _hz.phase == "move" and _hz.node.visible \
			and absf(float(_hz.x)) < Street.PAVE_INNER + 0.5:
		out.append(Vector2(_hz.x, _hz.z))
	return out

## Everything on the main road that cross traffic must not drive into:
## Vector4(x, z_centre, half_width, half_length).
func _main_road_occupants() -> Array[Vector4]:
	var out : Array[Vector4] = [Vector4(PLAYER_X, _car_z, PLAYER_HALF_W, PLAYER_HALF_LEN)]
	for car in _road_cars:
		var b := car.bounds
		out.append(Vector4(car.position.x, car.position.z + car.direction * b.get_center().z,
			b.size.x * 0.5, b.size.z * 0.5))
	return out

# ============================================================
# INPUT + DATA
# ============================================================
## Brake = SPACE, or the HyperCube buttons. Device buttons are active-low (0 = pressed),
## and with the PINCH mechanism only the grasps completed in assessment count.
func _brake_pressed() -> bool:
	if Input.is_action_pressed("ui_select"):
		return true
	if not HCcomm.device_is_connected:
		return false
	var mech = Appdata.selected_mechanism
	if mech != null and mech.name == "PINCH":
		var rom := mech.old_rom as PinchROM
		if rom == null:
			return HCcomm.button_7 == 0 or HCcomm.button_6 == 0 or HCcomm.button_8 == 0
		return (rom.pinch1_done and HCcomm.button_7 == 0) or \
			(rom.pinch2_done and HCcomm.button_6 == 0) or \
			(rom.pinch3_done and HCcomm.button_8 == 0)
	return HCcomm.button_1 == 0 or HCcomm.button_2 == 0 or HCcomm.button_3 == 0 \
		or HCcomm.button_4 == 0 or HCcomm.button_5 == 0

func _apply_difficulty() -> void:
	var g = Appdata.selected_game
	_difficulty = DEFAULT_DIFFICULTY
	if g != null:
		_difficulty = String(g.selected_difficulty).to_lower()
	if not GameDefs.SafeCrossing3D.CRUISE.has(_difficulty):
		_difficulty = DEFAULT_DIFFICULTY
	_cruise        = GameDefs.SafeCrossing3D.CRUISE[_difficulty]
	_hazard_chance = GameDefs.SafeCrossing3D.HAZARD_CHANCE[_difficulty]
	_cue_enabled   = GameDefs.SafeCrossing3D.CUE[_difficulty]
	_phase_time    = PHASE_TIME.duplicate()
	_phase_time[Phase.MAIN_GO] = GameDefs.SafeCrossing3D.GREEN[_difficulty]
	_react_window  = 3.5
	if g != null:
		_react_window = clampf(g.get_speed_for(_difficulty),
			GameDefs.SafeCrossing3D.REACT_MIN, GameDefs.SafeCrossing3D.REACT_MAX)

func _log_context() -> void:
	var tag : String = State.keys()[_state]
	var tx := 0.0
	var ty := _cur_event_z if _event_active else 0.0
	if not _hz.is_empty():
		tag += "+" + String(_hz.kind).to_upper()
		tx = _hz.x
		ty = _hz.z
	AppdataTrial.set_game_context(tag, PLAYER_X, _car_z, tx, ty)

## Per-event results next to the raw file: rawdata/<raw name>-events.csv
func _write_event_log(raw_path: String) -> void:
	if raw_path == "":
		return
	var f := FileAccess.open(raw_path.get_basename() + "-events.csv", FileAccess.WRITE)
	if f == null:
		push_error("SC3D: cannot write event log next to %s" % raw_path)
		return
	f.store_csv_line(["GameTime", "Event", "Outcome", "ReactionTime", "MinGap", "Difficulty"])
	for row in _event_log:
		f.store_csv_line(row)
	f.close()

func _avg_rt() -> float:
	if _rts.is_empty():
		return -1.0
	var sum := 0.0
	for r in _rts:
		sum += r
	return sum / float(_rts.size())

# ============================================================
# LIFECYCLE
# ============================================================
func _start_game() -> void:
	_panel_start.visible = false
	_clear_event()
	_clear_hazard()
	_apply_difficulty()
	_time_left       = GAME_DURATION
	_game_t          = 0.0
	_score           = 0
	_targets         = 0
	_successes       = 0
	_failures        = 0
	_rts.clear()
	_event_log.clear()
	_brake_prev      = false
	_car_speed       = 0.0
	_car_z           = 5.0
	_next_event_z    = FIRST_EVENT
	_next_event_type = EventType.CROSSING
	_next_hazard_z   = FIRST_EVENT + EVENT_GAP * 0.5
	_overtake_t      = randf_range(4.0, 8.0)
	_lbl_score.text  = "Score: 0"
	_lbl_timer.text  = "Time: %d" % int(GAME_DURATION)
	_lbl_status.text = ""
	_state = State.DRIVING
	# Trial logging needs a logged-in user (absent when the scene is run on its own)
	_trial_on = Appdata.user_data != null and Appdata.selected_mechanism != null \
		and Appdata.selected_game != null
	if _trial_on:
		AppDataTrial.start_new_trial()
	ScAudioManager.play_background_music("res://assets/audio/sc_bg.mp3")
	ScAudioManager._music_player.volume_db = MUSIC_DB

func _end_game() -> void:
	_state     = State.DONE
	_car_speed = 0.0
	_braking   = false
	var text := "Game Over!\nScore: %d / %d" % [_successes, _targets]
	var avg := _avg_rt()
	if avg > 0.0:
		text += "\nAverage reaction: %.2f s" % avg
	_lbl_over.text      = text
	_panel_over.visible = true
	_engine_snd.stop()
	_brake_snd.stop()
	ScAudioManager.stop_music()
	ScAudioManager.play_gameover()
	if _trial_on:
		_trial_on = false
		var raw_path := AppdataTrial.current_raw_filepath
		AppDataTrial.stop_trial(_targets, _successes, _failures, GAME_DURATION - _time_left)
		_write_event_log(raw_path)
	if Appdata.selected_game != null:
		var expected : int = Appdata.selected_game.sc3d_expected_targets(_difficulty)
		Appdata.selected_game.expected_targets = expected
		Appdata.show_achievement(_score, _successes, expected)

# ============================================================
# NAVIGATION
# ============================================================
func _go_menu() -> void:
	get_tree().change_scene_to_file("res://scene/game_selection.tscn")
