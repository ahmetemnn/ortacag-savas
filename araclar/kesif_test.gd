extends Node
const YUVA := 902033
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
	var n := K.yerlesimler.size()
	var eski := K.yerlesimler.slice(0, n - 3)
	var kamplar := K.ordular.filter(func(o): return o.has("kamp_koyu"))
	denetle(kamplar.size() == 3, "Yeni kampanya")
	for kamp in kamplar:
		K.ordular.erase(kamp)
	K.yerlesimler = eski.duplicate(true)
	denetle(K.kaydet() and K.yukle(), "Eski kayıt")
	denetle(K.yerlesimler.size() == n and K.yerlesimler.slice(0, n - 3) == eski, "Eski yerler korundu")
	var ekran := HaritaArayuz.new()
	add_child(ekran)
	ekran.set_process(false)
	var harita := HaritaSahne.new()
	harita.K = K
	for v in K.SINIR_KOYLERI:
		var y := K.yerlesim_bul(v[0])
		var kamp: Dictionary = K.ordular.filter(func(o): return o.get("kamp_koyu") == y.ad)[0]
		var merkez := K.yerlesim_bul(K.YER_ADLARI[v[1]][0])
		denetle(not K.yol_bul(merkez.konum, y.konum).is_empty() and not K.yol_bul(y.konum, kamp.konum).is_empty(), "Ulaşım")
		denetle(K.toplam(y.gonullu) == 7 and K.dusman_mi(K.oyuncu(), kamp), "Gönüllüler ve düşman kampı")
		K.oyuncu().konum = kamp.konum
		denetle(K.kesfet(y).is_empty(), "Uzaktan keşif yok")
		K.oyuncu().konum = y.konum + Vector2(0, 4)
		K.moral = 99.0
		var para := K.altin
		var olay := K.KesifOlayi.sec(K.gun(), K.yerlesimler.find(y))
		denetle(K.kesfet(y.duplicate(true)).is_empty(), "Kopya yer ödül vermez")
		ekran.yerlesim_ac(y)
		denetle(K.altin == para + olay.altin and K.moral == minf(100, 99 + olay.moral) and K.gunluk[0].contains(olay.metin), "Ödül ve moral sınırı")
		denetle(y.get("kesif_gunu") == K.gun() and K.kesfet(y).is_empty(), "Tek seferlik keşif")
		var sabit: Vector2 = kamp.konum
		harita._yz(kamp, 8.0, true)
		harita.ordu_kovala(kamp)
		denetle(kamp.konum == sabit and K.oyuncu().yol[-1] == sabit, "Sabit kampa yürüyüş")
		y.refah = 380.0
		K._refah_gunu()
		denetle(y.refah < 380, "Kamp baskısı")
		var once := K.refah(y)
		K.yenildi(kamp)
		denetle(not y.kamp_var and is_equal_approx(y.refah, once + 50), "Kamp temizlendi")
	denetle(K.kaydet() and K.yukle(), "Yeni kayıt")
	denetle(K.yerlesimler.size() == n and not K.ordular.any(func(o): return o.has("kamp_koyu")), "Kamp yeniden doğmaz")
	denetle(K.yerlesim_bul("Yelkonak").has("kesif_gunu"), "Keşif kalıcı")
	var yer := K.yerlesim_bul("Yelkonak")
	K.oyuncu().konum = yer.konum
	var once := K.altin
	var moral := K.moral
	denetle(K.kesfet(yer).is_empty() and K.altin == once and K.moral == moral, "Yükleme ödülü tekrarlamaz")
	harita.free()
	K.kayit_sil(YUVA)
	print("KEŞİF · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
