extends Node
const T := preload("res://kod/oyun/temas_sesi.gd")
var n := 0
var hata := 0
func d(ok: bool, ad: String) -> void:
	n += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)
func _ready() -> void:
	var hashler := {}
	for m in T.MALZEMELER:
		for v in 2:
			var a := T.uret(m, v)
			d(a.mix_rate == 16000 and a.format == AudioStreamWAV.FORMAT_16_BITS and not a.stereo, m)
			d(a.get_length() >= 0.13 and a.get_length() <= 0.32, "süre")
			d(a.data.decode_s16(0) == 0 and a.data.decode_s16(a.data.size() - 2) == 0, "uç")
			d(a.data == T.uret(m, v).data, "deterministik")
			var tepe := 0
			for i in range(0, a.data.size(), 2):
				tepe = maxi(tepe, absi(a.data.decode_s16(i)))
			d(tepe > 2000 and tepe < 32000, "genlik")
			var h := hash(a.data)
			d(not hashler.has(h), "ayrı örnek")
			hashler[h] = true
		d(Ses._akislar["temas_" + m].size() == 2, "havuz kaynağı")
	d(T.uret("?", 0) == null and T.efekt("?", "ok_yer") == "ok_yer", "fallback")
	var eski := Kampanya.kusanilan.duplicate(true)
	Kampanya.kusanilan = {"govde": "zincir_gomlek", "bas": "kece_baslik", "eldiven": "levha_eldiven", "bacak": "deri_cizme"}
	var g := Kampanya.oyuncu_gelisimi()
	Kampanya.kusanilan = eski
	d(g.zirh_malzeme == {"govde":"zincir", "bas":"deri", "eldiven":"levha", "bacak":"deri"}, "gerçek eşya")
	var s := Savasci.new()
	s.zirh_malzeme = g.zirh_malzeme
	d(s.bolge_sesi(Savasci.Bolge.GOVDE) == "temas_zincir", "gövde")
	d(s.bolge_sesi(Savasci.Bolge.KOL) == "temas_levha", "kol")
	s.zirh_malzeme.clear()
	d(s.bolge_sesi(Savasci.Bolge.BAS, "ok_beden") == "ok_beden", "çıplak")
	s.free()
	print("TEMAS SESİ · %d denetim · %d hata" % [n, hata])
	get_tree().quit(1 if hata else 0)
