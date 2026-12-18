extends SceneTree
## Saldırı animasyonlarında sağ elin hızını ölçer: kaldırma tepesi, vuruş anı, bitiş.
## godot --headless --path . -s res://araclar/atak_olc.gd -- dosya1.fbx dosya2.fbx ...
func _init() -> void:
	var model: Node3D = load("res://assets/karakterler/paladin.fbx").instantiate()
	root.add_child(model)
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var el := sk.find_bone("mixamorig_" + OS.get_environment("KEMIK") if OS.get_environment("KEMIK") != "" else "mixamorig_RightHand")
	var kalca := sk.find_bone("mixamorig_Hips")
	for yol in OS.get_cmdline_user_args():
		var sahne: Node = load(yol).instantiate()
		var o: AnimationPlayer = sahne.find_children("*", "AnimationPlayer", true, false)[0]
		var an: Animation = o.get_animation(o.get_animation_list()[0]).duplicate(true)
		sahne.free()
		var izler := []
		for ti in an.get_track_count():
			var ad := String(an.track_get_path(ti)).get_slice(":", 1)
			var bi := sk.find_bone(ad)
			if bi >= 0:
				izler.append([ti, bi, an.track_get_type(ti)])
		var dt := 1.0 / 30.0
		var konumlar: Array[Vector3] = []
		var t := 0.0
		while t <= an.length:
			for iz in izler:
				if iz[2] == Animation.TYPE_ROTATION_3D:
					sk.set_bone_pose_rotation(iz[1], an.rotation_track_interpolate(iz[0], t))
				elif iz[2] == Animation.TYPE_POSITION_3D:
					sk.set_bone_pose_position(iz[1], an.position_track_interpolate(iz[0], t))
			var ko := _gp(sk, kalca).origin
			var p := _gp(sk, el).origin - Vector3(ko.x, 0, ko.z)
			konumlar.append(p)
			t += dt
		if izler.is_empty(): print("iz yok ", yol)
		var hiz: Array[float] = []
		for i in konumlar.size():
			var a := konumlar[maxi(0, i - 1)]
			var b := konumlar[mini(konumlar.size() - 1, i + 1)]
			hiz.append(a.distance_to(b) / (2 * dt))
		var en := 0
		for i in hiz.size():
			if hiz[i] > hiz[en]:
				en = i
		var tepe := en
		while tepe > 1 and not (hiz[tepe] < hiz[tepe - 1] and hiz[tepe] < hiz[en] * 0.25):
			tepe -= 1
		var son := en
		while son < hiz.size() - 1 and hiz[son] > hiz[en] * 0.15:
			son += 1
		var d := konumlar[en] - konumlar[tepe]
		var s := ""
		for i in range(0, hiz.size(), 3):
			s += "%.1f " % hiz[i]
		print("%s | uzunluk %.2f tepe %.2f vurus %.2f son %.2f | el tepe %s vurus %s fark %s | yükseklik tepe %.2f" % [yol.get_file(), an.length, tepe * dt, en * dt, son * dt, konumlar[tepe].snapped(Vector3.ONE * 0.01), konumlar[en].snapped(Vector3.ONE * 0.01), d.snapped(Vector3.ONE * 0.01), konumlar[tepe].y])
		print("   hiz: ", s)
	quit()

func _gp(sk: Skeleton3D, b: int) -> Transform3D:
	var t := sk.get_bone_pose(b)
	var p := sk.get_bone_parent(b)
	while p >= 0:
		t = sk.get_bone_pose(p) * t
		p = sk.get_bone_parent(p)
	return t
