extends Node
## 0.79: takviye havuzu, dalgalar, birliğe katılma, kayıp oranı, bozgun, ceset sınırı, koç ekibi, özel savaş boyları.
var sayac := 0
var hata := 0
var sahne: Node

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	Kampanya.aktif = false
	seed(79)
	var eski: float = Ayarlar.asker_sayisi
	Ayarlar.asker_sayisi = 1.0
	_hesap()
	await _dalgalar()
	await _kusatma()
	await _uctan_uca()
	Ayarlar.asker_sayisi = eski
	print("TAKVİYE · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _hesap() -> void:
	denetle(Savas.yedek_orani(40, 40) == 0.0 and Savas.yedek_orani(0, 0) == 0.0, "küçük savaşta yedek yok")
	denetle(is_equal_approx(Savas.yedek_orani(100, 45), 0.5) and is_equal_approx(Savas.yedek_orani(1000, 45), 2.0) and is_equal_approx(Savas.yedek_orani(50, 45), 50.0 / 45.0 - 1.0), "yedek oranı")
	var M := preload("res://kod/arayuz/ana_menu.gd")
	var n := 6
	var son := 0
	for i in 60:
		son = n
		n = M.ozel_adim(n, true)
	denetle(n == 500 and son == 500, "özel savaş 500'e çıkar")
	for i in 60:
		n = M.ozel_adim(n, false)
	denetle(n == 6, "altıya iner")

func _ac(m: Dictionary, d: Dictionary, ek := {}) -> Savas:
	if sahne != null:
		sahne.free()
	var k := {"muttefik": m, "dusman": d, "biyom": "ova", "dusman_adi": "Sınama", "d_beceri": 0.5, "m_beceri": 0.5, "m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[1]}
	k.merge(ek, true)
	Kampanya.bekleyen_savas = {"yerlesim": "Sınama", "kurulum": k}
	sahne = preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	var s := Savas.ornek
	if s.mevzi != null:
		s.mevzi_onayla()
	s._process(3.1)
	return s

static func _b(p: int, o := 0, a := 0, ao := 0) -> Dictionary:
	return {"piyade": p, "okcu": o, "suvari": a, "atli_okcu": ao}

func _oldur(takim: int, n: int) -> void:
	for s in Savasci.hepsi:
		s.moral = 1e6  # ölüm haberi kimseyi kaçırmasın
	for s in Savasci.hepsi.duplicate():
		if n <= 0:
			return
		if s.takim == takim and s.savasiyor() and not s.oyuncu_mu:
			s.darbe_al(null, 99999.0)
			n -= 1

## Dalga kararını ve karelere yayılan doğumu tamamlar.
func _tik(s: Savas) -> void:
	s._takviye_tik(0.1)
	while not s._dogacak.is_empty():
		s._takviye_tik(0.0)

func _dalgalar() -> void:
	var s := _ac(_b(10, 4), _b(12))
	denetle(s.havuz_toplam(0) == 0 and s.havuz_toplam(1) == 0, "küçük savaş olduğu gibi")
	s = _ac(_b(300, 100, 80, 20), _b(400, 100))
	await get_tree().physics_frame
	var e0: int = s.muttefik_canli
	var e1: int = s.dusman_canli
	denetle(e0 + e1 <= 50 and s.havuz_toplam(0) > e0 and s.havuz_toplam(1) > e1, "500'e 500: sahada %d, yedekte %d" % [e0 + e1, s.havuz_toplam(0) + s.havuz_toplam(1)])
	denetle(s.uretilen[0] == s.havuz_toplam(0) + e0 - 1, "kayıp tabanı bütün katılanlar (%d)" % s.uretilen[0])
	var h1: int = s.havuz_toplam(1)
	var kisi: int = s.dusman_birlikleri.size()
	_oldur(1, e1 / 2)
	s._say()
	_tik(s)
	denetle(s.havuz_toplam(1) < h1 and s.dusman_canli > e1 - e1 / 2, "dalga gelir (%d)" % s.dusman_canli)
	denetle(s.dusman_birlikleri.size() == kisi, "yeni gelen eski birliğe katılır")
	denetle(s.dusman_birlikleri.all(func(b): return b.uyeler.all(func(u): return is_instance_valid(u) and u.birlik == b)), "üyelik tutarlı")
	var yuvalar := {}
	var cakisan := false
	for u in s.dusman_birlikleri[0].uyeler:
		if u.savasci.savasiyor():
			cakisan = cakisan or yuvalar.has(u.yuva)
			yuvalar[u.yuva] = true
	denetle(not cakisan, "yuvalar çakışmaz")
	var h2: int = s.havuz_toplam(1)
	_oldur(1, 6)
	s._say()
	_tik(s)
	denetle(s.havuz_toplam(1) == h2, "iki dalga arası beklenir")
	s.havuz[1] = {"piyade": 20}
	s._takviye_bekle[1] = 0.0
	_oldur(1, 999)
	s._say()
	var n0 := Savasci.hepsi.size()
	s._takviye_tik(0.1)
	denetle(Savasci.hepsi.size() - n0 <= Savas.KAREDE and s.dusman_canli > 0, "karede en çok %d doğum" % Savas.KAREDE)
	_tik(s)
	s.havuz[1] = {"piyade": 20}
	# Kayıp oranı
	var olu: int = s._olu[1]
	denetle(is_equal_approx(s.kayip_oranlari()[1], float(olu) / s.uretilen[1]) and s.kayip_oranlari()[1] < 0.5, "kayıp oranı %.2f" % s.kayip_oranlari()[1])
	# Sahada kimse kalmasa da yedek varken savaş bitmez
	_oldur(1, 999)
	s._say()
	_tik(s)
	denetle(s.dusman_canli > 0 and not s.bitti(), "yedek varken savaş sürer")
	# Bozgun
	for x in Savasci.hepsi:
		if x.takim == 1 and x.canli():
			x.kaciyor = true
	s.dusman_kacan = 60
	s._takviye_bekle[1] = 0.0
	s._say()
	_tik(s)
	denetle(s.havuz_toplam(1) == 0, "bozgunda yedek dağılır")
	# Ceset sınırı
	for i in 8:
		_oldur(0, 20)
		s._takviye_bekle[0] = 0.0
		s._say()
		_tik(s)
	await get_tree().process_frame
	await get_tree().process_frame
	denetle(Savasci.hepsi.filter(func(x): return not x.canli()).size() <= Savas.CESET_AZAMI + 12, "ceset sınırı (%d)" % Savasci.hepsi.filter(func(x): return not x.canli()).size())

func _kusatma() -> void:
	var s := _ac(_b(160, 40), _b(60, 30), {"kusatma": true, "sur_turu": "kale", "araclar": {"koc": 1, "sur": 1, "mancinik": 1}})
	await get_tree().physics_frame
	denetle(s.havuz_toplam(0) > 0 and s.havuz_toplam(1) > 0, "kuşatmada yedek")
	for x in Savasci.hepsi.duplicate():
		if x.takim == 0 and x.govde.has_meta("koc"):
			x.darbe_al(null, 99999.0)
	_oldur(0, int(s.muttefik_canli * 0.4))
	s._say()
	_tik(s)
	denetle(Savasci.hepsi.filter(func(x): return x.takim == 0 and x.savasiyor() and x.govde.has_meta("koc")).size() == 4, "koç ekibi tamamlanır")
	_oldur(1, int(s.dusman_canli * 0.5))
	s._say()
	var once := Savasci.hepsi.size()
	_tik(s)
	var yeni := Savasci.hepsi.slice(once)
	denetle(not yeni.is_empty() and yeni.all(func(x): return x.takim == 1 and Dunya.taraf(x.govde.global_position) == 2), "garnizon takviyesi şehirden çıkar")

func _uctan_uca() -> void:
	var s := _ac(_b(150, 30, 20), _b(150, 40, 10))
	Engine.time_scale = 6.0
	Engine.physics_ticks_per_second = 180
	Engine.max_physics_steps_per_frame = 30
	for b in s.muttefik_birlikleri + s.dusman_birlikleri:
		b.emir = Birlik.Emir.SALDIR
	var en_cok := 0
	for i in 30 * 300:
		await get_tree().physics_frame
		en_cok = maxi(en_cok, s.muttefik_canli + s.dusman_canli)
		if s.bitti():
			break
	Engine.time_scale = 1.0
	print("TAKVİYE SAHNE bitti %s kazandı %s gelen %s en çok %d oran %s" % [s.bitti(), s.kazandi, s.takviye_sayisi, en_cok, s.kayip_oranlari()])
	denetle(s.bitti() and s.takviye_sayisi[0] + s.takviye_sayisi[1] > 10, "büyük savaş takviyeyle biter")
	denetle(en_cok <= 62, "sahadaki sayı bütçede (%d)" % en_cok)
	denetle(s.kayip_oranlari().all(func(o): return o >= 0.0 and o <= 1.0), "oranlar geçerli")
	sahne.free()
	sahne = null
	Kampanya.bekleyen_savas = {}
	Dunya.kusatma = ""
	Dunya.araclar = {}
	Dunya.ic_duzen = false
	await get_tree().process_frame
