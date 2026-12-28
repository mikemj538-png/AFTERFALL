extends RefCounted
class_name AfterfallSaveManager

const SAVE_PATH := "user://afterfall_run.cfg"

const WASTELAND_SAVE_PATH := "user://afterfall_wasteland_run.cfg"

static func active_path() -> String:
    return WASTELAND_SAVE_PATH if AfterfallWorldPlan.enabled() else SAVE_PATH

static func load_run() -> Dictionary:
    var config := ConfigFile.new()
    var error := config.load(active_path())
    if error != OK:
        return {}
    var saved: Variant = config.get_value("run", "state", {})
    return saved if saved is Dictionary else {}

static func save_run(state: Dictionary) -> void:
    var config := ConfigFile.new()
    config.set_value("run", "state", state)
    var error := config.save(active_path())
    if error != OK:
        push_warning("AFTERFALL save failed: %s" % error)

static func delete_run() -> void:
    if FileAccess.file_exists(active_path()):
        DirAccess.remove_absolute(active_path())
