extends Node
## 0.74: dört turnuva çeşidi, eleme, okçuluk puanı, seyirci, sıralama, sezon, şampiyona, kayıt, sahne.
const YUVA := 902074
const T := preload("res://kod/kampanya/turnuva.gd")
var K := Kampanya
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	_yeni()
	_tekler()
	_okculuk()
	_sezon()
	_kayit()
	await _pencere()
	for c in ["duello", "atli", "okculuk"]:
		await _sahne(c)
	K.kayit_sil(YUVA)
	print("TURNUVA · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _yeni() -> void:
	K.yeni_oyun("lord", 0, false)
	seed(74)
	K.altin = 5000

func _sehir() -> Dictionary:
	return K.yerlesimler.filter(func(y): return y.tur == "sehir" and y.krallik == 0)[0]

func _tekler() -> void:
	var y := _sehir()
	denetle(K.turnuva_basla(y, 0, "yok") != "" and K.turnuva_basla(y, 0, "duello", true) != "", "geçersiz çeşit ve davetsiz şampiyona")
	for c in ["duello", "atli"]:
		K.sampiyona = {}
		var p: int = K.altin
		var u: int = K.un
		denetle(K.turnuva_basla(y, 100, c) == "" and K.altin == p - 200, "katılım " + c)
		for tur in 3:
			denetle(K._turnuva_gecerli() and K.turnuva.takimlar.size() == 2 and K.turnuva.kalan.size() == [8, 4, 2][tur], "%s tur %d" % [c, tur])
			var k: Dictionary = K.turnuva_kurulumu()
			denetle(k.t_gecen == 1 and k.t_son == (tur == 2) and k.t_cesit == c and k.t_takimlar.size() == 2, "kurulum %s %d" % [c, tur])
			if c == "atli":
				denetle(k.t_set == "mizrak", "atlıda mızrak")
			var r: String = K.turnuva_sonucu(true, [0], 50)
			denetle((r == "") == (tur < 2), "sonuç metni %d" % tur)
		denetle(K.turnuva.is_empty() and K.altin == p - 200 + K.turnuva_odulu(c) + int(K.turnuva_odulu(c) * 0.2) + 400 and K.un == u + 19, "ödül %s (%d)" % [c, K.altin - p])
		denetle(T.durum().puan.Sen == 10 and T.durum().puan.size() == 4, "puan dağılımı")
	# Yenilgi
	K.sampiyona = {}
	K.turnuva_basla(y, 0, "duello")
	K.turnuva_sonucu(true, [0], 0)
	K.turnuva_sonucu(false, [1], 90)
	denetle(K.turnuva.is_empty() and T.durum().puan.Sen == 3, "yarı finalde elenen üç puan alır")
	K.sampiyona = {}
	K.turnuva_basla(y, 0, "duello")
	var em: String = K.turnuva_sonucu(false, [1], 0)
	denetle(not T.durum().puan.has("Sen") and "yenildin" in em and not "takım" in em, "ilk turda elenen puan almaz")
	for tur in 4:
		K.sampiyona = {}
		K.turnuva_basla(y, 0)
		for i in tur:
			K.turnuva_sonucu(true, [0, 1])
		K.turnuva_sonucu(false, [1])
		denetle(int(T.durum().puan.get("Sen", 0)) == [0, 0, 3, 6][tur], "meydanda elenme puanı %d" % tur)
	# Eski biçimli (çeşitsiz) süren turnuva
	K.turnuva_basla(y, 0)
	K.turnuva.erase("cesit")
	denetle(K._turnuva_gecerli() and K.turnuva_kurulumu().t_gecen == 2, "eski turnuva kaydı")
	K.turnuva = {}

func _okculuk() -> void:
	var y := _sehir()
	for x in [[0, 7], [200, 0]]:
		K.sampiyona = {}
		denetle(K.turnuva_basla(y, 0, "okculuk") == "" and K._turnuva_gecerli(), "okçuluk")
		var k: Dictionary = K.turnuva_kurulumu()
		denetle(not k.has("t_takimlar") and k.t_son and k.dusman.piyade == 0, "okçuluk kurulumu")
		var l: Array = T.ok_siralamasi(K.turnuva, x[0])
		denetle(l.size() == 8 and l == T.ok_siralamasi(K.turnuva, x[0]) and l.find_custom(func(z): return z[0] == "Sen") == x[1], "sıralama sabit %d" % x[0])
		denetle(l.filter(func(z): return z[0] != "Sen").all(func(z): return z[1] > 15 and z[1] < 100), "rakip puanları %s" % [l])
		var p: int = K.altin
		var r: String = K.turnuva_sonucu(x[1] == 0, [], 30, x[0])
		denetle(r != "" and K.turnuva.is_empty() and (K.altin > p) == (x[1] == 0), "okçuluk sonucu %d" % x[0])
	denetle(Savas.halka_puani(0.1, 1.0) == 10 and Savas.halka_puani(0.4, 1.0) == 7 and Savas.halka_puani(0.1, 2.0) == 20 and Savas.halka_puani(0.7, 1.5) == 6 and Savas.halka_puani(1.0, 2.0) == 0, "halkalar")

	K.turnuva_basla(y, 300, "okculuk")
	denetle("Bahsini (300 altın) kaybettin" in K.turnuva_sonucu(false, [], 0, 0), "kaybedilen bahis yazılır")

func _sezon() -> void:
	_yeni()
	denetle(T.siralama().size() == K.TURNUVA_ADLARI.size() + 1, "sıralama")
	T.baskalari()
	denetle(T.durum().puan.values().reduce(func(a, b): return a + b, 0) == 22, "başka turnuvanın puanı")
	# Puansız oyuncu çağrılmaz
	K.saat += 24.0 * T.SEZON
	T.gunluk()
	denetle(T.durum().davet.is_empty() and T.durum().unvan.size() == 1 and T.durum().puan.is_empty(), "sezon oyuncusuz biter")
	# İlk sekizdeki oyuncu çağrılır
	T.puan_ver("Sen", 30)
	K.saat += 24.0 * T.SEZON
	T.gunluk()
	var d: Dictionary = T.durum().davet
	denetle(not d.is_empty() and T.davet_ozeti() != "", "şampiyona daveti")
	var y: Dictionary = K.yerlesim_bul(d.yer)
	denetle(K.turnuva_var_mi(y) and T.davetli(y), "davet şehirde görünür")
	var p: int = K.altin
	var u: int = K.un
	denetle(K.turnuva_basla(y, 0, "duello", true) == "" and T.durum().davet.is_empty(), "şampiyonaya katılım")
	for tur in 3:
		K.turnuva_sonucu(true, [0], 0)
	denetle(K.altin == p - 100 + T.SAMPIYON_ODULU and K.un == u + 44 and T.durum().unvan[-1][0] == "Sen" and T.durum().puan.is_empty(), "büyük şampiyon")
	T.devral("Eski Reis")
	denetle(T.durum().unvan[-1][0] == "Eski Reis", "unvan eski reiste kalır")
	# Davete gitmeyen
	T.puan_ver("Sen", 30)
	K.saat += 24.0 * (T.SEZON + 1)
	T.gunluk()
	K.saat += 24.0 * (T.DAVET_SURE + 1)
	T.gunluk()
	denetle(T.durum().davet.is_empty() and T.durum().unvan[-1][0] != "Sen", "kaçırılan davet")
	# Uzun koşu
	for g in 400:
		K.saat += 24.0
		K._turnuva_gunu()
	denetle(T.durum().unvan.size() >= 5 and T.durum().unvan.size() <= 10, "yıllar geçer (%d)" % T.durum().unvan.size())

func _kayit() -> void:
	T.puan_ver("Sen", 5)
	T.durum().davet = {"yer": _sehir().ad, "bitis": K.gun() + 3}
	var once: Dictionary = K.sampiyona.duplicate(true)
	K.turnuva_basla(_sehir(), 0, "okculuk")
	var t: Dictionary = K.turnuva.duplicate(true)
	denetle(K.kaydet() and K.yukle() and K.sampiyona == once and K.turnuva == t, "kayıt birebir")
	K.turnuva = {}
	K.bekleyen_savas = {}
	for bozuk in [null, 5, {"puan": {"A": NAN, 3: 4}, "bitis": INF, "davet": {"yer": 5}, "unvan": [1, ["x"]]}]:
		var z := T.dogrula(bozuk)
		denetle(z.is_empty() or (z.davet.is_empty() and z.unvan.is_empty() and z.puan == {"A": 0}), "bozuk %s" % [bozuk])

func _pencere() -> void:
	_yeni()
	var ui := HaritaArayuz.new()
	add_child(ui)
	ui.set_process(false)
	var y := _sehir()
	for i in 12:
		K.turnuvalar[y.ad] = K.gun() + i
		ui._turnuva_penceresi(y)
		denetle(ui._pencere.find_children("*", "Button", true, false).any(func(b): return b.text == "Katıl" and not b.disabled), "pencere " + T.cesit(y))
		await get_tree().process_frame
	T.durum().davet = {"yer": y.ad, "bitis": K.gun() + 3}
	ui._turnuva_penceresi(y)
	denetle(ui._pencere.find_children("*", "Button", true, false).filter(func(b): return b.text == "Katıl").size() == 2, "şampiyona ve şehir turnuvası birlikte")
	K.turnuvalar.erase(y.ad)
	denetle(T.bitis(y) == K.gun() + 3, "davetin son günü")
	ui.yerlesim_ac(y)
	denetle(ui._pencere != null and is_instance_valid(ui._pencere) and ui._pencere.find_children("*", "Label", true, false).any(func(l): return "turnuva var" in l.text), "yalnız davetli şehrin penceresi açılır")
	ui._siralama_penceresi(func(): pass)
	denetle(ui._pencere.find_children("*", "Label", true, false).any(func(l): return "(sen)" in l.text), "sıralama penceresi")
	ui.free()

func _sahne(c: String) -> void:
	_yeni()
	K.turnuva_basla(_sehir(), 0, c)
	K.bekleyen_savas = {"turnuva": true, "kurulum": K.turnuva_kurulumu()}
	K.aktif = true
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	var em: String = Ayarlar.menzilli_silah
	Ayarlar.menzilli_silah = "cirit"
	add_child(sahne)
	denetle(Ayarlar.menzilli_silah == "cirit" and (c != "okculuk" or "yay" in Savas.ornek.oyuncu.menzil_turu), "yarış yayı " + c)
	Ayarlar.menzilli_silah = em
	await get_tree().physics_frame
	var s := Savas.ornek
	denetle(s != null and Dunya.arena and Dunya.arena_r == (12.5 if c == "duello" else 21.0), "arena boyu " + c)
	s.evre = Savas.Evre.SAVAS
	s.evre_suresi = 0.0
	if c == "okculuk":
		denetle(s.ok_hedefleri.size() == 3 and s.oyuncu.yay_elde and s.oyuncu.ok_sayisi == 10, "hedefler kuruldu")
		# Gerçek ok fiziğiyle ilk hedefe atış
		var h: Node3D = s.ok_hedefleri[0][0]
		var cikis := h.global_position + Vector3(0, 0.05, 6.0)
		Ok.at(s.oyuncu.get_parent(), cikis, Vector3(0, 0.6, -45.0), s.oyuncu.savasci, 10.0, s.oyuncu.menzil_turu)
		for i in 40:
			await get_tree().physics_frame
		denetle(s.ok_puani >= 4 and s.seyirci > 0.0, "ok hedefe değdi (%d)" % s.ok_puani)
		var sapli: Array = h.get_children().filter(func(x): return x is Ok)
		denetle(sapli.size() == 1, "ok tahtaya saplı kalır")
		# Çizgi geçilemez, yerdeki ok geri alınmaz
		s.oyuncu.global_position = h.global_position
		s.oyuncu.ok_sayisi = 5
		Ok.at(s.oyuncu.get_parent(), Dunya.ARENA_MERKEZ + Vector3(0, 1.0, Dunya.arena_r - 4.0), Vector3(0, -20.0, 0), s.oyuncu.savasci, 10.0, s.oyuncu.menzil_turu)
		for i in 60:
			await get_tree().physics_frame
		denetle(s.oyuncu.global_position.z >= Dunya.ARENA_MERKEZ.z + Dunya.arena_r - 4.3, "atış çizgisi geçilmez")
		denetle(get_tree().get_nodes_in_group(&"yerdeki_ok").size() == 1 and s.oyuncu.ok_sayisi == 5, "yerdeki ok toplanmaz")
		s.oyuncu.ok_sayisi = 0
		for i in 300:
			await get_tree().physics_frame
			if s.bitti():
				break
		denetle(s.bitti(), "oklar bitince yarış biter")
		denetle(K.turnuva.is_empty() and K.bekleyen_savas.is_empty() and s.turnuva_metni != "" and s.ok_sonucu.size() == 8 and s.ok_sirasi() >= 0, "sonuç düğme beklemeden işlenir")
	else:
		var rakip: Savasci = Savasci.hepsi.filter(func(x): return x.takim == 1)[0]
		denetle(Savasci.hepsi.size() == 2, "iki savaşçı (%d)" % Savasci.hepsi.size())
		if c == "atli":
			denetle(s.oyuncu.atta and rakip.binek_canli() and s.oyuncu.ucuncu_sahis, "ikisi de at üstünde")
		var uzak := 0.0
		var ilk: float = s.oyuncu.savasci.can
		for i in 1000:
			await get_tree().physics_frame
			if s.bitti():
				break
			if is_instance_valid(rakip) and rakip.canli():
				var f: Vector3 = rakip.govde.global_position - Dunya.ARENA_MERKEZ
				uzak = maxf(uzak, Vector2(f.x, f.z).length())
		denetle(uzak < Dunya.arena_r + 0.6, "rakip arenada kalır %s (%.1f)" % [c, uzak])
		denetle(s.bitti() or s.oyuncu.savasci.can < ilk, "rakip saldırır " + c)
		if not s.bitti():
			rakip.darbe_al(s.oyuncu.savasci, 5000.0, 0.0)
			for i in 30:
				await get_tree().physics_frame
			denetle(s.bitti() and s.kazandi, "rakip düşünce kazanılır " + c)
			denetle(int(K.turnuva.tur) == 1 and s.turnuva_metni == "" and int(K.bekleyen_savas.kurulum.t_takimlar.size()) == 2, "tur ilerledi ve kaydedildi " + c)
	sahne.free()
	K.turnuva = {}
	K.bekleyen_savas = {}
	Dunya.arena = false
	Dunya.arena_r = Dunya.ARENA_R
	await get_tree().process_frame
