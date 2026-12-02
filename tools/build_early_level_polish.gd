extends "res://tools/build_shared_items.gd"
func _init():
	for slug in ["lvl_00","lvl_01"]:
		var base = "res://assets/levels/"+slug
		var data = JSON.parse_string(FileAccess.get_file_as_string(base+"/data/early_polish.json"))
		for definition in data.models:
			build_costume(definition.directory,definition)
			var file = FileAccess.open(definition.directory+"/worn.tscn",FileAccess.WRITE)
			file.store_string('[gd_scene load_steps=2 format=3]\n[ext_resource type="Script" path="res://scripts/cinematics/original_actor.gd" id="1"]\n[node name="OriginalActor" type="Node3D"]\nscript = ExtResource("1")\nasset_directory = "%s"\n'%definition.directory)
		if slug=="lvl_00":
			var original: ArrayMesh = load(base+"/level_objects.tres")
			var bank = JSON.parse_string(FileAccess.get_file_as_string(base+"/data/polish_static_data.json"))
			var mesh = ArrayMesh.new()
			for surface in range(original.get_surface_count()):
				var page = original.surface_get_name(surface).get_slice("_",2)
				if not bank.has(page): page = str(int(original.surface_get_name(surface).trim_prefix("mat_page_")))
				# Original tutorial surface names are page_N, preserve its material.
				if not bank.has(page): page = original.surface_get_name(surface).get_slice("_",1)
				var group: Dictionary = bank[page]
				if group.verts.is_empty(): continue
				var arrays = []; arrays.resize(Mesh.ARRAY_MAX)
				var vertices = PackedVector3Array(); var uv = PackedVector2Array(); var colors = PackedColorArray()
				for j in range(group.verts.size()):
					var v = group.verts[j]; var u = group.uvs[j]; var c = group.cols[j]
					var divisor = 128.0 if int(page)>=0 else 255.0
					vertices.append(Vector3(v[0],v[1],v[2])); uv.append(Vector2(u[0],u[1])); colors.append(Color(round(c[0]*divisor)/255.0,round(c[1]*divisor)/255.0,round(c[2]*divisor)/255.0))
				arrays[Mesh.ARRAY_VERTEX] = vertices; arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_COLOR] = colors
				var indices = PackedInt32Array()
				for j in range(vertices.size()): indices.append(j)
				arrays[Mesh.ARRAY_INDEX] = indices
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
				mesh.surface_set_name(mesh.get_surface_count()-1,original.surface_get_name(surface)); mesh.surface_set_material(mesh.get_surface_count()-1,original.surface_get_material(surface))
			ResourceSaver.save(Space.mesh_from_export(mesh),base+"/polish_objects.tres")
	quit()
