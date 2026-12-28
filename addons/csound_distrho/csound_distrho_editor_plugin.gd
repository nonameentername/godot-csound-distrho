@tool
extends EditorPlugin

const Lv2ExportPlugin = preload("res://addons/csound_distrho/csound_distrho_lv2_export_plugin.gd")
const Vst3ExportPlugin = preload("res://addons/csound_distrho/csound_distrho_vst3_export_plugin.gd")
const ClapExportPlugin = preload("res://addons/csound_distrho/csound_distrho_clap_export_plugin.gd")
const AuExportPlugin = preload("res://addons/csound_distrho/csound_distrho_au_export_plugin.gd")
const PluginInstance = preload("res://addons/csound_distrho/csound_distrho_plugin_instance.gd")

var lv2_export_plugin: EditorExportPlugin
var vst3_export_plugin: EditorExportPlugin
var clap_export_plugin: EditorExportPlugin
var au_export_plugin: EditorExportPlugin


func _enter_tree() -> void:
	_register_project_settings()
	lv2_export_plugin = Lv2ExportPlugin.new()
	vst3_export_plugin = Vst3ExportPlugin.new()
	clap_export_plugin = ClapExportPlugin.new()
	au_export_plugin = AuExportPlugin.new()
	add_export_plugin(lv2_export_plugin)
	add_export_plugin(vst3_export_plugin)
	add_export_plugin(clap_export_plugin)
	add_export_plugin(au_export_plugin)


func _exit_tree() -> void:
	if lv2_export_plugin != null:
		remove_export_plugin(lv2_export_plugin)
		lv2_export_plugin = null
	if vst3_export_plugin != null:
		remove_export_plugin(vst3_export_plugin)
		vst3_export_plugin = null
	if clap_export_plugin != null:
		remove_export_plugin(clap_export_plugin)
		clap_export_plugin = null
	if au_export_plugin != null:
		remove_export_plugin(au_export_plugin)
		au_export_plugin = null


func _register_project_settings() -> void:
	if not ProjectSettings.has_setting(PluginInstance.PROJECT_SETTING_PATH):
		ProjectSettings.set_setting(
			PluginInstance.PROJECT_SETTING_PATH, PluginInstance.DEFAULT_INSTANCE_PATH
		)
	ProjectSettings.set_initial_value(
		PluginInstance.PROJECT_SETTING_PATH, PluginInstance.DEFAULT_INSTANCE_PATH
	)
	(
		ProjectSettings
		. add_property_info(
			{
				"name": PluginInstance.PROJECT_SETTING_PATH,
				"type": TYPE_STRING,
				"hint": PROPERTY_HINT_FILE,
				"hint_string": "*.gd,*.tres,*.res",
			}
		)
	)
