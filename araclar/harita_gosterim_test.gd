extends Node

const YUVA := 902050
var hata := 0
var sayi := 0

func kontrol(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var K := Kampanya
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("lord", 3, false)
	var h: HaritaSahne = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	await get_tree().process_frame
	var ui := h._arayuz
	var y: Dictionary = K.yerlesimler.filter(func(a): return a.tur == "sehir")[0]
	var kale: Dictionary = K.yerlesimler.filter(func(a): return a.tur == "kale")[0]
	var lord := {"tur": "lord"}
	var kervan := {"tur": "kervan"}
	var oyuncu := K.oyuncu()
	var eski := [K.yerlesimler.size(), K.ordular.size(), K.altin, K.saat, oyuncu.konum]
	kontrol(ui._harita_kontrol.visible and ui._etiket_secim.item_count == 4, "Harita kontrolleri")
	for i in 4:
		ui._etiket_secim.select(i)
		ui._etiket_secim.item_selected.emit(i)
		await get_tree().process_frame
		kontrol(ui._ticaret_aciklama.visible == (i == 3), "Ticaret açıklaması")
		kontrol(h.etiket_filtre == i, "Seçilen filtre %d" % i)
		kontrol(h.yer_etiketi(y) == (i != 2), "Şehir filtresi")
		kontrol(h.yer_etiketi(kale) == (i in [0, 1]), "Kale filtresi")
		kontrol(h.ordu_etiketi(lord) == (i in [0, 2]), "Lord filtresi")
		kontrol(h.ordu_etiketi(kervan) == (i != 1), "Kervan filtresi")
		kontrol(h.ordu_etiketi(oyuncu), "Oyuncu etiketi korunur")
	kontrol(not K.akis_yollari().is_empty(), "Gerçek pazar bağları")
	for bag in K.akis_yollari():
		kontrol(K.pazar_var(K.yerlesimler[bag[0]]) and K.pazar_var(K.yerlesimler[bag[1]]), "Bağ uçları pazar")
	var ilk := h.mesafe
	ui._yakin_b.pressed.emit()
	kontrol(is_equal_approx(h.mesafe, ilk * 0.8), "Yakınlaştır")
	ui._uzak_b.pressed.emit()
	kontrol(is_equal_approx(h.mesafe, ilk), "Uzaklaştır")
	h.yakinlastir(0.001)
	await get_tree().process_frame
	kontrol(h.mesafe == HaritaSahne.ZOOM_MIN and ui._yakin_b.disabled, "Alt sınır")
	h.yakinlastir(1000.0)
	await get_tree().process_frame
	kontrol(h.mesafe == HaritaSahne.ZOOM_MAX and ui._uzak_b.disabled, "Üst sınır")
	h._kamera_guncelle()
	await get_tree().physics_frame
	await get_tree().process_frame
	var merkez := h.get_viewport().get_visible_rect().size * 0.5
	var isabet := h._isin(merkez)
	kontrol(isabet.is_finite() and isabet.distance_to(h.odak) < 35.0, "En uzak görünümde dokunma")
	for kat in [NAN, INF, 0.0, -1.0]:
		h.yakinlastir(kat)
		kontrol(h.mesafe == HaritaSahne.ZOOM_MAX, "Geçersiz yakınlaştırma")
	h.etiketler(-1)
	kontrol(h.etiket_filtre == 0, "Filtre alt sınırı")
	h.etiketler(99)
	kontrol(h.etiket_filtre == 3, "Filtre üst sınırı")
	kontrol(eski == [K.yerlesimler.size(), K.ordular.size(), K.altin, K.saat, oyuncu.konum], "Görünüm dünyayı değiştirmez")
	K.kayit_sil(YUVA)
	print("HARİTA GÖSTERİM · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
