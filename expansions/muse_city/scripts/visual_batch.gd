class_name MuseCityVisualBatch extends RefCounted
## Merge immutable, one-surface procedural city meshes into 80m material batches.
## No collisions, missions, aircraft, text labels, moving traffic, or old-world assets touched.
## The original per-instance bounds/LOD become small spatial chunks; actual material, shadow,
## texture/triplanar coordinates, UVs and normals are retained. Only the city generator subtree.
static func optimize(gen: Node3D) -> Dictionary:
	var groups: Dictionary={}
	for n in gen.find_children("*","MeshInstance3D",true,false):
		var mi := n as MeshInstance3D
		var parent:=mi.get_parent();var moving:=false
		while parent and parent!=gen:
			if parent is AnimatableBody3D or parent is CharacterBody3D or parent is RigidBody3D: moving=true;break
			parent=parent.get_parent()
		if moving:continue
		if mi.mesh==null or mi.mesh.get_surface_count()!=1 or mi.visibility_range_end>0 or mi.visibility_range_begin>0 or mi.get_surface_override_material(0)!=null or mi.material_override!=null:continue
		var mat:=mi.mesh.surface_get_material(0)
		if mat==null or not mat is StandardMaterial3D or mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED:continue
		var pos:=mi.global_position
		var cx:=floori(pos.x/80.0);var cz:=floori(pos.z/80.0)
		var key: String="%s:%d:%d:%d"%[mat.get_instance_id(),cx,cz,mi.cast_shadow]
		if not groups.has(key):groups[key]=[]
		(groups[key] as Array).append(mi)
	var removed:=0;var batches:=0
	var holder:=Node3D.new();holder.name="StaticMaterialBatches";gen.add_child(holder)
	var inv:=holder.global_transform.affine_inverse()
	for key in groups:
		var members: Array = groups[key]
		if members.size()<4:continue
		var first := members[0] as MeshInstance3D
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for member in members:
			var mi:=member as MeshInstance3D
			st.append_from(mi.mesh,0,inv*mi.global_transform)
		var merged:=st.commit()
		if merged==null or merged.get_surface_count()==0:continue
		merged.surface_set_material(0,first.mesh.surface_get_material(0))
		var batch:=MeshInstance3D.new();batch.mesh=merged;batch.cast_shadow=first.cast_shadow;batch.gi_mode=GeometryInstance3D.GI_MODE_STATIC;holder.add_child(batch)
		for member in members: member.queue_free(); removed+=1
		batches+=1
	print("City static mesh batches ",batches," replaced ",removed," separate visual nodes")
	return {"batches":batches,"removed":removed}
