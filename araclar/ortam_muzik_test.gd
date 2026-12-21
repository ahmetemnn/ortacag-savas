extends Node
## godot --headless res://araclar/ortam_muzik_test.tscn
## Ortam/müzik üreticisi: türler, WAV biçimi, süre, döngü sınırı, genlik, değişkenlik,
## belirlenimcilik, bilinmeyen tür, global RNG'nin korunması ve üretim maliyeti.
const OM := preload("res://kod/oyun/ortam_muzik.gd")
const BUTCE_MS := 8000 ## başsız, yavaş CI için gevşek üst sınır; ölçüm cihaz kanıtı değildir
var sayac := 0
var hata := 0

func denetle(kosul: bool, notu: String) -> void:
	sayac += 1
	if not kosul:
		hata += 1
		printerr("BAŞARISIZ · ", notu)

func _ready() -> void:
	print("Godot ", Engine.get_version_info().get("string", "?"))
	var tum := {}
	for t in OM.TURLER_ORTAM:
		var bas := Time.get_ticks_msec()
		tum["o_" + t] = _akis(OM.ortam(t), "ortam " + t, bas)
	for t in OM.TURLER_MUZIK:
		var bas := Time.get_ticks_msec()
		tum["m_" + t] = _akis(OM.muzik(t), "müzik " + t, bas)
	_bilinmeyen()
	_ayirt(tum)
	_belirlenimci()
	_global_rng()
	print("ORTAM_MUZIK · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)

func _ornek(w: AudioStreamWAV) -> PackedFloat32Array:
	var n := w.data.size() / 2
	var x := PackedFloat32Array()
	x.resize(n)
	for i in n:
		x[i] = w.data.decode_s16(i * 2) / 32768.0
	return x

func _akis(w: AudioStreamWAV, ad: String, bas: int) -> PackedFloat32Array:
	denetle(w != null, ad + " üretildi")
	if w == null:
		return PackedFloat32Array()
	denetle(w.format == AudioStreamWAV.FORMAT_16_BITS, ad + " 16 bit")
	denetle(not w.stereo, ad + " mono")
	denetle(w.mix_rate >= 16000 and w.mix_rate <= 22050, ad + " örnekleme hızı")
	var n := w.data.size() / 2
	denetle(w.data.size() % 2 == 0, ad + " çift bayt")
	var sure := float(n) / w.mix_rate
	denetle(sure >= 4.0 and sure <= 12.0, "%s süre %.2f sn" % [ad, sure])
	denetle(w.data.size() <= 12 * 22050 * 2, ad + " bellek sınırı")
	denetle(w.loop_mode == AudioStreamWAV.LOOP_FORWARD and w.loop_begin == 0 and w.loop_end == n, ad + " döngü işaretleri")
	var x := _ornek(w)
	var tepe := 0.0
	var kare := 0.0
	var adim := 0.0
	var ort := 0.0
	for i in n:
		tepe = maxf(tepe, absf(x[i]))
		kare += x[i] * x[i]
		ort += x[i]
		if i > 0:
			adim += absf(x[i] - x[i - 1])
	var rms := sqrt(kare / n)
	denetle(tepe <= 0.9 and tepe >= 0.3, "%s tepe %.3f" % [ad, tepe])
	denetle(rms >= 0.02, "%s rms %.4f" % [ad, rms])
	denetle(absf(ort / n) < 0.05, ad + " DC kayması")
	# Döngü sınırı: sondan başa geçen adım, ortalama adımın birkaç katını aşmamalı.
	var sinir := absf(x[0] - x[n - 1])
	var ort_adim := adim / (n - 1)
	denetle(sinir <= 1.0 / 32768.0, "%s döngü klik %.4f ort %.4f" % [ad, sinir, ort_adim])
	# Değişkenlik: 0,5 sn pencerelerde RMS tümüyle sabit olmamalı.
	var pen := int(w.mix_rate * 0.5)
	var mn := 9.0
	var mx := 0.0
	for p in n / pen:
		var s := 0.0
		for i in pen:
			s += x[p * pen + i] * x[p * pen + i]
		var v := sqrt(s / pen)
		mn = minf(mn, v)
		mx = maxf(mx, v)
	denetle(mx > mn * 1.04, "%s zarf değişkenliği %.4f..%.4f" % [ad, mn, mx])
	var ms := Time.get_ticks_msec() - bas
	denetle(ms < BUTCE_MS, "%s üretim %d ms" % [ad, ms])
	print("  %-14s %.1f sn  tepe %.2f  rms %.3f  klik %.4f  %d ms" % [ad, sure, tepe, rms, sinir, ms])
	return x

func _bilinmeyen() -> void:
	for t in ["", "bilinmez", "SEHIR", "sakin ", "kamp\n"]:
		denetle(OM.ortam(t) == null or t in OM.TURLER_ORTAM, "ortam bilinmeyen '%s'" % t)
		denetle(OM.muzik(t) == null or t in OM.TURLER_MUZIK, "müzik bilinmeyen '%s'" % t)
	denetle(OM.ortam("sehir") != null and OM.muzik("sehir") == null, "ortam türü müzikte null")
	denetle(OM.muzik("sakin") != null and OM.ortam("sakin") == null, "müzik türü ortamda null")
	denetle(OM.ortam("") == null and OM.muzik("savas ") == null, "boş ve boşluklu null")

func _ayirt(tum: Dictionary) -> void:
	var anahtar := tum.keys()
	for a in anahtar.size():
		for b in range(a + 1, anahtar.size()):
			var x: PackedFloat32Array = tum[anahtar[a]]
			var y: PackedFloat32Array = tum[anahtar[b]]
			if x.is_empty() or y.is_empty():
				continue
			var m := mini(x.size(), y.size())
			var xy := 0.0
			var xx := 0.0
			var yy := 0.0
			for i in m:
				xy += x[i] * y[i]
				xx += x[i] * x[i]
				yy += y[i] * y[i]
			var kor := absf(xy / maxf(sqrt(xx * yy), 1e-9))
			denetle(kor < 0.2, "%s ~ %s ilinti %.3f" % [anahtar[a], anahtar[b], kor])
	# Ortam türleri sıfır geçiş oranıyla ayrışmalı (parlaklık farkı).
	var z := []
	for t in OM.TURLER_ORTAM:
		z.append(_gecis(tum["o_" + t]))
	denetle(absf(z[0] - z[1]) > 0.004 or absf(z[0] - z[2]) > 0.004, "ortamlar parlaklıkla ayrışır")
	denetle(absf(z[1] - z[2]) > 0.004 or absf(z[0] - z[1]) > 0.004, "ortamlar parlaklıkla ayrışır 2")

func _gecis(x: PackedFloat32Array) -> float:
	var c := 0
	for i in range(1, x.size()):
		if (x[i] < 0.0) != (x[i - 1] < 0.0):
			c += 1
	return float(c) / x.size()

func _belirlenimci() -> void:
	for t in OM.TURLER_ORTAM:
		denetle(OM.ortam(t).data == OM.ortam(t).data, "ortam %s belirlenimci" % t)
	for t in OM.TURLER_MUZIK:
		denetle(OM.muzik(t).data == OM.muzik(t).data, "müzik %s belirlenimci" % t)
	var a := OM.ortam("kamp")
	var b := OM.ortam("kamp")
	denetle(a != b, "her çağrı yeni kaynak (paylaşılan durum yok)")

func _global_rng() -> void:
	seed(777)
	var x1 := randi()
	seed(777)
	OM.ortam("pazar")
	OM.muzik("savas")
	var x2 := randi()
	denetle(x1 == x2, "global RNG durumu korunur")
