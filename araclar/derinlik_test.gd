extends Node3D
## 1.4.2: yüzlerin yönü, bina gölgelenmesi, temas gölgesi kuralları ve maliyeti.
const Temas := preload("res://kod/oyun/temas_golgesi.gd")
const Gorsel := preload("res://kod/sehir/sehir_gorsel.gd")
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

## Üçgenlerin kaçında çizicinin ön yüzü (saat yönü) yazılı normalle aynı?
func _uyum(m: Mesh) -> float:
	var iyi := 0
	var hep := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix = a[Mesh.ARRAY_INDEX]
		var adet: int = v.size() if ix == null else ix.size()
		for i in range(0, adet, 3):
			var q := [i, i + 1, i + 2] if ix == null else [ix[i], ix[i + 1], ix[i + 2]]
			var y := (v[q[2]] - v[q[0]]).cross(v[q[1]] - v[q[0]])
			if y.length() < 0.00001:
				continue
			hep += 1
			if y.dot(n[q[0]]) > 0.0:
				iyi += 1
	return float(iyi) / maxi(1, hep)

func _ready() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	HaritaSahne.kutu(st, Vector3(3, 1, 0), Vector3(2, 1, 3), Color.WHITE, 0.4)
	HaritaSahne.prizma(st, Vector3(-3, 0, 1), Vector3(2, 1, 3), Color.WHITE, 1.0)
	HaritaSahne.silindir(st, Vector3(0, 0, 5), 1.0, 2.0, Color.WHITE)
	HaritaSahne.koni(st, Vector3(0, 0, -5), 1.0, 2.0, Color.WHITE)
	HaritaSahne.kure(st, Vector3(6, 0, -5), 1.0, Color.WHITE)
	var u := _uyum(st.commit())
	denetle(u == 1.0, "temel şekiller ışığı doğru yönden alır (%.2f)" % u)
	_govde()
	await _sehirler()
	await _temas()
	print("DERİNLİK · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _govde() -> void:
	for on in [Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
		var g := Gorsel.new()
		g._on = on
		g._sag = Vector3(-on.z, 0, on.x)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		g._govde(st, 0, 0, 0, Vector3(4, 3, 6), Color.WHITE, 0.5, 0.6)
		var m := st.commit()
		denetle(_uyum(m) == 1.0, "gövde yönü %s" % on)
		var a := m.surface_get_arrays(0)
		var alt := 1.0
		var orta := 0.0
		var disa := true
		for i in a[Mesh.ARRAY_VERTEX].size():
			var y: float = a[Mesh.ARRAY_VERTEX][i].y
			var p: float = a[Mesh.ARRAY_COLOR][i].r
			disa = disa and (a[Mesh.ARRAY_VERTEX][i] - Vector3(0, 1.5, 0)).dot(a[Mesh.ARRAY_NORMAL][i]) > 0.0
			if y < 0.01: alt = minf(alt, p)
			elif y < 2.0: orta = maxf(orta, p)
		var tavan := false
		for i in a[Mesh.ARRAY_VERTEX].size():
			tavan = tavan or (a[Mesh.ARRAY_NORMAL][i].y > 0.9 and absf(a[Mesh.ARRAY_VERTEX][i].y - 3.0) < 0.01)
		denetle(disa, "normaller dışa")
		denetle(tavan, "gövdenin üstü kapalı")
		denetle(alt < 0.55 and orta > 0.95, "duvar dibi koyu, ortası açık (%.2f %.2f)" % [alt, orta])

func _sehirler() -> void:
	var K := Kampanya
	K.yuva = 902142
	K.yeni_oyun("tuccar", 0, false)
	var S := preload("res://kod/sehir/sehir_sahnesi.gd")
	for tur in ["sehir", "koy"]:
		for kr in 8:
			var y: Dictionary = K.yerlesimler.filter(func(q): return q["tur"] == tur and q["krallik"] == kr)[0]
			S.hedef_sehir = y["ad"]
			var s: Node = load("res://sahneler/sehir.tscn").instantiate()
			add_child(s)
			var dip := s.find_children("BinaDibi", "", true, false)
			denetle(dip.size() == 1, "%s %d bina dibi tek ağ" % [tur, kr])
			denetle(s.find_children("TemasGolgesi", "", true, false).size() == 1, "%s %d tek leke katmanı" % [tur, kr])
			var kotu := 0
			for m: MeshInstance3D in s.find_children("Yapi_*", "MeshInstance3D", true, false):
				if _uyum(m.mesh) < 0.999:
					kotu += 1
			denetle(kotu == 0, "%s %d yapı yüzleri doğru yönde (%d)" % [tur, kr, kotu])
			s.free()
			await get_tree().process_frame
	K.kayit_sil(902142)

func _temas() -> void:
	var golge := Ayarlar.golgeler
	var kalite := Ayarlar.kalite
	var t := Temas.new()
	add_child(t)
	var kam := Camera3D.new()
	add_child(kam)
	kam.look_at_from_position(Vector3(0, 3, 20), Vector3.ZERO)
	kam.current = true
	var uyeler := []
	for i in 60:
		var g := AskerGorsel.new()
		add_child(g)
		g.kur("paladin", Color.RED)
		g.set_process(false)
		g.position = Vector3(i % 10 - 5, 0, -(i / 10) * 2.0)
		uyeler.append(g)
	var at := AtModeli.olustur(Color.RED)
	add_child(at)
	at.set_process(false)
	Ayarlar.golgeler = false
	var g: AskerGorsel = uyeler[0]
	denetle(t.koyuluk(g, 10.0, t._gercek_menzil()) == 1.0, "gölge kapalıyken leke var")
	denetle(t.koyuluk(g, 80.0, t._gercek_menzil()) == 0.0, "çok uzakta leke yok")
	g.binici = true
	denetle(t.koyuluk(g, 10.0, 0.0) == 0.0, "binicinin lekesi yok, atın var")
	g.binici = false
	denetle(t.koyuluk(at, 10.0, 0.0) == 1.0, "atın lekesi")
	at.olu = true
	denetle(t.koyuluk(at, 10.0, 0.0) == 0.0, "ölen atın lekesi söner")
	at.olu = false
	g.savasci = Savasci.new()
	g.savasci.durum = Savasci.Durum.OLU
	denetle(t.koyuluk(g, 10.0, 0.0) == 0.0, "ölen askerin lekesi söner")
	g.savasci.free()
	denetle(t.physics_interpolation_mode == Node.PHYSICS_INTERPOLATION_MODE_OFF, "leke askerden askere kaymaz")
	Ayarlar.golgeler = true
	Ayarlar.kalite = 1
	var gunes := DirectionalLight3D.new()
	add_child(gunes)
	t._gunes = gunes
	denetle(t._gercek_menzil() == 0.0, "gece güneş gölgesizken herkes lekeli")
	gunes.shadow_enabled = true
	g._golgeli = true
	denetle(t.koyuluk(g, 10.0, t._gercek_menzil()) == 0.0, "gerçek gölge varken leke yok")
	g._golgeli = false
	denetle(t.koyuluk(g, 20.0, t._gercek_menzil()) == 1.0, "gölgesi kapatılan uzak askerde leke var")
	Ayarlar.golgeler = false
	for i in 30:
		await get_tree().process_frame
	denetle(t._sayi == 61 and t.multimesh.visible_instance_count == 61, "61 leke tek katmanda (%d)" % t._sayi)
	var bas := Time.get_ticks_usec()
	for i in 200:
		t._process(0.016)
	var us := (Time.get_ticks_usec() - bas) / 200.0
	print("  61 leke %.0f µs/kare" % us)
	denetle(us < 1500.0, "leke güncellemesi ucuz (%.0f µs)" % us)
	uyeler[3].free()
	await get_tree().process_frame
	t._process(0.016)
	denetle(t._sayi == 60, "silinen asker listeden düşer")
	Ayarlar.golgeler = golge
	Ayarlar.kalite = kalite
