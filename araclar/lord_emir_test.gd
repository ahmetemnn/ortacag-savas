extends Node
var K := Kampanya
var sayi := 0
var hata := 0

func kontrol(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	K.yeni_oyun("tuccar", 2, false)
	seed(2600)
	var h := HaritaSahne.new()
	h.K = K
	var kale: Dictionary = K.yerlesimler[0]
	var p: Vector2 = kale.konum
	var o := K.oyuncu()
	o.konum = p
	var d := K._ordu("lord", "Muhafız", 0, p, {"piyade":40})
	var e := K._ordu("haydut", "Yem", -1, p + Vector2(20, 0), {"piyade":5})
	K.ordular.assign([o, d, e])
	d.emir = "takip"
	h._yz_karar(d)
	kontrol(d.durum != "kovala", "Takip emrinde uzak hedef")
	e.konum = p + Vector2(5, 0)
	h._yz_karar(d)
	kontrol(d.durum == "kovala" and d.takip == e.id, "Yakın saldırgana karşılık")
	e.konum = p + Vector2(12, 0)
	d.yol = PackedVector2Array([e.konum])
	h._yz_karar(d)
	kontrol(d.durum == "bekle" and d.yol.is_empty(), "Takip sınırı")
	kale.krallik = 0
	d.emir = "koru:" + kale.ad
	h._yz_karar(d)
	kontrol(d.durum == "kovala", "Devriye menzili")
	kale.krallik = 1
	e.esir = true
	h._yz_karar(d)
	kontrol(d.emir == "serbest" and d.yol.is_empty(), "Toprak kaybı ve esir hedef")
	e.esir = false
	d.durum = "kusat"
	d.hedef_yer = kale.ad
	d.kusat_sure = 22.0
	K.savaslar = [[0,1,1,0,0]]
	h._yz_karar(d)
	kontrol(d.durum == "kusat", "Zayıf hedef kuşatmayı bozamaz")
	d.yol = PackedVector2Array([p])
	K.baris_yap(0,1)
	kontrol(d.durum == "bekle" and d.yol.is_empty() and d.kusat_sure == 0, "Barışta kuşatma tamamen durur")
	e.birlik.piyade = 150
	var yakin := K._ordu("haydut", "Yakın", -1, p - Vector2(4, 0), {"piyade":140})
	K.ordular.append(yakin)
	h._yz_karar(d)
	var yol: PackedVector2Array = d.yol
	K.ordular.assign([o,d,yakin,e])
	h._yz_karar(d)
	kontrol(d.durum == "kac" and not yol.is_empty() and yol == d.yol, "Tehdit seçimi ordu sırasından bağımsız")
	h.free()
	print("LORD · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
