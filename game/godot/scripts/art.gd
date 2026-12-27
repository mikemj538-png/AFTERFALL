extends RefCounted
class_name AfterfallArt

const ROOT := "res://public/assets/"
const WORLD_LAYER := 4
static var _scenes: Dictionary = {}
static var _slots: Dictionary = {}
static var _missing: Dictionary = {}
static var _character_bounds_cache: Dictionary = {}

static func slots() -> Dictionary:
    if _slots.is_empty():
        _slots = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "asset_slots.json"))
    return _slots

static func missing_count() -> int:
    return _missing.size()

static func report_missing(key: String, reason: String) -> void:
    if not _missing.has(key):
        _missing[key] = reason
        print("[MISSING_ASSET] ", key, ": ", reason)

static func texture(path: String) -> Texture2D:
    if ResourceLoader.exists(ROOT + path):
        return load(ROOT + path) as Texture2D
    report_missing(path, "expected imported texture")
    return null

static func _scene(asset: String) -> PackedScene:
    if _scenes.has(asset):
        return _scenes[asset]
    var row: Dictionary = slots().get(asset, {})
    var path: String = ROOT + row.get("path", "")
    var packed: PackedScene
    var rejected := false
    if not row.is_empty():
        # Native ufbx import is supported too. GLB remains preferred so
        # textures and rig dependencies can be bundled in one portable file.
        for extension in ["glb", "gltf", "fbx"]:
            var candidate: String = path.get_basename() + "." + extension
            if not ResourceLoader.exists(candidate):
                continue
            var scene := load(candidate) as PackedScene
            if scene == null:
                continue
            var probe := scene.instantiate() as Node3D
            if probe == null:
                rejected = true
                continue
            probe.set_meta("afterfall_slot", asset)
            var valid := _has_pbr(probe, row.get("scalar_roughness_materials", []))
            if asset.begins_with("character/"):
                valid = valid and not probe.find_children("*", "Skeleton3D", true, false).is_empty()
                var anim := animator(probe)
                valid = valid and anim != null and _clip_name(anim, "idle") != "" and _clip_name(anim, "walk") != ""
            probe.free()
            if valid:
                packed = scene
                break
            rejected = true
    if packed == null:
        var reason := "rejected: needs textured PBR mesh surfaces; characters need skeleton and idle/walk animations" if rejected else (path if not row.is_empty() else "unregistered asset slot")
        report_missing(asset, reason)
    _scenes[asset] = packed
    return packed

# Imported materials stay intact: no destructive tinting or synthetic textures.
# Base colour and normal maps are mandatory. Roughness maps are mandatory
# except explicitly audited, nonmetal character surfaces with no source map.
# A scalar metalness of zero is physically correct for nonconductors.
static func _has_pbr(model: Node, scalar_roughness_materials: Array = []) -> bool:
    var found := false
    for child in model.find_children("*", "MeshInstance3D", true, false):
        var mesh := child as MeshInstance3D
        if mesh.mesh == null:
            continue
        for i in range(mesh.mesh.get_surface_count()):
            var material := mesh.get_active_material(i) as BaseMaterial3D
            if material == null or material.albedo_texture == null or material.normal_texture == null or not material.normal_enabled:
                return false
            if material.roughness_texture == null:
                if material.metallic != 0.0 or String(material.resource_name) not in scalar_roughness_materials:
                    return false
            if material.metallic > 0.0 and material.metallic_texture == null:
                return false
            found = true
    return found

static func _debug_material() -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color = Color(0.83, 0.36, 0.12, 0.28)
    return m

static func missing_marker(parent: Node3D, asset: String, pos: Vector3, size: Vector3) -> void:
    var box := BoxMesh.new()
    box.size = size
    box.material = _debug_material()
    var placeholder := MeshInstance3D.new()
    placeholder.name = "MISSING_ASSET"
    placeholder.mesh = box
    placeholder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    placeholder.position = pos + Vector3(0, size.y * 0.5, 0)
    parent.add_child(placeholder)
    _label(parent, asset, pos + Vector3(0, size.y + 0.18, 0))

static func _label(parent: Node3D, asset: String, pos: Vector3) -> void:
    var label := Label3D.new()
    label.name = "MISSING_ASSET_Label"
    if slots().has(asset):
        asset = String(slots()[asset]["path"]).get_base_dir().get_file()
    label.text = "[MISSING_ASSET]\n" + asset
    label.font_size = 30
    label.outline_size = 8
    label.modulate = Color(1, 0.69, 0.38)
    label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    label.pixel_size = 0.007
    label.visibility_range_end = 40.0
    label.position = pos
    parent.add_child(label)

static func instance(parent: Node3D, asset: String, pos: Vector3, size: Vector3, yaw := 0.0, _tint := Color.WHITE, solid := false) -> Node3D:
    var wrapper := Node3D.new()
    wrapper.name = asset.get_file().replace("-", "_")
    parent.add_child(wrapper)
    wrapper.position = pos
    wrapper.rotation.y = yaw
    var extent := Vector3(maxf(size.x, 0.12), maxf(size.y, 0.12), maxf(size.z, 0.12))
    var packed := _scene(asset)
    if packed != null:
        var model := packed.instantiate() as Node3D
        wrapper.add_child(model)
        _disable_imported_collision(model)
        var bounds := model_bounds(model)
        var factor := _fit(bounds, size)
        var fitted := bounds.size * factor
        # Authored walkable modules must actually fit their collision plan.
        if slots()[asset].get("modular", false) and not _module_fits(size, fitted):
            report_missing(asset, "module dimensions mismatch authored collision")
            model.free()
            missing_marker(wrapper, asset, Vector3.ZERO, extent)
        else:
            model.scale = Vector3.ONE * factor
            model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
    else:
        missing_marker(wrapper, asset, Vector3.ZERO, extent)
    # Collision is independent of whether the artwork is present, preserving
    # existing routes, openings, loot coordinates, and saved positions.
    if solid:
        box_collision(wrapper, Vector3(0, extent.y * 0.5, 0), extent)
    return wrapper

# Small supplementary street details must never add invisible obstacles or
# extra debug clutter when a player has not rerun the CC0 asset installer.
static func utility(parent: Node3D, asset: String, pos: Vector3, size: Vector3, yaw := 0.0, solid := false) -> Node3D:
    if _scene(asset) == null:
        return null
    return instance(parent, asset, pos, size, yaw, Color.WHITE, solid)

static func _disable_imported_collision(model: Node3D) -> void:
    for child in model.find_children("*", "CollisionObject3D", true, false):
        var collider := child as CollisionObject3D
        collider.collision_layer = 0
        collider.collision_mask = 0

static func _fit(bounds: AABB, size: Vector3) -> float:
    var factor := INF
    for i in range(3):
        if size[i] > 0 and bounds.size[i] > 0.001:
            factor = minf(factor, size[i] / bounds.size[i])
    return factor if is_finite(factor) else 1.0

static func _module_fits(size: Vector3, fitted: Vector3) -> bool:
    for i in range(3):
        if size[i] > 0 and absf(size[i] - fitted[i]) > maxf(0.12, size[i] * 0.12):
            return false
    return true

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

static func box_collision(parent: Node3D, center: Vector3, extent: Vector3) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.collision_layer = WORLD_LAYER
    body.collision_mask = 0
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = extent
    collision.shape = shape
    body.add_child(collision)
    body.position = center
    parent.add_child(body)
    return body

# Raw mesh AABBs do not include the bind-pose transform. In particular, an
# FBX-derived glTF may put a centimetre-scale skeleton (0.01) above meshes whose
# inverse bind matrices include the reciprocal factor. Evaluate the skinned
# rest vertices once per character slot; this also works in headless tests.
static func character_bounds(reference: Node3D) -> AABB:
    var result := AABB()
    var first := true
    for child in reference.find_children("*", "MeshInstance3D", true, false):
        var mesh := child as MeshInstance3D
        if mesh.mesh == null:
            continue
        var local := reference.global_transform.affine_inverse() * mesh.global_transform
        var skeleton := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
        if skeleton == null or mesh.skin == null:
            var part := local * mesh.get_aabb()
            result = part if first else result.merge(part)
            first = false
            continue
        var bind_transforms: Array[Transform3D] = []
        for i in range(mesh.skin.get_bind_count()):
            var bone := mesh.skin.get_bind_bone(i)
            if bone < 0:
                bone = skeleton.find_bone(mesh.skin.get_bind_name(i))
            var transform := Transform3D.IDENTITY
            if bone >= 0 and bone < skeleton.get_bone_count():
                transform = skeleton.get_bone_global_rest(bone) * mesh.skin.get_bind_pose(i)
            bind_transforms.append(transform)
        for surface in range(mesh.mesh.get_surface_count()):
            var arrays := mesh.mesh.surface_get_arrays(surface)
            var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
            if vertices.is_empty():
                continue
            var bones: Variant = arrays[Mesh.ARRAY_BONES]
            var weights: Variant = arrays[Mesh.ARRAY_WEIGHTS]
            var stride := 0 if bones == null or weights == null else int(bones.size() / float(vertices.size()))
            for i in range(vertices.size()):
                var point := vertices[i]
                if stride > 0:
                    var skinned := Vector3.ZERO
                    var total := 0.0
                    for j in range(stride):
                        var index := i * stride + j
                        var bind: int = bones[index]
                        var weight: float = weights[index]
                        if weight <= 0.0 or bind < 0 or bind >= bind_transforms.size():
                            continue
                        skinned += (bind_transforms[bind] * point) * weight
                        total += weight
                    if total > 0.0:
                        point = skinned / total
                point = local * point
                result = AABB(point, Vector3.ZERO) if first else result.expand(point)
                first = false
    return result

static func character(parent: Node3D, variant: String, _tint: Color) -> Node3D:
    var asset := "character/survivor" if variant == "character-male-c" else "character/infected"
    var height := 1.8 if asset == "character/survivor" else 1.75
    var wrapper := Node3D.new()
    parent.add_child(wrapper)
    wrapper.set_meta("afterfall_slot", asset)
    wrapper.rotation_degrees.y = float(slots().get(asset, {}).get("yaw_degrees", 0.0))
    var packed := _scene(asset)
    if packed == null:
        missing_marker(wrapper, asset, Vector3.ZERO, Vector3(0.65, height, 0.45))
        return wrapper
    # A separate fit node preserves all authored root and skeleton transforms.
    var fit := Node3D.new()
    fit.name = "CharacterFit"
    wrapper.add_child(fit)
    var model := packed.instantiate() as Node3D
    fit.add_child(model)
    _disable_imported_collision(model)
    if not _character_bounds_cache.has(asset):
        _character_bounds_cache[asset] = character_bounds(fit)
    var bounds: AABB = _character_bounds_cache[asset]
    if not bounds.size.is_finite() or bounds.size.y <= 0.001:
        report_missing(asset, "invalid skinned bounds")
        fit.free()
        missing_marker(wrapper, asset, Vector3.ZERO, Vector3(0.65, height, 0.45))
        return wrapper
    var factor := height / bounds.size.y
    fit.scale = Vector3.ONE * factor
    fit.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
    return wrapper

static func animator(model: Node3D) -> AnimationPlayer:
    var players := model.find_children("*", "AnimationPlayer", true, false)
    if players.is_empty():
        return null
    var asset := String(model.get_meta("afterfall_slot", ""))
    var mapping: Dictionary = slots().get(asset, {}).get("animation_map", {})
    for node in players:
        var anim := node as AnimationPlayer
        anim.set_meta("afterfall_clip_map", mapping)
        # FBX imports sometimes have multiple animation players (e.g.
        # face and body). Select the body player that has both locomotion clips.
        if _clip_name(anim, "idle") != "" and _clip_name(anim, "walk") != "":
            return anim
    return null

static func _clip_key(value: String) -> String:
    return value.get_file().to_lower().replace(" ", "").replace("_", "").replace("-", "")

static func _clip_name(anim: AnimationPlayer, clip: String) -> String:
    var mapping: Dictionary = anim.get_meta("afterfall_clip_map", {})
    if mapping.has(clip):
        var exact := String(mapping[clip])
        return exact if anim.has_animation(exact) else ""
    var aliases: Dictionary = {
        "sprint": ["run", "running", "run_forward", "runforward"],
        "walk": ["walking", "walk_forward", "walkforward"],
        "idle": ["standing", "idle_01", "idle01", "standing_idle"],
        "die": ["death"],
        "attack-melee-right": ["attack", "melee"],
        "crouch": ["crouching", "crouch_walk"],
        "jump": ["jumping"],
        "fall": ["falling"]
    }
    var names: Array = [clip] + aliases.get(clip, [])
    for actual in anim.get_animation_list():
        for candidate in names:
            if _clip_key(String(actual)) == _clip_key(String(candidate)):
                return actual
    return ""

static func animate(anim: AnimationPlayer, clip: String, speed := 1.0) -> void:
    if anim == null:
        return
    var actual := _clip_name(anim, clip)
    if actual == "":
        return
    if clip in ["idle", "walk", "sprint", "crouch"]:
        anim.get_animation(actual).loop_mode = Animation.LOOP_LINEAR
    anim.speed_scale = speed
    if anim.current_animation != actual:
        anim.play(actual, 0.13)

static func batch(parent: Node3D, asset: String, placements: Array, _tint: Color) -> void:
    if placements.is_empty():
        return
    var packed := _scene(asset)
    if packed == null:
        # One diagnostic label per chunk, small orange boxes at each location.
        var box := BoxMesh.new()
        box.size = Vector3(0.35, 0.35, 0.35)
        box.material = _debug_material()
        var mm := MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.mesh = box
        mm.instance_count = placements.size()
        for i in range(placements.size()):
            mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, placements[i][0] + Vector3.UP * 0.18))
        var marker := MultiMeshInstance3D.new()
        marker.name = "MISSING_ASSET_" + asset.get_file()
        marker.multimesh = mm
        marker.visibility_range_end = 45.0
        marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        parent.add_child(marker)
        _label(parent, asset, placements[0][0] + Vector3.UP)
        return
    var source := packed.instantiate() as Node3D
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
            var factor := _fit(bounds, p[1])
            var fit := Transform3D(Basis.from_scale(Vector3.ONE * factor), -center * factor)
            mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, p[2]), p[0]) * fit * relative)
        var batch_node := MultiMeshInstance3D.new()
        batch_node.name = asset.get_file().replace("-", "_")
        batch_node.multimesh = mm
        batch_node.material_override = item.material_override
        batch_node.visibility_range_end = 225.0
        batch_node.visibility_range_end_margin = 25.0
        parent.add_child(batch_node)
    source.free()
