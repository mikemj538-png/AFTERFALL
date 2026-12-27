extends Node3D
class_name AfterfallDistrict

const ART = preload("res://scripts/art.gd")
const URBAN := "retro-urban/"
const INDUSTRIAL := "city-industrial/"
const SURVIVAL := "survival/"
const ASH := Color(0.76, 0.79, 0.73)
const CONCRETE := Color(0.82, 0.81, 0.76)
const RUST := Color(0.74, 0.65, 0.53)

func _ready() -> void:
    _lighting()
    _terrain()
    _street()
    _ruin()
    _skyline()
    _props()

func _lighting() -> void:
    var env := Environment.new()
    var sky := Sky.new()
    var sky_mat := ProceduralSkyMaterial.new()
    sky_mat.sky_top_color = Color(0.22, 0.30, 0.34)
    sky_mat.sky_horizon_color = Color(0.58, 0.61, 0.58)
    sky_mat.ground_horizon_color = Color(0.58, 0.61, 0.58)
    sky_mat.ground_bottom_color = Color(0.16, 0.19, 0.18)
    sky_mat.sun_angle_max = 12.0
    sky.sky_material = sky_mat
    env.sky = sky
    env.background_mode = Environment.BG_SKY
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.66, 0.75, 0.78)
    env.ambient_light_energy = 0.62
    env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    env.fog_enabled = true
    env.fog_light_color = Color(0.49, 0.55, 0.55)
    env.fog_density = 0.013
    env.fog_sky_affect = 0.45
    var world := WorldEnvironment.new()
    world.environment = env
    add_child(world)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-28.0, -42.0, 0.0)
    sun.light_color = Color(1.0, 0.88, 0.70)
    sun.light_energy = 1.2
    sun.shadow_enabled = true
    sun.directional_shadow_max_distance = 90.0
    add_child(sun)

func _terrain() -> void:
    # Retain the original continuous terrain foundation. Visual road tiles don't
    # introduce physics seams. The texture is from the same vendor pack.
    var ground := ART.box_collision(self, Vector3(0, -0.5, -10), Vector3(120, 1, 130))
    ground.name = "DistrictGround"
    var surface := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(120, 1, 130)
    surface.mesh = mesh
    var material := StandardMaterial3D.new()
    material.albedo_texture = preload("res://assets/kenney/retro-urban/Textures/dirt.png")
    material.albedo_color = Color(0.55, 0.57, 0.49)
    material.uv1_triplanar = true
    material.uv1_scale = Vector3(0.32, 0.32, 0.32)
    material.roughness = 1.0
    surface.material_override = material
    ground.add_child(surface)
    # Invisible map edges: prevent walking off the existing finite ground.
    for x in [-60.0, 60.0]:
        ART.box_collision(self, Vector3(x, 2, -10), Vector3(0.4, 4, 130))
    for z in [-75.0, 55.0]:
        ART.box_collision(self, Vector3(0, 2, z), Vector3(120, 4, 0.4))

func _street() -> void:
    # A single continuous route connects the original spawn and extraction.
    for i in range(13):
        var z := 47.0 - i * 8.0
        for x in [-3.0, 3.0]:
            if (i + int(x)) % 4 == 0:
                for dz in [-2.0, 2.0]:
                    ART.instance(self, URBAN + "road-asphalt-damaged", Vector3(x, -0.015, z + dz), Vector3(6, 0.015, 4), 0, ASH)
            else:
                ART.instance(self, URBAN + "road-asphalt-straight", Vector3(x, -0.015, z), Vector3(6, 0.015, 8), 0 if x < 0 else PI, ASH)
        for x in [-8.0, 8.0]:
            for dz in [-2.0, 2.0]:
                ART.instance(self, URBAN + "road-asphalt-pavement", Vector3(x, 0.012, z + dz), Vector3(4, 0, 4), 0, CONCRETE)
    for i in range(6):
        var z := 18.0 - i * 13.0
        var x := -9.7 if i % 2 == 0 else 9.7
        ART.instance(self, URBAN + "detail-light-single", Vector3(x, 0, z), Vector3(0.44, 6.1, 1.5), PI * 0.5 if x < 0 else -PI * 0.5, ASH)
        if i % 2 == 0:
            var lamp := OmniLight3D.new()
            lamp.position = Vector3(x, 5.4, z)
            lamp.light_color = Color(1.0, 0.70, 0.42)
            lamp.light_energy = 0.6
            lamp.omni_range = 10.0
            add_child(lamp)

func _ruin() -> void:
    var ruin := Node3D.new()
    ruin.name = "POI_RuinBlockA"
    add_child(ruin)
    # Open south and east entrances lead to the original cache at (-21,-10).
    # Sourced flat wall modules are paired with thin, explicitly sized colliders.
    for i in range(6):
        var x := -25.5 + i * 3.0
        for floor_index in range(2):
            ART.instance(ruin, URBAN + ("wall-a-flat-window" if i % 2 == 0 else "wall-a-flat"),
                Vector3(x, floor_index * 3.1, -26.5), Vector3(3, 3.1, 0.25), 0, CONCRETE, true)
    for i in range(5):
        var z := -25.0 + i * 3.0
        ART.instance(ruin, URBAN + "wall-a-flat-window" if i % 2 == 0 else URBAN + "wall-a-flat",
            Vector3(-27, 0, z), Vector3(3, 3.1, 0.25), PI / 2, CONCRETE, true)
        if i < 3:
            ART.instance(ruin, URBAN + "wall-a-flat", Vector3(-27, 3.1, z), Vector3(3, 3.1, 0.25), PI / 2, CONCRETE, true)
    for x in [-24.0, -18.0, -12.0]:
        ART.instance(ruin, URBAN + "wall-b-column", Vector3(x, 0, -19), Vector3(0.65, 3.1, 0.65), 0, CONCRETE, true)
        ART.instance(ruin, URBAN + "wall-b-column", Vector3(x, 3.1, -19), Vector3(0.65, 3.1, 0.65), 0, CONCRETE, true)
    # Existing multi-level silhouette, now with actual sourced deck panels.
    for x in [-24.0, -20.0, -16.0, -12.0]:
        for z in [-24.0, -20.0]:
            ART.instance(ruin, "factory/floor-large", Vector3(x, 3.1, z), Vector3(4, 0, 4), 0, ASH)
            ART.box_collision(ruin, Vector3(x, 3.0, z), Vector3(4, 0.2, 4))
        ART.instance(ruin, "factory/floor-large", Vector3(x, 6.2, -24), Vector3(4, 0, 4), 0, ASH)
        ART.box_collision(ruin, Vector3(x, 6.1, -24), Vector3(4, 0.2, 4))
    # Source stair mesh has a one-unit rise and a 1.4-unit rail height.
    # A continuous ramp collider bridges its individual treads for CharacterBody3D.
    var stairs := ART.instance(ruin, "factory/catwalk-stairs", Vector3(-16, 0, -15),
        Vector3(6, 4.34, 2.4), PI / 2, ASH)
    var ramp_length := Vector2(6, 3.1).length()
    var ramp_angle := atan2(3.1, 6.0)
    var ramp := ART.box_collision(stairs, Vector3(0, 1.47, 0), Vector3(ramp_length, 0.16, 1.75))
    ramp.rotation.z = ramp_angle
    for side in [-1.05, 1.05]:
        var rail := ART.box_collision(stairs, Vector3(0, 2.0, side), Vector3(ramp_length, 0.8, 0.15))
        rail.rotation.z = ramp_angle
    # Broken sections use the authored rubble silhouettes, not stretched blocks.
    for p in [Vector3(-27, 0, -9), Vector3(-24, 0, -8), Vector3(-10, 0, -25), Vector3(-9, 0, -22)]:
        ART.instance(ruin, URBAN + "wall-broken-type-a", p, Vector3(3, 0.9, 0.35), PI / 2 if p.x > -15 else 0, CONCRETE, true)
    for p in [Vector3(-29, 0, -7), Vector3(-7, 0, -28), Vector3(-25, 0, -14), Vector3(-15, 0, -23)]:
        ART.instance(ruin, SURVIVAL + "resource-stone", p, Vector3(1.2, 0.7, 1.0), 0.4, ASH, true)
    for p in [Vector3(-23, 0, -16), Vector3(-14, 0, -12)]:
        ART.instance(ruin, URBAN + "planks", p, Vector3(2.2, 0.22, 1.1), 0.3, RUST)

func _skyline() -> void:
    var buildings := [
        [Vector3(-21, 0, 7), Vector3(13, 9, 11), "building-a", 0.0],
        [Vector3(19, 0, 9), Vector3(13, 11, 12), "building-f", PI],
        [Vector3(24, 0, -10), Vector3(16, 14, 12), "building-n", PI / 2],
        [Vector3(29, 0, -30), Vector3(15, 10, 13), "building-a", PI / 2],
        [Vector3(-43, 0, -12), Vector3(14, 13, 15), "building-f", PI],
        [Vector3(-42, 0, -38), Vector3(15, 15, 14), "building-n", 0.0],
        [Vector3(-26, 0, -51), Vector3(18, 12, 12), "building-a", 0.0],
        [Vector3(24, 0, -53), Vector3(15, 15, 11), "building-f", 0.0],
        [Vector3(-48, 0, 25), Vector3(17, 12, 16), "building-n", PI],
        [Vector3(43, 0, 25), Vector3(18, 14, 14), "building-a", 0.0],
        [Vector3(-12, 0, -67), Vector3(15, 11, 9), "building-f", 0.0],
        [Vector3(12, 0, -67), Vector3(15, 14, 9), "building-n", PI]
    ]
    for b in buildings:
        ART.instance(self, INDUSTRIAL + b[2], b[0], b[1], b[3], ASH, true)

func _props() -> void:
    # Leave the exact pickup and infected spawn coordinates clear.
    ART.instance(self, URBAN + "truck-grey", Vector3(5, 0, -7), Vector3(2.6, 3.0, 5.5), -0.25, RUST, true)
    ART.instance(self, "car/sedan", Vector3(-4, 0, 9), Vector3(2.1, 1.65, 4.4), 0.18, ASH, true)
    ART.instance(self, "car/van", Vector3(13, 0, -24), Vector3(2.4, 2.4, 4.8), -0.4, ASH, true)
    ART.instance(self, "car/debris-tire", Vector3(-7, 0, 11), Vector3(0.45, 0.8, 0.8), 0.4, ASH)
    for p in [Vector3(-10, 0, 3), Vector3(10, 0, -9), Vector3(-7, 0, -38), Vector3(7, 0, -49)]:
        ART.instance(self, URBAN + "detail-barrier-strong-damaged", p, Vector3(2.5, 0.8, 0.65), 0.12, CONCRETE, true)
    for p in [Vector3(-12, 0, 0), Vector3(13, 0, 3), Vector3(-13, 0, -34)]:
        ART.instance(self, URBAN + "detail-dumpster-closed", p, Vector3(2.2, 1.5, 1.4), 0.2, ASH, true)
    for p in [Vector3(-14, 0, 12), Vector3(12, 0, -3), Vector3(-29, 0, -16), Vector3(11, 0, -45)]:
        ART.instance(self, SURVIVAL + "barrel", p, Vector3(0.78, 1.05, 0.78), 0, RUST, true)
    ART.instance(self, URBAN + "pallet", Vector3(17, 0, -35), Vector3(1.7, 0.2, 1.8), 0.2, RUST)
    var rng := RandomNumberGenerator.new()
    rng.seed = 41373
    for i in range(46):
        var side := -1.0 if i % 2 == 0 else 1.0
        var p := Vector3(side * rng.randf_range(10.5, 14.0), 0, rng.randf_range(-55, 42))
        ART.instance(self, URBAN + "tree-shrub", p, Vector3(1.1, rng.randf_range(0.35, 0.85), 1.1), rng.randf_range(0, TAU), ASH)
    for p in [Vector3(-13, 0, 24), Vector3(14, 0, 23), Vector3(-32, 0, -38), Vector3(36, 0, -47), Vector3(-10, 0, -59), Vector3(43, 0, -1)]:
        ART.instance(self, URBAN + "tree-pine-large", p, Vector3(4, 7, 4), 0.5, ASH)
        ART.box_collision(self, p + Vector3(0, 0.8, 0), Vector3(0.45, 1.6, 0.45))
