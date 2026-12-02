@tool
class_name STUtilsMesh extends RefCounted

#region Static Methods
static func add_triangle(
	st: SurfaceTool,
	uv0: Vector2, v0: Vector3,
	uv1: Vector2, v1: Vector3,
	uv2: Vector2, v2: Vector3,
	reverse_faces: bool,
	modulate: Color = Color.WHITE,
	aux_uv0: Vector2 = Vector2.ZERO,
	aux_uv1: Vector2 = Vector2.ZERO,
	aux_uv2: Vector2 = Vector2.ZERO,
	) -> void:
		if (v1 - v0).cross(v2 - v0).length_squared() == 0.0:
			return
		
		st.set_color(modulate)
		
		if reverse_faces:
			st.set_uv2(aux_uv2); st.set_uv(uv2); st.add_vertex(v2)
			st.set_uv2(aux_uv1); st.set_uv(uv1); st.add_vertex(v1)
			st.set_uv2(aux_uv0); st.set_uv(uv0); st.add_vertex(v0)
		
		else:
			st.set_uv2(aux_uv0); st.set_uv(uv0); st.add_vertex(v0)
			st.set_uv2(aux_uv1); st.set_uv(uv1); st.add_vertex(v1)
			st.set_uv2(aux_uv2); st.set_uv(uv2); st.add_vertex(v2)


static func finish_surface(surface_tool: SurfaceTool, array_mesh: ArrayMesh) -> void:
	var surface_arrays: Array = surface_tool.commit_to_arrays()
	
	if surface_arrays.is_empty() or surface_arrays[Mesh.ARRAY_VERTEX] == null:
		return
	
	if surface_arrays[Mesh.ARRAY_VERTEX].is_empty():
		return
	
	surface_tool.generate_normals()
	surface_tool.generate_tangents()
	surface_tool.commit(array_mesh)


static func add_quad(
	surface_tool: SurfaceTool,
	uv0: Vector2, v0: Vector3,
	uv1: Vector2, v1: Vector3,
	uv2: Vector2, v2: Vector3,
	uv3: Vector2, v3: Vector3,
	reverse_faces: bool,
	modulate: Color = Color.WHITE,
	aux_uv0: Vector2 = Vector2.ZERO,
	aux_uv1: Vector2 = Vector2.ZERO,
	aux_uv2: Vector2 = Vector2.ZERO,
	aux_uv3: Vector2 = Vector2.ZERO,
	) -> void:
		add_triangle(
			surface_tool, uv0, v0, uv1, v1, uv2, v2, reverse_faces, modulate,
			aux_uv0, aux_uv1, aux_uv2
			)
		add_triangle(
			surface_tool, uv0, v0, uv2, v2, uv3, v3, reverse_faces, modulate,
			aux_uv0, aux_uv2, aux_uv3
			)
#endregion
