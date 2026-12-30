extends Node

# Zero-dependency Android-safe bootloader!
# Never references Terrain3D, Effekseer, or Jolt directly so the Gojo-inspired
# LoadingScreen ALWAYS renders on frame 1 even if a GDExtension fails to load.

const LOADING_SCRIPT := preload("res://scripts/loading_screen.gd")

var _ls: CanvasLayer = null


func _ready() -> void:
	# Mount LoadingScreen IMMEDIATELY (frame 1!)
	_ls = LOADING_SCRIPT.new()
	add_child(_ls)
	_ls.set_stage(0.06, "Awakening...")
	await get_tree().process_frame
	await get_tree().process_frame

	var has_t3d := ClassDB.class_exists("Terrain3D")
	var has_efk := ClassDB.class_exists("EffekseerEmitter3D")
	var has_vox := ClassDB.class_exists("VoxelTerrain")
	var diag := "OS=%s  T3D=%s  EFK=%s  VOX=%s  GPU=%s" % [
		OS.get_name(),
		str(has_t3d),
		str(has_efk),
		str(has_vox),
		RenderingServer.get_video_adapter_name().substr(0, 28),
	]
	print("BOOT_DIAG: ", diag)

	if not has_t3d:
		print("BOOT_DIAG: Terrain3D unavailable — activating built-in FallbackTerrain ground.")
		_ls.set_stage(0.18, "Preparing mobile ground...")
		await get_tree().process_frame
	else:
		_ls.set_stage(0.22, "Loading scene...")
		await get_tree().process_frame

	var main_sc: PackedScene = ResourceLoader.load("res://scenes/main.tscn") as PackedScene
	if main_sc == null:
		_ls.set_stage(0.25, "Failed to load main.tscn", diag + "\nResourceLoader returned null for res://scenes/main.tscn")
		return

	var inst := main_sc.instantiate()
	if inst == null:
		_ls.set_stage(0.28, "Failed to instantiate main scene", diag)
		return

	# Check whether mountain_world.gd attached cleanly (null script = parse error!)
	if inst.get_script() == null:
		_ls.set_stage(0.30, "Main script failed to compile", diag + "\nres://scripts/mountain_world.gd returned null script.")
		return

	_ls.set_stage(0.34, "Entering Suncrest...")
	# Reparent LoadingScreen to root so switching/keeping it active works cleanly alongside main scene
	var tree_root := get_tree().root
	remove_child(_ls)
	tree_root.add_child(_ls)
	tree_root.add_child(inst)
	get_tree().current_scene = inst
	queue_free()


func _short_env_line() -> String:
	return "%s · %s" % [OS.get_name(), RenderingServer.get_video_adapter_name().substr(0, 28)]
