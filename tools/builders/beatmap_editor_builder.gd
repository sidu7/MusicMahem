## Scene builder: beatmap_editor.tscn
## Generates the Phase 4 beatmap editor (Task 1, Issue #77; timeline script
## added by Task 2, Issue #78): root Control with beatmap_editor.gd, a
## Music-bus AudioStreamPlayer, the info label, the TimelinePanel/
## TimelineControl pair (timeline_control.gd since Task 2), the
## TransportBar (Play/Pause/Stop + Add Left/Right + Delete + Snap +
## Zoom out/%/in since Task 7 + SeekSlider),
## the BottomBar (Save/Cancel), and the shared ErrorDialog. Every node's
## owner is the packed root.
## Usage: godot --headless --path . -s res://tools/builders/beatmap_editor_builder.gd

extends SceneTree

const SCENE_PATH: String = "res://scenes/beatmap_editor.tscn"

## Background tint — same dark scheme as the upload wizard.
const BG_COLOR: Color = Color(0.08, 0.09, 0.11)
## Screen margin in pixels.
const MARGIN: float = 24.0
## Transport bar height; the bottom bar sits below it with 12 px gaps.
const TRANSPORT_HEIGHT: float = 48.0
const BOTTOM_HEIGHT: float = 40.0
const BAR_GAP: float = 12.0


func _init() -> void:
	print("[BeatmapEditorBuilder] Creating beatmap_editor.tscn...")
	_build_editor_scene()
	print("[BeatmapEditorBuilder] Done!")
	quit()


func _build_editor_scene() -> void:
	# Root Control with beatmap_editor.gd — full-rect, stops mouse propagation.
	var editor_script: Script = preload("res://scripts/ui/beatmap_editor.gd")
	var root := Control.new()
	root.name = "BeatmapEditor"
	root.set_script(editor_script)
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	root.mouse_filter = Control.MOUSE_FILTER_STOP

	# Background — dark full-rect ColorRect.
	var background := ColorRect.new()
	background.name = "Background"
	background.color = BG_COLOR
	background.anchor_right = 1.0
	background.anchor_bottom = 1.0
	root.add_child(background)
	background.owner = root

	# AudioPlayer — plays the song on the Music bus (default_bus_layout.tres
	# defines the bus; the stream itself is assigned at runtime per
	# beatmap.audio_path, never packed into the scene).
	var audio_player := AudioStreamPlayer.new()
	audio_player.name = "AudioPlayer"
	audio_player.bus = "Music"
	root.add_child(audio_player)
	audio_player.owner = root

	# InfoLabel — "title — difficulty — N notes" (acceptance criterion 1).
	var info_label := Label.new()
	info_label.name = "InfoLabel"
	info_label.text = "No beatmap loaded"
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.anchor_right = 1.0
	info_label.offset_left = MARGIN
	info_label.offset_right = -MARGIN
	info_label.offset_top = MARGIN
	info_label.offset_bottom = MARGIN + 28.0
	root.add_child(info_label)
	info_label.owner = root

	# TimelinePanel — the drawing area between the info label and the
	# transport bar. PanelContainer so TimelineControl fills it.
	var timeline_panel := PanelContainer.new()
	timeline_panel.name = "TimelinePanel"
	timeline_panel.anchor_right = 1.0
	timeline_panel.anchor_bottom = 1.0
	timeline_panel.offset_left = MARGIN
	timeline_panel.offset_right = -MARGIN
	timeline_panel.offset_top = MARGIN + 40.0
	timeline_panel.offset_bottom = -(MARGIN + BOTTOM_HEIGHT + BAR_GAP + TRANSPORT_HEIGHT + BAR_GAP)
	root.add_child(timeline_panel)
	timeline_panel.owner = root

	# TimelineControl — drawing surface with the Task 2 (Issue #78) script
	# attached (timeline_control.gd: no autoload refs, so set_script() works
	# in -s mode and pack() carries the reference normally).
	var timeline_control := Control.new()
	timeline_control.name = "TimelineControl"
	timeline_control.anchor_right = 1.0
	timeline_control.anchor_bottom = 1.0
	var tl_script: Script = load("res://scripts/ui/timeline_control.gd")
	if tl_script == null:
		push_error("[BeatmapEditorBuilder] timeline_control.gd failed to load")
		return
	timeline_control.set_script(tl_script)
	timeline_panel.add_child(timeline_control)
	timeline_control.owner = root

	# TransportBar — Play/Pause/Stop buttons plus the seek slider.
	var transport_bar := HBoxContainer.new()
	transport_bar.name = "TransportBar"
	transport_bar.anchor_top = 1.0
	transport_bar.anchor_right = 1.0
	transport_bar.offset_left = MARGIN
	transport_bar.offset_right = -MARGIN
	transport_bar.offset_top = -(MARGIN + BOTTOM_HEIGHT + BAR_GAP + TRANSPORT_HEIGHT)
	transport_bar.offset_bottom = -(MARGIN + BOTTOM_HEIGHT + BAR_GAP)
	transport_bar.add_theme_constant_override("separation", 12)
	root.add_child(transport_bar)
	transport_bar.owner = root

	var play_button := Button.new()
	play_button.name = "PlayButton"
	play_button.text = "Play"
	play_button.custom_minimum_size = Vector2(72.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(play_button)
	play_button.owner = root

	var pause_button := Button.new()
	pause_button.name = "PauseButton"
	pause_button.text = "Pause"
	pause_button.custom_minimum_size = Vector2(72.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(pause_button)
	pause_button.owner = root

	var stop_button := Button.new()
	stop_button.name = "StopButton"
	stop_button.text = "Stop"
	stop_button.custom_minimum_size = Vector2(72.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(stop_button)
	stop_button.owner = root

	# Task 3: Add Left / Add Right — insert a note at the playhead.
	var add_left_button := Button.new()
	add_left_button.name = "AddLeftButton"
	add_left_button.text = "Add Left"
	add_left_button.custom_minimum_size = Vector2(88.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(add_left_button)
	add_left_button.owner = root

	var add_right_button := Button.new()
	add_right_button.name = "AddRightButton"
	add_right_button.text = "Add Right"
	add_right_button.custom_minimum_size = Vector2(88.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(add_right_button)
	add_right_button.owner = root

	# Task 4: Delete — removes the selected note (a no-op without a
	# selection); same pattern/size as the Add buttons.
	var delete_button := Button.new()
	delete_button.name = "DeleteButton"
	delete_button.text = "Delete"
	delete_button.custom_minimum_size = Vector2(88.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(delete_button)
	delete_button.owner = root

	# Task 6: Snap checkbox — checked by default; the editor reads/writes
	# GameSession.editor_snap_enabled and mirrors the flag onto the
	# timeline's drag guide. Disabled with a tooltip when no beats exist.
	var snap_check := CheckBox.new()
	snap_check.name = "SnapCheck"
	snap_check.text = "Snap"
	snap_check.button_pressed = true
	snap_check.tooltip_text = "Snap notes to the nearest beat within 80 ms."
	snap_check.custom_minimum_size = Vector2(72.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(snap_check)
	snap_check.owner = root

	# Task 7: zoom controls (out | % | in) between SnapCheck and the
	# expanding SeekSlider. ZoomLabel shows the scale relative to the
	# default 0.1 px/ms (100%); the editor keeps it in sync via the
	# timeline's zoom_changed signal.
	var zoom_out_button := Button.new()
	zoom_out_button.name = "ZoomOutButton"
	zoom_out_button.text = "Zoom -"
	zoom_out_button.tooltip_text = "Zoom out (÷1.5)."
	zoom_out_button.custom_minimum_size = Vector2(72.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(zoom_out_button)
	zoom_out_button.owner = root

	var zoom_label := Label.new()
	zoom_label.name = "ZoomLabel"
	zoom_label.text = "100%"
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	zoom_label.tooltip_text = "Timeline scale (100% = default)."
	zoom_label.custom_minimum_size = Vector2(56.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(zoom_label)
	zoom_label.owner = root

	var zoom_in_button := Button.new()
	zoom_in_button.name = "ZoomInButton"
	zoom_in_button.text = "Zoom +"
	zoom_in_button.tooltip_text = "Zoom in (×1.5)."
	zoom_in_button.custom_minimum_size = Vector2(72.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(zoom_in_button)
	zoom_in_button.owner = root

	# SeekSlider — max_value is set at runtime from duration_ms(); the
	# controller guards programmatic updates with _syncing_slider.
	var seek_slider := HSlider.new()
	seek_slider.name = "SeekSlider"
	seek_slider.min_value = 0.0
	seek_slider.max_value = 1.0
	seek_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	seek_slider.custom_minimum_size = Vector2(0.0, TRANSPORT_HEIGHT)
	transport_bar.add_child(seek_slider)
	seek_slider.owner = root

	# BottomBar — Save / Cancel at the bottom right.
	var bottom_bar := HBoxContainer.new()
	bottom_bar.name = "BottomBar"
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_right = 1.0
	bottom_bar.offset_left = -MARGIN
	bottom_bar.offset_right = -MARGIN
	bottom_bar.offset_top = -(MARGIN + BOTTOM_HEIGHT)
	bottom_bar.offset_bottom = -MARGIN
	bottom_bar.alignment = BoxContainer.ALIGNMENT_END
	bottom_bar.add_theme_constant_override("separation", 12)
	root.add_child(bottom_bar)
	bottom_bar.owner = root

	var save_button := Button.new()
	save_button.name = "SaveButton"
	save_button.text = "Save"
	save_button.custom_minimum_size = Vector2(100.0, BOTTOM_HEIGHT)
	bottom_bar.add_child(save_button)
	save_button.owner = root

	var cancel_button := Button.new()
	cancel_button.name = "CancelButton"
	cancel_button.text = "Cancel"
	cancel_button.custom_minimum_size = Vector2(100.0, BOTTOM_HEIGHT)
	bottom_bar.add_child(cancel_button)
	cancel_button.owner = root

	# ErrorDialog — AcceptDialog for load/save/validation errors.
	var error_dialog := AcceptDialog.new()
	error_dialog.name = "ErrorDialog"
	error_dialog.title = "Beatmap Editor"
	error_dialog.dialog_text = ""
	error_dialog.ok_button_text = "OK"
	root.add_child(error_dialog)
	error_dialog.owner = root

	# Task 8: SavedLabel — brief "Saved!" feedback above the bottom bar,
	# hidden until a successful save; SavedTimer (one_shot, 1.5 s) hides it
	# again on timeout (editor script _show_saved_feedback / timer handler).
	var saved_label := Label.new()
	saved_label.name = "SavedLabel"
	saved_label.text = "Saved!"
	saved_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	saved_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	saved_label.anchor_right = 1.0
	saved_label.offset_left = MARGIN
	saved_label.offset_right = -MARGIN
	saved_label.offset_top = -(MARGIN + BOTTOM_HEIGHT + BAR_GAP + TRANSPORT_HEIGHT + 32.0)
	saved_label.offset_bottom = -(MARGIN + BOTTOM_HEIGHT + BAR_GAP + TRANSPORT_HEIGHT)
	saved_label.visible = false
	root.add_child(saved_label)
	saved_label.owner = root

	var saved_timer := Timer.new()
	saved_timer.name = "SavedTimer"
	saved_timer.wait_time = 1.5
	saved_timer.one_shot = true
	saved_timer.autostart = false
	root.add_child(saved_timer)
	saved_timer.owner = root

	# Task 8: OverwriteConfirm — asked BEFORE any write to an existing
	# chart file (task doc: overwrite ALWAYS requires confirmation). The
	# dialog text is set at runtime with the target path; confirmed drives
	# _perform_save(), cancel is silent.
	var overwrite_confirm := ConfirmationDialog.new()
	overwrite_confirm.name = "OverwriteConfirm"
	overwrite_confirm.title = "Overwrite Beatmap?"
	overwrite_confirm.dialog_text = ""
	overwrite_confirm.ok_button_text = "Overwrite"
	overwrite_confirm.cancel_button_text = "Cancel"
	root.add_child(overwrite_confirm)
	overwrite_confirm.owner = root

	# Pack & save.
	var scene := PackedScene.new()
	var result := scene.pack(root)
	if result != OK:
		push_error("[BeatmapEditorBuilder] Failed to pack scene: %d" % result)
		return

	result = ResourceSaver.save(scene, SCENE_PATH)
	if result != OK:
		push_error("[BeatmapEditorBuilder] Failed to save scene: %d" % result)
		return

	# beatmap_editor.gd references the GameSession autoload, which cannot be
	# resolved in `-s` (SceneTree script) mode: the script fails to compile,
	# set_script() above is silently rejected, and pack() then writes the
	# scene without any script reference. Re-attach it textually (same
	# workaround as upload_wizard_builder/hud_builder) and verify it stuck.
	_append_root_script(SCENE_PATH, editor_script, "BeatmapEditor")

	print("[BeatmapEditorBuilder] Scene saved to: " + SCENE_PATH)


## Append the root node's script reference to a saved .tscn file.
## Needed because the editor script references the GameSession autoload,
## which does not resolve under `-s` mode: the script fails to compile,
## set_script() is silently rejected, and pack() writes the scene without
## the reference. Appending only needs the script's path string.
func _append_root_script(scene_path: String, script_res: Script, node_name: String) -> void:
	if script_res == null:
		push_error("[BeatmapEditorBuilder] Editor script resource is null")
		return

	var file := FileAccess.open(scene_path, FileAccess.READ)
	if file == null:
		push_error("[BeatmapEditorBuilder] Cannot read scene: %s" % scene_path)
		return
	var content := file.get_as_text()
	file.close()

	# Skip if the reference is already present (e.g. the script compiled and
	# pack() attached it) — appending twice would duplicate the ext_resource.
	var ext_marker := "[ext_resource type=\"Script\" path=\"%s\"" % script_res.resource_path
	if content.contains(ext_marker):
		print("[BeatmapEditorBuilder] Root script already attached: %s" % script_res.resource_path)
		return

	# Determine the next ext_resource ID number.
	var max_id := 0
	var id_re := RegEx.new()
	id_re.compile(r"id=\"(\d+)_")
	var matches := id_re.search_all(content)
	for m in matches:
		var n := int(m.get_string(1))
		if n > max_id:
			max_id = n
	var next_id := max_id + 1

	# Build a unique suffix from a simple hash.
	var suffix := str(hash(script_res.resource_path) & 0xFFFF).pad_zeros(5)
	var ext_id := "%d_%s" % [next_id, suffix]

	# Insert [ext_resource] after the [gd_scene] header line.
	var first_nl := content.find("\n")
	if first_nl != -1:
		var ext_line := "\n[ext_resource type=\"Script\" path=\"%s\" id=\"%s\"]" % [script_res.resource_path, ext_id]
		content = content.substr(0, first_nl + 1) + ext_line + content.substr(first_nl + 1)

	# Insert `script = ExtResource("...")` after the root node declaration.
	# Leading AND trailing newlines: the root may have properties (e.g.
	# anchors) on the line following the node header — without the trailing
	# newline the first property would be glued to the script line.
	var node_line := "[node name=\"%s\" type=\"Control\" unique_id=" % node_name
	var idx := content.find(node_line)
	if idx != -1:
		var eol := content.find("\n", idx)
		if eol != -1:
			var script_line := "\nscript = ExtResource(\"%s\")\n" % ext_id
			content = content.substr(0, eol + 1) + script_line + content.substr(eol + 1)
		else:
			push_error("[BeatmapEditorBuilder] Malformed root node line")
			return
	else:
		push_error("[BeatmapEditorBuilder] Could not find root node '%s' in scene" % node_name)
		return

	file = FileAccess.open(scene_path, FileAccess.WRITE)
	if file == null:
		push_error("[BeatmapEditorBuilder] Cannot write scene: %s" % scene_path)
		return
	file.store_string(content)
	file.close()

	# Verify the reference actually landed in the saved file (task doc step:
	# confirm the .tscn contains the root script).
	file = FileAccess.open(scene_path, FileAccess.READ)
	var verify := ""
	if file != null:
		verify = file.get_as_text()
		file.close()
	if not verify.contains(ext_marker) or not verify.contains("script = ExtResource(\"%s\")" % ext_id):
		push_error("[BeatmapEditorBuilder] Root script reference missing after append")
		return
	print("[BeatmapEditorBuilder] Root script persisted: %s" % script_res.resource_path)