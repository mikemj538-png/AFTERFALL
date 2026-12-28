extends CharacterBody3D
class_name AfterfallInfected

var target: AfterfallPlayer
var move_speed := 2.05
var attack_cooldown := 0.0
var alert_range := 17.0
var home_position := Vector3.ZERO
var wander_phase := 0.0
var wander_radius := 1.2
var last_seen := Vector3.ZERO
var pursuit_memory := 0.0
var _animator: AnimationPlayer
var _visual: Node3D
var variant := "character-male-a"

func _ready() -> void:
    home_position = global_position
    collision_layer = 1
    collision_mask = 1 | AfterfallArt.WORLD_LAYER
    floor_snap_length = 0.3
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.75
    var collision := CollisionShape3D.new()
    collision.shape = capsule
    collision.position.y = 0.88
    add_child(collision)

    _visual = Node3D.new()
    _visual.rotation.y = PI
    add_child(_visual)
    var character := AfterfallArt.character(_visual, variant, Color(0.57, 0.68, 0.53))
    _animator = AfterfallArt.animator(character)
    AfterfallArt.animate(_animator, "idle")

func _physics_process(delta: float) -> void:
    if target == null or not is_instance_valid(target):
        return
    attack_cooldown = maxf(0.0, attack_cooldown - delta)
    var to_player := target.global_position - global_position
    to_player.y = 0.0
    var distance := to_player.length()
    if distance > 100.0 and is_on_floor():
        velocity = Vector3.ZERO
        AfterfallArt.animate(_animator,"idle")
        return
    var detect := 25.0 if target.is_sprinting else (alert_range if not target.crouched else 8.0)
    var desired := Vector3.ZERO
    var space := get_world_3d().direct_space_state
    var sight := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*1.0,target.global_position+Vector3.UP*1.0,AfterfallArt.WORLD_LAYER)
    if distance < detect and (target.is_sprinting or space.intersect_ray(sight).is_empty()):
        last_seen = target.global_position
        pursuit_memory = 4.0
        desired = to_player.normalized()
    elif pursuit_memory > 0.0:
        pursuit_memory -= delta
        desired = (last_seen-global_position)*Vector3(1,0,1)
        desired = desired.normalized()
    else:
        wander_phase += delta * 0.55
        var offset := Vector3(sin(wander_phase), 0.0, cos(wander_phase)) * wander_radius
        desired = (home_position + offset - global_position).normalized()

    if distance < 1.35 and absf(target.global_position.y - global_position.y) < 1.4 and attack_cooldown <= 0.0:
        var ray := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.9,
            target.global_position + Vector3.UP * 0.9, AfterfallArt.WORLD_LAYER)
        if get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
            target.take_damage(8.0)
            attack_cooldown = 1.25
            AfterfallArt.animate(_animator, "attack-melee-right", 0.8)

    if desired.length() > 0.05:
        # Local obstacle steering. This is not a full navigation mesh.
        var probe := PhysicsRayQueryParameters3D.create(global_position+Vector3.UP*0.8,global_position+Vector3.UP*0.8+desired*1.6,AfterfallArt.WORLD_LAYER)
        if not space.intersect_ray(probe).is_empty():
            for turn in [0.9,-0.9,1.65,-1.65]:
                var sidestep := desired.rotated(Vector3.UP,turn)
                probe.to = probe.from+sidestep*1.7
                if space.intersect_ray(probe).is_empty():
                    desired = sidestep
                    break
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
    if _animator != null and not (_animator.is_playing() and _animator.current_animation == "attack-melee-right"):
        AfterfallArt.animate(_animator, "walk" if Vector2(velocity.x, velocity.z).length() > 0.2 else "idle", 0.58)
