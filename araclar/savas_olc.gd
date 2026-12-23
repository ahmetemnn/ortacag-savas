extends Node
## 1.1 savaş dengesi ölçüsü: eşit ordular, kahraman kıpırdamaz. Test değildir, sayı verir.
## godot --headless --fixed-fps 30 --path . res://araclar/savas_olc.tscn -- plan=saldir n=16 tur=10 t=0 zorluk=normal komutan=
## plan: saldir ilerle tut duvar bekle_saldir ors_cekic emirsiz
func _emret(s: Savas, plan: String) -> void:
	s.grup_sec(0)
	match plan:
		"saldir": s.emir_ver(Birlik.Emir.SALDIR)
		"ilerle": s.emir_ver(Birlik.Emir.ILERLE)
		"tut", "bekle_saldir", "ors_cekic", "duvar": s.emir_ver(Birlik.Emir.TUT)
	if plan in ["duvar", "ors_cekic"]:
		for b in s.muttefik_birlikleri:
			if b.tur == "piyade":
				b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)

func _yakinlik() -> float:
	var y := INF
	for x in Savasci.hepsi:
		if x.takim == 0 and x.canli():
			for z in Savasci.hepsi:
				if z.takim == 1 and z.canli():
					y = minf(y, x.govde.global_position.distance_to(z.govde.global_position))
	return y

func _ready() -> void:
	var a := {"plan": "saldir", "n": "16", "tur": "10", "t": "0", "zorluk": "normal", "komutan": ""}
	for x in OS.get_cmdline_user_args():
		if "=" in x:
			a[x.get_slice("=", 0)] = x.get_slice("=", 1)
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	Ayarlar.asker_sayisi = 1.33
	Ayarlar.zorluk = a.zorluk
	AnaSahne.mod = ""
	add_child(load("res://sahneler/ana.tscn").instantiate())
	await get_tree().process_frame
	var s := Savas.ornek
	var n := int(a.n)
	var kazan := 0
	var sure := 0.0
	var bk := 0.0
	var dk := 0.0
	for t in int(a.tur):
		seed(5000 + int(a.t) + t)
		var o := {"piyade": n / 2, "okcu": n / 4, "suvari": n / 4}
		s.kurulum = {"ozel": true, "muttefik": o, "dusman": o.duplicate(), "m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[0], "m_beceri": 0.5, "d_beceri": 0.5}
		if a.komutan != "":
			s.kurulum["d_komutan"] = a.komutan
		s.baslat()
		if s.mevzi != null:
			s.mevzi_onayla()
		while not s.savasiyor():
			await get_tree().process_frame
		_emret(s, a.plan)
		var g := 0.0
		var temas := false
		while not s.bitti() and g < 300.0:
			await get_tree().process_frame
			g += get_process_delta_time()
			if not temas and a.plan in ["bekle_saldir", "ors_cekic"] and _yakinlik() < 7.0:
				temas = true
				if a.plan == "ors_cekic":
					s.grup_sec(3)
				s.emir_ver(Birlik.Emir.SALDIR)
		var k := s.kayip_oranlari()
		kazan += int(s.kazandi)
		sure += g
		bk += k[0]
		dk += k[1]
	var c := float(a.tur)
	print("OLCUM plan=%s n=%d zorluk=%s komutan=%s galibiyet=%d/%d sure=%.0f kayip=%%%.0f/%%%.0f" % [a.plan, n, a.zorluk, a.komutan, kazan, int(c), sure / c, 100 * bk / c, 100 * dk / c])
	get_tree().quit()
