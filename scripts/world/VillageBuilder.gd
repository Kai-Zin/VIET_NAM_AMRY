class_name VillageBuilder
extends Node3D

# Dựng nhà cấp 4 mái ngói đỏ truyền thống Việt Nam (có hiên, cột gỗ, mái dốc hai chiều)
func _create_vietnamese_house_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var col_wall := Color(0.84, 0.78, 0.64)   # Tường vôi vàng nhạt
	var col_roof := Color(0.62, 0.21, 0.14)   # Ngói đỏ đất nung
	var col_wood := Color(0.32, 0.20, 0.12)   # Cột gỗ / cửa gỗ
	var col_base := Color(0.45, 0.44, 0.41)   # Nền móng gạch/đá

	# 1. Nền móng
	_add_box(st, Vector3(0, 0.25, 0), Vector3(6.6, 0.5, 4.8), col_base)
	# 2. Thân nhà chính (lùi vào để chừa hiên phía trước)
	_add_box(st, Vector3(0, 1.7, -0.4), Vector3(5.8, 2.5, 3.4), col_wall)
	# 3. Cửa chính & cửa sổ gỗ
	_add_box(st, Vector3(0, 1.45, 1.32), Vector3(1.2, 1.9, 0.12), col_wood)
	_add_box(st, Vector3(-1.8, 1.7, 1.32), Vector3(0.9, 0.9, 0.12), col_wood)
	_add_box(st, Vector3(1.8, 1.7, 1.32), Vector3(0.9, 0.9, 0.12), col_wood)
	# 4. Hàng cột gỗ trước hiên
	for x_col in [-2.6, -0.9, 0.9, 2.6]:
		_add_box(st, Vector3(x_col, 1.65, 2.0), Vector3(0.22, 2.4, 0.22), col_wood)

	# 5. Mái ngói dốc hai chiều có đua mái rộng che nắng mưa
	var w := 3.65
	var d_front := 2.7
	var d_back := -2.55
	var y_eave := 2.85
	var y_ridge := 4.45

	var fl := Vector3(-w, y_eave, d_front)
	var fr := Vector3(w, y_eave, d_front)
	var bl := Vector3(-w, y_eave, d_back)
	var br := Vector3(w, y_eave, d_back)
	var rl := Vector3(-w, y_ridge, 0.05)
	var rr := Vector3(w, y_ridge, 0.05)

	st.set_color(col_roof)
	# Mặt mái trước
	st.add_vertex(fl); st.add_vertex(fr); st.add_vertex(rl)
	st.add_vertex(fr); st.add_vertex(rr); st.add_vertex(rl)
	# Mặt mái sau
	st.add_vertex(br); st.add_vertex(bl); st.add_vertex(rr)
	st.add_vertex(bl); st.add_vertex(rl); st.add_vertex(rr)

	# Đầu hồi hai bên tường
	st.set_color(col_wall)
	st.add_vertex(Vector3(-2.9, y_eave, 1.3)); st.add_vertex(Vector3(-2.9, y_eave, -2.1)); st.add_vertex(Vector3(-2.9, y_ridge - 0.1, 0.05))
	st.add_vertex(Vector3(2.9, y_eave, -2.1)); st.add_vertex(Vector3(2.9, y_eave, 1.3)); st.add_vertex(Vector3(2.9, y_ridge - 0.1, 0.05))

	st.generate_normals()
	return st.commit()

func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var v := [
		center + Vector3(-hx, -hy,  hz), center + Vector3( hx, -hy,  hz),
		center + Vector3( hx,  hy,  hz), center + Vector3(-hx,  hy,  hz),
		center + Vector3(-hx, -hy, -hz), center + Vector3( hx, -hy, -hz),
		center + Vector3( hx,  hy, -hz), center + Vector3(-hx,  hy, -hz),
	]
	var faces := [
		[0,1,2, 0,2,3], [5,4,7, 5,7,6], [4,0,3, 4,3,7],
		[1,5,6, 1,6,2], [3,2,6, 3,6,7], [4,5,1, 4,1,0]
	]
	st.set_color(col)
	for f in faces:
		for idx in f:
			st.add_vertex(v[idx])

func spawn_villages(terrain: TerrainBuilder) -> Array[Vector2]:
	var centers: Array[Vector2] = [
		Vector2(65.0, 45.0),
		Vector2(-75.0, 55.0),
		Vector2(85.0, -50.0)
	]
	var house_mesh := _create_vietnamese_house_mesh()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.78

	var rng := RandomNumberGenerator.new()
	rng.seed = 404555

	for v_idx in range(centers.size()):
		var c := centers[v_idx]
		var cluster := Node3D.new()
		cluster.name = "Village_%d" % (v_idx + 1)
		add_child(cluster)

		for h_idx in range(7):
			var angle := TAU * float(h_idx) / 7.0 + rng.randf_range(-0.2, 0.2)
			var dist := rng.randf_range(9.0, 20.0)
			var x := c.x + cos(angle) * dist
			var z := c.y + sin(angle) * dist
			var y := terrain.get_height(x, z)
			if y < GameConfig.WATER_LEVEL + 1.2:
				continue

			var house := MeshInstance3D.new()
			house.mesh = house_mesh
			house.material_override = mat
			house.position = Vector3(x, y - 0.15, z)
			house.rotation.y = angle + PI * 0.5
			house.scale = Vector3.ONE * rng.randf_range(0.9, 1.15)
			cluster.add_child(house)

	return centers
