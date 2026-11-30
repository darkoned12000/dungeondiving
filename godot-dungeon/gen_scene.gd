extends SceneTree

func _init() -> void:
	var root := Node3D.new()
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 5)
	cam.current = true
	root.add_child(cam)
	cam.owner = root
	var sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sphere.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0, 0)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sphere.material_override = mat
	root.add_child(sphere)
	sphere.owner = root
	var envn := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 1)
	envn.environment = env
	root.add_child(envn)
	envn.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	ResourceSaver.save(packed, "res://scenes/GenTest.tscn")
	print("saved")
	quit()
