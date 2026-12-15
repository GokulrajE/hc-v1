extends Node3D

# The exported vehicles face local +Z and sit on the road at Y = 0.
const FLEET := [
    preload("res://assets/safecrossing3D/vehicles/Hatchback.glb"),
    preload("res://assets/safecrossing3D/vehicles/CityBus.glb"),
    preload("res://assets/safecrossing3D/vehicles/DeliveryVan.glb"),
    preload("res://assets/safecrossing3D/vehicles/Scooter.glb"),
    preload("res://assets/safecrossing3D/vehicles/Sedan.glb"),
    preload("res://assets/safecrossing3D/vehicles/AutoRickshaw.glb"),
    preload("res://assets/safecrossing3D/vehicles/SUV.glb"),
    preload("res://assets/safecrossing3D/vehicles/Ambulance.glb"),
]
const PLAYER_HALF_WIDTH := 1.0
const PLAYER_HALF_LENGTH := 2.0
const ACCEL := 3.0          # m/s², gentle pull-away
const DECEL := 6.0          # m/s², comfortable-to-firm braking
const BRAKE_GLOW := 2.5
var direction: float
var along_z := false       # true: drives along the main road (Z) instead of across it (X)
var bounds: AABB
var wheels: Array[Node3D] = []
var speed := 0.0            # m/s along the travel direction
var _brake_mats: Array[StandardMaterial3D] = []

func _init(index: int, travel: float, on_main_road := false) -> void:
    direction = travel
    along_z = on_main_road
    if along_z:
        rotation_degrees.y = 0.0 if direction > 0.0 else 180.0
    else:
        rotation_degrees.y = 90.0 * direction
    var model := FLEET[index % FLEET.size()].instantiate() as Node3D
    add_child(model)
    _collect_brake_lights(model)
    for part in model.find_children("*", "MeshInstance3D", true, false):
        var mesh := part as MeshInstance3D
        var xf := mesh.transform
        var parent := mesh.get_parent() as Node3D
        while parent != self:
            xf = parent.transform * xf
            parent = parent.get_parent() as Node3D
        bounds = bounds.merge(xf * mesh.get_aabb())
    for part in model.find_children("Wheel_*", "Node3D", true, false):
        wheels.append(part)
    if model.name == "Scooter" or model.name == "AutoRickshaw":
        _add_driver(model.name == "Scooter")

## Distance along the travel direction (the stream's own axis): grows as it drives.
func progress() -> float:
    return direction * (position.z if along_z else position.x)

## Front and rear bumpers in progress coordinates (the model faces local +Z).
func front() -> float:
    return progress() + bounds.end.z

func rear() -> float:
    return progress() + bounds.position.z

## Drives toward max_speed but never faster than lets it stop within `gap` metres
## (distance to a stop line, the vehicle ahead or an obstruction). Brake lights glow
## while it slows or waits.
func drive(delta: float, max_speed: float, gap: float) -> void:
    var safe := sqrt(2.0 * DECEL * maxf(gap, 0.0))
    var target := minf(max_speed, safe)
    var braking := target < speed - 0.05 or speed < 0.3
    if target < speed:
        speed = maxf(target, speed - DECEL * 1.6 * delta)   # can brake harder in an emergency
    else:
        speed = minf(target, speed + ACCEL * delta)
    if gap <= 0.0:
        speed = 0.0
    advance(speed * delta)
    for m in _brake_mats:
        m.emission_energy_multiplier = BRAKE_GLOW if braking else 0.0

func _collect_brake_lights(node: Node) -> void:
    if node is MeshInstance3D:
        var mi := node as MeshInstance3D
        if mi.mesh:
            for s in mi.mesh.get_surface_count():
                var mat := mi.mesh.surface_get_material(s) as StandardMaterial3D
                if mat and mat.resource_name == "BrakeLight":
                    var copy := mat.duplicate() as StandardMaterial3D
                    copy.emission_enabled = true
                    copy.emission = Color(1.0, 0.08, 0.05)
                    copy.emission_energy_multiplier = 0.0
                    mi.set_surface_override_material(s, copy)
                    _brake_mats.append(copy)
    for c in node.get_children():
        _collect_brake_lights(c)

func advance(distance: float) -> void:
    if along_z:
        position.z += direction * distance
    else:
        position.x += direction * distance
    for wheel in wheels:
        wheel.rotate_object_local(Vector3.RIGHT, distance / wheel.position.y)

## Cross traffic only. The player's car is centred at (player_x, player_z).
func overlaps_player(player_z: float, player_x := 0.0) -> bool:
    var offset := direction * (player_x - position.x)
    return (absf(position.z - player_z) < PLAYER_HALF_LENGTH + bounds.size.x * 0.5
        and offset > bounds.position.z - PLAYER_HALF_WIDTH
        and offset < bounds.end.z + PLAYER_HALF_WIDTH)

# Keep the rider separate so the standalone scooter can take another character.
func _add_driver(scooter: bool) -> void:
    var driver := Node3D.new()
    driver.name = "Rider" if scooter else "Driver"
    add_child(driver)
    var hip := Vector3(0, 0.862, -0.265) if scooter else Vector3(0, 0.808, 0.225)
    var shoulder := hip + (Vector3(0, 0.437, 0.087) if scooter else Vector3(0, 0.36, 0.045))
    var shirt := Color("25839b") if scooter else Color("c19759")
    var navy := Color("263648")
    var skin := Color("ad7050")
    var head := shoulder + Vector3(0, 0.195, 0.038)
    _part(driver, hip, shoulder, 0.138, shirt, 1.28)
    _part(driver, shoulder, head, 0.068, skin)
    _part(driver, head, head, 0.119, skin)
    if scooter:
        _part(driver, head + Vector3(0,.045,-.016), head + Vector3(0,.045,-.016), .154, Color("f8bb42"))
        _part(driver, head + Vector3(0,.028,.098), head + Vector3(0,.028,.124), .082, navy, 1.65)
    else:
        _part(driver, head + Vector3(0,.047,-.026), head + Vector3(0,.047,-.026), .105, navy)
    for s in [-1.0, 1.0]:
        var knee := Vector3(s*.133,.688,.126) if scooter else Vector3(s*.13,.738,.516)
        var foot := Vector3(s*.123,.408,.097) if scooter else Vector3(s*.13,.466,.463)
        var hand := Vector3(s*.32,.954,.402) if scooter else Vector3(s*.28,.879,.559)
        var elbow := shoulder + Vector3(s*.221,-.24,.13)
        _part(driver, hip + Vector3(s*.085,0,0), knee, .089, navy)
        _part(driver, knee, foot, .067, navy)
        _part(driver, foot, foot + Vector3(0,0,.14), .058, Color("212a30"))
        _part(driver, shoulder + Vector3(s*.133,0,0), elbow, .062, shirt)
        _part(driver, elbow, hand, .047, skin)

func _part(parent: Node3D, a: Vector3, b: Vector3, radius: float, color: Color, width := 1.0) -> void:
    var instance := MeshInstance3D.new()
    var shape := CapsuleMesh.new()
    shape.radial_segments = 10
    shape.rings = 3
    shape.radius = radius
    shape.height = a.distance_to(b) + radius * 2.0
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    shape.material = mat
    instance.mesh = shape
    instance.position = (a + b) * .5
    if not a.is_equal_approx(b):
        instance.quaternion = Quaternion(Vector3.UP, (b-a).normalized())
    instance.scale.x = width
    parent.add_child(instance)
