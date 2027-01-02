extends Node
const YUVA := 902170
var k := Kampanya
var sayi := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if k.kayit_var(YUVA):
		get_tree().quit(2)
		return
	k.yuva = YUVA
	k.yeni_oyun("tuccar", 0, false)
	seed(170)
	k.savaslar = []
	k.kisisel_dusman = []
	var d := k.deniz
	d.kur()
	denetle(d.rihtim.size() == 10 and not d.rihtim.has("Velmirith"), "Açık deniz limanları")
	var adet := 0
	for ad in d.rihtim:
		var a := k.yerlesim_bul(ad)
		denetle(d.liman_mi(a) and SehirSahnesi.kiyi_yonu(a.konum) != 0, ad + " sahnede de liman")
		denetle(d.deniz.get_point_position(d.rihtim[ad]).distance_to(a.konum) <= 33.0, ad + " rıhtım kıyıda")
		for bd in d.rihtim:
			if ad == bd:
				continue
			var b := k.yerlesim_bul(bd)
			var yol := d.yol(a, b)
			var acik := yol.size() > 1
			for i in range(1, yol.size()):
				for j in 9:
					var p := yol[i-1].lerp(yol[i], j / 8.0)
					if k.kara_degeri(p.x, p.y) >= 0:
						acik = false
			denetle(acik, ad + " → " + bd + " tüm rota suda")
			adet += 1
	print(adet, " yönlü deniz hattı")
	denetle(adet == 90, "Gidiş ve dönüş")
	var a := k.yerlesim_bul("Böriyar")
	var b := k.yerlesim_bul("Sarıgöl")
	var o := k.oyuncu()
	o.konum = k.kapi_onu(a)
	o.yol = PackedVector2Array()
	k.altin = 5000
	k.yiyecek = 1000
	var t := d.teklif(a, b, false)
	var koruma := d.teklif(a, b, true)
	denetle(t.risk > 0 and koruma.risk == 0 and koruma.bedel > t.bedel and koruma.saat < t.saat, "Gemi ve refakat")
	a.binalar = {"liman": 3}
	denetle(d.teklif(a, b, false).bedel < t.bedel, "Rıhtım geliştirmesi")
	a.binalar = {}
	var once := [k.saat, o.konum, k.altin]
	denetle(d.yelken_ac(a, a, false).hata != "" and d.yelken_ac(b, a, false).hata != "", "Aynı veya uzak liman")
	denetle(d.yelken_ac(a, k.yerlesim_bul("Velmirith"), false).hata != "", "Kapalı koy")
	k.Ticaret.durum().yasak[b.krallik] = k.gun()
	denetle(d.yelken_ac(a, b, true).hata != "", "Ambargo")
	k.Ticaret.durum().yasak.erase(b.krallik)
	k.kisisel_dusman = [b.krallik]
	denetle(d.yelken_ac(a, b, false).hata != "", "Düşman limanı")
	k.kisisel_dusman = []
	denetle([k.saat, o.konum, k.altin] == once, "Geri çevrilen seferden para ve zaman alınmaz")
	k.altin = 0
	denetle(d.yelken_ac(a, b, false).hata != "" and k.altin == 0, "Yetersiz altın")
	k.altin = 5000
	k.yiyecek = 0
	denetle(d.yelken_ac(a, b, false).hata != "" and k.altin == 5000, "Yetersiz erzak")
	k.yiyecek = 1000
	k.Kesif.hal_sec("kamp")
	var bas := k.saat
	var gidis := d.yelken_ac(a, b, true)
	denetle(gidis.hata == "" and not gidis.korsan and k.saat == bas + koruma.saat, "Korumalı varış saati")
	denetle(k.yiyecek < 1000 and k.altin <= 5000 - koruma.bedel and k.Kesif.hal() == "", "Gece yarısı öğünü ve ödeme")
	denetle(o.konum.is_equal_approx(k.kapi_onu(b)) and k.gecilir_mi(o.konum), "Karaya çıkış")
	var kesfedildi := true
	for nokta in d.yol(a, b):
		if not k.Kesif.biliniyor(nokta):
			kesfedildi = false
	denetle(kesfedildi, "Hızlı gemi bütün güzergâhın sisini açtı")
	denetle(k.kaydet() and k.yukle(YUVA), "Varış kaydedilip yüklendi")
	a = k.yerlesim_bul("Böriyar")
	b = k.yerlesim_bul("Sarıgöl")
	denetle(k.oyuncu().konum.is_equal_approx(k.kapi_onu(b)), "Yüklemede denizde kalmadı")
	# Gerçek korsan gününe ilerle. Aynı rota, aynı gün ve aynı riskte sonuç değişmez.
	var takip_var := false
	for i in 100:
		var geri := d.teklif(b, a, false)
		if d.takip(b.ad, a.ad, k.gun(), geri.risk):
			takip_var = true
			k.savaslar = []
			k.kisisel_dusman = []
			k.Ticaret.durum().yasak.clear()
			k.altin = 10000
			k.yiyecek = 1000
			var donus := d.yelken_ac(b, a, false)
			denetle(donus.hata == "" and donus.korsan and donus.saat == geri.saat + 12, "Korsan takibi süreyi uzattı")
			break
		k.saat_ekle(24)
	denetle(takip_var, "Korsan riski gerçekleşebilir")
	k.yeni_oyun("tuccar", 0, false)
	k.altin = 5000
	k.yiyecek = 1000
	k.savaslar = []
	a = k.yerlesim_bul("Böriyar")
	b = k.yerlesim_bul("Sarıgöl")
	k.oyuncu().konum = k.kapi_onu(a)
	await _pencere(a, b)
	k.kayit_sil(YUVA)
	k._atlas_sec(false)
	denetle(not k.deniz.liman_mi(a) and k.deniz.teklif(a, b, true).is_empty(), "Klasik dünya değişmedi")
	print("DENİZ · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

func _bas(ui: HaritaArayuz, ad: String) -> bool:
	if not ui.pencere_acik():
		return false
	for dugme in ui._pencere.find_children("*", "Button", true, false):
		if dugme.text.strip_edges().begins_with(ad) and not dugme.disabled:
			dugme.pressed.emit()
			return true
	return false

func _pencere(a: Dictionary, b: Dictionary) -> void:
	SehirSahnesi.hedef_sehir = a.ad
	var s: SehirSahnesi = load("res://sahneler/sehir.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	s.mekan_ac("liman")
	denetle(_bas(s.arayuz, "Deniz seferleri"), "Şehirde liman reisinden sefer listesi")
	await get_tree().process_frame
	denetle(_bas(s.arayuz, b.ad), "Liman görevlisinden rota seçimi")
	s._cikiyor = true
	s.queue_free()
	await get_tree().process_frame
	var h: HaritaSahne = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	h.set_process(false)
	await get_tree().process_frame
	var ui := h._arayuz
	ui.yerlesim_ac(a)
	denetle(_bas(ui, "Deniz seferleri"), "Haritada liman düğmesi")
	await get_tree().process_frame
	denetle(_bas(ui, b.ad), "Seyir defterinde varış seç")
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(_bas(ui, "Yelken aç"), "Yük yelkenlisiyle sefere çık")
	denetle(k.oyuncu().konum.distance_to(b.konum) <= 6.0 and ui.pencere_acik() and h.zaman_hizi == 0, "Varışta doğru şehir ve duraklatma")
	denetle(k.kayit_var(YUVA), "Haritada varış kaydı")
	h.queue_free()
	await get_tree().process_frame
