@tool
extends EditorPlugin

const Lv2ExportPlugin = preload("res://addons/csound_distrho/csound_distrho_lv2_export_plugin.gd")
const Vst3ExportPlugin = preload("res://addons/csound_distrho/csound_distrho_vst3_export_plugin.gd")

var lv2_export_plugin: EditorExportPlugin
var vst3_export_plugin: EditorExportPlugin


func _enter_tree() -> void:
	lv2_export_plugin = Lv2ExportPlugin.new()
	vst3_export_plugin = Vst3ExportPlugin.new()
	add_export_plugin(lv2_export_plugin)
	add_export_plugin(vst3_export_plugin)


func _exit_tree() -> void:
	if lv2_export_plugin != null:
		remove_export_plugin(lv2_export_plugin)
		lv2_export_plugin = null
	if vst3_export_plugin != null:
		remove_export_plugin(vst3_export_plugin)
		vst3_export_plugin = null
