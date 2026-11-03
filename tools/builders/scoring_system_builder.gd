## Builder: registers ScoringSystem as an AutoLoad singleton in project.godot.
## Usage: Run headless via `godot --headless -s res://tools/builders/scoring_system_builder.gd`

extends SceneTree


const AUTOLOAD_NAME: String = "ScoringSystem"
const AUTOLOAD_PATH: String = "res://scripts/core/scoring_system.gd"
const PROJECT_GODOT: String = "res://project.godot"


func _init() -> void:
	print("[ScoringSystemBuilder] Registering AutoLoad: %s → %s" % [AUTOLOAD_NAME, AUTOLOAD_PATH])
	_register_autoload()
	print("[ScoringSystemBuilder] Done!")
	quit()


func _register_autoload() -> void:
	var config := ConfigFile.new()
	var err := config.load(PROJECT_GODOT)
	if err != OK:
		push_error("[ScoringSystemBuilder] Failed to load %s: %d" % [PROJECT_GODOT, err])
		return

	# Check if already registered.
	if config.has_section_key("autoload", AUTOLOAD_NAME):
		var current_path: String = config.get_value("autoload", AUTOLOAD_NAME)
		if current_path == "*" + AUTOLOAD_PATH:
			print("[ScoringSystemBuilder] AutoLoad already registered.")
			return
		# Remove stale entry.
		config.del_value("autoload", AUTOLOAD_NAME)

	# Register the autoload.
	config.set_value("autoload", AUTOLOAD_NAME, "*" + AUTOLOAD_PATH)

	# Save.
	err = config.save(PROJECT_GODOT)
	if err != OK:
		push_error("[ScoringSystemBuilder] Failed to save %s: %d" % [PROJECT_GODOT, err])
		return

	print("[ScoringSystemBuilder] AutoLoad registered at: %s" % AUTOLOAD_PATH)
