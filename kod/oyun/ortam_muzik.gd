extends RefCounted
## Özgün, belirlenimci ortam ve müzik üreticisi (OC-0042).
## Dış dosya, servis veya kütüphane yok; her akış tamamen aşağıdaki sentezden çıkar.
## 16 bit mono, 16 kHz, döngülü AudioStreamWAV. Yerel RandomNumberGenerator kullanır,
## global RNG'ye dokunmaz. Üretim çevrimdışı araçla bir kez yapılıp WAV olarak saklanır:
## 8 sn akış yaklaşık 128 bin örnek (256 KB) ve birkaç yüz ms CPU harcar.

const HIZ := 16000
const TURLER_ORTAM: Array[String] = ["sehir", "pazar", "kamp"]
const TURLER_MUZIK: Array[String] = ["sakin", "savas", "gerilim"]
const TEPE_ORTAM := 0.6
const TEPE_MUZIK := 0.8
const TAU_F := TAU

## Şehir, pazar veya kamp döngüsü. Başka tür null döner.
static func ortam(tur: String) -> AudioStreamWAV:
	match tur:
		"sehir": return _sar(_sehir(), TEPE_ORTAM)
		"pazar": return _sar(_pazar(), TEPE_ORTAM)
		"kamp": return _sar(_kamp(), TEPE_ORTAM)
	return null

## Sakin, savaş veya gerilim müzik döngüsü. Başka tür null döner.
static func muzik(tur: String) -> AudioStreamWAV:
	match tur:
		"sakin": return _sar(_sakin(), TEPE_MUZIK)
		"savas": return _sar(_savas(), TEPE_MUZIK)
		"gerilim": return _sar(_gerilim(), TEPE_MUZIK)
	return null

# ---------------------------------------------------------------- ortamlar

static func _sehir() -> PackedFloat32Array:
	var sure := 8.0
	var n := int(sure * HIZ)
	var r := RandomNumberGenerator.new()
	r.seed = 4201
	var x := _tampon(n)
	# Düşük uğultu + yavaş dalgalanan kalabalık mırıltısı.
	var uguldu := _dongu(_filtre(n + _CF, r, 0.015, 0.0), n)
	_ekle_olcekli(x, uguldu, 0.9 / maxf(_tepe(uguldu), 0.0001))
	var mirilti := _dongu(_filtre(n + _CF, r, 0.04, 0.32), n)
	var m_tepe := maxf(_tepe(mirilti), 0.0001)
	for i in n:
		var t := float(i) / HIZ
		var lfo := 0.55 + 0.45 * sin(TAU_F * 3.0 * t / sure + 0.7) * sin(TAU_F * 5.0 * t / sure)
		x[i] += mirilti[i] / m_tepe * 0.45 * lfo
	# Uzak çan (iki vuruş) ve örs darbeleri.
	_cinla(x, 1.0, 3.2, 392.0, 0.5)
	_cinla(x, 5.0, 3.2, 329.6, 0.45)
	for t0 in [2.6, 2.9, 3.2]:
		_cinla(x, t0, 0.5, 1180.0 + r.randf() * 60.0, 0.16)
	# Seyrek ayak tıkırtısı.
	for k in 14:
		_tik(x, r.randf() * sure, 0.01, 0.07 + r.randf() * 0.06, r, 0.35)
	return x

static func _pazar() -> PackedFloat32Array:
	var sure := 8.0
	var n := int(sure * HIZ)
	var r := RandomNumberGenerator.new()
	r.seed = 4202
	var x := _tampon(n)
	var kalabalik := _dongu(_filtre(n + _CF, r, 0.05, 0.3), n)
	var k_tepe := maxf(_tepe(kalabalik), 0.0001)
	for i in n:
		var t := float(i) / HIZ
		x[i] += kalabalik[i] / k_tepe * 0.5 * (0.55 + 0.45 * sin(TAU_F * 2.0 * t / sure + 1.3) * sin(TAU_F * 3.0 * t / sure))
	# Satıcı seslerini andıran, sesli harf biçimli kısa nidalar.
	var sesliler := [[700.0, 1200.0], [450.0, 1900.0], [330.0, 2300.0], [600.0, 900.0]]
	for k in 11:
		var f0 := 110.0 + r.randf() * 130.0
		var sl: Array = sesliler[r.randi() % sesliler.size()]
		_nida(x, r.randf() * (sure - 0.2), 0.22 + r.randf() * 0.3, f0, sl[0], sl[1], 0.22 + r.randf() * 0.12)
	# Madeni para şıngırtıları.
	for k in 9:
		var f := 2200.0 + r.randf() * 1800.0
		_cinla(x, r.randf() * sure, 0.35, f, 0.07)
	# Tezgâh tıkırtıları.
	for k in 24:
		_tik(x, r.randf() * sure, 0.006, 0.12 + r.randf() * 0.1, r, 0.4)
	return x

static func _kamp() -> PackedFloat32Array:
	var sure := 8.0
	var n := int(sure * HIZ)
	var r := RandomNumberGenerator.new()
	r.seed = 4203
	var x := _tampon(n)
	# Alçak rüzgâr.
	var ruzgar := _dongu(_filtre(n + _CF, r, 0.01, 0.0), n)
	var r_tepe := maxf(_tepe(ruzgar), 0.0001)
	for i in n:
		var t := float(i) / HIZ
		x[i] += ruzgar[i] / r_tepe * 0.5 * (0.6 + 0.4 * sin(TAU_F * 2.0 * t / sure))
	# Çıtırdayan ateş: sık, kısa, farklı parlaklıkta patlamalar.
	for k in 150:
		_tik(x, r.randf() * sure, 0.002 + r.randf() * 0.012, 0.1 + r.randf() * r.randf() * 0.9, r, 0.9)
	# Cırcır böceği: ~4,2 kHz taşıyıcı, 24 Hz kapı; sürekli ve periyodik.
	var cf := _periyodik(4200.0, sure)
	var kapi := _periyodik(24.0, sure)
	for i in n:
		var t := float(i) / HIZ
		var zarf := 0.5 + 0.5 * sin(TAU_F * 0.5 * t / sure * 2.0)
		var g := maxf(0.0, sin(TAU_F * kapi * t)) * zarf
		x[i] += 0.07 * g * sin(TAU_F * cf * t)
	return x

# ---------------------------------------------------------------- müzikler

static func _sakin() -> PackedFloat32Array:
	var bpm := 60.0
	var sure := 8.0 # 8 vuruş
	var n := int(sure * HIZ)
	var x := _tampon(n)
	var b := 60.0 / bpm
	# Re minör: Dm - C - Bb - C pedleri (2 vuruşluk akor, yumuşak).
	var akorlar := [[50, 57, 62], [48, 55, 64], [46, 53, 62], [48, 55, 64]]
	for k in akorlar.size():
		for m in akorlar[k]:
			_nota(x, k * 2.0 * b, 2.3 * b, _hz(m), 0.16, 2, 0.4, 0.9)
	# Seyrek lavta benzeri melodi.
	var mel := [[0.0, 1.0, 74], [1.0, 0.5, 72], [1.5, 0.5, 69], [2.0, 1.5, 67],
		[4.0, 1.0, 70], [5.0, 1.0, 72], [6.0, 0.5, 69], [6.5, 1.5, 67]]
	for e in mel:
		_nota(x, e[0] * b, e[1] * b + 0.6, _hz(e[2]), 0.3, 4, 0.01, 0.8, true)
	return x

static func _savas() -> PackedFloat32Array:
	var bpm := 120.0
	var sure := 6.0 # 12 vuruş
	var n := int(sure * HIZ)
	var r := RandomNumberGenerator.new()
	r.seed = 4212
	var x := _tampon(n)
	var b := 60.0 / bpm
	# Savaş davulu: her vuruşta kalın, yarım vuruşlarda ara darbe.
	for k in 12:
		_davul(x, k * b, 1.0 if k % 4 == 0 else 0.75)
		if k % 2 == 1:
			_davul(x, k * b + 0.5 * b, 0.4)
		_tik(x, k * b + 0.75 * b, 0.025, 0.18, r, 0.5)
	# Alçak, titreşimli boru gibi pedal (Re - La).
	var pedal := _periyodik(_hz(38), sure)
	var pedal2 := _periyodik(_hz(45), sure)
	for i in n:
		var t := float(i) / HIZ
		var d := 0.65 + 0.35 * sin(TAU_F * 6.0 * t / sure)
		x[i] += 0.28 * d * (_testere(pedal * t, 6) + 0.6 * _testere(pedal2 * t, 4))
	# Frig dizisinde cesur melodi, hafif vibrato.
	var mel := [[0.0, 1.0, 62], [1.0, 0.5, 63], [1.5, 0.5, 62], [2.0, 1.0, 65], [3.0, 1.0, 63],
		[4.0, 1.0, 67], [5.0, 0.5, 65], [5.5, 0.5, 63], [6.0, 1.0, 62], [7.0, 1.0, 60],
		[8.0, 1.0, 62], [9.0, 0.5, 63], [9.5, 0.5, 65], [10.0, 2.0, 67]]
	for e in mel:
		_nota(x, e[0] * b, e[1] * b * 0.95 + 0.15, _hz(e[2] + 12), 0.22, 7, 0.03, 0.9, false, 5.0)
	return x

static func _gerilim() -> PackedFloat32Array:
	var sure := 10.0
	var n := int(sure * HIZ)
	var r := RandomNumberGenerator.new()
	r.seed = 4213
	var x := _tampon(n)
	# Birbirine yakın iki pedal: yavaş vurma (beating).
	var f1 := _periyodik(_hz(36), sure)
	var f2 := _periyodik(_hz(36) * 1.0135, sure)
	var f3 := _periyodik(_hz(42), sure) # artırılmış dörtlü
	for i in n:
		var t := float(i) / HIZ
		var kabar := 0.5 - 0.5 * cos(TAU_F * t / sure)
		x[i] += 0.3 * (0.5 + 0.5 * kabar) * (_testere(f1 * t, 5) + _testere(f2 * t, 5))
		x[i] += 0.22 * kabar * sin(TAU_F * f3 * t) * (0.6 + 0.4 * sin(TAU_F * 5.0 * t / sure * 4.0))
	# Kalp atışı: her saniyede çift atım.
	for k in 10:
		_davul(x, float(k) + 0.0, 0.55)
		_davul(x, float(k) + 0.28, 0.35)
	# Tiz, uyumsuz küçük ikili aralık tınıları.
	_cinla(x, 2.0, 3.5, _hz(84), 0.1)
	_cinla(x, 2.6, 3.5, _hz(85), 0.08)
	_cinla(x, 7.0, 3.5, _hz(88), 0.1)
	_cinla(x, 7.4, 3.5, _hz(81), 0.08)
	for k in 6:
		_tik(x, r.randf() * sure, 0.012, 0.08 + r.randf() * 0.08, r, 0.3)
	return x

# ---------------------------------------------------------------- yapı taşları

const _CF := 3200 ## döngü birleşimi için çapraz geçiş örneği (0,2 sn)

static func _tampon(n: int) -> PackedFloat32Array:
	var x := PackedFloat32Array()
	x.resize(n)
	return x

static func _hz(midi: int) -> float:
	return 440.0 * pow(2.0, (float(midi) - 69.0) / 12.0)

## Frekansı döngüde tam sayıda devir olacak şekilde yuvarlar (sınırda süreklilik).
static func _periyodik(f: float, sure: float) -> float:
	return maxf(1.0, roundf(f * sure)) / sure

static func _testere(faz: float, harmonik: int) -> float:
	var s := 0.0
	for h in range(1, harmonik + 1):
		s += sin(TAU_F * faz * h) / h
	return s * 0.6

static func _tepe(x: PackedFloat32Array) -> float:
	var t := 0.0
	for v in x:
		t = maxf(t, absf(v))
	return t

static func _ekle_olcekli(hedef: PackedFloat32Array, kaynak: PackedFloat32Array, kat: float) -> void:
	for i in hedef.size():
		hedef[i] += kaynak[i] * kat

## Bant sınırlı gürültü: yüksek kesim (a_yuksek) eksi alçak kesim (a_alcak, 0 = yalnız alçak geçiren).
static func _filtre(n: int, r: RandomNumberGenerator, a_yuksek: float, a_alcak: float) -> PackedFloat32Array:
	var y := _tampon(n)
	var s1 := 0.0
	var s2 := 0.0
	for i in n:
		var w := r.randf() * 2.0 - 1.0
		s1 += a_yuksek * (w - s1)
		s2 += a_alcak * (w - s2)
		y[i] = s1 - s2 if a_alcak > 0.0 else s1
	return y

## n + _CF uzunluktaki akışı eşit güçlü çapraz geçişle n uzunluğunda kusursuz döngüye çevirir.
static func _dongu(x: PackedFloat32Array, n: int) -> PackedFloat32Array:
	var y := _tampon(n)
	for i in n:
		y[i] = x[i]
	for i in _CF:
		var a := float(i) / _CF
		y[i] = x[i] * sin(a * PI * 0.5) + x[n + i] * cos(a * PI * 0.5)
	return y

## Çan/para benzeri bozunan, uyumsuz tonlu vuruş. Kuyruk döngü başına sarar.
static func _cinla(x: PackedFloat32Array, bas: float, sure: float, f: float, g: float) -> void:
	var n := x.size()
	var oran := [1.0, 2.76, 5.4, 8.93]
	var gen := [1.0, 0.55, 0.3, 0.15]
	var m := int(sure * HIZ)
	var i0 := int(bas * HIZ)
	for k in m:
		var t := float(k) / HIZ
		var s := 0.0
		for p in 4:
			var fp: float = f * oran[p]
			if fp < HIZ * 0.45:
				s += gen[p] * sin(TAU_F * fp * t) * exp(-t * (6.0 + 5.0 * p) / sure)
		var atak := minf(1.0, t * 800.0)
		x[(i0 + k) % n] += g * atak * s * (1.0 - float(k) / m)

## Kısa gürültü patlaması (tıkırtı, çıtırtı).
static func _tik(x: PackedFloat32Array, bas: float, sure: float, g: float, r: RandomNumberGenerator, parlak: float) -> void:
	var n := x.size()
	var m := maxi(2, int(sure * HIZ))
	var i0 := int(bas * HIZ)
	var s := 0.0
	for k in m:
		var w := r.randf() * 2.0 - 1.0
		s += parlak * (w - s)
		x[(i0 + k) % n] += g * s * exp(-6.0 * float(k) / m) * minf(1.0, float(k) / 4.0)

## Sesli harf biçimli (iki formant) kısa ses.
static func _nida(x: PackedFloat32Array, bas: float, sure: float, f0: float, f1: float, f2: float, g: float) -> void:
	var n := x.size()
	var m := int(sure * HIZ)
	var i0 := int(bas * HIZ)
	var hmax := mini(int(3200.0 / f0), 24)
	for k in m:
		var t := float(k) / HIZ
		var pt := f0 * (1.0 + 0.08 * sin(TAU_F * 5.0 * t) - 0.12 * t / sure)
		var s := 0.0
		for h in range(1, hmax + 1):
			var fh := pt * h
			var a := exp(-pow((fh - f1) / 180.0, 2.0)) + 0.6 * exp(-pow((fh - f2) / 260.0, 2.0)) + 0.05
			s += a * sin(TAU_F * fh * t) / sqrt(h)
		var z := sin(PI * float(k) / m)
		x[(i0 + k) % n] += g * 0.25 * s * z * z

## Yumuşak zarflı nota: armonik toplamı, isteğe bağlı vibrato ve pizzicato (hızlı bozunma).
static func _nota(x: PackedFloat32Array, bas: float, sure: float, f: float, g: float, harm: int, atak: float, birak: float, tinla: bool = false, vib: float = 0.0) -> void:
	var n := x.size()
	var m := int(sure * HIZ)
	var i0 := int(bas * HIZ)
	var atak_n := maxf(1.0, atak * HIZ + 24.0)
	var br_n := maxf(1.0, birak * m * 0.5 + 24.0)
	for k in m:
		var t := float(k) / HIZ
		var z := minf(1.0, float(k) / atak_n) * minf(1.0, float(m - k) / br_n)
		if tinla:
			z *= exp(-3.2 * t)
		var ff := f * (1.0 + (0.006 * sin(TAU_F * vib * t) if vib > 0.0 else 0.0))
		var s := 0.0
		for h in range(1, harm + 1):
			s += sin(TAU_F * ff * h * t) / (h * h * 0.5 + 0.5)
		x[(i0 + k) % n] += g * z * s

## Alçalan perdeli kalın davul + kısa vuruş gürültüsü.
static func _davul(x: PackedFloat32Array, bas: float, g: float) -> void:
	var n := x.size()
	var m := int(0.28 * HIZ)
	var i0 := int(bas * HIZ)
	var faz := 0.0
	for k in m:
		var t := float(k) / HIZ
		faz += TAU_F * (46.0 + 90.0 * exp(-t * 28.0)) / HIZ
		x[(i0 + k) % n] += g * 0.7 * sin(faz) * exp(-t * 11.0) * minf(1.0, float(k) / 12.0)

## Tepeyi hedefe normalleştirip 16 bit mono döngülü AudioStreamWAV üretir.
static func _sar(x: PackedFloat32Array, hedef_tepe: float) -> AudioStreamWAV:
	var n := x.size()
	# Son 4 ms'yi yumuşakça ilk örneğe bağla: birleşim noktasında
	# tek örneklik geniş genlik sıçraması kalmasın (gürültü dahil).
	var pencere := mini(64, n - 1)
	for j in pencere:
		var a := smoothstep(0.0, 1.0, float(j + 1) / pencere)
		var i := n - pencere + j
		x[i] = lerpf(x[i], x[0], a)
	var t := maxf(_tepe(x), 0.0001)
	var kat := hedef_tepe / t
	var b := PackedByteArray()
	b.resize(n * 2)
	for i in n:
		var v := clampi(int(roundf(x[i] * kat * 32767.0)), -32767, 32767)
		b.encode_s16(i * 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = false
	w.mix_rate = HIZ
	w.data = b
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w
