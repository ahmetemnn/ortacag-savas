extends Node
## godot --headless --path . res://araclar/arazi_susleri_test.tscn

const AS := preload("res://kod/oyun/arazi_susleri.gd")
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func say(n: Node) -> int:
	var c := 0
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		c = 1
	for k in n.get_children():
		c += say(k)
	return c

func _egim(x: float, z: float) -> float:
	return 0.15 * x + 0.05 * z

func _ready() -> void:
	var tohumlar := [1, 7, 42, 1234, -5, 99999]
	for b in AS.BIYOMLAR:
		var cesit := {}
		for th in tohumlar:
			var p: Array[Dictionary] = AS.plan(th, b)
			var p2: Array[Dictionary] = AS.plan(th, b)
			denetle(p == p2, "Deterministik %s/%d" % [b, th])
			denetle(p.size() >= 1 and p.size() <= 8, "Sonlu %s/%d" % [b, th])
			cesit[str(p)] = true
			for i in p.size():
				var k := p[i]
				var m: Vector2 = k["merkez"]
				var r: float = k["yaricap"]
				denetle(k["tur"] == "ciftlik" or k["tur"] == "harabe", "Tür")
				denetle(absf(m.x) >= 58.0 and absf(m.x) <= 100.0 and absf(m.y) <= 65.0, "Saha %s" % b)
				denetle(r >= 5.0 and r <= 12.0, "Yarıçap")
				denetle(absf(m.x) - r >= 50.0, "Ayak izi %s" % b)
				denetle(is_finite(float(k["yon"])) and float(k["olcek"]) > 0.0, "Yon/ölçek")
				for j in i:
					var o := p[j]
					denetle(m.distance_to(o["merkez"]) >= r + float(o["yaricap"]), "Ayrık %s" % b)
			# Bölgeye uygunluk
			var c := 0
			var h := 0
			for k in p:
				if k["tur"] == "ciftlik": c += 1
				else: h += 1
			if b == "col" or b == "volkan":
				denetle(c == 0 and h >= 1, "Bölge %s çiftlik yok" % b)
			if b == "ova" or b == "bozkir" or b == "kiyi":
				denetle(c >= 1, "Bölge %s çiftlik var" % b)
		denetle(cesit.size() >= 4, "Tohum çeşitliliği %s" % b)
		# Kurulum
		var p: Array[Dictionary] = AS.plan(42, b)
		var k1 := AS.olustur(p, Callable(self, "_egim"))
		add_child(k1)
		var n := say(k1)
		denetle(n >= 1 and n <= AS.MESH_SINIRI, "Mesh sayısı %s=%d" % [b, n])
		for c2 in k1.get_children():
			denetle(c2.visibility_range_end > 0.0, "Görünürlük sınırı")
			denetle(c2.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "Gölge kapalı")
		# Ayak izi sınırı: kurulan geometri |x|<50'ye girmez, yarıçap yakınında kalır.
		var ab := AABB()
		var ilk := true
		for c2 in k1.get_children():
			var liste: Array = k1.get_meta("donusumler")[c2.name]
			denetle(liste.size() == c2.multimesh.instance_count, "Adet eşit")
			for tr: Transform3D in liste:
				for kx in [-0.5, 0.5]:
					for kz in [-0.5, 0.5]:
						var q := tr * Vector3(kx, 0, kz)
						denetle(absf(q.x) >= 50.0 - 0.01, "Geometri |x|>=50 %s" % b)
						denetle(is_finite(q.x) and is_finite(q.z), "Sonlu geometri")
		k1.queue_free()
	# Yükseklik: düz ve eğik
	var p0: Array[Dictionary] = AS.plan(3, "ova")
	var dz := AS.olustur(p0, func(_x: float, _z: float) -> float: return 0.0)
	var eg := AS.olustur(p0, Callable(self, "_egim"))
	var ymax_dz := -1e9
	var ymax_eg := -1e9
	var m1: Array = dz.get_meta("donusumler")["Tarla"]
	var m2: Array = eg.get_meta("donusumler")["Tarla"]
	denetle(m1.size() == m2.size() and m1.size() > 0, "Aynı tarla adedi")
	var fark := 0.0
	for i in m1.size():
		fark = maxf(fark, absf(m1[i].origin.y - m2[i].origin.y))
		ymax_dz = maxf(ymax_dz, m1[i].origin.y)
	denetle(ymax_dz < 1.0, "Düz zemin yüksekliği")
	denetle(fark > 1.0, "Eğik zemin izlendi")
	# Eğimli araziden sonra tarla satırı hâlâ zemine yakın
	var yakin := true
	for tr: Transform3D in m2:
		var o := tr.origin
		if absf(o.y - _egim(o.x, o.z)) > 1.5:
			yakin = false
	denetle(yakin, "Tarla zemine oturuyor")
	dz.queue_free()
	eg.queue_free()
	# Bozuk girdiler
	var kotu: Array[Dictionary] = [
		{}, {"tur": "x"}, {"tur": "ciftlik"}, {"tur": "ciftlik", "merkez": "a", "yaricap": 5.0},
		{"tur": "harabe", "merkez": Vector2(NAN, 60), "yaricap": 8.0, "yon": 0.0, "olcek": 1.0},
		{"tur": "harabe", "merkez": Vector2(10, 0), "yaricap": 8.0, "yon": 0.0, "olcek": 1.0},
		{"tur": "harabe", "merkez": Vector2(INF, 0), "yaricap": 8.0},
		{"tur": "ciftlik", "merkez": Vector2(70, 10), "yaricap": NAN, "yon": 0.0, "olcek": 1.0},
		{"tur": "ciftlik", "merkez": Vector2(500, 10), "yaricap": 8.0},
	]
	var kb := AS.olustur(kotu, Callable(self, "_egim"))
	denetle(kb != null and say(kb) == 0, "Bozuk kayıtlar atlanır")
	kb.queue_free()
	var bos := AS.olustur([] as Array[Dictionary], Callable())
	denetle(bos != null and say(bos) == 0, "Boş veri")
	bos.queue_free()
	var gecerli: Array[Dictionary] = [{"tur": "harabe", "merkez": Vector2(-70, 5), "yaricap": 99.0, "yon": NAN, "olcek": 99.0, "biyom": "yok"}]
	var gk := AS.olustur(gecerli, Callable())
	denetle(say(gk) > 0 and say(gk) <= AS.MESH_SINIRI, "Bozuk alanlar düzeltilir, yükseklik yok")
	gk.queue_free()
	var nan_y := AS.olustur(AS.plan(3, "kar"), func(_x: float, _z: float) -> float: return NAN)
	denetle(say(nan_y) > 0, "NaN yükseklik")
	nan_y.queue_free()
	var yanlis := AS.olustur(AS.plan(3, "kar"), func() -> float: return 1.0)
	denetle(say(yanlis) > 0, "Yanlış Callable")
	yanlis.queue_free()
	denetle(AS.plan(3, "bilinmeyen").size() >= 1 and AS.plan(3, "")[0]["biyom"] == "ova", "Bilinmeyen biyom")
	# Genel RNG değişmez
	seed(555)
	var r0 := randf()
	seed(555)
	AS.plan(9, "orman")
	AS.olustur(AS.plan(9, "orman"), Callable()).free()
	denetle(randf() == r0, "Genel RNG korunur")
	# Aşırı kayıt sayısı
	var cok: Array[Dictionary] = []
	for i in 40:
		cok.append({"tur": "harabe", "merkez": Vector2(80, -60 + i * 3), "yaricap": 6.0, "yon": 0.0, "olcek": 1.0, "biyom": "dag"})
	var ck := AS.olustur(cok, Callable())
	denetle(say(ck) <= AS.MESH_SINIRI, "Aşırı kayıt sınırlı")
	ck.free()
	# Ağacın serbest bırakılması
	var ref := AS.olustur(AS.plan(5, "bozkir"), Callable())
	var n_once := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	add_child(ref)
	ref.free()
	denetle(not is_instance_valid(ref), "Ağaç serbest")
	denetle(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= n_once, "Düğüm sızıntısı yok")
	print("arazi_susleri_test: ", sayi, " denetim, ", hata, " hata")
	get_tree().quit(1 if hata > 0 else 0)
