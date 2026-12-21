extends Node
## godot --headless res://araclar/mimari_aile_test.tscn
## 0.51: kültüre göre mimari (deterministik, üçgen bütçesi, suya ev yok) ve soylu aileler (kan bağı).
const YUVA := 902052
const Mimari := preload("res://kod/kampanya/mimari.gd")
const Aileler := preload("res://kod/kampanya/aileler.gd")
## Üçgen sınırları 0.50 biçiminin yaklaşık maliyeti + pay (şehir ~625, kale ~256, köy ~126)
const BUTCE := {"sehir": 800, "kale": 340, "koy": 240}
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	if K.kayit_var(YUVA):
		printerr("Test yuvası dolu, işlem yapılmadı.")
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 2, false)
	_mimari()
	_aileler()
	_kan_bagi()
	_ansiklopedi()
	K.kayit_sil(YUVA)
	print("MİMARİ VE AİLE · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _uret(tur: String, k: int, tohum: int, uygun: Callable, renk := Color.RED) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Mimari.kur(st, tur, k, renk, r, uygun)
	return st.commit_to_arrays()

func _mimari() -> void:
	denetle(Mimari.BICIMLER.size() == K.KRALLIKLAR.size(), "her kültüre bir biçim")
	var hepsi := func(_p: Vector2) -> bool: return true
	for tur in ["sehir", "kale", "koy"]:
		var gorulen := {}
		var en := 0
		for k in K.KRALLIKLAR.size():
			var a := _uret(tur, k, 7, hepsi)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			en = maxi(en, v.size() / 3)
			denetle(v.size() / 3 <= BUTCE[tur], "%s %d üçgen bütçesi: %d" % [tur, k, v.size() / 3])
			denetle(_uret(tur, k, 7, hepsi)[Mesh.ARRAY_VERTEX] == v, "%s %d deterministik" % [tur, k])
			denetle(_uret(tur, k, 7, hepsi, Color.BLUE)[Mesh.ARRAY_VERTEX] == v, "%s %d fetihte biçim korunur" % [tur, k])
			denetle(not gorulen.has(hash(v)), "%s %d biçimi özgün" % [tur, k])
			gorulen[hash(v)] = true
			var dis := 0.0
			for p in v:
				dis = maxf(dis, Vector2(p.x, p.z).length())
			denetle(dis <= 11.5, "%s %d yarıçapı sınırlı: %.1f" % [tur, k, dis])
		print("  %s en çok %d üçgen" % [tur, en])
	# Doğu yarısı su: hiçbir köy evi merkezi oraya düşmez, uygun yer yoksa ev atlanır
	var batida := func(p: Vector2) -> bool: return p.x < 0.0
	for p in _uret("koy", 0, 3, batida)[Mesh.ARRAY_VERTEX]:
		if p.x > 2.0:
			denetle(false, "suya ev taştı: %s" % p)
			break
	var hic := _uret("koy", 0, 3, func(_p: Vector2) -> bool: return false)
	denetle(hic.is_empty() or hic[Mesh.ARRAY_VERTEX] == null or hic[Mesh.ARRAY_VERTEX].is_empty(), "uygun yer yoksa ev yok")
	# Gerçek dünyada ölçeklenmiş sur çemberleri kesişmez
	var o := Mimari.olcekler(K.yerlesimler)
	var surlu := K.yerlesimler.filter(func(y): return o.has(y["ad"]))
	denetle(surlu.size() == 80, "80 surlu yer: %d" % surlu.size())
	var en_az := 1.0
	for i in surlu.size():
		en_az = minf(en_az, o[surlu[i]["ad"]])
		for j in i:
			var ri: float = Mimari.DIS_R[surlu[i]["tur"]] * o[surlu[i]["ad"]]
			var rj: float = Mimari.DIS_R[surlu[j]["tur"]] * o[surlu[j]["ad"]]
			denetle(ri + rj <= surlu[i]["konum"].distance_to(surlu[j]["konum"]), "sur kesişmez: %s / %s" % [surlu[i]["ad"], surlu[j]["ad"]])
	for tur in Mimari.DIS_R:
		for k in 8:
			for p in _uret(tur, k, 7, hepsi)[Mesh.ARRAY_VERTEX]:
				if Vector2(p.x, p.z).length() > Mimari.DIS_R[tur]:
					denetle(false, "%s %d dış yarıçapı aşıyor: %.2f" % [tur, k, Vector2(p.x, p.z).length()])
					break
	denetle(en_az >= 0.6, "en küçük sur ölçeği makul: %.2f" % en_az)
	print("  en küçük sur ölçeği %.2f" % en_az)
	denetle(Mimari.bicim(-1) == Mimari.BICIMLER[0] and Mimari.bicim(99) == Mimari.BICIMLER[0], "geçersiz kültür güvenli")

func _aileler() -> void:
	var adlar := {}
	for k in K.KRALLIKLAR.size():
		denetle(Aileler.AILELER[k].size() == Aileler.HANE, "üç hane %d" % k)
		for h in Aileler.AILELER[k]:
			denetle(not adlar.has(h[0]), "hane adı benzersiz: " + h[0])
			adlar[h[0]] = true
			denetle(Arma.SIMGELER.has(h[1]), "arma simgesi var: " + h[1])
	for o in K.ordular.filter(func(x): return x["tur"] == "lord"):
		var a := Aileler.bul(o["ad"])
		denetle(a.get("krallik", -1) == o["krallik"] and a.get("hane", -1) == int(o["lord_no"]) % Aileler.HANE, "lordun hanesi: " + o["ad"])
		denetle(Aileler.akrabalar(o["ad"]).size() >= 3, "akrabası var: " + o["ad"])
	denetle(Aileler.bul(K.LORDLAR[4][0])["hane"] == 0, "hükümdar ilk hanede")
	denetle(Aileler.bul("Bilinmeyen").is_empty() and Aileler.ikna_etkisi("Bilinmeyen") == 0.0 and Aileler.arma("Bilinmeyen", 10.0) == null, "kökeni bilinmeyen lord güvenli")

func _kan_bagi() -> void:
	var lordlar := K.ordular.filter(func(x): return x["tur"] == "lord" and x["krallik"] == 1)
	var uye: Array = lordlar.filter(func(x): return int(x["lord_no"]) % 3 == 1)
	var d: Dictionary = uye[0]
	# Toprak ve ilişki sabit; şansı alt/üst sınırdan uzak tut
	for y in K.yerlesimler:
		if y["sahip"] == d["ad"]:
			y["sahip"] = "Test"
	K.iliski[1] = 0
	K.savaslar = []
	var once: float = K.ikna_sansi(d)
	uye[1]["krallik"] = K.OYUNCU_K
	denetle(is_equal_approx(K.ikna_sansi(d), once + Aileler.KAN_BAGI), "bir akraba +8 puan (%.2f → %.2f)" % [once, K.ikna_sansi(d)])
	for i in range(2, uye.size()):
		uye[i]["krallik"] = K.OYUNCU_K
	denetle(is_equal_approx(Aileler.ikna_etkisi(d["ad"]), minf((uye.size() - 1) * Aileler.KAN_BAGI, Aileler.KAN_BAGI_AZAMI)), "kan bağı sınırlı")
	denetle(Aileler.bul(uye[1]["ad"])["krallik"] == 1, "taraf değiştiren lordun kökeni korunur")
	var taht: Dictionary = lordlar.filter(func(x): return int(x["lord_no"]) == 3)[0]
	denetle(is_equal_approx(Aileler.ikna_etkisi(taht["ad"]), -Aileler.TAHT_SADAKATI), "hükümdar hanesi tahta sadık")

func _ansiklopedi() -> void:
	var b: Dictionary = K.yerlesimler.filter(func(y): return y.has("bagimsiz"))[0]
	var A := preload("res://kod/kampanya/ansiklopedi.gd")
	denetle(not A._topraklar(int(b["krallik"])).has(b), "bağımsız yer krallık toprağı sayılmaz")
