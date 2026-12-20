extends Node
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		printerr("BAŞARISIZ · ", ad)
		hata += 1
func _engel(d: Dunya, x: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 1, -22), Vector3(x, 1, -32))
	return not d.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _ready() -> void:
	Dunya.kusatma = "kale"
	for fps in [30, 60, 120]:
		var d := Dunya.new()
		add_child(d)
		d._surlar()
		await get_tree().physics_frame
		await get_tree().physics_frame
		denetle(_engel(d, 18) and not Dunya.gedik, "Sağlam duvar")
		for x in [-13, 13]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 8, -21.75), Vector3(x, 0, -21.75))
			var iz := d.get_world_3d().direct_space_state.intersect_ray(q)
			denetle(not iz.is_empty() and absf(iz.position.y - 2.5) < 0.02, "Kule rampası haritada")
		var m := Dunya.batarya
		for i in 14 * fps:
			m.ilerle(1.0 / fps)
		denetle(m.kalan == 1 and m.tas.position.y > 6.0, "İki vuruş ve balistik yay")
		Dunya.gedik = m.ilerle(1.0)
		await get_tree().process_frame
		await get_tree().physics_frame
		await get_tree().physics_frame
		denetle(Dunya.gedik and not _engel(d, 18) and _engel(d, 15) and _engel(d, 21), "Yalnız gedik açıldı")
		denetle(not m.ilerle(10) and not Dunya.kapi_kirik and _engel(d, 0), "Bağımsız kapı")
		var yol := Dunya.kusatma_yolu(Vector3(18, 0, -23), Vector3(0, 0, -32))
		denetle(yol.is_equal_approx(Vector3.FORWARD), "Avluya yönel")
		d.free()
	print("GEDİK · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
