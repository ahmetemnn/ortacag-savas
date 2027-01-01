extends Node
## Gerçek haritadan rota, keşif, dokunma, hizmet, ekonomi ve kayıt.
var K := Kampanya
var sayi := 0
var hata := 0
const YUVA := 902160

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
	K.yeni_oyun("tuccar", 0, false)
	seed(160)
	var ag := K.yol_agi
	var say := {"han": 0, "ciftlik": 0, "ocak": 0}
	var ilk := {}
	for n in ag.duraklar:
		say[n.tur] += 1
		if not ilk.has(n.tur):
			ilk[n.tur] = n
		denetle(K.gecilir_mi(n.konum) and K.bagli_mi(n.konum), n.ad + " anakarada")
		denetle(K.yerlesimler.all(func(y): return y.konum.distance_to(n.konum) >= 26.0), "Durak yerleşimle çakışmıyor")
		var hedef := K.yol_bul(K.oyuncu().konum, n.konum)
		denetle(not hedef.is_empty() and hedef[-1].is_equal_approx(n.konum), "Durağın yolu var")
		var yolda := false
		for i in 16:
			if ag.carpan(n.konum + Vector2.from_angle(i * TAU / 16.0) * 4.5) > 1.1:
				yolda = true
		denetle(yolda, "Ana yolun kenarında")
	print("Ana yol ", ag.ana_yol, " patika ", ag.patika, " duraklar ", say)
	denetle(ag.patika == 135 and ag.ana_yol >= 31 and ag.ana_yol <= 79, "Yol sayısı")
	denetle(ag.doku != null and ag.doku.get_width() == 1584 and ag.doku.get_height() == 1152, "Yol dokusu")
	denetle(ag.iz.has(145) and ag.iz.has(255) and ag.carpan(Vector2(-790, -570)) == 1.0, "Patika, yol ve boş arazi")
	denetle(say.han >= 8 and say.ciftlik >= 4 and say.ocak >= 4, "Her türden çalışan durak")
	if ilk.size() != 3:
		get_tree().quit(1)
		return
	var o := K.oyuncu()
	for c in [145, 255]:
		var i := ag.iz.find(c)
		if i < 0:
			continue
		o.konum = Vector2(i % ag.boy.x, i / ag.boy.x) - K.YARI + Vector2.ONE * 0.5
		var v := K.biyom_hizi(o, K.biyom(o.konum.x, o.konum.y))
		denetle(is_equal_approx(K.hiz(o) / v, 1.06 if c == 145 else 1.14), "Yol hızı yürüyüşe uygulanır")
	var h: HaritaSahne = load("res://sahneler/harita.tscn").instantiate()
	add_child(h)
	h.set_process(false)
	await get_tree().process_frame
	denetle(h._zemin.get_shader_parameter("yol_izi") == ag.doku, "Arazi doğru dokuya bağlı")
	var han: Dictionary = ilk.han
	var ciftlik: Dictionary = ilk.ciftlik
	var ocak: Dictionary = ilk.ocak
	o.konum = ciftlik.konum
	K.altin = 500
	ag.kullan(han, "yat")
	denetle(K.altin == 500, "Uzaktan alışveriş yok")
	o.konum = han.konum
	o.yol = PackedVector2Array()
	for ordu in K.ordular:
		if ordu != o and (ordu.konum as Vector2).distance_to(o.konum) < 20.0:
			ordu.konum = K.yerlesimler[0].konum
	K.Kesif._ac(han.konum, 15.0)
	h._noktalari_ciz()
	denetle(h.bilinen_duraklar.has(han) and h.bilinen_duraklar.size() < ag.duraklar.size(), "Sis yalnız keşfedilen durağı gösterir")
	h.odak = h.nokta_v3(han.konum)
	h.mesafe = 55.0
	h._kamera_guncelle()
	await get_tree().process_frame
	h._dokun(h._ekran(h.odak + Vector3.UP * 1.5))
	denetle(h._hedef_nokta.get("durak") == han, "Hana dokunma")
	h._oyuncu_yuru(o, 0.1)
	h._kesif_adimi(o, 0.1)
	var secildi := false
	var ilk_azik := K.yiyecek
	var tutar := ag.bedel("azik")
	if h._arayuz.pencere_acik():
		for b in h._arayuz._pencere.find_children("*", "Button", true, false):
			if b.text.begins_with("2 günlük erzak"):
				b.pressed.emit()
				secildi = true
				break
	denetle(secildi and K.altin == 500 - tutar and is_equal_approx(K.yiyecek, ilk_azik + 2.0 * K.gunluk_yemek()), "Han düğmesi ve gerçek erzak")
	var zaman := K.saat
	K.Ikmal.durum().yorgun = 80.0
	K.altin = 0
	ag.kullan(han, "yat")
	denetle(K.saat == zaman and K.altin == 0, "Parasız dinlenilmez")
	K.altin = 500
	ag.kullan(han, "yat")
	denetle(K.saat == zaman + 8.0 and K.Ikmal.durum().yorgun < 80.0, "Handa dinlenme")
	o.konum = ciftlik.konum
	o.yuk = {"tahil": K.kapasite(o)}
	zaman = K.saat
	ag.kullan(ciftlik, "calis")
	denetle(K.saat == zaman and not K.kamp.has("yol_isi"), "Kapasite aşılmaz, vardiya harcanmaz")
	o.yuk = {}
	ag.kullan(ciftlik, "calis")
	denetle(o.yuk.get("tahil") == 4 and K.saat == zaman + 6.0, "Hasat altı saat")
	var once := ag.duraklar.duplicate(true)
	denetle(K.kaydet() and K.yukle(YUVA), "Durak sonrası yükle")
	denetle(K.yol_agi.duraklar == once, "Konumlar korunur")
	o = K.oyuncu()
	o.konum = ocak.konum
	ag.kullan(ocak, "calis")
	denetle(not o.yuk.has("demir"), "Kaydı açmak ikinci vardiya vermez")
	K.saat_ekle(24.0)
	ag.kullan(ocak, "calis")
	denetle(o.yuk.get("demir") == 1, "Ertesi gün ocak")
	h.queue_free()
	await get_tree().process_frame
	K.kayit_sil(YUVA)
	K._atlas_sec(false)
	K.yol_agi.kur()
	denetle(K.yol_agi.doku == null and K.yol_agi.duraklar.is_empty() and K.yol_agi.carpan(han.konum) == 1.0, "Klasik atlas yalıtıldı")
	print("YOL AĞI · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
