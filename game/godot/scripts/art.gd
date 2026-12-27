extends RefCounted
class_name AfterfallArt

const ROOT := "res://assets/kenney/"
const WORLD_LAYER := 4
static var _scenes: Dictionary = {}

# Only vendor geometry is instantiated here; collision primitives are separate.
static func instance(parent: Node3D, asset: String, pos: Vector3, size: Vector3, yaw := 0.0, tint := Color.WHITE, solid := false) -> Node3D:
    if not _scenes.has(asset):
        _scenes[asset] = load(ROOT + asset + ".glb")
    var packed := _scenes[asset] as PackedScene
    assert(packed != null, "Missing asset: " + asset)
    var wrapper := Node3D.new()
    wrapper.name = asset.get_file().replace("-", "_")
    parent.add_child(wrapper)
    var model := packed.instantiate() as Node3D
    wrapper.add_child(model)
    var bounds := model_bounds(model)
    # Size in metres, centred horizontally and grounded at y=0.
    # Zero-sized source dimensions (flat tiles) are not stretched.
    var fit := Vector3(
        size.x / maxf(bounds.size.x, 0.001) if size.x > 0.0 and bounds.size.x > 0.001 else 1.0,
        size.y / maxf(bounds.size.y, 0.001) if size.y > 0.0 and bounds.size.y > 0.001 else 1.0,
        size.z / maxf(bounds.size.z, 0.001) if size.z > 0.0 and bounds.size.z > 0.001 else 1.0)
    model.scale = fit
    model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * fit
    wrapper.position = pos
    wrapper.rotation.y = yaw
    if tint != Color.WHITE:
        tint_model(model, tint)
    if solid:
        var extent := bounds.size * fit
        box_collision(wrapper, Vector3(0, extent.y * 0.5, 0), Vector3(maxf(extent.x, 0.12), maxf(extent.y, 0.12), maxf(extent.z, 0.12)))
    return wrapper

static func model_bounds(model: Node3D) -> AABB:
    var bounds := AABB()
    var first := true
    for child in model.find_children("*", "MeshInstance3D", true, false):
        var mesh := child as MeshInstance3D
        if mesh.mesh == null:
            continue
        var local := model.global_transform.affine_inverse() * mesh.global_transform
        var part := local * mesh.get_aabb()
        bounds = part if first else bounds.merge(part)
        first = false
    return bounds

static func tint_model(model: Node3D, tint: Color) -> void:
    for child in model.find_children("*", "MeshInstance3D", true, false):
        var mesh := child as MeshInstance3D
        if mesh.mesh == null:
            continue
        for i in range(mesh.mesh.get_surface_count()):
            var source := mesh.get_active_material(i) as StandardMaterial3D
            if source != null:
                var material := source.duplicate() as StandardMaterial3D
                material.albedo_color *= tint
                material.roughness = maxf(material.roughness, 0.82)
                mesh.set_surface_override_material(i, material)

static func box_collision(parent: Node3D, center: Vector3, extent: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = WORLD_LAYER
    body.collision_mask = 0
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = extent
    collision.shape = shape
    body.add_child(collision)
    parent.add_child(body)
    body.position = center
    return body

static func character(parent: Node3D, variant: String, tint: Color) -> Node3D:
    var path := ROOT + "mini-characters/" + variant + ".glb"
    var model := (load(path) as PackedScene).instantiate() as Node3D
    parent.add_child(model)
    var bounds := model_bounds(model)
    var factor := 1.78 / bounds.size.y
    model.scale = Vector3.ONE * factor
    model.position.y = -bounds.position.y * factor
    tint_model(model, tint)
    return model

static func animator(model: Node3D) -> AnimationPlayer:
    var players := model.find_children("*", "AnimationPlayer", true, false)
    if players.is_empty():
        return null
    var anim := players[0] as AnimationPlayer
    # Imported clips share resources across instances; set only loop metadata.
    for clip in ["idle", "walk", "sprint", "crouch", "fall"]:
        if anim.has_animation(clip):
            anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
    return anim

static func animate(anim: AnimationPlayer, clip: String, speed := 1.0) -> void:
    if anim == null or not anim.has_animation(clip):
        return
    anim.speed_scale = speed
    if anim.current_animation != clip:
        anim.play(clip, 0.13)
