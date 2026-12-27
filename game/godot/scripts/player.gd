extends CharacterBody3D
class_name AfterfallPlayer

signal stats_changed
signal interact_requested
signal inventory_changed
signal player_died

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
var crouched := false
var inventory_open := false
var _camera_pitch := -0.12
var _dead := false

var camera_pivot: Node3D
var spring_arm: SpringArm3D
var interact_area: Area3D
var visual_root: Node3D

func _ready() -> void:
    _build_character()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _build_character() -> void:
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    var collision := CollisionShape3D.new()
    collision.shape = capsule
    collision.position.y = 0.9
    add_child(collision)

    visual_root = Node3D.new()
    visual_root.name = "GreyboxSurvivor"
    add_child(visual_root)
    var body_mesh := CapsuleMesh.new()
    body_mesh.radius = 0.36
    body_mesh.height = 1.55
    var body := MeshInstance3D.new()
    body.mesh = body_mesh
    body.position.y = 0.92
    var body_mat := StandardMaterial3D.new()
    body_mat.albedo_color = Color(0.22, 0.27, 0.25)
    body_mat.roughness = 0.95
    body.material_override = body_mat
    visual_root.add_child(body)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.44
    head.mesh = head_mesh
    head.position.y = 1.82
    var head_mat := StandardMaterial3D.new()
    head_mat.albedo_color = Color(0.42, 0.36, 0.29)
    head_mat.roughness = 1.0
    head.material_override = head_mat
    visual_root.add_child(head)

    camera_pivot = Node3D.new()
    camera_pivot.name = "CameraPivot"
    camera_pivot.position.y = 1.48
    add_child(camera_pivot)
    spring_arm = SpringArm3D.new()
    spring_arm.spring_length = 4.2
    spring_arm.margin = 0.15
    camera_pivot.add_child(spring_arm)
    var camera := Camera3D.new()
    camera.current = true
    camera.fov = 75.0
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
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not inventory_open:
        rotate_y(-event.relative.x * MOUSE_SENSITIVITY)
        _camera_pitch = clampf(_camera_pitch - event.relative.y * MOUSE_SENSITIVITY, -0.95, 0.45)
        camera_pivot.rotation.x = _camera_pitch
    if event.is_action_pressed("interact"):
        interact_requested.emit()
    if event.is_action_pressed("crouch"):
        crouched = not crouched
        camera_pivot.position.y = 1.12 if crouched else 1.48
        visual_root.scale.y = 0.78 if crouched else 1.0
        stats_changed.emit()
    if event.is_action_pressed("inventory"):
        inventory_open = not inventory_open
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if inventory_open else Input.MOUSE_MODE_CAPTURED
        inventory_changed.emit()
    if event.is_action_pressed("ui_cancel"):
        if inventory_open:
            inventory_open = false
            inventory_changed.emit()
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    if _dead:
        return
    if not is_on_floor():
        velocity.y -= 18.0 * delta
    elif Input.is_action_just_pressed("jump") and not crouched:
        velocity.y = JUMP_VELOCITY

    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
    var sprinting := Input.is_action_pressed("sprint") and not crouched and stamina > 1.0 and input_dir.length() > 0.1
    var speed := CROUCH_SPEED if crouched else (SPRINT_SPEED if sprinting else WALK_SPEED)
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
    stats_changed.emit()

func take_damage(amount: float) -> void:
    if _dead:
        return
    health = maxf(0.0, health - amount)
    stats_changed.emit()
    if health <= 0.0:
        _dead = true
        player_died.emit()

func collect_supply(kind: String) -> void:
    if kind == "medical":
        health = minf(MAX_HEALTH, health + 25.0)
    elif kind == "scrap":
        scrap += 1
    else:
        supplies += 1
    inventory_changed.emit()
    stats_changed.emit()
