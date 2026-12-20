extends Node
const YUVA := 902036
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
	var a := HaritaArayuz.new()
	add_child(a)
	a.set_process(false)
	var sinir := K.ordu_siniri()
	K.yetenek.tek_el = 24
	var hiz := K.ogrenme_hizi("tek_el")
	var ilgisiz := K.ogrenme_hizi("ticaret")
	denetle(not K.kimlik_sec("x", "önder"), "Geçersiz seçim")
	Gelisim.ac(a)
	bas(a, "Kimlik ve uzmanlık")
	a._kimlik(K.Meslek.ADLAR.keys().find("muhafiz"), K.MIZAC.keys().find("önder"))
	bas(a, "Saç rengi")
	bas(a, "Seçimleri onayla")
	denetle(K.meslek == "muhafiz" and K.ordu_siniri() == sinir + 4, "Meslek ve mizaç")
	denetle(is_equal_approx(K.ogrenme_hizi("tek_el"), hiz * 1.3) and K.ogrenme_hizi("ticaret") == ilgisiz, "Öğrenme")
	denetle(not K.kimlik_sec("izci", "tutumlu") and not K.ustalik_sec("tek_el"), "Kuşak ve seviye kilidi")
	K.yetenek.tek_el = 25
	var eski := K.ogrenme_siniri("tek_el")
	a._kimlik()
	bas(a, "Uzmanlaş · Tek elli")
	denetle(K.ogrenme_siniri("tek_el") == eski + 15 and not K.ustalik_sec("mizrak"), "Tek uzmanlık")
	K.perk_sec("tek_el", 0, 7)
	K.perk_sec("tek_el", -1, 0)
	denetle(K.perk_secimi("tek_el", 0) == -1, "Geçersiz ağaç seçimi")
	K.perk_secim["tek_el"] = [0, 9]
	denetle(K.kaydet() and K.yukle() and K.ustalik == "tek_el" and K.mizac == "önder" and K.oyuncu_gorunus.sac == 2, "Kayıt")
	denetle(K.perk_secim.tek_el == [0, -1, -1, -1], "Eksik ve bozuk seçimler")
	K.es = {"ad":"Ay", "gun": K.gun() - 15, "varis":"Alp"}
	denetle(K.miras_devret() == "" and K.meslek == "" and K.ustalik == "", "Yeni kuşak")
	var yemek := K.gunluk_yemek()
	denetle(K.kimlik_sec("tabip", "tutumlu") and K.gunluk_yemek() < yemek, "Tutumlu")
	K._kimlik_yukle({})
	var yuruyus := K.hiz(K.oyuncu())
	denetle(K.kimlik_sec("izci", "atılgan") and K.hiz(K.oyuncu()) > yuruyus, "Atılgan")
	K.kayit_sil(YUVA)
	print("KİMLİK · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func bas(a: HaritaArayuz, ad: String) -> void:
	for b in a._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with(ad):
			denetle(true, ad)
			b.pressed.emit()
			return
	denetle(false, ad)
