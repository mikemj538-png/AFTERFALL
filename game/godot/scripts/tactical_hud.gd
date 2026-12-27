extends Control
class_name AfterfallTacticalHUD

const FONT = preload("res://assets/ui/fonts/BarlowCondensed-Regular.ttf")
const BLUR = preload("res://shaders/hud_blur.gdshader")
const ICONS := [
    preload("res://assets/ui/icons/condition.svg"),
    preload("res://assets/ui/icons/stamina.svg"),
    preload("res://assets/ui/icons/energy.svg"),
    preload("res://assets/ui/icons/hydration.svg"),
    preload("res://assets/ui/icons/alert.svg"),
    preload("res://assets/ui/icons/bleeding.svg")
]
const BONE := Color("c9cec4")
const MUTED := Color("9ba39d")
const SLATE := Color("7f949e")
const AMBER := Color("b58d58")
const WATER := Color("829ca5")
const CRITICAL := Color("a83e36")
const CHARCOAL := Color(0.0549, 0.0627, 0.0667, 0.58)
const LINE := Color(1, 1, 1, 0.06)
const COLORS := [BONE, SLATE, AMBER, WATER]
const DIRECTIONS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const MODES := ["SAFE", "SINGLE", "BURST", "AUTO"]

# All fields are presentation-only. No simulation of equipment or damage
# occurs here. A future game equipment controller can supply a real readout.
var values := PackedFloat32Array([100, 100, 100, 100])
var displayed := PackedFloat32Array([100, 100, 100, 100])
var heading := 0.0
var zone := "Ashen District"
var clock := "09:30"
var recovery := ""
var route := ""
var rations := 0
var water := 0
var crouched := false
var first_person := false
var bleeding := false
var equipment: Dictionary = {}
var _scale := 1.0
var _panels: Dictionary = {}
var _rects: Dictionary = {}
var _status_icons: Array[int] = []
var _blur_material: ShaderMaterial

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _blur_material = ShaderMaterial.new()
    _blur_material.shader = BLUR
    # A small screen-reading surface for each cluster, not a fullscreen blur.
    for key in ["compass", "vitals", "equipment", "status", "quick", "objective"]:
        var surface := ColorRect.new()
        surface.name = key.capitalize() + "Surface"
        surface.mouse_filter = Control.MOUSE_FILTER_IGNORE
        surface.show_behind_parent = true
        surface.color = CHARCOAL
        surface.material = _blur_material
        add_child(surface)
        _panels[key] = surface
    resized.connect(_layout)
    _layout()

func sync_player(player: AfterfallPlayer) -> void:
    values[0] = clampf(player.health, 0.0, 100.0)
    values[1] = clampf(player.stamina, 0.0, 100.0)
    values[2] = clampf(player.energy, 0.0, 100.0)
    values[3] = clampf(player.hydration, 0.0, 100.0)
    # Map north = -Z, east = +X. Use the view direction, not mesh rotation.
    var view := -player.global_basis.z
    heading = fposmod(rad_to_deg(atan2(view.x, -view.z)), 360.0)
    rations = player.rations
    water = player.water
    crouched = player.crouched
    first_person = player.first_person
    _update_status()
    queue_redraw()

func set_location(location: String, time_text: String) -> void:
    zone = location
    clock = time_text
    queue_redraw()

func set_objective(title: String, detail: String) -> void:
    recovery = title
    route = detail
    queue_redraw()

func set_bleeding(active: bool) -> void:
    bleeding = active
    _update_status()

func set_equipment_readout(data: Dictionary) -> void:
    # Empty = no equipment. Never present invented ammunition in the MVP.
    equipment.clear()
    if not data.is_empty() and data.has("name") and data.has("magazine") and data.has("reserve"):
        equipment = {
            "name": String(data["name"]).substr(0, 28),
            "mode": String(data.get("mode", "SAFE")) if String(data.get("mode", "SAFE")) in MODES else "SAFE",
            "magazine": clampi(int(data["magazine"]), 0, 999),
            "reserve": clampi(int(data["reserve"]), 0, 9999)
        }
    _layout()

func _update_status() -> void:
    var icons: Array[int] = []
    if bleeding: icons.append(5)
    if values[0] <= 20: icons.append(4)
    if values[1] <= 25: icons.append(1)
    if values[2] <= 25: icons.append(2)
    if values[3] <= 25: icons.append(3)
    if icons != _status_icons:
        _status_icons = icons
        _layout()

func _process(delta: float) -> void:
    # Exponential ease-out, approximately 120 ms to settle.
    var weight := 1.0 - exp(-delta * 22.0)
    var changed := false
    for i in range(values.size()):
        if absf(displayed[i] - values[i]) > 0.01:
            displayed[i] = lerpf(displayed[i], values[i], weight)
            if absf(displayed[i] - values[i]) < 0.02:
                displayed[i] = values[i]
            changed = true
    if changed:
        queue_redraw()

func _layout() -> void:
    if _panels.is_empty():
        return
    _scale = clampf(minf(size.x / 1920.0, size.y / 1080.0), 0.55, 2.0)
    var s := _scale
    var margin := 20.0 * s
    var compass_width := minf(482.0 * s, size.x * 0.72)
    var right := size.x - margin
    var bottom := size.y - margin
    _rects["compass"] = Rect2((size.x-compass_width)*0.5, 14*s, compass_width, 63*s)
    _rects["vitals"] = Rect2(right-302*s, bottom-48*s, 302*s, 48*s)
    var above := bottom-53*s
    _rects["equipment"] = Rect2(right-220*s, above-48*s, 220*s, 48*s)
    if not equipment.is_empty():
        above -= 53*s
    var status_width := float(_status_icons.size()) * 25*s + 12*s
    _rects["status"] = Rect2(right-status_width, above-25*s, status_width, 25*s)
    _rects["objective"] = Rect2(margin, 14*s, 232*s, 54*s)
    _rects["quick"] = Rect2(margin, bottom-31*s, 242*s, 31*s)
    for key in _rects:
        var rect: Rect2 = _rects[key]
        var surface: ColorRect = _panels[key]
        surface.position = rect.position
        surface.size = rect.size
        surface.visible = (key != "equipment" or not equipment.is_empty()) and (key != "status" or not _status_icons.is_empty())
    queue_redraw()

func _line_rect(key: String, color := LINE) -> Rect2:
    var r: Rect2 = _rects[key]
    draw_rect(r, color, false, maxf(0.75, _scale))
    return r

func _text(value: String, point: Vector2, px: int, color := BONE, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
    draw_string(FONT, point, value.to_upper(), align, width, maxi(9, roundi(px * _scale)), color)

func _icon(index: int, point: Vector2, extent: float, color: Color) -> void:
    draw_texture_rect(ICONS[index], Rect2(point, Vector2.ONE * extent), false, color)

func _draw() -> void:
    if _rects.is_empty():
        return
    var s := _scale
    var compass := _line_rect("compass")
    var cp := compass.position
    var cx := compass.get_center().x
    _text(zone, cp+Vector2(10,17)*s, 13, MUTED)
    _text(clock, Vector2(compass.end.x-10*s-38*s, cp.y+17*s), 13, MUTED, HORIZONTAL_ALIGNMENT_RIGHT, 38*s)
    _text("%03d°" % (roundi(heading)%360), Vector2(cx-30*s, cp.y+18*s), 18, BONE, HORIZONTAL_ALIGNMENT_CENTER, 60*s)
    var start := ceili((heading-60.0)/15.0)*15
    for i in range(9):
        var bearing := start+i*15
        var unit := (bearing-heading+60.0)/120.0
        if unit < 0.02 or unit > 0.98:
            continue
        var deg := posmod(bearing, 360)
        var major := deg % 45 == 0
        var x := lerpf(compass.position.x+11*s,compass.end.x-11*s,unit)
        var y := cp.y+29*s
        draw_line(Vector2(x,y),Vector2(x,y+(9 if major else 5)*s), BONE if major else MUTED, maxf(0.6,s))
        var label: String = DIRECTIONS[int(deg/45)] if major else (str(deg) if deg % 30 == 0 else "")
        if not label.is_empty():
            _text(label, Vector2(x-16*s,cp.y+54*s),14 if major else 12, BONE if major else MUTED,HORIZONTAL_ALIGNMENT_CENTER,32*s)
    draw_colored_polygon(PackedVector2Array([Vector2(cx-3*s,cp.y+25*s),Vector2(cx+3*s,cp.y+25*s),Vector2(cx,cp.y+30*s)]),BONE)

    var objective := _line_rect("objective")
    _text(recovery, objective.position+Vector2(10,20)*s, 17, BONE)
    _text(route, objective.position+Vector2(10,40)*s, 13, MUTED)

    var quick := _line_rect("quick")
    var qp := quick.position
    _text("1",qp+Vector2(9,20)*s,14,MUTED)
    _icon(2,qp+Vector2(22,7)*s,17*s,AMBER)
    _text("×%d" % rations,qp+Vector2(42,20)*s,15)
    _text("2",qp+Vector2(73,20)*s,14,MUTED)
    _icon(3,qp+Vector2(86,7)*s,17*s,WATER)
    _text("×%d" % water,qp+Vector2(106,20)*s,15)
    _text("I KIT     M MAP",qp+Vector2(140,20)*s,14,BONE)

    var vital := _line_rect("vitals", Color(CRITICAL,0.72) if values[0]<=20 or bleeding else LINE)
    var slot_width := (vital.size.x-18*s-21*s)/4.0
    for i in range(4):
        var point := vital.position + Vector2(9*s+i*(slot_width+7*s),0)
        var color: Color = COLORS[i]
        var critical := values[i] <= (20.0 if i == 0 else 10.0)
        if critical:
            color = CRITICAL
        _icon(i,point+Vector2(0,7)*s,22*s,color)
        _text(str(roundi(values[i])),point+Vector2(24*s,25*s),17,color if critical else BONE,HORIZONTAL_ALIGNMENT_RIGHT,slot_width-24*s)
        var track := Rect2(point+Vector2(0,34)*s,Vector2(slot_width,clampf(4*s,3.0,5.0)))
        draw_rect(track,Color(BONE,0.12))
        if values[i] <= 25 and not critical:
            draw_rect(track.grow(1.0*s),Color(AMBER,0.35),false,maxf(0.6,s))
        var fill := track
        fill.size.x *= displayed[i]/100.0
        draw_rect(fill,color)

    if not equipment.is_empty():
        var item := _line_rect("equipment")
        _text(equipment.name,item.position+Vector2(10,15)*s,12,MUTED)
        draw_rect(Rect2(item.position+Vector2(10,27)*s,Vector2.ONE*8*s),BONE,false,maxf(0.6,s))
        _text(equipment.mode,item.position+Vector2(23,36)*s,14,BONE)
        var ammo := "%02d / %d" % [equipment.magazine,equipment.reserve]
        _text(ammo,item.position+Vector2(100,32)*s,25,BONE,HORIZONTAL_ALIGNMENT_RIGHT,110*s)

    if not _status_icons.is_empty():
        var status := _line_rect("status")
        for i in range(_status_icons.size()):
            var icon := _status_icons[i]
            var color := CRITICAL if icon >= 4 else AMBER
            var point := status.position+Vector2(6+i*25,4)*s
            draw_rect(Rect2(point+Vector2(0,3)*s,Vector2(2,11)*s),color)
            _icon(icon,point+Vector2(5,0)*s,17*s,color)
