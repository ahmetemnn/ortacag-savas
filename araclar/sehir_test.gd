extends Node
const YUVA := 902027
var K := Kampanya
var hata := 0
var sayi := 0

func kontrol(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 0, false)
	seed(2700)
	var y: Dictionary = K.yerlesimler.filter(func(a): return a.tur == "sehir")[0]
	var ad: String = y.ad
	kontrol(K.vergi_sec(y, 2) != "", "Yabancı şehir")
	y.sahip = "Sen"
	y.refah = 4000.0
	K.savaslar.clear()
	kontrol(K.vergi_geliri(y) == 80 and K.gunluk_gelir() == 80, "Dengeli vergi")
	kontrol(K.vergi_sec(y.duplicate(), 2) != "" and K.vergi_sec(y, 3) != "", "Geçersiz şehir ve kademe")
	var ui := HaritaArayuz.new()
	add_child(ui)
	Klan.ac(ui, "topraklar")
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text == "Yönet":
			b.pressed.emit()
			break
	var tuslar := ui._pencere.find_children("*", "Button", true, false)
	for b in tuslar:
		if b.text.begins_with("Düşük"):
			b.pressed.emit()
	kontrol(K.gunluk_gelir() == 60, "Panelden düşük vergi")
	kontrol(ui._pencere.find_children("*", "Button", true, false).any(func(b): return b.text == "Topraklara dön"), "Klan ekranına dönüş")
	K._refah_gunu()
	kontrol(is_equal_approx(y.refah, 4036.0), "Refah artışı")
	y.refah = 4000.0
	K.vergi_sec(y, 2)
	kontrol(K.gunluk_gelir() == 100, "Yüksek vergi")
	K._refah_gunu()
	kontrol(is_equal_approx(y.refah, 3976.0), "Refah kaybı")
	y.binalar = {"pazar": 2, "ambar": 1, "kisla": 3}
	y.refah = 4000.0
	kontrol(K.gunluk_gelir() == 120 and K.garnizon_siniri(y) == 44, "Pazar ve kışla")
	K._refah_gunu()
	kontrol(is_equal_approx(y.refah, 3980.0), "Ambar")
	kontrol(K.kaydet() and K.yukle(), "Kayıt")
	y = K.yerlesim_bul(ad)
	kontrol(K.vergi_kademesi(y) == 2 and K.bina_seviye(y, "pazar") == 2, "Yüklenen yönetim")
	K.altin = 100
	kontrol(K.insaat_baslat(y, "pazar") != "" and K.altin == 100, "Yetersiz altın")
	K.altin = 2000
	ui._sehir_yonet(y)
	ui._pencere.find_child("Yapi_ambar", true, false).pressed.emit()
	for b in ui._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with("Yükselt"):
			b.pressed.emit()
			break
	kontrol(K.altin == 1400 and y.get("insaat", {}).get("kalan") == 5, "Panelden ambar")
	kontrol(K.insaat_baslat(y, "pazar") != "" and K.altin == 1400, "İkinci proje engeli")
	K.saat_ekle(48)
	kontrol(K.kaydet() and K.yukle(), "İnşaat kaydı")
	y = K.yerlesim_bul(ad)
	kontrol(y.get("insaat", {}).get("kalan") == 3, "Kayıttan devam")
	K.saat_ekle(72)
	kontrol(not y.has("insaat") and K.bina_seviye(y, "ambar") == 2, "Günlük tamamlama")
	K.altin = 2000
	kontrol(K.insaat_baslat(y, "kisla") != "" and K.insaat_baslat(y, "pazar") == "", "Seviye sınırı")
	K.yz_ele_gecir({"krallik": 1, "ad": "Test"}, y)
	kontrol(not y.has("insaat") and not K.sehir_yonetilir(y) and K.vergi_kademesi(y) == 1 and K.bina_seviye(y, "pazar") == 2, "Fetihte yapı kalır, vergi sıfırlanır")
	ui.free()
	K.kayit_sil(YUVA)
	print("ŞEHİR · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
