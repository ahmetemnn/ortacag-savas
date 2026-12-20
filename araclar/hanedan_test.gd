extends Node
const YUVA := 902028
var K := Kampanya
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 2, false)
	K.oyuncu_adi = "Ahmet"
	K.un = 0
	K.altin = 1000
	denetle(K.evlen(2) != "" and K.evlen(-1) != "" and K.evlen(8) != "", "Ün ve sınırlar")
	K.un = 50
	K.kisisel_dusman.append(2)
	denetle(K.evlen(2) != "", "Düşman")
	K.kisisel_dusman.clear()
	K.altin = 1
	denetle(K.evlen(2) != "" and K.es.is_empty() and K.altin == 1, "Bakiye")
	K.altin = 1000
	var t := K.evlilik_teklifi(2)
	var once := int(K.iliski[2])
	var a := HaritaArayuz.new()
	add_child(a)
	Klan.ac(a, "uyeler")
	bas(a, "Hanedan")
	bas(a, "Sonraki saray")
	bas(a, "Sonraki saray")
	bas(a, "Evlen")
	denetle(K.es.get("ad") == t.ad and K.iliski[2] == once + 10, "Evlilik")
	denetle(K.evlen(2) != "" and K.altin == 1000 - t.altin, "Tek ödeme")
	denetle(K.kaydet() and K.yukle() and K.es.get("ad") == t.ad, "Eş kaydı")
	K.saat += 13 * 24
	denetle(K.miras_devret() != "", "Erken devir")
	K.saat += 24
	K.turnuva = {"test": true}
	denetle(K.miras_devret() != "", "Turnuva")
	K.turnuva.clear()
	K.bekleyen_savas = {"test": true}
	denetle(K.miras_devret() != "", "Savaş")
	K.bekleyen_savas.clear()
	K.krallik_kur("Hisar")
	K.yerlesimler[0].krallik = K.OYUNCU_K
	var ordu: Dictionary = K.oyuncu().birlik.duplicate(true)
	var para := K.altin
	var varis: String = K.es.get("varis", "")
	a._hanedan()
	bas(a, "Mirası devret")
	bas(a, "Vazgeç")
	denetle(K.oyuncu_adi == "Ahmet", "İptal")
	bas(a, "Mirası devret")
	bas(a, "Devri onayla")
	denetle(K.oyuncu_adi == varis and K.un == 40 and K.soy.size() == 1, "Varis ve ün")
	denetle(K.altin == para and K.oyuncu().birlik == ordu and K.yerlesimler[0].krallik == K.OYUNCU_K, "Miras")
	denetle(K.miras_devret() != "" and K.es.is_empty(), "Tek devir")
	denetle(K.kaydet() and K.yukle() and K.oyuncu_adi == varis and K.soy.size() == 1, "Yeni kuşak kaydı")
	var veri := K._kayit_verisi()
	veri.erase("soy")
	veri.erase("es")
	var f := FileAccess.open(K.yuva_yolu(YUVA), FileAccess.WRITE)
	f.store_var(veri)
	f.close()
	denetle(K.yukle() and K.soy.is_empty() and K.es.is_empty(), "Önceki v3 kaydı")
	a.free()
	K.kayit_sil(YUVA)
	print("HANEDAN · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func bas(a: HaritaArayuz, ad: String) -> void:
	for b in a._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ad):
			denetle(true, ad)
			b.pressed.emit()
			return
	denetle(false, ad)
