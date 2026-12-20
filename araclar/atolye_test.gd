extends Node
const YUVA := 902134
var K := Kampanya
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	K.yeni_oyun("tuccar", 2, false)
	var y: Dictionary = K.yerlesimler.filter(func(x): return x.tur == "sehir" and x.krallik == 2)[0]
	K.altin = 10000
	K.pazar_hazirla(y)
	denetle(K.atolye_kur(y, "silahci").is_empty(), "Silahçı kur")
	y.stok.demir = 20.0
	y.stok.alet = 0.0
	y.stok.silah = 0.0
	denetle(K._atolye_gunu() == 0 and y.stok.silah == 0 and y.stok.demir == 20, "Aletsiz üretim yok")
	y.stok.alet = 2.5
	var kar := K.atolye_kar(y, "silahci")
	denetle(K._atolye_gunu() == kar and kar > 0 and y.atolye_son == kar, "Kâr önizlemesi")
	denetle(y.stok.demir == 18 and y.stok.alet == 0.5 and y.stok.silah == 2, "Kesirli stok korunur")
	denetle(K._atolye_gunu() == 0 and y.atolye_son == 0, "Gelir sıfırlandı")
	K.atolye_sat(y)
	K.atolye_kur(y, "zirhci")
	y.stok.kumas = 8.0
	y.stok.zirh = 0.0
	K._atolye_gunu()
	denetle(y.stok.zirh == 4 and y.stok.kumas == 4 and y.stok.demir == 14, "Zırh reçetesi")
	var ekran := HaritaArayuz.new()
	add_child(ekran)
	ekran.set_process(false)
	ekran._atolye_penceresi(y)
	K.atolye_sat(y)
	ekran._atolye_penceresi(y)
	denetle(K.atolye_kur(y, "comlekci").is_empty(), "Çömlekçi kur")
	var once := float(y.stok.comlek)
	K._atolye_gunu()
	denetle(is_equal_approx(y.stok.comlek, once + 4.0), "Girdisiz üretim")
	print("ATÖLYE · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
