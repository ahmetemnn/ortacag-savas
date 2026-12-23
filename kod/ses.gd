extends Node
## Ses yöneticisi (autoload: Ses).
## Efektleri önceden yükler, 3D konumlu ses için bir oynatıcı havuzu tutar ve
## her çalışta rastgele varyant + hafif perde farkı seçer ki tekrar eden sesler bıktırmasın.
## 1.3: gerçek kayıtlar (CC0, kaynaklar assets/ses/KAYNAK.md); boru, yay, ok ve rüzgâr araclar/ses_uret.py ile sentezlenir.

const KLASOR := "res://assets/ses/%s"

## ad -> varyant dosyaları
const Temas := preload("res://kod/oyun/temas_sesi.gd")
const EFEKTLER := {
	"temas_tahta": ["temas_tahta1", "temas_tahta2", "temas_tahta3"], "temas_deri": ["temas_deri1", "temas_deri2", "temas_deri3"],
	"temas_zincir": ["temas_zincir1", "temas_zincir2", "temas_zincir3"], "temas_levha": ["temas_levha1", "temas_levha2", "temas_levha3"],
	"temas_tas": ["temas_tas1", "temas_tas2", "temas_tas3"],
	"savur": ["savur1", "savur2", "savur3", "savur4", "savur5"],
	"celik": ["celik1", "celik2", "celik3", "celik4", "celik5"],
	"darbe": ["darbe1", "darbe2", "darbe3"],
	"bagir": ["bagir1", "bagir2", "bagir3", "bagir4", "bagir5", "bagir6"],
	"aci": ["aci1", "aci2", "aci3", "aci4", "aci5"],
	"olum": ["olum1", "olum2", "olum3", "olum4", "olum5"],
	"hucum": ["hucum"], "alkis": ["alkis"],
	"kalkan_kir": ["kalkan_kir"], "kalkan_vur": ["kalkan_vur"], "dur": ["dur"], "cekil": ["cekil"], "ok_yagmur": ["ok_yagmur"],
	"dusme": ["dusme1", "dusme2"],
	"yay": ["yay1", "yay2"],
	"ok_vizilti": ["ok_vizilti"],
	"ok_beden": ["ok_beden"],
	"ok_yer": ["ok_yer"],
	"ok_kalkan": ["ok_kalkan"],
	"boru": ["boru"],
	"zafer": ["zafer"],
	"toynak": ["toynak1", "toynak2", "toynak3", "toynak4"],
	"yenilgi": ["yenilgi"],
}

## Efekt başına ses seviyesi (dB)
const SEVIYE := {
	"temas_tahta": -5.0, "temas_deri": -5.0, "temas_zincir": -6.0, "temas_levha": -6.0, "temas_tas": -6.0,
	"savur": -8.0, "celik": -6.5, "darbe": -4.0, "dusme": -5.0,
	"yay": -6.0, "ok_vizilti": -4.0, "ok_beden": -3.0, "ok_yer": -9.0, "ok_kalkan": -3.0,
	"bagir": -9.0, "aci": -9.0, "olum": -7.0, "hucum": -8.0, "alkis": -10.0,
	"kalkan_kir": -1.0, "kalkan_vur": -8.0, "dur": -9.0, "cekil": -8.0, "ok_yagmur": -5.0,
	"boru": -4.0, "toynak": -7.0, "zafer": -3.0, "yenilgi": -3.0,
}

const Denge := preload("res://kod/oyun/ses_dengesi.gd")
const HAVUZ_3D := 24
const ORTAM_TURLERI := ["sehir", "pazar", "kamp", "han", "arena"]
const ORTAM_DOSYASI := {"sehir": ["kalabalik", -12.0], "pazar": ["kalabalik", -5.0], "arena": ["kalabalik", 0.0], "kamp": ["ortam_kamp", 0.0], "han": ["ortam_han", 0.0]}  # [dosya, ek dB]
## Tür başına parçalar sırayla çalar; tür değişince kaldığı yer hatırlanır.
const MUZIKLER := {"sakin": ["muzik_yol1", "muzik_yol2"], "sehir": ["muzik_sehir1", "muzik_sehir2"], "savas": ["muzik_savas1"], "gerilim": ["muzik_gerilim1"], "senlik": ["muzik_senlik1"]}
const ORTAM_DB := -20.0
const MUZIK_DB := -5.0
const GECIS_SN := 0.65
var _donguler := {}  # "ortam_<tür>" -> akış
var _parca := {}  # müzik türü -> [sıradaki parça, saniye]
var _insan_son := -1000
var _insan_rng := RandomNumberGenerator.new()  # savaşın rastgele sayılarına dokunmaz
var _nara: AudioStreamPlayer
var _nara_son := -10000
var _bitis := false  # zafer ya da yenilgi parçası çalıyor, müzik susuyor
var _katmanlar: Array[AudioStreamPlayer] = []
var _hedefler: Array[String] = ["", ""]
var _calanlar: Array[String] = ["", ""]
var _agirliklar: Array[float] = [0.0, 0.0]
## Telefonda (web, tek iş parçacığı) ses karıştırma ana döngüde yapılır: aynı anda
## daha az ses, süzgeç yok, uzaktaki ve art arda gelen aynı sesler atlanır.
var _telefon := false
var _havuz_boy := HAVUZ_3D
var _son_calis := {}

var _akislar := {}
var _havuz: Array[AudioStreamPlayer3D] = []
var _siradaki := 0
var _arayuz: AudioStreamPlayer
var _ruzgar: AudioStreamPlayer
var _ugultu: AudioStreamPlayer
var _ugultu_hedef := -80.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for ad in EFEKTLER:
		var liste: Array[AudioStream] = []
		for dosya in EFEKTLER[ad]:
			var a := _yukle(dosya)
			if a != null:
				liste.append(a)
		_akislar[ad] = liste
	_telefon = OS.has_feature("web") or OS.has_feature("mobile")
	_havuz_boy = 10 if _telefon else HAVUZ_3D
	for i in _havuz_boy:
		var p := AudioStreamPlayer3D.new()
		p.unit_size = 7.0
		p.max_distance = 90.0
		p.max_db = 3.0
		if _telefon:
			p.attenuation_filter_db = 0.0
			p.max_distance = 45.0
		else:
			p.attenuation_filter_cutoff_hz = 6000.0
			p.attenuation_filter_db = -12.0
		add_child(p)
		_havuz.append(p)
	_arayuz = AudioStreamPlayer.new()
	add_child(_arayuz)
	_ruzgar = _dongu("ruzgar", -16.0)
	_ugultu = _dongu("kalabalik", -80.0)
	_ugultu.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	_ugultu.pitch_scale = 0.8  # uzaktan boğuk gelsin
	for tur in ORTAM_TURLERI:
		_donguler["ortam_" + tur] = _dongulu(ORTAM_DOSYASI[tur][0])
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		# Web'de varsayılan "Sample" kipi parçayı baştan sona çözer: yarım saniye donma, 80 MB bellek
		p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
		add_child(p)
		_katmanlar.append(p)
	_katmanlar[1].finished.connect(_parca_bitti)
	_nara = AudioStreamPlayer.new()
	add_child(_nara)
	_muzik_bekle()
	_arayuz.finished.connect(func():
		if _bitis:
			_bitis = false
			ortam_muzik("", "sakin"))

## Web: müzik ana pakette yoktur; sayfa (araclar/web/yukle.js) oyun açıldıktan sonra indirip buraya yazar.
const MUZIK_PAKETI := "/muzik.pck"
func _muzik_bekle() -> void:
	if ResourceLoader.exists(KLASOR % (MUZIKLER["sakin"][0] + ".ogg")):
		return
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	add_child(t)
	t.timeout.connect(func():
		if FileAccess.file_exists(MUZIK_PAKETI):
			t.queue_free()
			muzik_paketi_ac(MUZIK_PAKETI))

func muzik_paketi_ac(yol: String) -> bool:
	if not ProjectSettings.load_resource_pack(yol, false):
		return false
	if _katmanlar[1].stream == null:  # sessiz geçen tür baştan başlasın
		_calanlar[1] = ""
		_agirliklar[1] = 0.0
	return true

func _yukle(dosya: String) -> AudioStream:
	for uzanti in [".ogg", ".wav"]:
		var yol := KLASOR % (dosya + uzanti)
		if ResourceLoader.exists(yol):
			return load(yol)
	push_warning(dosya)
	return null

func _dongulu(dosya: String) -> AudioStream:
	var a := _yukle(dosya)
	if a == null:
		return null
	a = a.duplicate()
	if a is AudioStreamWAV:
		a.loop_mode = AudioStreamWAV.LOOP_FORWARD
		a.loop_begin = 0
		a.loop_end = int(a.get_length() * a.mix_rate)
	else:
		a.loop = true
	return a

## Müzik yalnız sırası gelince yüklenir: beş dakikalık parçalar bellekte durmasın
func _parca_akisi(tur: String) -> AudioStream:
	if not MUZIKLER.has(tur):
		return null
	var l: Array = MUZIKLER[tur]
	if not _parca.has(tur):
		_parca[tur] = [randi() % l.size(), 0.0]
	var ad: String = l[_parca[tur][0] % l.size()]
	return _yukle(ad) if ResourceLoader.exists(KLASOR % (ad + ".ogg")) else null

func _parca_bitti() -> void:
	var tur := _calanlar[1]
	if tur.is_empty() or not _parca.has(tur):
		return
	_parca[tur] = [(int(_parca[tur][0]) + 1) % (MUZIKLER[tur] as Array).size(), 0.0]
	_katmanlar[1].stream = _parca_akisi(tur)
	if DisplayServer.get_name() != "headless":
		_katmanlar[1].play()

## İki sabit oynatıcı: eski akışı sessizleştir, sonra yenisini aç.
## Aynı hedefler yeniden seçildiğinde akış başa dönmez; son istek geçerlidir.
## Şehirde ya da köyde gezerken pencereler "sakin" isteyince yol müziğine dönülmez.
var sehirde := false

func ortam_muzik(ortam: String, muzik: String) -> void:
	if _bitis and muzik != "":  # sonuç ekranından erken çıkıldı
		_bitis = false
		_arayuz.stop()
	if sehirde and muzik == "sakin":
		muzik = "sehir"
	_hedefler[0] = ortam if ortam in ORTAM_TURLERI else ""
	_hedefler[1] = muzik if MUZIKLER.has(muzik) else ""

func _katman_adimi(i: int, delta: float) -> void:
	var p := _katmanlar[i]
	var ayni := _calanlar[i] == _hedefler[i]
	var hedef := 1.0 if ayni and not _calanlar[i].is_empty() else 0.0
	_agirliklar[i] = move_toward(_agirliklar[i], hedef, delta / GECIS_SN)
	var db: float = ORTAM_DB + float(ORTAM_DOSYASI.get(_calanlar[0], ["", 0.0])[1]) if i == 0 else MUZIK_DB + linear_to_db(maxf(Ayarlar.muzik, 0.0001))
	p.volume_db = db + linear_to_db(maxf(_agirliklar[i], 0.0001))
	if not ayni and _agirliklar[i] <= 0.0:
		if i == 1 and _parca.has(_calanlar[1]) and p.playing:
			_parca[_calanlar[1]][1] = p.get_playback_position()
		p.stop()
		_calanlar[i] = _hedefler[i]
		p.stream = _donguler.get("ortam_" + _calanlar[0]) if i == 0 else _parca_akisi(_calanlar[1])
		if p.stream != null and DisplayServer.get_name() != "headless":
			p.play(0.0 if i == 0 else float(_parca[_calanlar[1]][1]))


func _dongu(dosya: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var a := _dongulu(dosya)
	p.stream = a
	p.volume_db = db
	add_child(p)
	if DisplayServer.get_name() != "headless":
		p.play()
	return p

func _sec(ad: String) -> AudioStream:
	var liste: Array = _akislar.get(ad, [])
	if liste.is_empty():
		return null
	return liste[randi() % liste.size()]

## Dünyada bir noktada efekt çal.
func cal(ad: String, konum: Vector3, ek_db := 0.0, perde := 1.0) -> void:
	if DisplayServer.get_name() == "headless": return
	_konumlu_cal(ad, konum, ek_db, perde, Time.get_ticks_msec())

func _konumlu_cal(ad: String, konum: Vector3, ek_db: float, perde: float, simdi: int) -> void:
	if simdi - int(_son_calis.get(ad, -1000)) < Denge.aralik_ms(ad, _telefon):
		return
	if _telefon:
		var kam := get_viewport().get_camera_3d()
		if kam != null and kam.global_position.distance_squared_to(konum) > 45.0 * 45.0:
			return
	var a := _sec(ad)
	if a == null:
		return
	_son_calis[ad] = simdi
	var aktif := 0
	var sonraki := 0
	# Boş oynatıcı ara; yoksa en eskisini kullan.
	var p: AudioStreamPlayer3D = null
	for i in _havuz_boy:
		var aday := _havuz[(_siradaki + i) % _havuz_boy]
		if aday.playing:
			aktif += 1
		elif p == null:
			p = aday
			sonraki = (_siradaki + i + 1) % _havuz_boy
	if p != null:
		_siradaki = sonraki
	if p == null:
		p = _havuz[_siradaki]
		_siradaki = (_siradaki + 1) % _havuz_boy
	p.stream = a
	p.volume_db = SEVIYE.get(ad, 0.0) + ek_db + Denge.kisma_db(ad, aktif, _havuz_boy)
	p.pitch_scale = perde * randf_range(0.92, 1.08)
	p.global_position = konum
	p.play()

## İnsan sesi: seyrek ve sırayla. Kalabalık savaşta herkes birden bağırmaz.
func insan(ad: String, konum: Vector3, sans: float) -> void:
	if DisplayServer.get_name() == "headless": return
	var simdi := Time.get_ticks_msec()
	if simdi - _insan_son < (260 if _telefon else 160) or _insan_rng.randf() > sans:
		return
	var kam := get_viewport().get_camera_3d()
	if kam != null and kam.global_position.distance_squared_to(konum) > 32.0 * 32.0:
		return  # uzaktaki, yakındakinin sırasını almasın
	_insan_son = simdi
	cal(ad, konum, 0.0, _insan_rng.randf_range(0.9, 1.08))

## Ordunun hücum narası: kendi oynatıcısında, boruyu kesmez; art arda emirde yinelenmez.
func nara() -> void:
	var simdi := Time.get_ticks_msec()
	if DisplayServer.get_name() == "headless" or simdi - _nara_son < 6000: return
	_nara_son = simdi
	_nara.stream = _sec("hucum")
	_nara.volume_db = SEVIYE["hucum"]
	_nara.play()

## Emre topluca karşılık: hücum narasıyla aynı oynatıcı, art arda emirde yinelenmez.
var _birlik_son := {}
func birlik(ad: String) -> bool:
	var simdi := Time.get_ticks_msec()
	if simdi - int(_birlik_son.get(ad, -10000)) < 5000:
		return false
	_birlik_son[ad] = simdi
	if DisplayServer.get_name() == "headless" or _nara.playing:
		return false
	_nara.stream = _sec(ad)
	_nara.volume_db = SEVIYE[ad]
	_nara.play()
	return true

## Ok yağmuru: kısa sürede en az beş ok atılırsa tek bir uğultu
const YAYLIM := 5
var _ok_an := PackedInt32Array()
var _yaylim_son := -10000
func ok_atildi(konum: Vector3) -> bool:
	if _telefon:  # duyulmayacak kadar uzak oklar sırayı tüketmesin
		var kam := get_viewport().get_camera_3d()
		if kam != null and kam.global_position.distance_squared_to(konum) > 45.0 * 45.0:
			return false
	var simdi := Time.get_ticks_msec()
	while not _ok_an.is_empty() and simdi - _ok_an[0] > 700:
		_ok_an.remove_at(0)
	_ok_an.append(simdi)
	if _ok_an.size() < YAYLIM or simdi - _yaylim_son < 3000:
		return false
	_yaylim_son = simdi
	_ok_an.clear()
	cal("ok_yagmur", konum)
	return true

## Savaş sonu parçası: müzik susar, parça bitince yol müziği döner.
func bitis(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		ortam_muzik("", "sakin")
		return
	ortam_muzik("", "")
	cal_2d(ad)
	_bitis = true

## Konumsuz (arayüz / müzik) efekt çal.
func cal_2d(ad: String, ek_db := 0.0) -> void:
	if DisplayServer.get_name() == "headless": return
	var a := _sec(ad)
	if a == null:
		return
	_arayuz.stream = a
	_arayuz.volume_db = SEVIYE.get(ad, 0.0) + ek_db
	_arayuz.play()

## Uzaktan gelen savaş uğultusunu aç / kapat (yumuşak geçiş).
func savas_ugultusu(acik: bool) -> void:
	_ugultu_hedef = -20.0 if acik else -80.0

func _process(delta: float) -> void:
	for i in _katmanlar.size():
		_katman_adimi(i, delta)
	if _ugultu != null:
		_ugultu.volume_db = move_toward(_ugultu.volume_db, _ugultu_hedef, delta * 20.0)
