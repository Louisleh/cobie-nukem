extends SceneTree
## Read actual exported resource values in a fresh process. Unlike a source-tree
## test or ResourceSaver roundtrip, --main-pack exercises export text-to-binary
## conversion and loads the scripts/resources shipped inside the selected PCK.
##
## A temporary fixture supplies the currently unauthored mission-pack field:
##   godot --headless --path CHECKOUT --script ABS_PATH_TO_THIS_SCRIPT -- --prepare-fixture
## Export that isolated checkout using its ordinary Web/macOS preset. Then:
##   COBIE_TEST_SAVE_ROOT=ISOLATED_SAVE_DIR godot --headless --main-pack ABS_PCK \
##     --script ABS_PATH_TO_THIS_SCRIPT -- --require-pack --with-fixture
## Run from outside a source project to prevent accidental source-tree fallback.
## When changing only script defaults, invalidate the isolated .godot/exported
## conversion cache before re-exporting: its .res entries may otherwise retain
## values produced by the previous script despite a fresh editor import.
## Remove resources/export_probe/packed_array_contract.tres after validation;
## the fixture is test-only and must not enter a distributed release artifact.
## Production packs omit --with-fixture (the default); this retains
## exact Walker/warmup checks and verifies the shipped MissionPack script default,
## but explicitly reports the fixture-backed serialization check as NOT PRESENT.
## Exit 0 = checked contracts pass; 1 = a mismatch or invalid probe setup.

const WALKER_PATH := "res://resources/enemies/animal_control_walker_presentation.tres"
const PACK_SCRIPT_PATH := "res://scripts/core/mission_pack_definition.gd"
const PACK_FIXTURE_PATH := "res://resources/export_probe/packed_array_contract.tres"
const DIRECTIONS := ["front", "front_left", "left", "back_left", "back", "back_right", "right", "front_right"]
const PACK_PATHS := ["res://scenes/levels/episode_1_level_1.tscn", "res://resources/level/salmon_creek_warmup.tres"]
const WARMUP_PATHS := {
	"salmon_creek": [
		"res://scenes/player/cobie_player.tscn", "res://scenes/enemies/animal_control_walker.tscn",
		"res://scenes/enemies/compliance_hound.tscn", "res://scenes/weapons/fetch_projectile.tscn",
	],
	"rain_city": [
		"res://scenes/player/cobie_player.tscn", "res://scenes/enemies/compliance_gull.tscn",
		"res://scenes/enemies/umbrella_shield_enforcer.tscn", "res://scenes/set_pieces/citation_convoy.tscn",
		"res://scenes/weapons/fetch_projectile.tscn",
	],
	"mount_hood": [
		"res://scenes/player/cobie_player.tscn", "res://scenes/enemies/ski_patrol_ranger.tscn",
		"res://scenes/enemies/avalanche_recon_drone.tscn", "res://scenes/enemies/municipal_snowcat.tscn",
		"res://assets/materials/mount_hood/packed_snow.tres", "res://assets/materials/mount_hood/lodge_timber.tres",
	],
	"moon": [
		"res://scenes/player/cobie_player.tscn", "res://scenes/enemies/lunar_kennel_sentinel.tscn",
		"res://scenes/enemies/vacuum_compliance_orb.tscn", "res://scenes/enemies/lunar_leashmaster.tscn",
	],
	"ventura": [
		"res://scenes/player/cobie_player.tscn", "res://scenes/enemies/beach_patrol_enforcer.tscn",
		"res://scenes/enemies/citation_pelican.tscn", "res://scenes/enemies/ventura_tidebreaker.tscn",
		"res://scenes/pickups/tennis_balls.tscn",
	],
}

var failures: Array[String] = []
var observations: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if OS.get_environment("COBIE_TEST_SAVE_ROOT").is_empty():
		failures.append("Set COBIE_TEST_SAVE_ROOT to an isolated directory for the external probe")
		_finish()
		return
	var arguments := OS.get_cmdline_user_args()
	if "--prepare-fixture" in arguments:
		_prepare_fixture()
		_finish()
		return
	var identity_index := arguments.find("--expect-build")
	if identity_index >= 0:
		if arguments.size() < identity_index + 4:
			failures.append("Expected exactly three source build identity values")
		else:
			_check_build_identity(arguments.slice(identity_index + 1, identity_index + 4))
	if "--require-pack" in arguments:
		# Conversion writes this remap into the PCK, never into the source tree.
		if not FileAccess.file_exists(WALKER_PATH + ".remap"):
			failures.append("Expected exported .tres.remap; source-tree data is not packaged evidence")
		else:
			var remap := ConfigFile.new()
			var remap_error := remap.load(WALKER_PATH + ".remap")
			var binary_path := String(remap.get_value("remap", "path", "")) if remap_error == OK else ""
			var binary := FileAccess.open(binary_path, FileAccess.READ) if not binary_path.is_empty() else null
			if binary == null or binary.get_buffer(4).get_string_from_ascii() not in ["RSRC", "RSCC"]:
				failures.append("Export remap does not resolve to a real converted binary resource")
	var walker := _read_resource(WALKER_PATH)
	if walker != null:
		_check_array(walker, WALKER_PATH, &"direction_order", DIRECTIONS)
		var errors: PackedStringArray = walker.call("validate")
		if not errors.is_empty():
			failures.append("Exported Walker profile validation: %s" % [errors])
		if not bool(walker.get("scale_metadata_required")) or int(walker.get("opaque_frame_height")) != 217 or int(walker.get("feet_baseline")) != 235:
			failures.append("Exported Walker lost required measured-scale metadata")
	for mission: String in WARMUP_PATHS:
		var path := "res://resources/level/%s_warmup.tres" % mission
		var warmup := _read_resource(path)
		if warmup != null:
			_check_array(warmup, path, &"critical_paths", WARMUP_PATHS[mission])
	if "--with-fixture" not in arguments:
		if ResourceLoader.exists(PACK_FIXTURE_PATH):
			failures.append("Temporary contract fixture must be removed from production exports")
		var script := load(PACK_SCRIPT_PATH) as Script
		if script == null:
			failures.append("Packaged MissionPackDefinition script is missing")
		else:
			var definition: Resource = script.new()
			var value: Variant = definition.get("required_resource_paths")
			if not value is PackedStringArray or not value.is_empty():
				failures.append("Packaged MissionPackDefinition default is not an empty PackedStringArray")
			observations.append({"resource": PACK_SCRIPT_PATH, "property": "required_resource_paths", "value": value,
				"scope": "script default only; serialized fixture NOT PRESENT in production pack"})
	else:
		var pack := _read_resource(PACK_FIXTURE_PATH)
		if pack != null:
			_check_array(pack, PACK_FIXTURE_PATH, &"required_resource_paths", PACK_PATHS)
	_finish()


func _read_resource(path: String) -> Resource:
	if not ResourceLoader.exists(path):
		failures.append("Missing required probe resource: %s" % path)
		return null
	var resource := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)
	if resource == null:
		failures.append("Could not load probe resource: %s" % path)
	return resource


func _check_array(resource: Resource, path: String, property: StringName, expected: Array) -> void:
	var value: Variant = resource.get(property)
	observations.append({"resource": path, "property": String(property), "value": value, "expected": expected})
	if not value is PackedStringArray:
		failures.append("%s.%s has type %s, expected PackedStringArray" % [path, property, typeof(value)])
		return
	if value != PackedStringArray(expected):
		failures.append("%s.%s differs: actual=%s expected=%s" % [path, property, value, expected])
	if property != &"direction_order":
		for target_path: String in value:
			if not ResourceLoader.exists(target_path):
				failures.append("%s.%s references missing packaged resource %s" % [path, property, target_path])


func _prepare_fixture() -> void:
	if FileAccess.file_exists(WALKER_PATH + ".remap"):
		failures.append("Fixture preparation is only allowed in an isolated source checkout")
		return
	if FileAccess.file_exists(PACK_FIXTURE_PATH):
		failures.append("Refusing to overwrite an existing export fixture")
		return
	var script := load(PACK_SCRIPT_PATH) as Script
	if script == null:
		failures.append("MissionPackDefinition script missing")
		return
	var fixture: Resource = script.new()
	fixture.set("pack_id", &"temporary_export_contract_fixture")
	fixture.set("required_resource_paths", PackedStringArray(PACK_PATHS))
	var error := DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(PACK_FIXTURE_PATH.get_base_dir()))
	if error == OK:
		error = ResourceSaver.save(fixture, PACK_FIXTURE_PATH)
	if error != OK:
		failures.append("Cannot write isolated temporary fixture: %s" % error)
	else:
		observations.append({"fixture_created": PACK_FIXTURE_PATH, "must_remove_before_distribution": true})


func _check_build_identity(expected: PackedStringArray) -> void:
	var path := "res://scripts/core/build_info.gd"
	var script := load(path) as Script
	if script == null:
		failures.append("Cannot load packaged BuildInfo")
		return
	var constants := script.get_script_constant_map()
	var actual := PackedStringArray()
	for field in [&"VERSION", &"REVISION", &"BUILD_ID"]:
		actual.append(String(constants.get(field, "")))
	observations.append({"resource": path, "property": "build_identity", "value": actual, "expected": expected})
	if actual != expected:
		failures.append("Packaged build identity mismatch: %s != %s" % [str(actual), str(expected)])


func _finish() -> void:
	for failure in failures:
		push_error(failure)
	print("EXPORTED_RESOURCE_CONTRACT " + JSON.stringify({
		"result": "PASS" if failures.is_empty() else "FAIL", "errors": failures,
		"conversion_remap_present": FileAccess.file_exists(WALKER_PATH + ".remap"),
		"observations": observations,
	}))
	quit(0 if failures.is_empty() else 1)
