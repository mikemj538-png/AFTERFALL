extends RefCounted
class_name AfterfallWorldPlan

const HALF := 2000.0
const CELLS := 256
const STEP := 4000.0 / CELLS
const RELIEF := 280.0
const ROAD_GRID := 65
const ROAD_STEP := 4000.0 / (ROAD_GRID - 1)
const NAMES := ["Ashen District","North Relay","Pinewatch","Ironhaven Depot","Briarfield","East Junction","South Refuge"]
const REGIONS := [Vector2(-420,500),Vector2(-400,-1350),Vector2(-1250,-950),Vector2(950,-1000),Vector2(-1200,170),Vector2(1300,300),Vector2(400,1450)]
var locations: Array = []
var roads: Array = []
var heights := PackedFloat32Array()
var spawn := Vector2.ZERO
var extraction := Vector2.ZERO

static func enabled() -> bool:
    return AfterfallFrontier.has_imported_terrain() and "--legacy-world" not in OS.get_cmdline_user_args()

func raw_height(p: Vector2) -> float:
    # Source U16 is read from the user's real map. Reuse its normalized
    # sampling, not the old 600m procedural hills or settlement mask.
    return AfterfallFrontier.source_height_at(p.x * 0.15,p.y * 0.15) / AfterfallFrontier._source_range * RELIEF

func build() -> void:
    locations.clear()
    roads.clear()
    for i in NAMES.size():
        var preferred: Vector2 = REGIONS[i]
        var best := preferred
        var best_score := INF
        for dz in range(-300,301,75):
            for dx in range(-300,301,75):
                var p := preferred + Vector2(dx,dz)
                var h := raw_height(p)
                var relief := 0.0
                for delta in [Vector2(55,0),Vector2(-55,0),Vector2(0,55),Vector2(0,-55),Vector2(40,40),Vector2(-40,-40)]:
                    relief = maxf(relief,absf(raw_height(p+delta)-h))
                var score := relief*8.0 + p.distance_to(preferred)*0.025 + h*0.025
                if score < best_score:
                    best_score = score
                    best = p
        locations.append([NAMES[i],best,raw_height(best)])
    # Small local grade pads (60m radius) leave nearly all source relief intact.
    heights.resize((CELLS+1)*(CELLS+1))
    for z in range(CELLS+1):
        for x in range(CELLS+1):
            var p := Vector2(-HALF+x*STEP,-HALF+z*STEP)
            var h := raw_height(p)
            for site in locations:
                var dist := p.distance_to(site[1])
                if dist < 105:
                    h = lerpf(float(site[2]),h,smoothstep(62.0,105.0,dist))
            heights[z*(CELLS+1)+x] = h
    _route_roads()
    spawn = locations[0][1] + Vector2(0,18)
    extraction = locations[0][1] + Vector2(0,-46)

func height_at(x: float, z: float) -> float:
    # Exact triangular interpolation matches the render mesh AND collision.
    var p := ((Vector2(x,z)+Vector2.ONE*HALF)/STEP).clamp(Vector2.ZERO,Vector2.ONE*CELLS)
    var ix := mini(int(p.x),CELLS-1)
    var iz := mini(int(p.y),CELLS-1)
    var u := p.x-ix
    var v := p.y-iz
    var i := iz*(CELLS+1)+ix
    var a := heights[i]
    var b := heights[i+1]
    var c := heights[i+CELLS+1]
    var d := heights[i+CELLS+2]
    if u+v <= 1.0:
        return a+(b-a)*u+(c-a)*v
    return d+(c-d)*(1.0-u)+(b-d)*(1.0-v)

func position(p: Vector2, offset := 0.0) -> Vector3:
    return Vector3(p.x,height_at(p.x,p.y)+offset,p.y)

func _grid_id(p: Vector2) -> int:
    var q := ((p+Vector2.ONE*HALF)/ROAD_STEP).round().clamp(Vector2.ZERO,Vector2.ONE*(ROAD_GRID-1))
    return int(q.y)*ROAD_GRID+int(q.x)

func _route_roads() -> void:
    # A* uses 3D distance with exaggerated vertical cost to favor valleys.
    var graph := AStar3D.new()
    graph.reserve_space(ROAD_GRID*ROAD_GRID)
    for z in ROAD_GRID:
        for x in ROAD_GRID:
            var p := Vector2(-HALF+x*ROAD_STEP,-HALF+z*ROAD_STEP)
            graph.add_point(z*ROAD_GRID+x,Vector3(p.x,height_at(p.x,p.y)*9.0,p.y))
    for z in ROAD_GRID:
        for x in ROAD_GRID:
            for delta in [Vector2i(1,0),Vector2i(0,1),Vector2i(1,1),Vector2i(-1,1)]:
                var nx: int = x+delta.x
                var nz: int = z+delta.y
                if nx >= 0 and nx < ROAD_GRID and nz >= 0 and nz < ROAD_GRID:
                    graph.connect_points(z*ROAD_GRID+x,nz*ROAD_GRID+nx)
    for pair in [[0,4],[4,2],[2,1],[1,3],[3,5],[5,6],[6,0],[0,5]]:
        var start: Vector2 = locations[pair[0]][1]
        var finish: Vector2 = locations[pair[1]][1]
        var path := graph.get_point_path(_grid_id(start),_grid_id(finish))
        var points: Array[Vector2] = [start]
        for p in path:
            var flat := Vector2(p.x,p.z)
            if flat.distance_to(points[-1]) > 1.0:
                points.append(flat)
        if finish.distance_to(points[-1]) > 1.0:
            points.append(finish)
        for i in range(points.size()-1):
            roads.append([points[i],points[i+1]])
    # Local access lane connects the spawn and extraction.
    var center: Vector2 = locations[0][1]
    roads.append([center+Vector2(0,-55),center+Vector2(0,55)])

func distance_to_road(p: Vector2) -> float:
    var best := INF
    for road in roads:
        # Segment bounds eliminate most distance calculations.
        var a: Vector2 = road[0]
        var b: Vector2 = road[1]
        if p.x < minf(a.x,b.x)-best or p.x > maxf(a.x,b.x)+best or p.y < minf(a.y,b.y)-best or p.y > maxf(a.y,b.y)+best:
            continue
        best = minf(best,p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b)))
    return best

func nearest_location(p: Vector2) -> String:
    var best := 100.0
    var name_value := "The Backcountry"
    for site in locations:
        var d := p.distance_to(site[1])
        if d < best:
            best = d
            name_value = site[0]
    return name_value

func road_mask() -> ImageTexture:
    var img := Image.create_empty(1024,1024,false,Image.FORMAT_R8)
    img.fill(Color.BLACK)
    for road in roads:
        var a: Vector2 = (road[0]+Vector2.ONE*HALF)/4000.0*1023.0
        var b: Vector2 = (road[1]+Vector2.ONE*HALF)/4000.0*1023.0
        var count := maxi(1,ceili(a.distance_to(b)*2.0))
        for i in range(count+1):
            var p := a.lerp(b,float(i)/count).round()
            for dz in range(-2,3):
                for dx in range(-2,3):
                    var x := int(p.x)+dx
                    var y := int(p.y)+dz
                    if x >= 0 and x < 1024 and y >= 0 and y < 1024:
                        var weight := 1.0-smoothstep(0.7,2.5,Vector2(dx,dz).length())
                        if weight > img.get_pixel(x,y).r:
                            img.set_pixel(x,y,Color(weight,0,0))
    img.generate_mipmaps()
    return ImageTexture.create_from_image(img)
