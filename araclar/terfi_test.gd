extends Node
const YUVA := 902032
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
	var o := K.oyuncu()
	var ekran := HaritaArayuz.new()
	add_child(ekran)
	for t in ["piyade", "okcu"]:
		K.asker_ekle(o, t, 1, 1)
		var hedef: String = K.ATLI_DAL[t]
		var say := K.toplam(o.birlik)
		var eski := int(o.kademe[hedef][2])
		K.altin = K.atli_bedeli(t) - 1
		o.tecrube[t] = 20.0
		denetle(not K.atli_egit(t) and o.tecrube[t] == 20, "Yetersiz altın")
		K.altin += 1
		o.tecrube[t] = 19.0
		denetle(not K.atli_egit(t) and K.altin == K.atli_bedeli(t), "Yetersiz tecrübe")
		o.tecrube[t] = 20.0
		ekran._ordu_penceresi()
		var secildi := false
		for dugme in ekran._pencere.find_children("*", "Button", true, false):
			if dugme.text == "Terfi seç" and not dugme.disabled:
				dugme.pressed.emit()
				secildi = true
				break
		denetle(secildi, "Ordu kartından terfi")
		for b in ekran._pencere.find_children("*", "Button", true, false):
			if b.text.begins_with(K.UZMAN_AD[hedef]):
				b.pressed.emit()
				break
		denetle(K.altin == 0 and o.tecrube[t] == 0.0, "Tam ödeme")
		denetle(K.toplam(o.birlik) == say and o.kademe[hedef][2] == eski + 1, "Bir asker bir uzman")
		denetle(not K.atli_egit(t), "Tekrar ödeme yok")
	K.asker_ekle(o, "piyade", 1, 1)
	o.tecrube.piyade = 20.0
	K.altin = K.yukseltme_bedeli(1)
	var elit := int(o.kademe.piyade[2])
	ekran._terfi_sec("piyade")
	for b in ekran._pencere.find_children("*", "Button", true, false):
		if b.text.begins_with("Elit piyade"):
			b.pressed.emit()
			break
	denetle(o.kademe.piyade[2] == elit + 1 and K.altin == 0, "Yaya terfisi korunur")
	ekran.free()
	denetle(not K.atli_egit("suvari") and not K.yukseltilebilir(o, "okcu", -1), "Geçersiz dal ve kademe")
	denetle(K.kaydet() and K.yukle(), "Yükle")
	var d: Dictionary = K.ordular.filter(func(x): return x.tur == "lord" and x.krallik == 7)[0]
	var kur := K.savas_kurulumu(d)
	denetle(kur.uzman.suvari > 0 and kur.uzman.atli_okcu > 0, "Uzman sayıları")
	K.bekleyen_savas = {"dusman_id": d.id, "kurulum": kur}
	K.kayit_sil(YUVA)
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	var hassa := false
	var akinci := false
	for s in Savasci.hepsi:
		if s.takim == 0 and s.tur_adi == "Hassa süvarisi":
			hassa = s.can == 170
		if s.takim == 0 and s.tur_adi == "Akıncı":
			akinci = s.govde.isabet > kur.m_beceri + 0.1
	denetle(hassa and akinci, "Savaşta özel birlikler")
	print("TERFİ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
