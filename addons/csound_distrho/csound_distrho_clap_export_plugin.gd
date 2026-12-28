@tool
extends EditorExportPlugin
class_name CsoundDistrhoClapExportPlugin

const MODE_EXECUTABLE := 493  # Unix 0755
const PluginInstance = preload("res://addons/csound_distrho/csound_distrho_plugin_instance.gd")

var clap_enabled: bool = false
var target_platform: String = ""
var root_target_path: String = ""
var build_type: String = "release"
var plugin_info_bytes: PackedByteArray = PackedByteArray()


func _get_name() -> String:
	return "CsoundDistrhoClapExportPlugin"


func _export_begin(features: PackedStringArray, is_debug: bool, path: String, _flags: int) -> void:
	target_platform = ""
	root_target_path = ProjectSettings.globalize_path(path).get_base_dir()
	build_type = "debug" if is_debug else "release"

	for platform in ["linux", "macos", "windows"]:
		if platform in features:
			target_platform = platform
			break

	clap_enabled = ("clap" in features) and (target_platform in ["linux", "macos", "windows"])
	plugin_info_bytes = PackedByteArray()
	if clap_enabled:
		plugin_info_bytes = PluginInstance.load_project_plugin_info_json()
		if not plugin_info_bytes.is_empty():
			add_file("res://distrho_plugin_info.json", plugin_info_bytes, false)


func _export_end() -> void:
	if not clap_enabled:
		return

	var template_base := "res://addons/csound_distrho/bin/%s/%s" % [target_platform, build_type]
	var plugin_name := root_target_path.get_file().trim_suffix(".clap")
	if plugin_name.is_empty():
		plugin_name = "csound-distrho"

	if target_platform == "macos":
		_export_macos(template_base, plugin_name)
	else:
		_export_desktop_file(template_base, plugin_name)


func _export_macos(template_base: String, plugin_name: String) -> void:
	var binary_dir := root_target_path.path_join("Contents/MacOS")
	var ui_dir := binary_dir.path_join("ui")

	var err := _move_root_files(root_target_path, ui_dir)
	if err != OK:
		push_error(
			(
				"CsoundDistrhoClapExportPlugin: failed to move Web UI files to ui/: %s"
				% error_string(err)
			)
		)
		return

	var src_clap := template_base.path_join("bin/csound-distrho.clap")
	err = _copy_directory(src_clap, root_target_path)
	if err != OK:
		push_error(
			(
				"CsoundDistrhoClapExportPlugin: failed to copy CLAP template from %s: %s"
				% [src_clap, error_string(err)]
			)
		)
		return

	var provider_name := _provider_filename("macos")
	var src_provider := template_base.path_join("bin").path_join(provider_name)
	if FileAccess.file_exists(src_provider):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(src_provider),
			binary_dir.path_join(provider_name),
			MODE_EXECUTABLE
		)

	if plugin_name != "csound-distrho":
		var old_bin := binary_dir.path_join("csound-distrho")
		var new_bin := binary_dir.path_join(plugin_name)
		if FileAccess.file_exists(old_bin):
			DirAccess.rename_absolute(old_bin, new_bin)

		var plist_path := root_target_path.path_join("Contents/Info.plist")
		if FileAccess.file_exists(plist_path):
			var plist := FileAccess.get_file_as_string(plist_path)
			plist = plist.replace(
				"<string>csound-distrho</string>", "<string>%s</string>" % plugin_name
			)
			plist = plist.replace(
				"studio.kx.distrho.csound-distrho", "studio.kx.distrho.%s" % plugin_name
			)
			var plist_file := FileAccess.open(plist_path, FileAccess.WRITE)
			if plist_file != null:
				plist_file.store_string(plist)


func _export_desktop_file(template_base: String, plugin_name: String) -> void:
	var ui_dir := root_target_path.path_join("ui")

	var err := _move_root_files(root_target_path, ui_dir)
	if err != OK:
		push_error(
			(
				"CsoundDistrhoClapExportPlugin: failed to move Web UI files to ui/: %s"
				% error_string(err)
			)
		)
		return

	var src_bin_dir := template_base.path_join("bin")
	var src_clap := src_bin_dir.path_join("csound-distrho.clap")
	if not FileAccess.file_exists(src_clap):
		push_error("CsoundDistrhoClapExportPlugin: missing CLAP template at %s" % src_clap)
		return

	err = DirAccess.copy_absolute(
		ProjectSettings.globalize_path(src_clap),
		root_target_path.path_join(plugin_name + ".clap"),
		MODE_EXECUTABLE
	)
	if err != OK:
		push_error(
			"CsoundDistrhoClapExportPlugin: failed to copy CLAP binary: %s" % error_string(err)
		)
		return

	# Copy runtime shared libraries (Csound + MinGW runtime DLLs) alongside the .clap binary.
	var bin_dir := DirAccess.open(src_bin_dir)
	if bin_dir != null:
		for file in bin_dir.get_files():
			if _is_runtime_lib(target_platform, file):
				DirAccess.copy_absolute(
					ProjectSettings.globalize_path(src_bin_dir.path_join(file)),
					root_target_path.path_join(file),
					MODE_EXECUTABLE
				)

	var provider_name := _provider_filename(target_platform)
	var src_provider := src_bin_dir.path_join(provider_name)
	if FileAccess.file_exists(src_provider):
		DirAccess.copy_absolute(
			ProjectSettings.globalize_path(src_provider),
			root_target_path.path_join(provider_name),
			MODE_EXECUTABLE
		)


static func _is_runtime_lib(platform: String, filename: String) -> bool:
	match platform:
		"windows":
			return (
				filename == "csound7_64.dll"
				or (filename.begins_with("lib") and filename.ends_with(".dll"))
			)
		"linux":
			return filename.begins_with("libcsound64.so")
		_:
			return false


static func _provider_filename(platform: String) -> String:
	match platform:
		"windows":
			return "csound_distrho_provider.dll"
		"macos":
			return "libcsound_distrho_provider.dylib"
		_:
			return "libcsound_distrho_provider.so"


static func _copy_directory(src: String, dest: String) -> Error:
	var err := DirAccess.make_dir_recursive_absolute(dest)
	if err != OK and err != ERR_ALREADY_EXISTS:
		return err

	var src_root_abs := ProjectSettings.globalize_path(src)
	if OS.get_name().to_lower() != "windows":
		var output := []
		var code := OS.execute("cp", ["-a", src_root_abs.path_join("."), dest], output, true)
		if code == 0:
			return OK

	var src_dir := DirAccess.open(src)
	if src_dir == null:
		return DirAccess.get_open_error()

	for directory in src_dir.get_directories():
		err = _copy_directory(src.path_join(directory), dest.path_join(directory))
		if err != OK:
			return err

	for file in src_dir.get_files():
		var src_abs := ProjectSettings.globalize_path(src.path_join(file))
		var dst_abs := dest.path_join(file)
		var mode := -1
		if (
			file.ends_with(".so")
			or file.ends_with(".dylib")
			or ".so." in file
			or dest.ends_with("/Contents/MacOS")
		):
			mode = MODE_EXECUTABLE
		err = DirAccess.copy_absolute(src_abs, dst_abs, mode)
		if err != OK:
			return err

	return OK


static func _move_root_files(src: String, dest: String) -> Error:
	var err := DirAccess.make_dir_recursive_absolute(dest)
	if err != OK and err != ERR_ALREADY_EXISTS:
		return err

	var src_dir := DirAccess.open(src)
	if src_dir == null:
		return DirAccess.get_open_error()

	for file in src_dir.get_files():
		err = DirAccess.rename_absolute(src.path_join(file), dest.path_join(file))
		if err != OK:
			return err

	return OK
