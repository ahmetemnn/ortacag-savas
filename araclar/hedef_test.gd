extends Node
## Godot 4.8, başsız. Sadece tehdit taramasını ölçer, tam kareyi ölçmez.
var hata := 0

func kontrol(ok: bool, ad: String) -> void:
	if not ok:
		printerr("BAŞARISIZ · ", ad)
		hata += 1

func ekle(t: int, z: float) -> Savasci:
	var g := CharacterBody3D.new()
	add_child(g)
	g.position.z = z
	var s := Savasci.new()
	s.takim = t
	g.add_child(s)
	s.set_process(false)
	return s

func _ready() -> void:
	var a := ekle(0, 0)
	for i in range(1, 200):
		ekle(i % 2, float(i))
	var b := Savasci.hepsi[1]
	b.durum = Savasci.Durum.KALDIR
	kontrol(a.tehdit_bul(5) == b, "Yakındaki düşman")
	var olcumler := []
	for tur in 6:
		var bas := Time.get_ticks_usec()
		for i in 5000:
			a.tehdit_bul(5)
		if tur > 0:
			olcumler.append(Time.get_ticks_usec() - bas)
	olcumler.sort()
	print("200 savaşçı, 5000 tarama medyanı (µs) ", olcumler[2])
	b.takim = 0
	kontrol(a.tehdit_bul(5) == null, "Takım değişimi")
	b.takim = 2
	kontrol(a.tehdit_bul(5) == b, "Üçüncü takım")
	b.durum = Savasci.Durum.OLU
	kontrol(a.tehdit_bul(5) == null, "Ölü hedef")
	b.dirilt(20)
	b.durum = Savasci.Durum.KALDIR
	kontrol(a.tehdit_bul(5) == b, "Dirilen hedef")
	b.sessiz_cik()
	b.durum = Savasci.Durum.KALDIR
	kontrol(a.tehdit_bul(5) == null, "Binici dönüşümü")
	var c := ekle(1, 3)
	c.durum = Savasci.Durum.KALDIR
	kontrol(a.tehdit_bul(5) == c, "Yeni savaşçı")
	c.govde.free()
	kontrol(a.tehdit_bul(5) == null, "Sahneden ayrılma")
	print("HEDEF · ", hata, " hata")
	get_tree().quit(1 if hata else 0)
