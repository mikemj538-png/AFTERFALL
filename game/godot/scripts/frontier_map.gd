extends Control
class_name AfterfallFrontierMap

var plan: AfterfallWorldPlan
var world_position := Vector3.ZERO
var heading := 0.0
var discovered: Array = []
var camp_position: Variant = null
var _height_colors: Array[Color] = []

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    var half := _half()
    var step := half*2.0/30.0
    for iz in range(30):
        for ix in range(30):
            var p := Vector2(-half+(ix+0.5)*step,-half+(iz+0.5)*step)
            var h := plan.height_at(p.x,p.y) if plan != null else AfterfallFrontier.height_at(p.x,p.y)
            _height_colors.append(Color(0.20,0.26,0.18).lerp(Color(0.42,0.44,0.30),clampf(h/(280.0 if plan != null else 24.0),0,1)))

func _half() -> float:
    return AfterfallWorldPlan.HALF if plan != null else AfterfallFrontier.HALF

func _point(p: Vector2, chart: Rect2) -> Vector2:
    return chart.position + (p + Vector2.ONE * _half()) / (_half()*2) * chart.size

func _draw() -> void:
    var bg := Color(0.055,0.073,0.067,0.98)
    var ink := Color(0.80,0.86,0.76)
    var muted := Color(0.39,0.49,0.43)
    var gold := Color(0.91,0.79,0.51)
    draw_rect(Rect2(Vector2.ZERO,size),bg)
    var font := AfterfallTacticalHUD.FONT
    draw_string(font,Vector2(26,38),"FRONTIER   /   FIELD MAP",HORIZONTAL_ALIGNMENT_LEFT,-1,25,ink)
    draw_string(font,Vector2(26,62),("4 km x 4 km   •   NORTH UP" if plan != null else "600 m x 600 m   •   NORTH UP"),HORIZONTAL_ALIGNMENT_LEFT,-1,14,muted)
    var chart := Rect2(Vector2(26,80),Vector2(size.x-52,size.y-126))
    draw_rect(chart,Color(0.17,0.23,0.17))
    # Contour shading follows the same deterministic height function as terrain.
    var half := _half()
    var step := half*2.0/30.0
    for iz in range(30):
        for ix in range(30):
            var p := Vector2(-half+ix*step,-half+iz*step)
            draw_rect(Rect2(_point(p,chart),chart.size/30.0+Vector2.ONE),_height_colors[iz*30+ix])
    for coord in range(-int(half),int(half)+1,int(half/4.0)):
        draw_line(_point(Vector2(coord,-half),chart),_point(Vector2(coord,half),chart),Color(0.5,0.60,0.48,0.17),1)
        draw_line(_point(Vector2(-half,coord),chart),_point(Vector2(half,coord),chart),Color(0.5,0.60,0.48,0.17),1)
    for road in (plan.roads if plan != null else AfterfallFrontier.ROADS):
        draw_line(_point(road[0],chart),_point(road[1],chart),Color(0.66,0.63,0.48),3)
    for location in (plan.locations if plan != null else AfterfallFrontier.LOCATIONS):
        var point := _point(location[1],chart)
        var seen := discovered.has(location[0])
        draw_circle(point,5.5,gold if seen else muted)
        draw_circle(point,9,Color(gold,0.32) if seen else Color(muted,0.32),false,1.5)
        draw_string(font,point+Vector2(12,-9),location[0],HORIZONTAL_ALIGNMENT_LEFT,-1,15,ink if seen else Color(0.66,0.73,0.61))
    var extraction := _point(plan.extraction if plan != null else Vector2(0,-55),chart)
    draw_arc(extraction,7,0,TAU,20,Color(0.4,0.95,0.55),2)
    if camp_position is Vector3:
        var camp: Vector3 = camp_position
        var pos := _point(Vector2(camp.x,camp.z),chart)
        draw_rect(Rect2(pos-Vector2(4,4),Vector2(8,8)),Color(0.93,0.56,0.29))
    var here := _point(Vector2(world_position.x,world_position.z),chart)
    var forward := Vector2(-sin(heading),-cos(heading))
    var tangent := Vector2(-forward.y,forward.x)
    draw_colored_polygon(PackedVector2Array([here+forward*13,here-forward*8+tangent*7,here-forward*8-tangent*7]),Color(0.96,0.98,0.88))
    draw_rect(chart,muted,false,1)
    draw_string(font,Vector2(26,size.y-17),"M / ESC   Close map      •      White arrow: survivor      •      Gold: explored",HORIZONTAL_ALIGNMENT_LEFT,-1,15,ink)
