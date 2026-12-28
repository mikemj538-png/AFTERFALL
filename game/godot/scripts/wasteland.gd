extends AfterfallDistrict
class_name AfterfallWasteland

var plan := AfterfallWorldPlan.new()

func _ready() -> void:
    plan.build()
    _lighting()
    var env := (get_node("WorldEnvironment") as WorldEnvironment).environment
    env.fog_density = 0.00115
    env.fog_height = 0.0
    env.fog_height_density = 0.0
    (get_node("Sun") as DirectionalLight3D).directional_shadow_max_distance = 190.0
    _build_land()
    _build_sites()
    _build_nature()

func _build_land() -> void:
    var material := ShaderMaterial.new()
    material.shader = preload("res://shaders/wasteland.gdshader")
    material.set_shader_parameter("source_color_map",load(AfterfallFrontier.WASTELAND_PATH+"base_color.jpg"))
    material.set_shader_parameter("road_mask",plan.road_mask())
    var all_maps := true
    for layer in ["asphalt","dirt"]:
        for channel in ["albedo","normal_gl","roughness"]:
            var tex := ART.texture("textures/%s/%s.jpg"%[layer,channel])
            all_maps = all_maps and tex != null
            if tex != null:
                material.set_shader_parameter(layer+"_"+channel.replace("normal_gl","normal"),tex)
    material.set_shader_parameter("has_detail",all_maps)
    var land := Node3D.new()
    land.name = "WastelandTerrain"
    add_child(land)
    # 64 chunks, 500m each, 131,072 triangles total; actual source geometry.
    for cz in range(8):
        for cx in range(8):
            _chunk(land,cx*32,cz*32,material)
    for side in [-2000.0,2000.0]:
        ART.box_collision(land,Vector3(side,140,0),Vector3(0.5,600,4000))
        ART.box_collision(land,Vector3(0,140,side),Vector3(4000,600,0.5))

func _chunk(parent: Node3D,start_x: int,start_z: int,material: Material) -> void:
    var vertices := PackedVector3Array()
    var normals := PackedVector3Array()
    var tangents := PackedFloat32Array()
    var uv := PackedVector2Array()
    var indices := PackedInt32Array()
    var step := AfterfallWorldPlan.STEP
    for z in range(33):
        for x in range(33):
            var px := -2000.0+(start_x+x)*step
            var pz := -2000.0+(start_z+z)*step
            vertices.append(Vector3(px,plan.height_at(px,pz),pz))
            var dx := (plan.height_at(px+step,pz)-plan.height_at(px-step,pz))/(2.0*step)
            var dz := (plan.height_at(px,pz+step)-plan.height_at(px,pz-step))/(2.0*step)
            normals.append(Vector3(-dx,1,-dz).normalized())
            var t := Vector3(1,dx,0).normalized()
            tangents.append_array(PackedFloat32Array([t.x,t.y,t.z,-1.0]))
            uv.append(Vector2(px+2000,pz+2000)/4000.0)
            if x<32 and z<32:
                var a := z*33+x
                indices.append_array(PackedInt32Array([a,a+1,a+33,a+1,a+34,a+33]))
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_TANGENT] = tangents
    arrays[Mesh.ARRAY_TEX_UV] = uv
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
    var node := MeshInstance3D.new()
    node.name = "Terrain_%d_%d"%[start_x,start_z]
    node.mesh = mesh
    node.material_override = material
    parent.add_child(node)
    var body := StaticBody3D.new()
    body.collision_layer = ART.WORLD_LAYER
    body.collision_mask = 0
    var shape := CollisionShape3D.new()
    shape.shape = mesh.create_trimesh_shape()
    body.add_child(shape)
    node.add_child(body)

func _prop(parent: Node3D,asset: String,p: Vector2,size: Vector3,yaw := 0.0,solid := false) -> void:
    # Missing architecture is reported by asset validation, not replaced with
    # toy meshes or invisible solid obstacles. This new map stays honest.
    ART.utility(parent,asset,plan.position(p),size,yaw,solid)

func _build_sites() -> void:
    for i in plan.locations.size():
        var site: Array = plan.locations[i]
        var center: Vector2 = site[1]
        var node := Node3D.new()
        node.name = String(site[0]).replace(" ","")
        add_child(node)
        var building_key := "city-industrial/building-a" if i in [0,1,3,5] else "city-suburban/building-type-a"
        var second_key := "city-industrial/building-f" if i in [0,3,5] else "city-suburban/building-type-j"
        _prop(node,building_key,center+Vector2(-25,-24),Vector3(18,12,15),0,true)
        _prop(node,second_key,center+Vector2(25,-24),Vector3(18,12,15),PI,true)
        _prop(node,"city-suburban/building-type-c",center+Vector2(27,23),Vector3(13,8,11),PI/2,true)
        if i in [0,3]:
            _prop(node,"props/shipping-container",center+Vector2(-35,19),Vector3(2.44,2.59,6.06),PI/2,true)
        _prop(node,"utility/utility_box_01",center+Vector2(-13,-14),Vector3(0.52,1.12,0.432),0,true)
        _prop(node,"utility/utility_box_02",center+Vector2(13,-14),Vector3(0.92,1.12,0.432),0,true)
        _prop(node,"utility/portable_generator",center+Vector2(-18,15),Vector3(0.818,0.577,0.564),PI/2,true)
        _prop(node,"retro-urban/detail-light-single",center+Vector2(10,-9),Vector3(0.44,5.6,1.3))
        _prop(node,"retro-urban/detail-barrier-strong-damaged",center+Vector2(-10,-35),Vector3(2.5,0.8,0.65),0,true)
        _prop(node,"survival/barrel",center+Vector2(14,16),Vector3(0.78,1.05,0.78),0,true)
        _prop(node,"car/sedan",center+Vector2(18,-38),Vector3(2.1,1.65,4.4),0,true)
        if i == 4:
            _prop(node,"city-suburban/building-type-f",center+Vector2(-25,24),Vector3(13,8,11),0,true)
        if i == 6:
            _prop(node,"survival/tent-canvas",center+Vector2(-25,24),Vector3(5.6,3,5.5))
        # Region signage stays in the map/HUD; no cosmetic debug boxes.

func _build_nature() -> void:
    var rng := RandomNumberGenerator.new()
    rng.seed = 2042
    # Batch local clusters so the renderer culls beyond 225m; only genuine
    # imported meshes are eligible, no synthetic trees or shrub geometry.
    for cz in range(8):
        for cx in range(8):
            var batches := {}
            for i in range(70):
                var p := Vector2(-2000+cx*500+rng.randf_range(0,500),-2000+cz*500+rng.randf_range(0,500))
                if plan.nearest_location(p) != "The Backcountry" or plan.distance_to_road(p)<12:
                    continue
                var rise := absf(plan.height_at(p.x+5,p.y)-plan.height_at(p.x-5,p.y))+absf(plan.height_at(p.x,p.y+5)-plan.height_at(p.x,p.y-5))
                if rise > 8:
                    continue
                var pick := rng.randf()
                var key := "retro-urban/tree-pine-large" if pick<0.18 else ("retro-urban/tree-shrub" if pick<0.48 else ("survival/resource-stone" if pick<0.65 else "nature/grass_leafsLarge"))
                if ART._scene(key)==null:
                    continue
                var scale := rng.randf_range(0.8,1.4)
                var size := Vector3(4,7,4) if pick<0.18 else (Vector3(1.5,0.9,1.5) if pick<0.65 else Vector3(0.8,0.45,0.8))
                if not batches.has(key):
                    batches[key]=[]
                batches[key].append([plan.position(p),size*scale,rng.randf_range(0,TAU)])
            for key in batches:
                ART.batch(self,key,batches[key],Color.WHITE)
