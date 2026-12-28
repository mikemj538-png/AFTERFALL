extends CharacterBody3D
class_name AfterfallPlayer

signal stats_changed
signal interact_requested
signal inventory_changed
signal player_died
signal camp_requested
signal rest_requested

const WALK_SPEED := 4.4
const SPRINT_SPEED := 7.1
const CROUCH_SPEED := 2.25
const JUMP_VELOCITY := 4.6
const MOUSE_SENSITIVITY := 0.0022
const MAX_HEALTH := 100.0
const MAX_STAMINA := 100.0

var health := MAX_HEALTH
var stamina := MAX_STAMINA
var supplies := 0
var scrap := 0
var wood := 0
var rations := 1
var water := 1
var energy := 100.0
var hydration := 100.0
var map_open := false
var first_person := false
var is_sprinting := false
var _deprivation_timer := 0.0
var crouched := false
var inventory_open := false
var _camera_pitch := -0.12
var _dead := false
var _crouch_requested := false
var _body_shape: CollisionShape3D
var _capsule: CapsuleShape3D
var _animator: AnimationPlayer

var camera_pivot: Node3D
var spring_arm: SpringArm3D
var interact_area: Area3D
var visual_root: Node3D

func _ready() -> void:
    _build_character()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_character() -> void:
    collision_layer = 1
    collision_mask = 1 | AfterfallArt.WORLD_LAYER
    floor_snap_length = 0.35
    _capsule = CapsuleShape3D.new()
    _capsule.radius = 0.38
    _capsule.height = 1.8
    _body_shape = CollisionShape3D.new()
    _body_shape.shape = _capsule
    _body_shape.position.y = 0.9
    add_child(_body_shape)

    visual_root = Node3D.new()
    visual_root.name = "SurvivorVisual"
    visual_root.rotation.y = PI
    add_child(visual_root)
    var character := AfterfallArt.character(visual_root, "character-male-c", Color(0.83, 0.87, 0.80))
    _animator = AfterfallArt.animator(character)
    AfterfallArt.animate(_animator, "idle")

    camera_pivot = Node3D.new()
    camera_pivot.name = "CameraPivot"
    camera_pivot.position = Vector3(0.35, 1.48, 0)
    camera_pivot.rotation.x = _camera_pitch
    add_child(camera_pivot)
    spring_arm = SpringArm3D.new()
    spring_arm.spring_length = 4.5
    spring_arm.margin = 0.18
    spring_arm.collision_mask = AfterfallArt.WORLD_LAYER
    var camera_shape := SphereShape3D.new()
    camera_shape.radius = 0.2
    spring_arm.shape = camera_shape
    spring_arm.add_excluded_object(get_rid())
    camera_pivot.add_child(spring_arm)
    var camera := Camera3D.new()
    camera.current = true
    camera.fov = 70.0
    camera.near = 0.08
    camera.far = 420.0
    spring_arm.add_child(camera)

    interact_area = Area3D.new()
    interact_area.name = "InteractionRange"
    interact_area.position.y = 0.9
    interact_area.collision_layer = 0
    interact_area.collision_mask = 2
    var range_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 2.5
    range_shape.shape = sphere
    interact_area.add_child(range_shape)
    add_child(interact_area)

func _unhandled_input(event: InputEvent) -> void:
    if _dead:
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not inventory_open and not map_open:
        rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
        _camera_pitch = clampf(_camera_pitch - event.relative.y * MOUSE_SENSITIVITY, -0.95, 0.45)
        camera_pivot.rotation.x = _camera_pitch
    if event.is_action_pressed("interact") and not inventory_open and not map_open:
        interact_requested.emit()
    if event.is_action_pressed("crouch") and not inventory_open and not map_open:
        _crouch_requested = true
    if event.is_action_pressed("inventory"):
        map_open = false
        inventory_open = not inventory_open
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if inventory_open else Input.MOUSE_MODE_CAPTURED
        inventory_changed.emit()
    if event.is_action_pressed("world_map"):
        inventory_open = false
        map_open = not map_open
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if map_open else Input.MOUSE_MODE_CAPTURED
        inventory_changed.emit()
    if event.is_action_pressed("camera_mode") and not inventory_open and not map_open:
        first_person = not first_person
        visual_root.visible = not first_person
        spring_arm.spring_length = 0.0 if first_person else 4.5
        camera_pivot.position.x = 0.0 if first_person else 0.35
    if event.is_action_pressed("consume_food") and not map_open:
        consume("food")
    if event.is_action_pressed("consume_water") and not map_open:
        consume("water")
    if event.is_action_pressed("build_camp") and not inventory_open and not map_open:
        camp_requested.emit()
    if event.is_action_pressed("rest_camp") and not inventory_open and not map_open:
        rest_requested.emit()
    if event.is_action_pressed("ui_cancel"):
        if inventory_open or map_open:
            inventory_open = false
            map_open = false
            Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
            inventory_changed.emit()
        else:
            Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    if _dead:
        return
    if _crouch_requested:
        _crouch_requested = false
        _toggle_crouch()
    var eye_height := (1.13 if crouched else 1.65) if first_person else (1.12 if crouched else 1.48)
    camera_pivot.position.y = lerpf(camera_pivot.position.y, eye_height, minf(delta * 12.0, 1.0))
    if not is_on_floor():
        velocity.y -= 18.0 * delta
    elif Input.is_action_just_pressed("jump") and not crouched and not inventory_open and not map_open:
        velocity.y = JUMP_VELOCITY

    var input_dir := Vector2.ZERO if inventory_open or map_open else Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
    var sprinting := Input.is_action_pressed("sprint") and not crouched and stamina > 1.0 and input_dir.length() > 0.1
    is_sprinting = sprinting
    var speed := CROUCH_SPEED if crouched else (SPRINT_SPEED if sprinting else WALK_SPEED)
    _update_survival(delta, sprinting)
    if sprinting:
        stamina = maxf(0.0, stamina - 24.0 * delta)
    else:
        stamina = minf(MAX_STAMINA, stamina + (15.0 if crouched else 20.0) * delta)

    if direction.length() > 0.05:
        velocity.x = direction.x * speed
        velocity.z = direction.z * speed
    else:
        velocity.x = move_toward(velocity.x, 0.0, speed * 8.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, speed * 8.0 * delta)
    move_and_slide()
    if input_dir.length() > 0.1:
        # Vendor models face +Z. Keep camera orientation independent of visuals.
        visual_root.rotation.y = lerp_angle(visual_root.rotation.y, atan2(input_dir.x, input_dir.y), minf(delta * 13.0, 1.0))
    var moving := Vector2(velocity.x, velocity.z).length() > 0.2
    if not is_on_floor():
        AfterfallArt.animate(_animator, "jump" if velocity.y > 0 else "fall")
    elif crouched:
        AfterfallArt.animate(_animator, "crouch", 1.0 if moving else 0.45)
    elif moving:
        AfterfallArt.animate(_animator, "sprint" if sprinting else "walk", 1.0)
    else:
        AfterfallArt.animate(_animator, "idle")
    stats_changed.emit()

func _toggle_crouch() -> void:
    if crouched:
        # Query the extra standing volume, leaving a small gap above the ground.
        var standing := CapsuleShape3D.new()
        standing.radius = _capsule.radius
        standing.height = 1.8
        var query := PhysicsShapeQueryParameters3D.new()
        query.shape = standing
        query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.94)
        query.collision_mask = AfterfallArt.WORLD_LAYER
        query.exclude = [get_rid()]
        if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
            return
    crouched = not crouched
    _capsule.height = 1.25 if crouched else 1.8
    _body_shape.position.y = _capsule.height * 0.5
    stats_changed.emit()

func take_damage(amount: float) -> void:
    if _dead:
        return
    health = maxf(0.0, health - amount)
    stats_changed.emit()
    if health <= 0.0:
        _dead = true
        AfterfallArt.animate(_animator, "die")
        player_died.emit()

func collect_supply(kind: String) -> void:
    if kind == "medical":
        health = minf(MAX_HEALTH, health + 25.0)
    elif kind == "scrap":
        scrap += 1
    elif kind == "wood":
        wood += 1
    elif kind == "food":
        rations += 1
    elif kind == "water":
        water += 1
    else:
        supplies += 1
    inventory_changed.emit()
    stats_changed.emit()

# These are fictional survival-game meters, not real nutritional guidance.
func _update_survival(delta: float, sprinting: bool) -> void:
    energy = maxf(0.0, energy-delta*(0.14 if sprinting else 0.065))
    hydration = maxf(0.0, hydration-delta*(0.25 if sprinting else 0.10))
    if energy <= 0.0 or hydration <= 0.0:
        _deprivation_timer += delta
        if _deprivation_timer >= 5.0:
            _deprivation_timer = 0.0
            take_damage(3.0)
    else:
        _deprivation_timer = 0.0

func consume(kind: String) -> bool:
    if kind == "food" and rations > 0 and energy < 99.0:
        rations -= 1
        energy = minf(100.0,energy+42.0)
    elif kind == "water" and water > 0 and hydration < 99.0:
        water -= 1
        hydration = minf(100.0,hydration+48.0)
    else:
        return false
    inventory_changed.emit()
    stats_changed.emit()
    return true
