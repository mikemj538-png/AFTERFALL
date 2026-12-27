extends CharacterBody3D
class_name AfterfallInfected

var target: AfterfallPlayer
var move_speed := 2.05
var attack_cooldown := 0.0
var alert_range := 17.0
var home_position := Vector3.ZERO
var wander_phase := 0.0
var _body_visual: MeshInstance3D

func _ready() -> void:
    home_position = global_position
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.75
    var collision := CollisionShape3D.new()
    collision.shape = capsule
    collision.position.y = 0.88
    add_child(collision)

    _body_visual = MeshInstance3D.new()
    var mesh := CapsuleMesh.new()
    mesh.radius = 0.36
    mesh.height = 1.62
    _body_visual.mesh = mesh
    _body_visual.position.y = 0.9
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.28, 0.34, 0.29)
    mat.roughness = 1.0
    _body_visual.material_override = mat
    add_child(_body_visual)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.22
    head_mesh.height = 0.42
    head.mesh = head_mesh
    head.position.y = 1.78
    head.material_override = mat
    add_child(head)

func _physics_process(delta: float) -> void:
    if target == null or not is_instance_valid(target):
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    var to_player := target.global_position - global_position
    to_player.y = 0.0
    var distance := to_player.length()
    var detect := alert_range if not target.crouched else 8.0
    var desired := Vector3.ZERO
    if distance < detect:
        desired = to_player.normalized()
    else:
        wander_phase += delta * 0.55
        var offset := Vector3(sin(wander_phase), 0.0, cos(wander_phase)) * 1.2
        desired = (home_position + offset - global_position).normalized()

    if distance < 1.35 and attack_cooldown <= 0.0:
        target.take_damage(8.0)
        attack_cooldown = 1.25

    if desired.length() > 0.05:
        velocity.x = desired.x * move_speed
        velocity.z = desired.z * move_speed
        if distance > 0.9:
            look_at(Vector3(global_position.x + desired.x, global_position.y, global_position.z + desired.z), Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0.0, 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0.0, 5.0 * delta)
    if not is_on_floor():
        velocity.y -= 18.0 * delta
    move_and_slide()
