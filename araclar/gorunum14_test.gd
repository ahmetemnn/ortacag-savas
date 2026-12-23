extends Node
## 1.4: at donları ve koşum, kültür giysileri, şövalyenin kumaş rengi, kalkanın yönü, hızlı başlangıç.
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	_at()
	_giysi()
	await _kalkan()
	await _hizli()
	print("GORUNUM14 · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _at() -> void:
	var G := AtModeli.AtGorunum
	for don in G.DONLAR:
		var a := AtModeli.olustur(Color.RED, don)
		add_child(a)
		denetle(a._govde_mi.mesh.get_surface_count() == 1, don + " tek yüzey")
		var n: int = a._govde_mi.skin.get_bind_count()
		var agirlik := true
		for tur in ["hafif_savas_ati", "agir_savas_ati", "bozkir_ati"]:
			a.profil_uygula(tur)
			var d := (a._kosum_mi.mesh as ArrayMesh).surface_get_arrays(0)
			for b in d[Mesh.ARRAY_BONES]:
				agirlik = agirlik and b < n
			var kutu: AABB = a._kosum_mi.mesh.get_aabb()
			denetle(kutu.position.y > 1.2 and kutu.end.y < 4.0 and absf(kutu.get_center().x) < 0.05, "%s koşumu gövdede %s" % [tur, kutu])
		denetle(agirlik, "koşum kemikleri geçerli")
		a.free()
	var x := AtModeli.olustur(Color.RED, "al")
	var y := AtModeli.olustur(Color.RED, "al")
	x.profil_uygula("agir_savas_ati")
	y.profil_uygula("bozkir_ati")
	denetle(x._kosum_mi.mesh != y._kosum_mi.mesh, "ağır at örtülü, bozkır atı hafif")
	denetle(x._kosum_mi.mesh.get_aabb().position.y < y._kosum_mi.mesh.get_aabb().position.y - 0.5, "savaş örtüsü daha uzun")
	y.profil_uygula("agir_savas_ati")
	denetle(x._kosum_mi.mesh == y._kosum_mi.mesh, "aynı koşum paylaşılır")
	x.free()
	y.free()
	denetle(G.don_sec(-7) in G.DONLAR and G.don_sec(12345) == G.don_sec(12345), "don seçimi")

func _giysi() -> void:
	var ucgen := 0
	for k in range(-1, 8):
		for model in ["paladin", "sovalye"]:
			var g := AskerGorsel.new()
			add_child(g)
			var renk: Color = Kampanya.KRALLIKLAR[maxi(k, 0)]["renk"]
			g.kur(model, renk, 0.3)
			g.gorunum_uygula(k, 2, renk, Color.WHITE)
			var etek := g.model.find_children("Etek*", "", true, false).size()
			denetle((etek > 0) == (model == "paladin" and k >= 0), "%s %d etek" % [model, k])
			for mi: MeshInstance3D in g.model.find_children("*", "MeshInstance3D", true, false):
				if mi.get_parent().name.begins_with("Etek"):
					ucgen = maxi(ucgen, mi.mesh.get_faces().size() / 3)
				var m = mi.get_active_material(0)
				if model == "sovalye" and m is StandardMaterial3D and m.albedo_texture != null and m.albedo_texture.resource_path.ends_with("knight_0.png"):
					denetle(m.detail_enabled and m.get_meta(&"kumas") == renk, "şövalye kumaşı krallık renginde")
			g.free()
	denetle(ucgen > 0 and ucgen < 700, "etek hafif (%d)" % ucgen)
	var g2 := AskerGorsel.new()
	add_child(g2)
	g2.kur("sovalye", Color.BLUE, 0.3)
	g2.beden_uygula({"sac": 1})
	var boyali := false
	for mi: MeshInstance3D in g2.model.find_children("*", "MeshInstance3D", true, false):
		var m = mi.get_active_material(0)
		if m is ShaderMaterial and m.get_shader_parameter("kumas") == Color.BLUE:
			boyali = true
	denetle(boyali, "oyuncunun şövalyesi de kendi renginde")
	g2.free()

## Sivri kalkanın ucu (yerel -Y) bekleme, yürüme ve blokta aşağı bakar
func _kalkan() -> void:
	var g := AskerGorsel.new()
	add_child(g)
	g.kur("paladin", Color.RED)
	g.gorunum_uygula(0, 1, Color.RED, Color.WHITE)
	g.set_process(false)
	for a in ["bekle", "yuru", "kos", "blok"]:
		g.oynatici.play("a/" + a)
		g.oynatici.advance(0.6)
		await get_tree().process_frame
		await get_tree().process_frame
		var kal: Node3D = g._kalkan_ek.get_child(g._kalkan_ek.get_child_count() - 1)
		denetle((-kal.global_basis.y).normalized().y < -0.3, "%s: kalkan ucu aşağıda (%.2f)" % [a, -kal.global_basis.y.normalized().y])
	g.free()

func _hizli() -> void:
	var K = Kampanya
	# Sahne değişmesin diye yalnız hazırlık adımı sınanır; tam akış web paketinde denenir
	var e: Control = load("res://sahneler/karakter_olustur.tscn").instantiate()
	add_child(e)
	await get_tree().process_frame
	e._hizli_hazirla()
	denetle(e._kalan_puan() == 0, "hızlı başlangıçta boşta puan yok")
	denetle(e._ad != "" and e._koken >= 0 and e._koken < 8, "hazır ad ve köken")
	denetle(e._renk == K.KRALLIKLAR[e._koken]["renk"], "sancak kökene uyar")
	e.free()
