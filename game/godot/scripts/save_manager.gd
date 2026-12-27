extends RefCounted
class_name AfterfallSaveManager

const SAVE_PATH := "user://afterfall_run.cfg"

static func load_run() -> Dictionary:
    var config := ConfigFile.new()
    var error := config.load(SAVE_PATH)
    if error != OK:
        return {}
    var saved: Variant = config.get_value("run", "state", {})
    return saved if saved is Dictionary else {}

static func save_run(state: Dictionary) -> void:
    var config := ConfigFile.new()
    config.set_value("run", "state", state)
    var error := config.save(SAVE_PATH)
    if error != OK:
        push_warning("AFTERFALL save failed: %s" % error)

static func delete_run() -> void:
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.remove_absolute(SAVE_PATH)
