class_name CBMeshFactory
extends RefCounted

## Procedural 2.5D primitive factory for tiles, actors, telegraphs, and Lich presence.

const GODRAYS_SHADER_PATH: String = "res://shaders/cb_beacon_godrays.gdshader"

static var _godrays_mesh: ArrayMesh = null
static var _godrays_shader: Shader = null


static func _get_godrays_mesh() -> ArrayMesh:
	if _godrays_mesh != null:
		return _godrays_mesh
	var hw: float = 0.62
	var h: float = 8.5
	var verts := PackedVector3Array([
		Vector3(-hw, h, 0.0),
		Vector3(hw, h, 0.0),
		Vector3(hw, 0.0, 0.0),
		Vector3(-hw, 0.0, 0.0),
	])
	var norms := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var uvs := PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)])
	var indices := PackedInt32Array([0, 1, 2, 0, 2, 3])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	_godrays_mesh = ArrayMesh.new()
	_godrays_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _godrays_mesh


static func _create_beacon_godrays(beam_color: Color) -> MeshInstance3D:
	if _godrays_shader == null:
		_godrays_shader = load(GODRAYS_SHADER_PATH) as Shader
	var inst := MeshInstance3D.new()
	inst.name = "BeaconGodrays"
	inst.mesh = _get_godrays_mesh()
	inst.position = Vector3(0.0, 0.05, 0.0)
	inst.rotation_order = EULER_ORDER_YXZ
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new()
	mat.shader = _godrays_shader
	mat.set_shader_parameter("u_beam_color", Color(beam_color.r, beam_color.g, beam_color.b, 0.62))
	inst.material_override = mat
	return inst


static func tile_to_world(cell: Vector2i, y: float = 0.0) -> Vector3:
	return Vector3(float(cell.x), y, float(cell.y))


static func create_player_node() -> Node3D:
	return CBHeroVisuals.create_player_rig()


static func create_tile_node(
	tile_type: int,
	stage: CBTypes.Stage,
	biome: CBTypes.Biome = CBTypes.Biome.FOREST,
	cell: Vector2i = Vector2i.ZERO,
	grid: Dictionary = {},
	seed_val: int = 0,
	prop_spec_override: Dictionary = {}
) -> Node3D:
	var root := Node3D.new()
	var use_forest_visuals: bool = (biome == CBTypes.Biome.FOREST and stage != CBTypes.Stage.INTERMISSION_FIELD)
	var floor_color: Color = CBPalette.FLOOR_FOREST
	if stage == CBTypes.Stage.INTERMISSION_FIELD:
		floor_color = CBPalette.FLOOR_INTERMISSION
	elif biome == CBTypes.Biome.CASTLE:
		floor_color = CBPalette.FLOOR_CASTLE
	elif biome == CBTypes.Biome.DUNGEON:
		floor_color = CBPalette.FLOOR_DUNGEON
	elif biome == CBTypes.Biome.BOSS_SANCTUM:
		floor_color = CBPalette.FLOOR_BOSS_SANCTUM
	if tile_type == int(CBTypes.TileType.SKIP_WARNING):
		floor_color = CBPalette.FLOOR_SKIP_WARNING

	var floor_mesh := MeshInstance3D.new()
	floor_mesh.name = "Floor"
	if use_forest_visuals:
		var floor_spec: Dictionary = CBForestVisuals.get_cell_floor_spec(cell, grid, seed_val)
		floor_mesh.mesh = CBForestVisuals.get_floor_mesh()
		floor_mesh.material_override = CBForestVisuals.get_floor_material(
			int(floor_spec["col"]),
			int(floor_spec["variation"]),
			int(floor_spec["rot"]),
			tile_type == int(CBTypes.TileType.SKIP_WARNING)
		)
		root.add_child(floor_mesh)
		if tile_type == int(CBTypes.TileType.FLOOR):
			var decor_specs: Array[Dictionary] = CBForestVisuals.get_cell_decor_specs(cell, int(floor_spec["variation"]), seed_val)
			for d_spec: Dictionary in decor_specs:
				var decor_mesh := MeshInstance3D.new()
				decor_mesh.name = "ForestDecor"
				decor_mesh.set_meta("is_forest_decor", true)
				decor_mesh.mesh = CBForestVisuals.get_decor_mesh()
				decor_mesh.material_override = CBForestVisuals.get_decor_material(
					int(d_spec["sprite"]),
					float(d_spec["phase"]),
					bool(d_spec["is_grass"])
				)
				decor_mesh.position = d_spec["offset"] as Vector3
				decor_mesh.rotation_order = EULER_ORDER_YXZ
				decor_mesh.rotation_degrees = Vector3(CBForestVisuals.PROP_TILT_DEG, 0.0, 0.0)
				var ds: float = float(d_spec["scale"])
				var dsx: float = -ds if bool(d_spec["flip_x"]) else ds
				decor_mesh.scale = Vector3(dsx, ds, ds)
				root.add_child(decor_mesh)
	else:
		var floor_box := BoxMesh.new()
		floor_box.size = Vector3(0.94, 0.16, 0.94)
		floor_mesh.mesh = floor_box
		floor_mesh.position = Vector3(0.0, -0.08, 0.0)
		floor_mesh.material_override = CBPalette.make_mat(floor_color)
		root.add_child(floor_mesh)

	match tile_type:
		CBTypes.TileType.WALL:
			var wall_mesh := MeshInstance3D.new()
			wall_mesh.name = "WallVisual"
			var wall_box := BoxMesh.new()
			wall_box.size = Vector3(0.94, 0.95, 0.94)
			wall_mesh.mesh = wall_box
			wall_mesh.position = Vector3(0.0, 0.475, 0.0)
			wall_mesh.material_override = CBPalette.make_mat(CBPalette.WALL)
			root.add_child(wall_mesh)
		CBTypes.TileType.TREE:
			var tree_root := Node3D.new()
			tree_root.name = "TreeVisual"
			if biome == CBTypes.Biome.CASTLE:
				var plinth := MeshInstance3D.new()
				var pl_box := BoxMesh.new()
				pl_box.size = Vector3(0.62, 0.14, 0.62)
				plinth.mesh = pl_box
				plinth.position = Vector3(0.0, 0.07, 0.0)
				plinth.material_override = CBPalette.make_mat(CBPalette.CHARGER_ARMOR)
				tree_root.add_child(plinth)

				var column := MeshInstance3D.new()
				var col_box := BoxMesh.new()
				col_box.size = Vector3(0.42, 0.76, 0.42)
				column.mesh = col_box
				column.position = Vector3(0.0, 0.52, 0.0)
				column.material_override = CBPalette.make_mat(CBPalette.CASTLE_PILLAR, 0.05)
				tree_root.add_child(column)

				var capital := MeshInstance3D.new()
				var cap_box := BoxMesh.new()
				cap_box.size = Vector3(0.56, 0.12, 0.56)
				capital.mesh = cap_box
				capital.position = Vector3(0.0, 0.96, 0.0)
				capital.material_override = CBPalette.make_mat(CBPalette.CASTLE_PILLAR_TRIM, 0.08)
				tree_root.add_child(capital)
			elif biome == CBTypes.Biome.DUNGEON or biome == CBTypes.Biome.BOSS_SANCTUM:
				var ob_plinth := MeshInstance3D.new()
				var op_box := BoxMesh.new()
				op_box.size = Vector3(0.64, 0.14, 0.64)
				ob_plinth.mesh = op_box
				ob_plinth.position = Vector3(0.0, 0.07, 0.0)
				ob_plinth.material_override = CBPalette.make_mat(CBPalette.CHARGER_ARMOR)
				tree_root.add_child(ob_plinth)

				var obelisk := MeshInstance3D.new()
				var ob_cyl := CylinderMesh.new()
				ob_cyl.top_radius = 0.18
				ob_cyl.bottom_radius = 0.30
				ob_cyl.height = 0.78
				ob_cyl.radial_segments = 4
				obelisk.mesh = ob_cyl
				obelisk.position = Vector3(0.0, 0.53, 0.0)
				obelisk.rotation_degrees = Vector3(0.0, 45.0, 0.0)
				obelisk.material_override = CBPalette.make_mat(CBPalette.DUNGEON_OBELISK, 0.08)
				tree_root.add_child(obelisk)

				var ob_cap := MeshInstance3D.new()
				var oc_box := BoxMesh.new()
				oc_box.size = Vector3(0.28, 0.12, 0.28)
				ob_cap.mesh = oc_box
				ob_cap.position = Vector3(0.0, 0.96, 0.0)
				ob_cap.rotation_degrees = Vector3(0.0, 45.0, 0.0)
				ob_cap.material_override = CBPalette.make_mat(CBPalette.DUNGEON_OBELISK_TRIM, 0.28)
				tree_root.add_child(ob_cap)
			else:
				var prop_spec: Dictionary = prop_spec_override if not prop_spec_override.is_empty() else CBForestVisuals.get_cell_tree_prop_spec(cell, seed_val)
				var prop_mesh := MeshInstance3D.new()
				prop_mesh.name = "ForestProp"
				prop_mesh.mesh = CBForestVisuals.get_prop_mesh()
				prop_mesh.material_override = CBForestVisuals.get_prop_material(
					int(prop_spec["sprite"]),
					float(prop_spec["phase"]),
					float(prop_spec["wind"]),
					String(prop_spec["category"])
				)
				prop_mesh.rotation_order = EULER_ORDER_YXZ
				prop_mesh.rotation_degrees = Vector3(CBForestVisuals.PROP_TILT_DEG, 0.0, 0.0)
				var s: float = float(prop_spec["scale"])
				var sx: float = -s if bool(prop_spec["flip_x"]) else s
				prop_mesh.scale = Vector3(sx, s, s)
				tree_root.add_child(prop_mesh)
				var prop_cat: String = String(prop_spec["category"])
				tree_root.set_meta("prop_category", prop_cat)
				root.set_meta("prop_spec_key", CBForestVisuals.get_prop_spec_key(prop_spec))
				if prop_cat == "trees":
					var is_ny: bool = (int(prop_spec["sprite"]) == 4)
					tree_root.set_meta("is_new_year_tree", is_ny)
					tree_root.add_child(CBForestVisuals.create_leaf_particles(false, is_ny))
			root.add_child(tree_root)
		CBTypes.TileType.TUTORIAL_BEACON, CBTypes.TileType.FOREST_BEACON:
			var beacon_root := Node3D.new()
			beacon_root.name = "BeaconVisual"
			var diamond := MeshInstance3D.new()
			var d_box := BoxMesh.new()
			d_box.size = Vector3(0.32, 0.32, 0.32)
			diamond.mesh = d_box
			diamond.position = Vector3(0.0, 0.56, 0.0)
			diamond.rotation_degrees = Vector3(35.0, 45.0, 35.0)
			diamond.material_override = CBPalette.make_mat(CBPalette.PORTAL_NEXT, 1.05)
			beacon_root.add_child(diamond)

			var pillar := MeshInstance3D.new()
			var p_cyl := CylinderMesh.new()
			p_cyl.top_radius = 0.12
			p_cyl.bottom_radius = 0.22
			p_cyl.height = 0.95
			p_cyl.radial_segments = 12
			pillar.mesh = p_cyl
			pillar.position = Vector3(0.0, 0.48, 0.0)
			pillar.material_override = CBPalette.make_mat(CBPalette.PORTAL_NEXT, 0.70, 0.28, true)
			beacon_root.add_child(pillar)
			root.add_child(beacon_root)
			root.add_child(_create_beacon_godrays(CBPalette.PORTAL_NEXT))
		CBTypes.TileType.BOSS_BEACON:
			var b_beacon := Node3D.new()
			b_beacon.name = "BeaconVisual"
			var b_diamond := MeshInstance3D.new()
			var bd_box := BoxMesh.new()
			bd_box.size = Vector3(0.34, 0.34, 0.34)
			b_diamond.mesh = bd_box
			b_diamond.position = Vector3(0.0, 0.58, 0.0)
			b_diamond.rotation_degrees = Vector3(35.0, 45.0, 35.0)
			b_diamond.material_override = CBPalette.make_mat(CBPalette.PORTAL_NEXT, 1.25)
			b_beacon.add_child(b_diamond)
			var b_ring := MeshInstance3D.new()
			var br_box := BoxMesh.new()
			br_box.size = Vector3(0.46, 0.08, 0.46)
			b_ring.mesh = br_box
			b_ring.position = Vector3(0.0, 0.12, 0.0)
			b_ring.material_override = CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.9)
			b_beacon.add_child(b_ring)
			root.add_child(b_beacon)
			root.add_child(_create_beacon_godrays(CBPalette.PORTAL_NEXT))
		CBTypes.TileType.NEXT_ROUND_PORTAL, CBTypes.TileType.SKIP_PORTAL:
			var is_skip: bool = tile_type == int(CBTypes.TileType.SKIP_PORTAL)
			var p_color: Color = CBPalette.PORTAL_SKIP if is_skip else CBPalette.PORTAL_NEXT
			var portal_root := Node3D.new()
			portal_root.name = "PortalVisual"

			var ring := MeshInstance3D.new()
			var torus := TorusMesh.new()
			torus.inner_radius = 0.24
			torus.outer_radius = 0.36
			torus.rings = 18
			torus.ring_segments = 10
			ring.mesh = torus
			ring.position = Vector3(0.0, 0.50, 0.0)
			ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			ring.material_override = CBPalette.make_mat(p_color, 1.0)
			portal_root.add_child(ring)

			var core := MeshInstance3D.new()
			var sphere := SphereMesh.new()
			sphere.radius = 0.17
			sphere.height = 0.34
			core.mesh = sphere
			core.position = Vector3(0.0, 0.50, 0.0)
			core.material_override = CBPalette.make_mat(p_color, 1.15, 0.65, true)
			portal_root.add_child(core)
			root.add_child(portal_root)
			root.add_child(_create_beacon_godrays(p_color))
		CBTypes.TileType.SPARRING_RUNE:
			var sigil := MeshInstance3D.new()
			var s_box := BoxMesh.new()
			s_box.size = Vector3(0.56, 0.04, 0.56)
			sigil.mesh = s_box
			sigil.position = Vector3(0.0, 0.025, 0.0)
			sigil.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			sigil.material_override = CBPalette.make_mat(CBPalette.SPARRING_RUNE, 0.45)
			root.add_child(sigil)
		CBTypes.TileType.FUTURE_PEDESTAL_SLOT:
			var ped := MeshInstance3D.new()
			var p_box := BoxMesh.new()
			p_box.size = Vector3(0.60, 0.08, 0.60)
			ped.mesh = p_box
			ped.position = Vector3(0.0, 0.04, 0.0)
			ped.material_override = CBPalette.make_mat(CBPalette.PEDESTAL_SLOT)
			root.add_child(ped)
		CBTypes.TileType.SPIKE_TRAP:
			var plate := MeshInstance3D.new()
			var pl_box := BoxMesh.new()
			pl_box.size = Vector3(0.72, 0.04, 0.72)
			plate.mesh = pl_box
			plate.position = Vector3(0.0, 0.02, 0.0)
			plate.material_override = CBPalette.make_mat(CBPalette.TRAP_PLATE)
			root.add_child(plate)

			var spike_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 0.55)
			for sx: float in [-0.18, 0.18]:
				for sz: float in [-0.18, 0.18]:
					var spike := MeshInstance3D.new()
					var cone := CylinderMesh.new()
					cone.top_radius = 0.01
					cone.bottom_radius = 0.09
					cone.height = 0.34
					cone.radial_segments = 4
					spike.mesh = cone
					spike.position = Vector3(sx, 0.19, sz)
					spike.rotation_degrees = Vector3(0.0, 45.0, 0.0)
					spike.material_override = spike_mat
					root.add_child(spike)
		CBTypes.TileType.BLAST_TRAP:
			var b_plate := MeshInstance3D.new()
			var bp_box := BoxMesh.new()
			bp_box.size = Vector3(0.74, 0.04, 0.74)
			b_plate.mesh = bp_box
			b_plate.position = Vector3(0.0, 0.02, 0.0)
			b_plate.material_override = CBPalette.make_mat(CBPalette.BLAST_RUNE_PLATE)
			root.add_child(b_plate)

			var rune_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.75)
			var bar_x := MeshInstance3D.new()
			var bx_box := BoxMesh.new()
			bx_box.size = Vector3(0.56, 0.045, 0.11)
			bar_x.mesh = bx_box
			bar_x.position = Vector3(0.0, 0.032, 0.0)
			bar_x.material_override = rune_mat
			root.add_child(bar_x)

			var bar_z := MeshInstance3D.new()
			var bz_box := BoxMesh.new()
			bz_box.size = Vector3(0.11, 0.045, 0.56)
			bar_z.mesh = bz_box
			bar_z.position = Vector3(0.0, 0.032, 0.0)
			bar_z.material_override = rune_mat
			root.add_child(bar_z)

			var gem := MeshInstance3D.new()
			var g_box := BoxMesh.new()
			g_box.size = Vector3(0.20, 0.06, 0.20)
			gem.mesh = g_box
			gem.position = Vector3(0.0, 0.04, 0.0)
			gem.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			gem.material_override = CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.85)
			root.add_child(gem)

	return root


static func create_enemy_node(
	hp: int,
	max_hp: int,
	archetype: CBTypes.EnemyArchetype = CBTypes.EnemyArchetype.STALKER
) -> Node3D:
	var root := Node3D.new()
	if archetype == CBTypes.EnemyArchetype.CHARGER:
		root.name = "EnemyCharger"
		var armor_base := MeshInstance3D.new()
		var ab_box := BoxMesh.new()
		ab_box.size = Vector3(0.68, 0.20, 0.68)
		armor_base.mesh = ab_box
		armor_base.position = Vector3(0.0, 0.10, 0.0)
		armor_base.material_override = CBPalette.make_mat(CBPalette.CHARGER_ARMOR)
		root.add_child(armor_base)

		var body := MeshInstance3D.new()
		body.name = "Body"
		var b_box := BoxMesh.new()
		b_box.size = Vector3(0.54, 0.62, 0.54)
		body.mesh = b_box
		body.position = Vector3(0.0, 0.51, 0.0)
		body.material_override = CBPalette.make_mat(CBPalette.ENEMY, 0.30)
		root.add_child(body)

		var crest_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.45)
		for hx: float in [-0.18, 0.18]:
			var horn := MeshInstance3D.new()
			var h_box := BoxMesh.new()
			h_box.size = Vector3(0.12, 0.24, 0.12)
			horn.mesh = h_box
			horn.position = Vector3(hx, 0.88, 0.0)
			horn.material_override = crest_mat
			root.add_child(horn)

		var pips := Node3D.new()
		pips.name = "HpPips"
		pips.position = Vector3(0.0, 1.18, 0.0)
		root.add_child(pips)
		update_enemy_pips(root, hp, max_hp)
		return root

	if archetype == CBTypes.EnemyArchetype.LEAPER:
		root.name = "EnemyLeaper"
		var l_base := MeshInstance3D.new()
		var lb_cyl := CylinderMesh.new()
		lb_cyl.top_radius = 0.24
		lb_cyl.bottom_radius = 0.34
		lb_cyl.height = 0.16
		lb_cyl.radial_segments = 6
		l_base.mesh = lb_cyl
		l_base.position = Vector3(0.0, 0.08, 0.0)
		l_base.material_override = CBPalette.make_mat(CBPalette.CHARGER_ARMOR)
		root.add_child(l_base)

		var l_body := MeshInstance3D.new()
		l_body.name = "Body"
		var l_cone := CylinderMesh.new()
		l_cone.top_radius = 0.02
		l_cone.bottom_radius = 0.30
		l_cone.height = 0.72
		l_cone.radial_segments = 3
		l_body.mesh = l_cone
		l_body.position = Vector3(0.0, 0.50, 0.0)
		l_body.rotation_degrees = Vector3(12.0, 0.0, 0.0)
		l_body.material_override = CBPalette.make_mat(CBPalette.ENEMY, 0.30)
		root.add_child(l_body)

		var wing_mat := CBPalette.make_mat(CBPalette.LICH_BONE, 0.25)
		for wx: float in [-0.24, 0.24]:
			var wing := MeshInstance3D.new()
			var w_box := BoxMesh.new()
			w_box.size = Vector3(0.10, 0.42, 0.22)
			wing.mesh = w_box
			wing.position = Vector3(wx, 0.44, -0.06)
			wing.rotation_degrees = Vector3(-18.0, 0.0, -18.0 if wx < 0.0 else 18.0)
			wing.material_override = wing_mat
			root.add_child(wing)

		var l_pips := Node3D.new()
		l_pips.name = "HpPips"
		l_pips.position = Vector3(0.0, 1.06, 0.0)
		root.add_child(l_pips)
		update_enemy_pips(root, hp, max_hp)
		return root

	if archetype == CBTypes.EnemyArchetype.LICH_AVATAR:
		root.name = "EnemyLichAvatar"
		var la_body := MeshInstance3D.new()
		la_body.name = "Body"
		var la_cone := CylinderMesh.new()
		la_cone.top_radius = 0.14
		la_cone.bottom_radius = 0.34
		la_cone.height = 0.88
		la_cone.radial_segments = 6
		la_body.mesh = la_cone
		la_body.position = Vector3(0.0, 0.52, 0.0)
		la_body.material_override = CBPalette.make_mat(CBPalette.LICH_BODY, 0.65)
		root.add_child(la_body)

		var la_halo := MeshInstance3D.new()
		var lah_torus := TorusMesh.new()
		lah_torus.inner_radius = 0.34
		lah_torus.outer_radius = 0.44
		la_halo.mesh = lah_torus
		la_halo.position = Vector3(0.0, 0.14, 0.0)
		la_halo.material_override = CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 1.1, 0.95, true)
		root.add_child(la_halo)

		var la_pips := Node3D.new()
		la_pips.name = "HpPips"
		la_pips.position = Vector3(0.0, 1.24, 0.0)
		root.add_child(la_pips)
		update_enemy_pips(root, hp, max_hp)
		return root

	if archetype == CBTypes.EnemyArchetype.SENTINEL:
		root.name = "EnemySentinel"
		var s_base := MeshInstance3D.new()
		var sb_box := BoxMesh.new()
		sb_box.size = Vector3(0.66, 0.18, 0.66)
		s_base.mesh = sb_box
		s_base.position = Vector3(0.0, 0.09, 0.0)
		s_base.rotation_degrees = Vector3(0.0, 45.0, 0.0)
		s_base.material_override = CBPalette.make_mat(CBPalette.CHARGER_ARMOR)
		root.add_child(s_base)

		var s_body := MeshInstance3D.new()
		s_body.name = "Body"
		var s_box := BoxMesh.new()
		s_box.size = Vector3(0.48, 0.68, 0.48)
		s_body.mesh = s_box
		s_body.position = Vector3(0.0, 0.52, 0.0)
		s_body.material_override = CBPalette.make_mat(CBPalette.ENEMY, 0.30)
		root.add_child(s_body)

		var blade_mat := CBPalette.make_mat(CBPalette.LICH_BONE, 0.30)
		for b_dir: Vector3 in [Vector3(0.32, 0.54, 0.0), Vector3(-0.32, 0.54, 0.0), Vector3(0.0, 0.54, 0.32), Vector3(0.0, 0.54, -0.32)]:
			var blade := MeshInstance3D.new()
			var bl_box := BoxMesh.new()
			bl_box.size = Vector3(0.22, 0.14, 0.12) if absf(b_dir.x) > 0.1 else Vector3(0.12, 0.14, 0.22)
			blade.mesh = bl_box
			blade.position = b_dir
			blade.material_override = blade_mat
			root.add_child(blade)

		var crown_s := MeshInstance3D.new()
		var cs_box := BoxMesh.new()
		cs_box.size = Vector3(0.28, 0.12, 0.28)
		crown_s.mesh = cs_box
		crown_s.position = Vector3(0.0, 0.92, 0.0)
		crown_s.rotation_degrees = Vector3(0.0, 45.0, 0.0)
		crown_s.material_override = CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.50)
		root.add_child(crown_s)

		var s_pips := Node3D.new()
		s_pips.name = "HpPips"
		s_pips.position = Vector3(0.0, 1.22, 0.0)
		root.add_child(s_pips)
		update_enemy_pips(root, hp, max_hp)
		return root

	root.name = "EnemyPrism"

	var body := MeshInstance3D.new()
	body.name = "Body"
	var prism := CylinderMesh.new()
	prism.top_radius = 0.04
	prism.bottom_radius = 0.34
	prism.height = 0.80
	prism.radial_segments = 4
	body.mesh = prism
	body.position = Vector3(0.0, 0.40, 0.0)
	body.rotation_degrees = Vector3(0.0, 45.0, 0.0)
	body.material_override = CBPalette.make_mat(CBPalette.ENEMY, 0.30)
	root.add_child(body)

	var pips := Node3D.new()
	pips.name = "HpPips"
	pips.position = Vector3(0.0, 1.00, 0.0)
	root.add_child(pips)
	update_enemy_pips(root, hp, max_hp)
	return root


static func update_enemy_pips(enemy_node: Node3D, hp: int, max_hp: int) -> void:
	var pips: Node3D = enemy_node.get_node_or_null("HpPips") as Node3D
	if pips == null:
		return
	for child: Node in pips.get_children():
		pips.remove_child(child)
		child.free()

	var spacing: float = 0.22
	var start_x: float = -0.5 * float(max_hp - 1) * spacing
	for i: int in range(max_hp):
		var pip := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.14, 0.14, 0.14)
		pip.mesh = box
		pip.position = Vector3(start_x + float(i) * spacing, 0.0, 0.0)
		var alive: bool = i < hp
		pip.material_override = CBPalette.make_mat(
			CBPalette.ENEMY if alive else CBPalette.ENEMY_PIP_EMPTY,
			0.55 if alive else 0.0
		)
		pips.add_child(pip)


static func create_telegraph_marker(kind: String, dir: Vector2i = Vector2i.ZERO) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0.0, 0.05, 0.0)

	match kind:
		"SWAP":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var magic_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.90, 0.94, true)
			var gold_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.95, 0.96, true)
			_add_frame_bars(root, 0.84, 0.09, magic_mat)
			for cx: float in [-0.35, 0.35]:
				for cz: float in [-0.35, 0.35]:
					var corner := MeshInstance3D.new()
					var c_box := BoxMesh.new()
					c_box.size = Vector3(0.14, 0.036, 0.14)
					corner.mesh = c_box
					corner.position = Vector3(cx, 0.006, cz)
					corner.material_override = gold_mat
					root.add_child(corner)
		"SWAP_HERO":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var green_mat := CBPalette.make_mat(Color("#33e67a"), 0.90, 0.94, true)
			var green_accent_mat := CBPalette.make_mat(Color("#8cffb8"), 0.95, 0.96, true)
			_add_frame_bars(root, 0.86, 0.10, green_mat)
			for cx: float in [-0.35, 0.35]:
				for cz: float in [-0.35, 0.35]:
					var corner := MeshInstance3D.new()
					var c_box := BoxMesh.new()
					c_box.size = Vector3(0.14, 0.036, 0.14)
					corner.mesh = c_box
					corner.position = Vector3(cx, 0.006, cz)
					corner.material_override = green_accent_mat
					root.add_child(corner)
		"SUMMON":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var magic_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.90, 0.92, true)
			var gold_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.95, 0.95, true)
			_add_frame_bars(root, 0.76, 0.07, magic_mat)
			var rhomb := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.46, 0.035, 0.46)
			rhomb.mesh = box
			rhomb.position = Vector3(0.0, 0.005, 0.0)
			rhomb.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			rhomb.material_override = gold_mat
			root.add_child(rhomb)
		"ENEMY":
			root.set_meta("telegraph_channel", "DANGER")
			var danger_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.05, 0.95, true)
			var cross_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.15, 0.98, true)
			var accent_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.0, 0.95, true)
			_add_frame_bars(root, 0.82, 0.09, danger_mat)
			for rot_y: float in [45.0, -45.0]:
				var bar := MeshInstance3D.new()
				var b_box := BoxMesh.new()
				b_box.size = Vector3(0.72, 0.04, 0.11)
				bar.mesh = b_box
				bar.position = Vector3(0.0, 0.006, 0.0)
				bar.rotation_degrees = Vector3(0.0, rot_y, 0.0)
				bar.material_override = cross_mat
				root.add_child(bar)
			var center_pip := MeshInstance3D.new()
			var cp_box := BoxMesh.new()
			cp_box.size = Vector3(0.15, 0.045, 0.15)
			center_pip.mesh = cp_box
			center_pip.position = Vector3(0.0, 0.008, 0.0)
			center_pip.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			center_pip.material_override = accent_mat
			root.add_child(center_pip)
		"PUSH":
			root.set_meta("telegraph_channel", "DANGER")
			var danger_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.05, 0.95, true)
			var accent_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.0, 0.95, true)
			var arrow_root := Node3D.new()
			var shaft := MeshInstance3D.new()
			var s_box := BoxMesh.new()
			s_box.size = Vector3(0.18, 0.035, 0.52)
			shaft.mesh = s_box
			shaft.position = Vector3(0.0, 0.0, -0.08)
			shaft.material_override = danger_mat
			arrow_root.add_child(shaft)

			var stripe := MeshInstance3D.new()
			var st_box := BoxMesh.new()
			st_box.size = Vector3(0.06, 0.04, 0.36)
			stripe.mesh = st_box
			stripe.position = Vector3(0.0, 0.006, -0.04)
			stripe.material_override = accent_mat
			arrow_root.add_child(stripe)

			var head := MeshInstance3D.new()
			var h_cone := CylinderMesh.new()
			h_cone.top_radius = 0.01
			h_cone.bottom_radius = 0.27
			h_cone.height = 0.30
			h_cone.radial_segments = 4
			head.mesh = h_cone
			head.position = Vector3(0.0, 0.0, 0.24)
			head.rotation_degrees = Vector3(90.0, 45.0, 0.0)
			head.material_override = danger_mat
			arrow_root.add_child(head)

			if dir != Vector2i.ZERO:
				arrow_root.rotation.y = atan2(float(dir.x), float(dir.y))
			root.add_child(arrow_root)
		"TRAP":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var magic_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.90, 0.94, true)
			var gold_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.95, 0.96, true)
			_add_frame_bars(root, 0.80, 0.08, magic_mat)
			var rhomb := MeshInstance3D.new()
			var r_box := BoxMesh.new()
			r_box.size = Vector3(0.38, 0.035, 0.38)
			rhomb.mesh = r_box
			rhomb.position = Vector3(0.0, 0.005, 0.0)
			rhomb.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			rhomb.material_override = gold_mat
			root.add_child(rhomb)
			for cx: float in [-0.32, 0.32]:
				for cz: float in [-0.32, 0.32]:
					var pip := MeshInstance3D.new()
					var p_box := BoxMesh.new()
					p_box.size = Vector3(0.11, 0.036, 0.11)
					pip.mesh = p_box
					pip.position = Vector3(cx, 0.006, cz)
					pip.material_override = gold_mat
					root.add_child(pip)
		"SHIFT_SAFE":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var magic_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.88, 0.92, true)
			var gold_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.95, 0.95, true)
			_add_frame_bars(root, 0.84, 0.07, magic_mat)
			_add_dir_arrow(root, dir, gold_mat, gold_mat)
		"SHIFT_RUGPULL":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var magic_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.88, 0.92, true)
			var gold_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.95, 0.95, true)
			var anchor_mat := CBPalette.make_mat(CBPalette.FLASH_WHITE, 1.0, 0.92, true)
			_add_frame_bars(root, 0.84, 0.06, magic_mat)
			var anchor_ring := MeshInstance3D.new()
			var ar_box := BoxMesh.new()
			ar_box.size = Vector3(0.32, 0.032, 0.32)
			anchor_ring.mesh = ar_box
			anchor_ring.position = Vector3(0.0, 0.004, 0.0)
			anchor_ring.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			anchor_ring.material_override = anchor_mat
			root.add_child(anchor_ring)
			_add_dir_arrow(root, dir, gold_mat, magic_mat)
		"SHIFT_EDGE", "CHARGE":
			root.set_meta("telegraph_channel", "DANGER")
			var danger_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.05, 0.95, true)
			var accent_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.0, 0.95, true)
			_add_frame_bars(root, 0.84 if kind == "SHIFT_EDGE" else 0.82, 0.09, danger_mat)
			_add_dir_arrow(root, dir, danger_mat, accent_mat)
		"BOSS_WARN_2", "BOSS_WARN_3":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var warn_mat := CBPalette.make_mat(CBPalette.BOSS_WARN_AMBER, 0.95, 0.92, true)
			_add_frame_bars(root, 0.84, 0.07, warn_mat)
			add_countdown_pips(root, 3 if kind == "BOSS_WARN_3" else 2, warn_mat)
		"BOSS_SLAM_DANGER":
			root.set_meta("telegraph_channel", "DANGER")
			var bd_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.25, 0.98, true)
			var ba_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.15, 0.98, true)
			_add_frame_bars(root, 0.88, 0.10, bd_mat)
			for r_y: float in [45.0, -45.0]:
				var bar := MeshInstance3D.new()
				var bb := BoxMesh.new()
				bb.size = Vector3(0.68, 0.04, 0.10)
				bar.mesh = bb
				bar.position = Vector3(0.0, 0.008, 0.0)
				bar.rotation_degrees = Vector3(0.0, r_y, 0.0)
				bar.material_override = ba_mat
				root.add_child(bar)
		"TEAR":
			root.set_meta("telegraph_channel", "DANGER")
			var danger_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.10, 0.96, true)
			var accent_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.0, 0.96, true)
			_add_frame_bars(root, 0.84, 0.09, danger_mat)
			for rot_y: float in [45.0, -45.0]:
				var crack := MeshInstance3D.new()
				var cr_box := BoxMesh.new()
				cr_box.size = Vector3(0.68, 0.036, 0.09)
				crack.mesh = cr_box
				crack.position = Vector3(0.0, 0.005, 0.0)
				crack.rotation_degrees = Vector3(0.0, rot_y, 0.0)
				crack.material_override = danger_mat
				root.add_child(crack)
			var core_shard := MeshInstance3D.new()
			var cs_box := BoxMesh.new()
			cs_box.size = Vector3(0.24, 0.042, 0.24)
			core_shard.mesh = cs_box
			core_shard.position = Vector3(0.0, 0.008, 0.0)
			core_shard.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			core_shard.material_override = accent_mat
			root.add_child(core_shard)
		"BLAST_PLACE":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var magic_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.92, 0.94, true)
			var gold_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.98, 0.96, true)
			_add_frame_bars(root, 0.80, 0.08, magic_mat)
			var p_bx := MeshInstance3D.new()
			var pbx_b := BoxMesh.new()
			pbx_b.size = Vector3(0.50, 0.035, 0.11)
			p_bx.mesh = pbx_b
			p_bx.position = Vector3(0.0, 0.006, 0.0)
			p_bx.material_override = gold_mat
			root.add_child(p_bx)
			var p_bz := MeshInstance3D.new()
			var pbz_b := BoxMesh.new()
			pbz_b.size = Vector3(0.11, 0.035, 0.50)
			p_bz.mesh = pbz_b
			p_bz.position = Vector3(0.0, 0.006, 0.0)
			p_bz.material_override = gold_mat
			root.add_child(p_bz)
		"BLAST_WARN":
			root.set_meta("telegraph_channel", "LICH_MAGIC")
			var magic_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.86, 0.90, true)
			var gold_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 1.0, 0.95, true)
			_add_frame_bars(root, 0.78, 0.07, magic_mat)
			var bw_x := MeshInstance3D.new()
			var bwx_b := BoxMesh.new()
			bwx_b.size = Vector3(0.54, 0.034, 0.13)
			bw_x.mesh = bwx_b
			bw_x.position = Vector3(0.0, 0.006, 0.0)
			bw_x.material_override = gold_mat
			root.add_child(bw_x)
			var bw_z := MeshInstance3D.new()
			var bwz_b := BoxMesh.new()
			bwz_b.size = Vector3(0.13, 0.034, 0.54)
			bw_z.mesh = bwz_b
			bw_z.position = Vector3(0.0, 0.006, 0.0)
			bw_z.material_override = gold_mat
			root.add_child(bw_z)
		"BLAST_DANGER":
			root.set_meta("telegraph_channel", "DANGER")
			var danger_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.15, 0.98, true)
			var accent_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.05, 0.98, true)
			_add_frame_bars(root, 0.84, 0.09, danger_mat)
			var bd_x := MeshInstance3D.new()
			var bdx_b := BoxMesh.new()
			bdx_b.size = Vector3(0.64, 0.038, 0.16)
			bd_x.mesh = bdx_b
			bd_x.position = Vector3(0.0, 0.006, 0.0)
			bd_x.material_override = danger_mat
			root.add_child(bd_x)
			var bd_z := MeshInstance3D.new()
			var bdz_b := BoxMesh.new()
			bdz_b.size = Vector3(0.16, 0.038, 0.64)
			bd_z.mesh = bdz_b
			bd_z.position = Vector3(0.0, 0.006, 0.0)
			bd_z.material_override = danger_mat
			root.add_child(bd_z)
			var bd_pip := MeshInstance3D.new()
			var bdp_b := BoxMesh.new()
			bdp_b.size = Vector3(0.20, 0.044, 0.20)
			bd_pip.mesh = bdp_b
			bd_pip.position = Vector3(0.0, 0.009, 0.0)
			bd_pip.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			bd_pip.material_override = accent_mat
			root.add_child(bd_pip)
		"LEAP":
			root.set_meta("telegraph_channel", "DANGER")
			var danger_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.10, 0.96, true)
			var accent_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.05, 0.96, true)
			_add_frame_bars(root, 0.84, 0.09, danger_mat)
			var ring_b := MeshInstance3D.new()
			var rb_box := BoxMesh.new()
			rb_box.size = Vector3(0.46, 0.036, 0.46)
			ring_b.mesh = rb_box
			ring_b.position = Vector3(0.0, 0.005, 0.0)
			ring_b.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			ring_b.material_override = accent_mat
			root.add_child(ring_b)
			var bull := MeshInstance3D.new()
			var bl_box := BoxMesh.new()
			bl_box.size = Vector3(0.22, 0.042, 0.22)
			bull.mesh = bl_box
			bull.position = Vector3(0.0, 0.008, 0.0)
			bull.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			bull.material_override = danger_mat
			root.add_child(bull)
		"CLEAVE":
			root.set_meta("telegraph_channel", "DANGER")
			var danger_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.08, 0.96, true)
			var accent_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.02, 0.96, true)
			_add_frame_bars(root, 0.82, 0.09, danger_mat)
			_add_dir_arrow(root, dir, danger_mat, accent_mat)
		"COMPRESS_CRUSH":
			root.set_meta("telegraph_channel", "DANGER")
			var danger_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER, 1.15, 0.98, true)
			var accent_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_DANGER_ACCENT, 1.08, 0.98, true)
			_add_frame_bars(root, 0.86, 0.10, danger_mat)
			var horiz: bool = (dir.x != 0)
			for sgn: float in [-0.20, 0.20]:
				var jaw := MeshInstance3D.new()
				var j_box := BoxMesh.new()
				j_box.size = Vector3(0.14, 0.04, 0.56) if horiz else Vector3(0.56, 0.04, 0.14)
				jaw.mesh = j_box
				jaw.position = Vector3(sgn if horiz else 0.0, 0.006, 0.0 if horiz else sgn)
				jaw.material_override = danger_mat
				root.add_child(jaw)
			var seam_pip := MeshInstance3D.new()
			var sp_box := BoxMesh.new()
			sp_box.size = Vector3(0.18, 0.046, 0.18)
			seam_pip.mesh = sp_box
			seam_pip.position = Vector3(0.0, 0.010, 0.0)
			seam_pip.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			seam_pip.material_override = accent_mat
			root.add_child(seam_pip)

	return root


static func _add_dir_arrow(
	parent: Node3D,
	dir: Vector2i,
	main_mat: StandardMaterial3D,
	stripe_mat: StandardMaterial3D
) -> void:
	var arrow_root := Node3D.new()
	var shaft := MeshInstance3D.new()
	var s_box := BoxMesh.new()
	s_box.size = Vector3(0.14, 0.035, 0.42)
	shaft.mesh = s_box
	shaft.position = Vector3(0.0, 0.004, -0.06)
	shaft.material_override = main_mat
	arrow_root.add_child(shaft)

	if stripe_mat != main_mat:
		var stripe := MeshInstance3D.new()
		var st_box := BoxMesh.new()
		st_box.size = Vector3(0.05, 0.04, 0.30)
		stripe.mesh = st_box
		stripe.position = Vector3(0.0, 0.007, -0.04)
		stripe.material_override = stripe_mat
		arrow_root.add_child(stripe)

	var head := MeshInstance3D.new()
	var h_cone := CylinderMesh.new()
	h_cone.top_radius = 0.01
	h_cone.bottom_radius = 0.22
	h_cone.height = 0.24
	h_cone.radial_segments = 4
	head.mesh = h_cone
	head.position = Vector3(0.0, 0.004, 0.20)
	head.rotation_degrees = Vector3(90.0, 45.0, 0.0)
	head.material_override = main_mat
	arrow_root.add_child(head)

	if dir != Vector2i.ZERO:
		arrow_root.rotation.y = atan2(float(dir.x), float(dir.y))
	parent.add_child(arrow_root)


static func _add_frame_bars(parent: Node3D, span: float, thickness: float, mat: StandardMaterial3D) -> void:
	var half: float = span * 0.5 - thickness * 0.5
	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.0, -half),
		Vector3(0.0, 0.0, half),
		Vector3(-half, 0.0, 0.0),
		Vector3(half, 0.0, 0.0),
	]
	var sizes: Array[Vector3] = [
		Vector3(span, 0.03, thickness),
		Vector3(span, 0.03, thickness),
		Vector3(thickness, 0.03, span - thickness * 2.0),
		Vector3(thickness, 0.03, span - thickness * 2.0),
	]
	for i: int in range(4):
		var bar := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = sizes[i]
		bar.mesh = box
		bar.position = offsets[i]
		bar.material_override = mat
		parent.add_child(bar)


static func create_lich_visual() -> Dictionary:
	return CBLichVisuals.create_lich_rig()


static func add_countdown_pips(root: Node3D, countdown: int, pip_mat: Material = null) -> void:
	if root == null or countdown < 2:
		return
	var mat: Material = pip_mat if pip_mat != null else CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 0.95, 0.96, true)
	var pip_count: int = clampi(countdown, 2, 3)
	var sp_x: float = 0.18
	var start_px: float = -0.5 * float(pip_count - 1) * sp_x
	for pi: int in range(pip_count):
		var p_m := MeshInstance3D.new()
		var p_b := BoxMesh.new()
		p_b.size = Vector3(0.11, 0.04, 0.11)
		p_m.mesh = p_b
		p_m.position = Vector3(start_px + float(pi) * sp_x, 0.02, -0.34 if pip_mat == null else 0.0)
		p_m.material_override = mat
		root.add_child(p_m)


static func create_ricochet_orb_mesh() -> Node3D:
	var root := Node3D.new()
	root.name = "RicochetOrb"

	var glow := MeshInstance3D.new()
	var glow_sphere := SphereMesh.new()
	glow_sphere.radius = 0.26
	glow_sphere.height = 0.52
	glow_sphere.radial_segments = 12
	glow_sphere.rings = 6
	glow.mesh = glow_sphere
	glow.material_override = CBPalette.make_mat(Color("#a25ddc"), 0.85, 0.34, true)
	root.add_child(glow)

	var core := MeshInstance3D.new()
	var core_sphere := SphereMesh.new()
	core_sphere.radius = 0.15
	core_sphere.height = 0.30
	core_sphere.radial_segments = 12
	core_sphere.rings = 6
	core.mesh = core_sphere
	core.material_override = CBPalette.make_mat(Color("#7de2ff"), 1.65, 1.0, true)
	root.add_child(core)

	var spark_mat := CBPalette.make_mat(Color("#7de2ff"), 1.4, 1.0, true)
	for sx: float in [-0.20, 0.20]:
		var spark := MeshInstance3D.new()
		var s_box := BoxMesh.new()
		s_box.size = Vector3(0.06, 0.06, 0.06)
		spark.mesh = s_box
		spark.position = Vector3(sx, 0.0, 0.0)
		spark.rotation_degrees = Vector3(35.0, 45.0, 35.0)
		spark.material_override = spark_mat
		root.add_child(spark)

	return root


static func create_ricochet_arc_mesh(
	from_world: Vector3,
	to_world: Vector3,
	is_player_danger: bool = false
) -> Node3D:
	var root := Node3D.new()
	root.name = "RicochetDangerArc" if is_player_danger else "RicochetArc"
	root.position = from_world
	var start := Vector3(0.0, 0.34, 0.0)
	var end := to_world - from_world + Vector3(0.0, 0.34, 0.0)
	var flat_dist: float = Vector2(end.x - start.x, end.z - start.z).length()
	var arc_h: float = (0.52 if is_player_danger else 0.42) + flat_dist * 0.22
	var mat_a := CBPalette.make_mat(
		Color("#ff4d4d") if is_player_danger else CBPalette.TELEGRAPH_LICH_GOLD,
		1.35 if is_player_danger else 1.0,
		0.98 if is_player_danger else 0.94,
		true
	)
	var mat_b := CBPalette.make_mat(
		Color("#ff9933") if is_player_danger else CBPalette.TELEGRAPH_LICH_MAGIC,
		1.25 if is_player_danger else 0.95,
		0.98 if is_player_danger else 0.94,
		true
	)
	var radius: float = 0.023 if is_player_danger else 0.017
	var segments: int = 10
	var prev: Vector3 = start
	for i: int in range(1, segments + 1):
		var t: float = float(i) / float(segments)
		var pt: Vector3 = start.lerp(end, t)
		pt.y += sin(t * PI) * arc_h
		var seg_vec: Vector3 = pt - prev
		var seg_len: float = seg_vec.length()
		if seg_len > 0.0001:
			var seg := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = radius
			cyl.bottom_radius = radius
			cyl.height = seg_len
			cyl.radial_segments = 6
			seg.mesh = cyl
			seg.material_override = mat_a if (i % 2 == 1) else mat_b
			var q := Quaternion(Vector3.UP, seg_vec / seg_len)
			seg.transform = Transform3D(Basis(q), (prev + pt) * 0.5)
			root.add_child(seg)
		prev = pt
	return root


static func create_incubator_mesh(countdown: int) -> Node3D:
	var root := Node3D.new()
	root.name = "Incubator"

	var cocoon := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.27
	capsule.height = 0.70
	capsule.radial_segments = 10
	capsule.rings = 4
	cocoon.mesh = capsule
	cocoon.position = Vector3(0.0, 0.35, 0.0)
	cocoon.material_override = CBPalette.make_mat(CBPalette.LICH_BONE, 0.14, 1.0)
	root.add_child(cocoon)

	var ring_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_MAGIC, 0.62, 0.86)
	for ry: float in [0.16, 0.35, 0.54]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.20
		torus.outer_radius = 0.30
		torus.rings = 12
		torus.ring_segments = 6
		ring.mesh = torus
		ring.position = Vector3(0.0, ry, 0.0)
		ring.material_override = ring_mat
		root.add_child(ring)

	var pip_count: int = clampi(countdown, 1, 3)
	var pip_mat := CBPalette.make_mat(CBPalette.TELEGRAPH_LICH_GOLD, 1.25, 1.0, true)
	var sp_x: float = 0.18
	var start_px: float = -0.5 * float(pip_count - 1) * sp_x
	for pi: int in range(pip_count):
		var pip := MeshInstance3D.new()
		var pip_sphere := SphereMesh.new()
		pip_sphere.radius = 0.055
		pip_sphere.height = 0.11
		pip_sphere.radial_segments = 8
		pip_sphere.rings = 4
		pip.mesh = pip_sphere
		pip.position = Vector3(start_px + float(pi) * sp_x, 0.82, 0.0)
		pip.material_override = pip_mat
		root.add_child(pip)

	return root
