extends Node
## godot --headless res://araclar/sehir_gezi_test.tscn
## 0.52 gezilebilir şehir: 32 şehrin planı (çakışma, erişim, deterministiklik), sahne, mekân işlemleri, söylenti doğruluğu.
const YUVA := 902053
const Plan := preload("res://kod/sehir/sehir_plani.gd")
const Sohbet := preload("res://kod/sehir/sohbet.gd")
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
	K.yeni_oyun("tuccar", 0, false)
	_planlar()
	_sohbet()
	await _sahne()
	K.kayit_sil(YUVA)
	print("ŞEHİR GEZİSİ · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _planlar() -> void:
	var sehirler := K.yerlesimler.filter(func(y): return y["tur"] == "sehir")
	var limanli := 0
	var bicimler := {}
	for y in sehirler:
		var kiyi := SehirSahnesi.kiyi_yonu(y["konum"])
		limanli += absi(kiyi)
		var p: Dictionary = Plan.kur(y["ad"], kiyi)
		denetle(Plan.kur(y["ad"], kiyi) == p, "deterministik: " + y["ad"])
		bicimler[hash(p)] = true
		_plan_denetle(p, y["ad"])
	for kiyi in [-1, 0, 1]:
		_plan_denetle(Plan.kur("Deneme", kiyi), "Deneme %d" % kiyi)
	denetle(bicimler.size() == sehirler.size(), "her şehrin planı farklı")
	denetle(limanli > 0 and limanli < sehirler.size(), "liman yalnız kıyıda: %d/%d" % [limanli, sehirler.size()])
	print("  limanlı şehir %d/%d" % [limanli, sehirler.size()])

func _plan_denetle(p: Dictionary, ad: String) -> void:
	for tur in Plan.MEKANLAR:
		denetle(p["kapilar"].has(tur) == (tur != "liman" or p["kiyi"] != 0), "%s mekânı: %s" % [ad, tur])
	var hepsi: Array = p["binalar"] + p["tezgahlar"]
	var alanlar: Array[Rect2] = []
	for b in hepsi:
		var a: Rect2 = Plan.alan(b)
		alanlar.append(a)
		if not Rect2(-51, -51, 102, 102).encloses(a):
			denetle(false, "%s: %s surun dışında %s" % [ad, b["tur"], a])
	for i in alanlar.size():
		for j in i:
			if alanlar[i].intersects(alanlar[j]):
				denetle(false, "%s: %s / %s çakışıyor" % [ad, hepsi[i]["tur"], hepsi[j]["tur"]])
	# Kapıdan her mekâna yürünebilir (1 m ızgara, gövde payı 0,45 m)
	var dolu := {}
	for x in range(-52, 53):
		for z in range(-52, 53):
			var q := Vector2(x, z)
			if alanlar.any(func(a): return a.grow(0.45).has_point(q)):
				dolu[Vector2i(x, z)] = true
	var gor := {Vector2i(Plan.GIRIS): true}
	var kuyruk: Array[Vector2i] = [Vector2i(Plan.GIRIS)]
	while not kuyruk.is_empty():
		var c: Vector2i = kuyruk.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if absi(n.x) <= 52 and absi(n.y) <= 52 and not dolu.has(n) and not gor.has(n):
				gor[n] = true
				kuyruk.append(n)
	for tur in p["kapilar"]:
		var k: Vector2 = p["kapilar"][tur]
		denetle(gor.has(Vector2i(k.round())), "%s: %s kapısına ulaşılır" % [ad, tur])
	# Halkın şeritleri binalara girmez
	var ag: Dictionary = Plan.sokak_agi()
	for i in ag["dugum"].size():
		for j in ag["komsu"][i]:
			var a: Vector2 = ag["dugum"][i]
			var b: Vector2 = ag["dugum"][j]
			var yan := (b - a).normalized().orthogonal()
			for s in 21:
				for serit in [-2.9, -1.9]:
					var q: Vector2 = a.lerp(b, s / 20.0) + yan * serit
					if alanlar.any(func(r): return r.grow(0.3).has_point(q)):
						denetle(false, "%s: halk şeridi binaya giriyor %s" % [ad, q])
						return

func _sohbet() -> void:
	var y: Dictionary = K.yerlesim_bul("Aldrenhal")
	var l := Sohbet.soylentiler(y)
	denetle(l.size() >= 2, "en az iki söylenti")
	denetle(Sohbet.soylenti(y, 3) == Sohbet.soylenti(y, 3), "aynı gün aynı kişi aynı söz")
	for rol in Plan.MEKANLAR:
		denetle(Sohbet.ROLLER.has(rol), "rol sözü var: " + rol)
	denetle(Sohbet.yon(Vector2(0, -10)) == "Kuzey" and Sohbet.yon(Vector2(10, 0)) == "Doğu" and Sohbet.yon(Vector2(-7, 7)) == "Güneybatı", "yönler harita ile aynı")
	# Haydut haberi gerçek veriden gelir
	for o in K.ordular.filter(func(x): return x["tur"] == "haydut"):
		K.ordular.erase(o)
	denetle(Sohbet.soylentiler(y).any(func(s): return "sakin" in s), "haydut yokken yollar sakin")
	var h: Dictionary = K.ordular.filter(func(o): return o["tur"] == "lord")[0].duplicate(true)
	h["tur"] = "haydut"
	h["ad"] = "Deneme çetesi"
	h["id"] = 99998
	h["konum"] = y["konum"] + Vector2(0, -20)
	K.ordular.append(h)
	denetle(Sohbet.soylentiler(y).any(func(s): return s.begins_with("Kuzey") and "Deneme çetesi" in s), "haydut haberi doğru yön ve ad")
	K.ordular.erase(h)
	# Ticaret haberindeki kâr gerçekten var
	var t: Array = Array(Sohbet.soylentiler(y)).filter(func(s): return "birim başına" in s)
	if not t.is_empty():
		var parca: String = t[0]
		var bulundu := false
		for z in K.yerlesimler:
			for m in K.MALLAR:
				if z["tur"] == "sehir" and parca.begins_with(K.MALLAR[m][0] + " ") and z["ad"] in parca and ("başına %d altın" % (K.satis_fiyati(z, m) - K.alis_fiyati(y, m))) in parca:
					bulundu = true
		denetle(bulundu, "ticaret haberi gerçek fiyat farkı: " + parca)

func _dugme(s: SehirSahnesi, metin: String) -> Button:
	for b in s.arayuz._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(metin):
			return b
	return null

func _sahne() -> void:
	var y: Dictionary = K.yerlesim_bul("Aldrenhal")
	denetle(SehirSahnesi.engel(y) == "", "dost şehir gezilir")
	denetle(SehirSahnesi.engel(K.yerlesim_bul("Westmarch")) != "", "kale gezilmez")
	K.kisisel_dusman = [0]
	denetle(SehirSahnesi.engel(y) != "", "düşman şehri kapalı")
	K.kisisel_dusman = []
	SehirSahnesi.hedef_sehir = "Aldrenhal"
	var s: SehirSahnesi = load("res://sahneler/sehir.tscn").instantiate()
	add_child(s)
	for i in 5:
		await get_tree().physics_frame
	denetle(is_same(s.y, y) and s.kisiler.size() >= 12 + SehirSahnesi.HALK, "sahne ve kişiler kuruldu: %d" % s.kisiler.size())
	# Yürüme: kapıdan kuzeye ilerler, duvardan geçmez
	var z0 := s.oyuncu.position.z
	s._girdi = Vector2(0, -1)
	for i in 60:
		await get_tree().physics_frame
	denetle(s.oyuncu.position.z < z0 - 2.0, "joystick ileri yürütür: %.1f" % (z0 - s.oyuncu.position.z))
	s.oyuncu.position = Vector3(0, 0.05, 50)
	s._girdi = Vector2(0, 1)
	for i in 120:
		await get_tree().physics_frame
	denetle(s.oyuncu.position.z < Plan.YARI + 1.0 and s.oyuncu.position.y > -0.2, "kapıdan dışarı düşülmez: %s" % s.oyuncu.position)
	s._girdi = Vector2.ZERO
	# Model sınırı
	for i in 30:
		s._modelleri_sec()
	denetle(s.kisiler.filter(func(k): return k.acik).size() <= SehirSahnesi.AZAMI_MODEL, "aynı anda sınırlı model")
	# Her mekân açılır, sonra kapanır
	for tur in s.plan["kapilar"]:
		s._isinla(tur)
		s._yakini_bul()
		denetle(s._mekan == tur, "%s kapısında etkileşim: %s" % [tur, s._mekan])
		s.etkiles()
		denetle(s.arayuz.pencere_acik(), "%s penceresi" % tur)
		s.arayuz._pencere_kapat()
	# Pazar penceresinden Geri şehre döner
	s.mekan_ac("pazar")
	_dugme(s, "Alışveriş").pressed.emit()
	denetle(_dugme(s, "Geri") != null, "pazar penceresi açıldı")
	_dugme(s, "Geri").pressed.emit()
	denetle(not s.arayuz.pencere_acik(), "Geri sokağa döner")
	for cift in [["silahci", "Mallara"], ["demirci", "İşletme"], ["han", "Yoldaş"], ["saray", ""], ["kisla", "Asker"]]:
		s.mekan_ac(cift[0])
		var b := _dugme(s, cift[1]) if cift[1] != "" else (s.arayuz._pencere.find_children("*", "Button", true, false)[0] as Button)
		b.pressed.emit()
		denetle(s.arayuz.pencere_acik(), "%s işlemi pencere açar" % cift[0])
		s.arayuz._pencere_kapat()
	# Pencere kapanınca kaydedilir
	s.mekan_ac("pazar")
	s._pencere_izle()
	K.altin = 4321
	s.arayuz._pencere_kapat()
	s._pencere_izle()
	K.altin = 1
	denetle(K.yukle(YUVA) and K.altin == 4321, "pencere kapanınca şehir işlemleri kaydedilir")
	y = K.yerlesim_bul("Aldrenhal")
	s.y = y
	# Haydut reisi ticaret yapamaz; affedilen ya da tahta çıkan eski haydut yapar (0.87)
	K.baslangic = "haydut"
	s.mekan_ac("pazar")
	denetle(_dugme(s, "Alışveriş") != null, "eski hayduda ticaret açık")
	var statu: String = K.statu
	K.statu = "haydut"
	for cift in [["pazar", "Alışveriş"], ["demirci", "İşletme"], ["ahir", "Kervan"]]:
		s.mekan_ac(cift[0])
		denetle(_dugme(s, cift[1]) == null, "hayduda ticaret kapalı: " + cift[0])
	K.statu = statu
	K.baslangic = "tuccar"
	s.arayuz._pencere_kapat()
	# Halk çeşmeye girmez
	var en_yakin := INF
	for k in s.kisiler.filter(func(x): return x.rol == "halk"):
		for i in 9000:
			k.ilerle(0.1, Vector3(0, 0, 500))
			en_yakin = minf(en_yakin, Vector2(k.position.x, k.position.z).length())
	denetle(en_yakin > 1.6, "halk çeşmenin içinden geçmez: %.2f" % en_yakin)
	# Sadaka: bedel, etki, günde bir
	K.altin = 1000
	var refah: float = K.refah(y)
	K.iliski[0] = 0
	var il := 0
	denetle(s.sadaka_ver() == "" and K.altin == 950 and K.refah(y) > refah and int(K.iliski[0]) == il + 1, "sadaka etkisi")
	denetle(s.sadaka_ver() != "" and K.altin == 950, "sadaka günde bir")
	# Han: gün geçer, bedel düşer
	var gun: int = K.gun()
	K.moral = 50.0
	var ucret := s.han_ucreti()
	s._gecele()
	denetle(K.gun() == gun + 1 and ucret > 0, "handa bir gün geçer")
	denetle(not s.sadaka_verildi(), "ertesi gün yeniden sadaka")
	K.iliski[0] = SehirSahnesi.SADAKA_ILISKI_SINIRI
	K.altin = 500
	denetle(s.sadaka_ver() == "" and int(K.iliski[0]) == SehirSahnesi.SADAKA_ILISKI_SINIRI, "sadakayla ilişki sınırlı")
	K.yiyecek = 0.0
	K.moral = 70.0
	s._gecele()
	var yazi := " ".join(s.arayuz._pencere.find_children("*", "Label", true, false).map(func(l): return l.text))
	denetle("Yiyecek bitti" in yazi and "Moral -" in yazi, "han aç geçen geceyi gizlemez")
	K.altin = 0
	gun = K.gun()
	s._gecele()
	denetle(K.gun() == gun, "parasız konaklama yok")
	s.arayuz._pencere_kapat()
	denetle(K.kaydet() and K.yukle(YUVA), "şehir alanlarıyla kayıt")
	s.free()
