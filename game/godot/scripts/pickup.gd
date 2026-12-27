extends Area3D
class_name AfterfallPickup

@export_enum("supply", "medical", "scrap") var pickup_kind := "supply"
@export var display_name := "Supply cache"
signal collected(pickup_id: String, kind: String)

var is_collected := false

func _ready() -> void:
    collision_layer = 2
    collision_mask = 0
    var shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 1.0
    shape.shape = sphere
    add_child(shape)
    var asset := "survival/resource-planks" if pickup_kind == "scrap" else "survival/box-large"
    var tint := Color(1.0, 0.91, 0.67) if pickup_kind == "supply" else (Color(0.58, 1.0, 0.81) if pickup_kind == "medical" else Color(0.84, 0.89, 0.94))
    AfterfallArt.instance(self, asset, Vector3(0, -0.25, 0), Vector3(0.8, 0.65 if pickup_kind != "scrap" else 0.22, 0.75), 0.2, tint)
    var marker := Label3D.new()
    marker.text = "◆"
    marker.font_size = 44
    marker.outline_size = 6
    marker.modulate = tint
    marker.position.y = 1.0
    marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    marker.pixel_size = 0.008
    marker.visibility_range_end = 23.0
    marker.visibility_range_end_margin = 4.0
    add_child(marker)

func interact(player: AfterfallPlayer) -> void:
    if is_collected:
        return
    is_collected = true
    player.collect_supply(pickup_kind)
    collected.emit(name, pickup_kind)
    queue_free()
