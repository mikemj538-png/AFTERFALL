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
    # Per-instance material overrides are visual-only. Godot's dummy
    # backend cannot reliably free them on scene reload.
    if DisplayServer.get_name() == "headless":
        return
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
    # Assign the transform before entering the physics world. Otherwise
    # first-frame overlap queries can hit the collider at the origin.
    body.position = center
    parent.add_child(body)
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

# Reuse vendor meshes in chunked MultiMeshes. The temporary source scene is
# discarded after extracting each mesh transform; no fabricated model files.
static func batch(parent: Node3D, asset: String, placements: Array, tint: Color) -> void:
    if placements.is_empty():
        return
    if not _scenes.has(asset):
        _scenes[asset] = load(ROOT + asset + ".glb")
    var source := (_scenes[asset] as PackedScene).instantiate() as Node3D
    parent.add_child(source)
    var bounds := model_bounds(source)
    var center := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
    for child in source.find_children("*", "MeshInstance3D", true, false):
        var item := child as MeshInstance3D
        if item.mesh == null:
            continue
        var relative := source.global_transform.affine_inverse() * item.global_transform
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = item.mesh
        mm.instance_count = placements.size()
        for i in range(placements.size()):
            var p: Array = placements[i]
            var size: Vector3 = p[1]
            var scale_by := size / Vector3(maxf(bounds.size.x, 0.001), maxf(bounds.size.y, 0.001), maxf(bounds.size.z, 0.001))
            var fit := Transform3D(Basis.from_scale(scale_by), -center * scale_by)
            mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, p[2]), p[0]) * fit * relative)
        var batch_node := MultiMeshInstance3D.new()
        batch_node.name = asset.get_file().replace("-", "_")
        batch_node.multimesh = mm
        var material := item.get_active_material(0) as StandardMaterial3D
        if DisplayServer.get_name() != "headless" and material != null and item.mesh.get_surface_count() == 1:
            var toned := material.duplicate() as StandardMaterial3D
            toned.albedo_color *= tint
            batch_node.material_override = toned
        batch_node.visibility_range_end = 225.0
        batch_node.visibility_range_end_margin = 25.0
        parent.add_child(batch_node)
    source.free()
