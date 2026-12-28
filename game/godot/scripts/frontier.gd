extends Node3D
class_name AfterfallFrontier

const ART = preload("res://scripts/art.gd")
const HALF := 300.0
const STEP := 4.0
const WASTELAND_PATH := "res://public/assets/textures/wasteland/"
const SOURCE_GRID := 513
static var _source_checked := false
static var _source_height := PackedByteArray()
static var _source_range := 24.0
static var _terrain_id := "starter"

# Local, licensed, preprocessed TIFF elevation. No imported map is required
# for the original MVP; a damaged or incomplete package is never used.
static func has_imported_terrain() -> bool:
    if not _source_checked:
        _source_checked = true
        if FileAccess.file_exists(WASTELAND_PATH + "terrain.json"):
            var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(WASTELAND_PATH + "terrain.json"))
            if info is Dictionary and int(info.get("version",0)) == 1 and int(info.get("grid",0)) == SOURCE_GRID and int(info.get("world_size_m",0)) == 600:
                var elevation := float(info.get("height_range_m", 0))
                var data := FileAccess.get_file_as_bytes(WASTELAND_PATH + "height.u16")
                if elevation >= 12.0 and elevation <= 30.0 and data.size() == SOURCE_GRID * SOURCE_GRID * 2 and ResourceLoader.exists(WASTELAND_PATH + "base_color.jpg"):
                    _source_height = data
                    _source_range = elevation
                    _terrain_id = FileAccess.get_file_as_string(WASTELAND_PATH + "terrain.json").sha256_text()
                    print("AFTERFALL: imported wasteland heightfield active")
            if _source_height.is_empty():
                push_warning("Local wasteland terrain incomplete or invalid; keeping original terrain.")
    return not _source_height.is_empty()

static func terrain_id() -> String:
    has_imported_terrain()
    return _terrain_id

static func source_height_at(x: float, z: float) -> float:
    var uv := (Vector2(x,z) + Vector2.ONE * HALF) / (HALF * 2.0)
    var p := uv.clamp(Vector2.ZERO,Vector2.ONE) * float(SOURCE_GRID - 1)
    var x0 := int(floor(p.x))
    var z0 := int(floor(p.y))
    var x1 := mini(x0+1,SOURCE_GRID-1)
    var z1 := mini(z0+1,SOURCE_GRID-1)
    var a := float(_source_height.decode_u16((z0*SOURCE_GRID+x0)*2))
    var b := float(_source_height.decode_u16((z0*SOURCE_GRID+x1)*2))
    var c := float(_source_height.decode_u16((z1*SOURCE_GRID+x0)*2))
    var d := float(_source_height.decode_u16((z1*SOURCE_GRID+x1)*2))
    return lerpf(lerpf(a,b,p.x-x0),lerpf(c,d,p.x-x0),p.y-z0) / 65535.0 * _source_range

const ASH := Color(0.76, 0.79, 0.73)
const METAL := Color(0.69, 0.73, 0.68)
const URBAN := "retro-urban/"
const SURVIVAL := "survival/"
# All coordinates are authored for this original world. The central district
# retains its old coordinates, so existing saves and the recovery quest work.
const LOCATIONS := [
    ["Ashen District", Vector2(0, -10)],
    ["North Relay", Vector2(0, -207)],
    ["Pinewatch", Vector2(-160, -145)],
    ["Ironhaven Depot", Vector2(160, -145)],
    ["Briarfield", Vector2(-160, 80)],
    ["East Junction", Vector2(160, 80)],
    ["South Refuge", Vector2(0, 213)]
]
const ROADS := [
    [Vector2(0,-275), Vector2(0,260)],
    [Vector2(-210,-145), Vector2(210,-145)],
    [Vector2(-215,80), Vector2(215,80)],
    [Vector2(-160,-145), Vector2(-160,80)],
    [Vector2(160,-145), Vector2(160,80)]
]

func _ready() -> void:
    _terrain()
    _road_details()
    _settlements()
    _woodlands()

static func distance_to_road(p: Vector2) -> float:
    var best := INF
    for road in ROADS:
        var closest := Geometry2D.get_closest_point_to_segment(p, road[0], road[1])
        best = minf(best, p.distance_to(closest))
    return best

static func height_at(x: float, z: float) -> float:
    var p := Vector2(x,z)
    var hills := 8.0 + sin(x * 0.019 + z * 0.006) * 7.5 + cos(z * 0.024 - x * 0.007) * 5.5
    hills += sin(x * 0.048 + z * 0.035) * 2.0 + cos(z * 0.062 - x * 0.025) * 1.4
    if has_imported_terrain():
        hills = source_height_at(x,z)
    # Preserve the old flat district. Smooth transitions around roads and sites.
    var core_dist := maxf(absf(x) - 61.0, absf(z + 10.0) - 67.0)
    var mask := smoothstep(0.0, 36.0, core_dist)
    mask *= smoothstep(6.0, 34.0, distance_to_road(p))
    for location in LOCATIONS:
        if location[0] == "Ashen District":
            continue
        mask *= smoothstep(27.0, 65.0, p.distance_to(location[1]))
    # Outer ridge hides the far edge naturally behind the atmospheric haze.
    var ridge := smoothstep(263.0, HALF, maxf(absf(x), absf(z))) * 12.0
    return hills * mask + ridge if not has_imported_terrain() else hills * mask

static func nearest_location(p: Vector2) -> String:
    var closest := ""
    var dist := 55.0
    for location in LOCATIONS:
        var d := p.distance_to(location[1])
        if d < dist:
            closest = location[0]
            dist = d
    return closest if not closest.is_empty() else "The Backcountry"

func _terrain() -> void:
    var material: Material
    var maps := {}
    var complete := true
    for layer in ["asphalt", "dirt", "mud", "dead_grass"]:
        for channel in ["albedo", "normal_gl", "roughness"]:
            var tex := ART.texture("textures/%s/%s.jpg" % [layer, channel])
            maps[layer + "_" + channel] = tex
            complete = complete and tex != null
    if complete and DisplayServer.get_name() != "headless":
        var terrain_material := ShaderMaterial.new()
        terrain_material.shader = load("res://shaders/terrain.gdshader") as Shader
        for key in maps:
            terrain_material.set_shader_parameter(key, maps[key])
        if has_imported_terrain():
            terrain_material.set_shader_parameter("use_wasteland", true)
            terrain_material.set_shader_parameter("wasteland_albedo", load(WASTELAND_PATH + "base_color.jpg"))
        material = terrain_material
    else:
        # Neutral diagnostic geometry; do not pretend this is finished art.
        var fallback := StandardMaterial3D.new()
        fallback.albedo_color = Color(0.29, 0.29, 0.29)
        fallback.roughness = 0.92
        material = fallback
        if not complete:
            ART.report_missing("terrain", "install all four PBR texture sets")
            ART._label(self, "terrain PBR maps", Vector3(0, 1, 42))
    # 36 100m chunks, identical edge samples and collision. Original gameplay
    # coordinates and road/shelter grading remain unchanged.
    for cz in range(6):
        for cx in range(6):
            _terrain_chunk(Vector2(-HALF + cx * 100.0, -HALF + cz * 100.0), 25, material)
    for side in [-HALF, HALF]:
        ART.box_collision(self,Vector3(side,16,0),Vector3(0.5,60, HALF*2))
        ART.box_collision(self,Vector3(0,16,side),Vector3(HALF*2,60,0.5))

func _terrain_chunk(origin: Vector2, cells: int, material: Material) -> void:
    var columns := cells + 1
    var v := PackedVector3Array()
    var normals := PackedVector3Array()
    var uv := PackedVector2Array()
    var tangents := PackedFloat32Array()
    var idx := PackedInt32Array()
    for iz in range(columns):
        var z := origin.y + iz * STEP
        for ix in range(columns):
            var x := origin.x + ix * STEP
            var h := height_at(x,z)
            v.append(Vector3(x,h,z))
            var dx := (height_at(x+0.8,z)-height_at(x-0.8,z))/1.6
            var dz := (height_at(x,z+0.8)-height_at(x,z-0.8))/1.6
            normals.append(Vector3(-dx,1,-dz).normalized())
            uv.append(Vector2(x,z) * 0.29)
            var tangent := Vector3(1, dx, 0).normalized()
            tangents.append_array(PackedFloat32Array([tangent.x, tangent.y, tangent.z, -1.0]))
            if ix < columns-1 and iz < columns-1:
                var a := iz*columns+ix
                idx.append_array(PackedInt32Array([a,a+1,a+columns,a+1,a+columns+1,a+columns]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = v
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TEX_UV] = uv
    arrays[Mesh.ARRAY_TANGENT] = tangents
    arrays[Mesh.ARRAY_INDEX] = idx
    var terrain_mesh := ArrayMesh.new()
    terrain_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    var ground := MeshInstance3D.new()
    ground.name = "FrontierTerrain_%d_%d" % [int(origin.x),int(origin.y)]
    ground.mesh = terrain_mesh
    ground.material_override = material
    add_child(ground)
    var body := StaticBody3D.new()
    body.name = "TerrainCollision_%d_%d" % [int(origin.x),int(origin.y)]
    body.collision_layer = ART.WORLD_LAYER
    body.collision_mask = 0
    var shape := CollisionShape3D.new()
    shape.shape = terrain_mesh.create_trimesh_shape()
    body.add_child(shape)
    add_child(body)

func _road_details() -> void:
    # Road surfaces are handled by the terrain shader.
    for z in [-178,-112,105,180]:
        ART.instance(self, URBAN+"detail-light-single",Vector3(6,0,z),Vector3(0.44,5.6,1.3),PI/2,METAL)
    for p in [Vector3(-5,0,-123),Vector3(5,0,133),Vector3(-132,0,84),Vector3(189,0,-150)]:
        ART.instance(self,"car/van",p,Vector3(2.4,2.4,4.8),0.3,ASH,true)

func _site(name_value: String, pos: Vector3) -> Node3D:
    var site := Node3D.new()
    site.name = name_value.replace(" ","")
    site.position = pos
    add_child(site)
    return site

func _house(site: Node3D, asset: String, pos: Vector3, size: Vector3, yaw: float) -> void:
    ART.instance(site,"city-suburban/"+asset,pos,size,yaw,Color(0.78,0.75,0.68),true)

func _shelter(site: Node3D, pos: Vector3) -> void:
    # A real walk-in space, assembled from imported wall/roof/floor assets.
    # South side is a wide open entrance; the 3 closed walls have colliders.
    var hut := Node3D.new()
    site.add_child(hut)
    hut.position = pos
    for x in [-2.0,2.0]:
        for z in [-2.0,2.0]:
            ART.instance(hut,SURVIVAL+"floor-old",Vector3(x,0.04,z),Vector3(4,0.10,4),0,ASH)
        ART.instance(hut,SURVIVAL+"structure-metal-wall",Vector3(x,0,-4),Vector3(4,3,0.30),0,METAL,true)
        ART.instance(hut,SURVIVAL+"structure-metal-wall",Vector3(-4,0,x),Vector3(4,3,0.30),PI/2,METAL,true)
        ART.instance(hut,SURVIVAL+"structure-metal-wall",Vector3(4,0,x),Vector3(4,3,0.30),PI/2,METAL,true)
    ART.instance(hut,SURVIVAL+"structure-metal-roof",Vector3(0,3,0),Vector3(8.4,1.2,8.4),0,METAL)
    ART.box_collision(hut,Vector3(0,3.25,0),Vector3(8,0.4,8))
    ART.instance(hut,SURVIVAL+"workbench",Vector3(-2,0.12,-2.5),Vector3(1.6,1.1,0.7),0,ASH,true)
    ART.instance(hut,SURVIVAL+"bedroll",Vector3(2.0,0.13,-2.1),Vector3(0.8,0.2,1.8),0,ASH)

func _settlements() -> void:
    var north := _site("North Relay",Vector3(0,0,-207))
    ART.instance(north,"city-industrial/building-n",Vector3(12,0,-8),Vector3(12,14,12),0,METAL,true)
    _shelter(north,Vector3(-14,0,4))
    ART.instance(north,URBAN+"detail-barrier-strong-damaged",Vector3(-7,0,-4),Vector3(3,0.9,0.7),0,ASH,true)
    ART.instance(north,URBAN+"truck-grey",Vector3(12,0,10),Vector3(2.6,3,5.5),0.15,METAL,true)

    var pine := _site("Pinewatch",Vector3(-160,0,-145))
    _house(pine,"building-type-a",Vector3(-13,0,-14),Vector3(12,7,10),0)
    _house(pine,"building-type-c",Vector3(14,0,-14),Vector3(12,8,10),PI)
    _shelter(pine,Vector3(-15,0,14))
    ART.instance(pine,SURVIVAL+"resource-wood",Vector3(-23,0,8),Vector3(3,1.2,1.7),0,ASH,true)
    ART.instance(pine,SURVIVAL+"barrel",Vector3(12,0,12),Vector3(0.8,1.1,0.8),0,ASH,true)

    var depot := _site("Ironhaven Depot",Vector3(160,0,-145))
    for entry in [[Vector3(-15,0,-14),"building-a",Vector3(17,10,13)],[Vector3(14,0,-14),"building-f",Vector3(16,13,13)]]:
        ART.instance(depot,"city-industrial/"+entry[1],entry[0],entry[2],PI,METAL,true)
    _shelter(depot,Vector3(14,0,15))
    ART.instance(depot,"props/shipping-container",Vector3(26,0,-19),Vector3(2.44,2.59,6.06),0,METAL,true)
    for x in [-20.0,-16.0,-12.0]:
        ART.instance(depot,SURVIVAL+"box-large",Vector3(x,0,14),Vector3(2.7,2.3,2.7),0,METAL,true)
    ART.instance(depot,URBAN+"truck-grey",Vector3(-12,0,6),Vector3(2.6,3.0,5.5),PI/2,ASH,true)

    var briar := _site("Briarfield",Vector3(-160,0,80))
    for entry in [[Vector3(-15,0,-14),"building-type-f"],[Vector3(15,0,-14),"building-type-j"],[Vector3(-14,0,15),"building-type-a"]]:
        _house(briar,entry[1],entry[0],Vector3(13,8,11),0)
    _shelter(briar,Vector3(14,0,15))
    for x in [-21.0,-17.0,-13.0]:
        ART.instance(briar,"city-suburban/fence-low",Vector3(x,0,6),Vector3(4,1.2,0.25),0,ASH,true)
    ART.instance(briar,"car/sedan",Vector3(9,0,4),Vector3(2.1,1.65,4.4),0.3,ASH,true)

    # Meter-scale, original CC0 utility assets, clear of roads and pickup points.
    ART.utility(briar, "utility/utility_box_01", Vector3(-9,0,-17), Vector3(0.52,1.12,0.432), PI/2, true)
    ART.utility(briar, "utility/utility_box_02", Vector3(8,0,-12), Vector3(0.92,1.12,0.432), 0, true)
    ART.utility(briar, "utility/portable_generator", Vector3(19,0,11), Vector3(0.818,0.577,0.564), PI/2, true)
    ART.utility(briar, "utility/water_manhole_cover", Vector3(4,0.012,-2), Vector3(0.69,0.068,0.69), 0)

    var east := _site("East Junction",Vector3(160,0,80))
    _house(east,"building-type-c",Vector3(-15,0,-14),Vector3(12,8,11),PI)
    ART.instance(east,"city-industrial/building-a",Vector3(15,0,-14),Vector3(16,10,12),0,METAL,true)
    _shelter(east,Vector3(14,0,15))
    ART.instance(east,URBAN+"detail-dumpster-closed",Vector3(-13,0,10),Vector3(2.4,1.5,1.4),0,METAL,true)
    ART.instance(east,"car/van",Vector3(-15,0,17),Vector3(2.4,2.4,4.8),0.2,ASH,true)

    var south := _site("South Refuge",Vector3(0,0,213))
    for x in [-16.0,12.0]:
        ART.instance(south,SURVIVAL+"tent-canvas",Vector3(x,0,-7),Vector3(5.6,3.0,5.5),0,ASH)
        ART.instance(south,SURVIVAL+"bedroll",Vector3(x,0.04,-7),Vector3(0.8,0.2,1.8),0,ASH)
    _shelter(south,Vector3(-15,0,15))
    ART.instance(south,SURVIVAL+"campfire-pit",Vector3(12,0,10),Vector3(1.7,0.5,1.7),0,ASH)
    ART.instance(south,SURVIVAL+"workbench",Vector3(16,0,11),Vector3(1.7,1.1,0.7),0,ASH,true)

func _woodlands() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 2042
    var placements := {}
    var count := 0
    for i in range(2500):
        var x := rng.randf_range(-286,286)
        var z := rng.randf_range(-286,286)
        var p := Vector2(x,z)
        if absf(x)<65 and absf(z+10)<72:
            continue
        if distance_to_road(p)<8.5:
            continue
        var near_site := false
        for site in LOCATIONS:
            if p.distance_to(site[1]) < 32.0:
                near_site = true
                break
        if near_site:
            continue
        var h := height_at(x,z)
        var forest := sin(x*0.036)*cos(z*0.026) > -0.28
        var roll := rng.randf()
        var asset: String
        var size: Vector3
        var tree := false
        if forest and roll<0.33 and count<520:
            tree = true
            count += 1
            var ht := rng.randf_range(5.8,11.8)
            asset = "nature/tree_pineTallA_detailed" if roll<0.16 else ("nature/tree_pineTallC_detailed" if roll<0.29 else "nature/tree_oak_dark")
            size = Vector3(ht*0.43,ht,ht*0.43)
        elif roll<0.48:
            asset = "nature/plant_bushDetailed"
            size = Vector3(1.6,0.95,1.6)*rng.randf_range(0.6,1.5)
        elif roll<0.62:
            asset = "nature/rock_largeA" if roll<0.55 else "nature/rock_largeC"
            size = Vector3(2.2,1.2,1.9)*rng.randf_range(0.7,1.8)
        else:
            asset = "nature/grass_leafsLarge"
            size = Vector3(0.75,0.48,0.75)*rng.randf_range(0.7,1.5)
        var chunk := Vector2i(int(floor((x+HALF)/100.0)),int(floor((z+HALF)/100.0)))
        var key := "%s:%d:%d" % [asset,chunk.x,chunk.y]
        if not placements.has(key):
            placements[key]=[asset,[]]
        placements[key][1].append([Vector3(x,h-0.12,z),size,rng.randf_range(0,TAU)])
        if tree:
            ART.box_collision(self,Vector3(x,h+1.65,z),Vector3(0.55,3.5,0.55))
    for bucket in placements.values():
        ART.batch(self,bucket[0],bucket[1],Color(0.70,0.76,0.64))
