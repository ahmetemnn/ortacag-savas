extends Node
## Ses yöneticisi (autoload: Ses).
## Efektleri önceden yükler, 3D konumlu ses için bir oynatıcı havuzu tutar ve
## her çalışta rastgele varyant + hafif perde farkı seçer ki tekrar eden sesler bıktırmasın.
## Ses dosyaları araclar/ses_uret.py ile sentezlenir.

const KLASOR := "res://assets/ses/%s.wav"

## ad -> varyant dosyaları
const Temas := preload("res://kod/oyun/temas_sesi.gd")
const EFEKTLER := {
	"temas_tahta": [], "temas_deri": [], "temas_zincir": [], "temas_levha": [], "temas_tas": [],
	"savur": ["savur1", "savur2", "savur3"],
	"celik": ["celik1", "celik2", "celik3"],
	"darbe": ["darbe1", "darbe2", "darbe3"],
	"dusme": ["dusme1", "dusme2"],
	"yay": ["yay1", "yay2"],
	"ok_vizilti": ["ok_vizilti"],
	"ok_beden": ["ok_beden"],
	"ok_yer": ["ok_yer"],
	"ok_kalkan": ["ok_kalkan"],
	"boru": ["boru"],
	"zafer": ["zafer"],
	"toynak": ["toynak1", "toynak2", "toynak3"],
	"yenilgi": ["yenilgi"],
}

## Efekt başına ses seviyesi (dB)
const SEVIYE := {
	"temas_tahta": -3.0, "temas_deri": -3.0, "temas_zincir": -5.0, "temas_levha": -3.0, "temas_tas": -6.0,
	"savur": -6.0, "celik": -3.0, "darbe": -2.0, "dusme": -5.0,
	"yay": -6.0, "ok_vizilti": -4.0, "ok_beden": -3.0, "ok_yer": -9.0, "ok_kalkan": -3.0,
	"boru": -4.0, "toynak": -7.0, "zafer": -3.0, "yenilgi": -3.0,
}

const Denge := preload("res://kod/oyun/ses_dengesi.gd")
const HAVUZ_3D := 24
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
			var a: AudioStream = load(KLASOR % dosya)
			if a != null:
				liste.append(a)
		if ad.begins_with("temas_"):
			for i in 2:
				liste.append(Temas.uret(ad.trim_prefix("temas_"), i))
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
	_ugultu = _dongu("savas_ugultusu", -80.0)

func _dongu(dosya: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var a: AudioStream = load(KLASOR % dosya)
	if a is AudioStreamWAV:
		a = a.duplicate()
		a.loop_mode = AudioStreamWAV.LOOP_FORWARD
		a.loop_begin = 0
		a.loop_end = int(a.get_length() * a.mix_rate)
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
	_ugultu_hedef = -14.0 if acik else -80.0

func _process(delta: float) -> void:
	if _ugultu != null:
		_ugultu.volume_db = move_toward(_ugultu.volume_db, _ugultu_hedef, delta * 20.0)
