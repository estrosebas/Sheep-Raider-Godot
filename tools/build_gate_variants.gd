extends "res://tools/build_shared_items.gd"
func _init():
 var slug = OS.get_cmdline_user_args()[0]
 var definitions = JSON.parse_string(FileAccess.get_file_as_string("res://assets/levels/"+slug+"/data/gate_variants.json"))
 for definition in definitions:
  var base: String = definition.directory
  build_costume(base,definition)
  var file = FileAccess.open(base+"/worn.tscn",FileAccess.WRITE)
  file.store_string('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/cinematics/original_actor.gd" id="1"]\n[node name="OriginalGate" type="Node3D"]\nscript = ExtResource("1")\nasset_directory = "'+base+'"\n')
 quit()
