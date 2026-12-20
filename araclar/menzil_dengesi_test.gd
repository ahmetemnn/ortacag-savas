extends Node
## godot --headless res://araclar/menzil_dengesi_test.tscn
## Menzil dengesi: kimlikler, alanlar ve türleri, sınırlar, sıralama, sözlük yalıtımı, geçersiz tür.
const MD := preload("res://kod/dovus/menzil_dengesi.gd")
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	_kimlikler()
	_alanlar()
	_sinirlar()
	_referans()
	_siralama()
	_yalitim()
	_gecersiz()
	print("MENZIL_DENGESI · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _p(k: String) -> Dictionary:
	return MD.profil(k)

func _kimlikler() -> void:
	var beklenen := ["kisa_yay", "uzun_yay", "kompozit_yay", "av_yayi", "savas_yayi",
		"hafif_arbalet", "agir_arbalet", "cirit", "firlatma_baltasi"]
	denetle(MD.KIMLIKLER == beklenen, "Kimlik listesi ve sırası")
	denetle(MD.PROFILLER.size() == 9, "Tablo 9 profil")
	for k in MD.KIMLIKLER:
		denetle(not _p(k).is_empty(), "Profil var: %s" % k)
		denetle(MD.PROFILLER.has(k), "Tabloda: %s" % k)

func _alanlar() -> void:
	for k in MD.KIMLIKLER:
		var p := _p(k)
		denetle(p.size() == MD.ALANLAR.size(), "Alan sayısı %s" % k)
		for a in MD.ALANLAR:
			denetle(p.has(a), "%s alanı %s" % [a, k])
		denetle(typeof(p["ad"]) == TYPE_STRING and not (p["ad"] as String).is_empty(), "ad dize %s" % k)
		for a in ["hiz", "hasar", "germe", "toparlanma", "ruzgar", "sapma"]:
			denetle(typeof(p[a]) == TYPE_FLOAT, "%s float %s" % [a, k])
		denetle(typeof(p["atli"]) == TYPE_BOOL, "atli bool %s" % k)
		denetle(typeof(p["cephane"]) == TYPE_INT, "cephane int %s" % k)
	var adlar := {}
	for k in MD.KIMLIKLER:
		adlar[_p(k)["ad"]] = true
	denetle(adlar.size() == 9, "Adlar benzersiz")
	denetle(_p("agir_arbalet")["ad"] == "Ağır Arbalet", "Türkçe ad")
	denetle(_p("firlatma_baltasi")["ad"] == "Fırlatma Baltası", "Türkçe ad 2")

func _sinirlar() -> void:
	for k in MD.KIMLIKLER:
		var p := _p(k)
		denetle(p["hiz"] >= MD.HIZ_EN_AZ and p["hiz"] <= MD.HIZ_EN_COK, "hiz sınırı %s" % k)
		denetle(p["hasar"] > 0.0 and p["hasar"] <= 100.0, "hasar sınırı %s" % k)
		denetle(p["germe"] >= MD.GERME_EN_AZ and p["germe"] <= MD.GERME_EN_COK, "germe sınırı %s" % k)
		denetle(p["toparlanma"] > 0.0 and p["toparlanma"] <= 2.0, "toparlanma sınırı %s" % k)
		denetle(p["ruzgar"] >= MD.RUZGAR_EN_AZ and p["ruzgar"] <= MD.RUZGAR_EN_COK, "ruzgar sınırı %s" % k)
		denetle(p["sapma"] > 0.0 and p["sapma"] <= MD.SAPMA_EN_COK, "sapma sınırı %s" % k)
		denetle(p["cephane"] >= 1 and p["cephane"] <= 40, "cephane sınırı %s" % k)

func _referans() -> void:
	var p := _p("kisa_yay")
	denetle(is_equal_approx(p["hiz"], 50.0), "Kısa yay 50 m/sn")
	denetle(is_equal_approx(p["hasar"], 42.0), "Kısa yay 42 hasar")
	denetle(is_equal_approx(p["germe"], 0.7), "Kısa yay 0.7 sn germe")

func _siralama() -> void:
	# Yay gücü: hız ve germe birlikte artar.
	denetle(_p("av_yayi")["hiz"] < _p("kisa_yay")["hiz"], "Av yayı kısa yaydan yavaş")
	denetle(_p("kisa_yay")["hiz"] < _p("uzun_yay")["hiz"], "Kısa < uzun yay hız")
	denetle(_p("uzun_yay")["hiz"] < _p("kompozit_yay")["hiz"], "Uzun < kompozit hız")
	denetle(_p("kisa_yay")["hasar"] < _p("kompozit_yay")["hasar"], "Kısa < kompozit hasar")
	denetle(_p("kompozit_yay")["hasar"] < _p("uzun_yay")["hasar"], "Kompozit < uzun hasar")
	denetle(_p("uzun_yay")["hasar"] < _p("savas_yayi")["hasar"], "Uzun < savaş yayı hasar")
	denetle(_p("savas_yayi")["germe"] > _p("uzun_yay")["germe"], "Savaş yayı daha geç gerilir")
	# Arbalet: en hızlı, en çok hasar, en yavaş kurulan, en az rüzgâr ve sapma.
	var yaylar := ["kisa_yay", "uzun_yay", "kompozit_yay", "av_yayi", "savas_yayi"]
	for y in yaylar:
		denetle(_p("hafif_arbalet")["hiz"] > _p(y)["hiz"], "Hafif arbalet hızlı %s" % y)
		denetle(_p("hafif_arbalet")["germe"] > _p(y)["germe"], "Hafif arbalet yavaş kurulur %s" % y)
		denetle(_p("hafif_arbalet")["ruzgar"] < _p(y)["ruzgar"], "Hafif arbalet rüzgâra az duyarlı %s" % y)
		denetle(_p("agir_arbalet")["hasar"] > _p(y)["hasar"], "Ağır arbalet hasar %s" % y)
		denetle(_p("agir_arbalet")["cephane"] < _p(y)["cephane"], "Ağır arbalet az cephane %s" % y)
	denetle(_p("hafif_arbalet")["hiz"] < _p("agir_arbalet")["hiz"], "Hafif < ağır arbalet hız")
	denetle(_p("hafif_arbalet")["hasar"] < _p("agir_arbalet")["hasar"], "Hafif < ağır arbalet hasar")
	denetle(_p("hafif_arbalet")["germe"] < _p("agir_arbalet")["germe"], "Hafif < ağır arbalet germe")
	denetle(_p("agir_arbalet")["sapma"] < _p("hafif_arbalet")["sapma"], "Ağır arbalet daha isabetli")
	for k in MD.KIMLIKLER:
		if k != "agir_arbalet":
			denetle(_p("agir_arbalet")["germe"] > _p(k)["germe"], "Ağır arbalet en geç kurulur: %s" % k)
	# Atılan silahlar: yavaş, rüzgâra açık, sapması yüksek, az cephane.
	for k in ["cirit", "firlatma_baltasi"]:
		for y in MD.KIMLIKLER:
			if y != k and y != "cirit" and y != "firlatma_baltasi":
				denetle(_p(k)["hiz"] < _p(y)["hiz"], "%s yaylardan yavaş (%s)" % [k, y])
				denetle(_p(k)["ruzgar"] > _p(y)["ruzgar"], "%s rüzgâra açık (%s)" % [k, y])
				denetle(_p(k)["sapma"] > _p(y)["sapma"], "%s sapması yüksek (%s)" % [k, y])
				denetle(_p(k)["cephane"] < _p(y)["cephane"], "%s az cephane (%s)" % [k, y])
	denetle(_p("firlatma_baltasi")["hiz"] < _p("cirit")["hiz"], "Balta ciritten yavaş")
	denetle(_p("firlatma_baltasi")["hasar"] > _p("cirit")["hasar"], "Balta ciritten ağır")
	# Atlı kullanım.
	var atli: Array[String] = []
	for k in MD.KIMLIKLER:
		if _p(k)["atli"]:
			atli.append(k)
	denetle(atli == ["kisa_yay", "kompozit_yay", "cirit"], "Atlı silahlar: %s" % str(atli))
	denetle(not _p("agir_arbalet")["atli"], "Ağır arbalet atlı değil")

func _yalitim() -> void:
	var a := _p("kisa_yay")
	a["hiz"] = 999.0
	a["ad"] = "Bozuk"
	a["yeni"] = 1
	a.erase("hasar")
	var b := _p("kisa_yay")
	denetle(is_equal_approx(b["hiz"], 50.0), "Yalıtım: hiz korundu")
	denetle(b["ad"] == "Kısa Yay", "Yalıtım: ad korundu")
	denetle(not b.has("yeni") and b.has("hasar"), "Yalıtım: alan eklenmedi/silinmedi")
	denetle(not is_same(a, b), "Her çağrı yeni sözlük")
	denetle(is_equal_approx(MD.PROFILLER["kisa_yay"]["hiz"], 50.0), "Yalıtım: tablo korundu")
	var tum := {}
	for k in MD.KIMLIKLER:
		tum[k] = _p(k)
	tum["cirit"]["cephane"] = 0
	denetle(_p("cirit")["cephane"] == 5, "Yalıtım: cirit cephane")
	denetle(_p("cirit") == _p("cirit"), "Aynı kimlik aynı içerik")

func _gecersiz() -> void:
	for k in ["", "yay", "KISA_YAY", "kisa yay", "Kısa Yay", "kısa_yay", "kisa_yay ", "null", "kilic", "sapan"]:
		denetle(_p(k).is_empty(), "Geçersiz kimlik boş: '%s'" % k)
	var bos := _p("yok")
	bos["x"] = 1
	denetle(_p("yok").is_empty(), "Boş sonuç yalıtılmış")
