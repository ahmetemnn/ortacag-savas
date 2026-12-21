extends Node

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	var ana := preload("res://sahneler/ana.tscn").instantiate()
	add_child(ana)
	var s := Savas.ornek
	var p: Birlik = s.muttefik_birlikleri.filter(func(b): return b.tur == "piyade")[0]
	var o: Birlik = s.muttefik_birlikleri.filter(func(b): return b.tur == "okcu")[0]
	var aralik := p.aralik
	s.grup_sec(1)
	for d in [Birlik.Duzen.KALKAN_DUVARI, Birlik.Duzen.DAGINIK, Birlik.Duzen.KADEMELI]:
		s.duzen_degistir()
		denetle(s.grup_duzeni(1) == d and o.duzen == Birlik.Duzen.SAF, "Seçili piyade düzeni")
	denetle(Birlik.duzen_adi(p.duzen) == "Kademeli", "Düzen etiketi")
	p.yon = PI / 2
	var arka := ceili(p.uyeler.size() * 0.5)
	var fark := p.yuva_konumu(arka) - p.yuva_konumu(0)
	denetle(is_equal_approx(fark.dot(-p.ileri()), p.sira_araligi), "Dönen ikinci sıra")
	denetle(is_equal_approx(fark.dot(p.ileri().cross(Vector3.UP)), p.aralik * 0.5), "Yarım aralık")
	p.uyeler[0].savasci.moral_degis(-100.0)
	denetle(p.uyeler[1].yuva == 0, "Kaçanın yeri dolduruldu")
	var iz := []
	for a in p.uyeler:
		if a.savasci.kaciyor:
			continue
		var nokta := p.yuva_konumu(a.yuva)
		denetle(nokta.is_finite() and not iz.has(nokta), "Tekil konum")
		iz.append(nokta)
	s.duzen_degistir()
	denetle(Birlik.duzen_adi(p.duzen) == "Kama" and p.yuva_konumu(0) == p.merkez, "Kama ucu")
	denetle(p.yuva_konumu(2).is_equal_approx(p.merkez - p.ileri() * p.sira_araligi), "Kamanın dönen ekseni")
	for d in range(Birlik.Duzen.CEMBER, Birlik.Duzen.size()):
		s.duzen_degistir()
		denetle(p.duzen == d and not Birlik.duzen_adi(d).is_empty(), "Yeni düzen geçişi")
	s.duzen_degistir()
	denetle(p.duzen == Birlik.Duzen.SAF and is_equal_approx(p.aralik, aralik), "Saf geri geldi")
	s.grup_sec(2)
	s.duzen_degistir()
	denetle(o.duzen == Birlik.Duzen.DAGINIK, "Okçu kalkan duvarını atlar")
	s.duzen_degistir()
	denetle(o.duzen == Birlik.Duzen.KADEMELI, "Okçu kademeli")
	s.grup_sec(0)
	for i in 3:
		s.duzen_degistir()
	denetle(p.duzen == Birlik.Duzen.KADEMELI and o.duzen == p.duzen, "Ortak düzen")
	s.grup_sec(3)
	s.duzen_degistir()
	denetle(p.duzen == Birlik.Duzen.KADEMELI and s.grup_duzeni(3) == -1, "Süvariye saf emri verilmez")
	for a in p.uyeler:
		a.savasci.kaciyor = true
	s.grup_sec(0)
	denetle(s.grup_duzeni(0) == o.duzen, "Piyade dağılınca okçu göstergesi")
	s.duzen_degistir()
	denetle(o.duzen == Birlik.Duzen.KAMA, "Okçu kama")
	for i in 8:
		s.duzen_degistir()
	denetle(o.duzen == Birlik.Duzen.DAGINIK and p.duzen == Birlik.Duzen.KADEMELI, "Dağılan grup emri engellemez")
	var kalabalik := Birlik.new()
	add_child(kalabalik)
	kalabalik.duzen_ver(Birlik.Duzen.KADEMELI)
	for i in 200:
		var a := Asker.new()
		a.savasci = Savasci.new()
		a.add_child(a.savasci)
		kalabalik.uyeler.append(a)
		kalabalik.add_child(a)
	for n in [200, 150, 100, 33, 17, 5, 2, 1]:
		for i in 200:
			kalabalik.uyeler[i].savasci.kaciyor = i >= n
		kalabalik.duzen_ver(Birlik.Duzen.KADEMELI)
		var noktalar := {}
		for i in n:
			var x := kalabalik.yuva_konumu(i)
			denetle(not noktalar.has(x) and absf(x.x) < 8.0 * kalabalik.aralik, "Genişlik sınırı ve tekil yuvalar")
			noktalar[x] = true
		kalabalik.duzen_ver(Birlik.Duzen.KAMA)
		noktalar.clear()
		for i in n:
			var x := kalabalik.yuva_konumu(i)
			denetle(x.is_finite() and not noktalar.has(x), "Tekil kama yuvası")
			noktalar[x] = true
		for d in range(Birlik.Duzen.CEMBER, Birlik.Duzen.size()):
			kalabalik.duzen_ver(d)
			kalabalik.yon = PI / 3
			noktalar.clear()
			for i in n:
				var x := kalabalik.yuva_konumu(i)
				denetle(x.is_finite() and not noktalar.has(x), "Yeni düzen tekil yuva")
				noktalar[x] = true
		kalabalik.yon = 0.0
	denetle(Birlik.Duzen.size() == 12, "On iki düzen")
	kalabalik.sur_hatti = true
	for d in range(Birlik.Duzen.size()):
		kalabalik.duzen_ver(d)
		denetle(kalabalik.yuva_konumu(1).x == Birlik.sur_x(1), "Sur yuvası değişmez")
	kalabalik.free()
	print("DÜZEN · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
