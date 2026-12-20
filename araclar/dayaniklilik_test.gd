extends Node
## godot --headless --fixed-fps 30 araclar/dayaniklilik_test.tscn -- --uzun
## Gerçek hızlı savaşta 10 yeniden kurulum. Uzun kipte en az 30 dakika
## simülasyon süresi. Savaş erken biterse yenisi başlar. Cihaz testi değildir.
const Olcum := preload("res://araclar/performans_test.gd")
var hata := 0

func denetle(ok: bool, mesaj: String) -> void:
	if not ok:
		printerr("BAŞARISIZ · ", mesaj)
		hata += 1

func _ready() -> void:
	var uzun := OS.get_cmdline_user_args().has("--uzun")
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	var sahne := preload("res://sahneler/ana.tscn").instantiate()
	add_child(sahne)
	await get_tree().process_frame
	var s := Savas.ornek
	var olcum := Olcum.new()
	var n := 12 if uzun else 32
	olcum._sayilari_kur(s, n)
	olcum.free()
	Ayarlar.asker_sayisi = 1.0
	var tur := 0
	var sure := 0.0
	var biten := 0
	var ilk := 0
	var son := 0
	var en_uzun := 0
	var boslar: Array[int] = []
	var onceki := s._kok.get_instance_id()
	while tur < 10 or (uzun and sure < 1800.0):
		tur += 1
		seed(39000 + tur)
		s.kurulum = {}
		var bas := Time.get_ticks_usec()
		s.baslat()
		var kurulum := Time.get_ticks_usec() - bas
		en_uzun = maxi(en_uzun, kurulum)
		s.mevzi_onayla()
		for i in 450:
			await get_tree().process_frame
			if s.savasiyor():
				break
		denetle(s.savasiyor(), "Geri sayım sona ermedi")
		denetle(not is_instance_id_valid(onceki), "Eski ordu kökü kaldı")
		for id in boslar:
			denetle(not is_instance_id_valid(id), "Önceki ordudan boş ok kaldı")
		boslar.clear()
		denetle(Savasci.hepsi.size() == n, "Savaşçı sayısı %d / %d" % [Savasci.hepsi.size(), n])
		if hata > 0:
			break
		onceki = s._kok.get_instance_id()
		s.grup_sec(0)
		s.emir_ver(Birlik.Emir.SALDIR)
		var gecen := 0.0
		while not s.bitti() and gecen < (120.0 if uzun else 16.0):
			await get_tree().process_frame
			gecen += get_process_delta_time()
		sure += gecen
		if s.bitti():
			biten += 1
		if s._kok.has_meta(Ok._HAVUZ_META):
			for o in s._kok.get_meta(Ok._HAVUZ_META).bos:
				boslar.append(o.get_instance_id())
		denetle(boslar.size() <= Ok.HAVUZ_SINIRI, "Havuz sınırı")
		son = OS.get_static_memory_usage()
		if tur == 1:
			ilk = son
		print("TUR %d süre=%.1f kurulum_us=%d bellek=%d boş_ok=%d sonuç=%s" % [tur, sure, kurulum, son, boslar.size(), s.bitti()])
		if hata > 0 or tur >= 300:
			break
	sahne.free()
	await get_tree().process_frame
	denetle(not is_instance_id_valid(onceki) and Savasci.hepsi.is_empty(), "Son ordu temizliği")
	for id in boslar:
		denetle(not is_instance_id_valid(id), "Son havuz temizliği")
	denetle(tur >= 10 and (not uzun or sure >= 1800.0), "Yetersiz süre veya tur")
	print("DAYANIKLILIK tur=%d tamamlanan=%d saniye=%.1f ilk=%d son=%d en_uzun_kurulum_us=%d hata=%d" % [tur, biten, sure, ilk, son, en_uzun, hata])
	get_tree().quit(1 if hata else 0)
