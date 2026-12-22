extends Node3D
## Şehirdeki bir kişi: mekân görevlisi (sabit) ya da sokakta gezen halk.
## Model yalnız yakındayken kurulur ve canlanır (sahne en çok birkaçını aynı anda açar).

const YURUME := 1.35
const BEKLEME := ["serbest", "serbest", "incele"]
const YURU_ANIM := "ik_yuru"  # dik ve sakin yürüyüş; silah gizli olduğundan sivil durur
const GIYSILER := [Color(0.85, 0.62, 0.42), Color(0.62, 0.74, 0.52), Color(0.92, 0.86, 0.7), Color(0.72, 0.52, 0.56), Color(0.52, 0.64, 0.8), Color(0.95, 0.72, 0.36)]

var rol := "halk"
var no := 0
var kultur := 0
var renk := Color.WHITE
var renk2 := Color.WHITE
var bakis := 0.0
var serit := Vector2(1.9, 2.9)  # sokak ekseninden sağa uzaklık
var agi: Dictionary = {}     # yalnız gezenlerde dolu
var gorsel: AskerGorsel
var acik := false
var konusuyor := false
var ezgi: Array = []  # talimdeki asker: sırayla oynanan hareketler
var _ezgi_no := 0
var _ezgi_sure := 0.0
var _dugum := -1
var _sonraki := -1
var _hedef := Vector2.ZERO
var _serit := 0.0
var _dur := 0.0
var _r := RandomNumberGenerator.new()
var _anim := ""

func kur(p_rol: String, p_no: int, tohum: int) -> void:
	rol = p_rol
	no = p_no
	_r.seed = hash([tohum, p_no])
	rotation.y = bakis

func gez(ag: Dictionary, bas: int) -> void:
	agi = ag
	_dugum = bas
	_serit = _r.randf_range(serit.x, serit.y)
	_sonraki = _komsu_sec(bas, -1)
	var p: Vector2 = (agi["dugum"][bas] as Vector2) + _sag(_yon(bas, _sonraki)) * _serit
	position = Vector3(p.x, 0, p.y)
	_yeni_hedef()

static func _sag(yon: Vector2) -> Vector2:
	return Vector2(-yon.y, yon.x)

func _yon(a: int, b: int) -> Vector2:
	return ((agi["dugum"][b] as Vector2) - (agi["dugum"][a] as Vector2)).normalized()

## Sokağın sağından yürü. Kavşakta hedef, gelinen ve gidilecek şeritlerin kesişimidir:
## dönüşler çeşmenin ve köşe binalarının içinden geçmez.
func _yeni_hedef() -> void:
	if _sonraki < 0:
		_sonraki = _komsu_sec(_dugum, -1)
	var onceki := _dugum
	_dugum = _sonraki
	_sonraki = _komsu_sec(_dugum, onceki)
	var gelen := _yon(onceki, _dugum)
	var giden := _yon(_dugum, _sonraki)
	var s := _sag(gelen)
	if absf(gelen.dot(giden)) < 0.5:
		s += _sag(giden)
	_hedef = (agi["dugum"][_dugum] as Vector2) + s * _serit

func _komsu_sec(d: int, haric: int) -> int:
	var k: Array = agi["komsu"][d]
	var sec: Array = k.filter(func(x): return x != haric) if k.size() > 1 else k
	return sec[_r.randi() % sec.size()]

func model_ac(ac: bool) -> void:
	if ac == acik:
		return
	acik = ac
	if ac and gorsel == null:
		_model_kur()
	if gorsel != null:
		gorsel.visible = ac
		gorsel.oynatici.active = ac

func _model_kur() -> void:
	# Muhafızlar kültür miğferi ve kalkanıyla, halk kukuletalı sade giysiyle
	var muhafiz := rol in ["kapi", "kisla", "zindan", "asker", "talimci", "nobetci"]
	gorsel = AskerGorsel.new()
	add_child(gorsel)
	if muhafiz:
		gorsel.kur("paladin", renk, 0.35, false, "mizrak" if rol in ["kapi", "nobetci"] else "kilic")
		gorsel.gorunum_uygula(kultur, 1, renk, renk2)
	else:
		gorsel.kur("sovalye", renk.lightened(0.2) if rol == "saray" else GIYSILER[_r.randi() % GIYSILER.size()], 0.75, false)
		silahsiz(gorsel)
		gorsel.beden_uygula(GorunumProfili.hazir(kultur, 0, _r.randi() % 100000))
	gorsel.oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_anim = ""
	if muhafiz and is_instance_valid(gorsel._kilic_ek) and not rol in ["kapi", "nobetci"] and ezgi.is_empty():
		gorsel._kilic_ek.visible = false  # kılıç kında, kalkan kolda
	_oynat("serbest" if muhafiz else BEKLEME[no % BEKLEME.size()])
	gorsel.oynatici.seek(_r.randf() * 3.0)

static func silahsiz(g: AskerGorsel) -> void:
	for ek in [g._kilic_ek, g._kalkan_ek, g._yay_ek]:
		if is_instance_valid(ek):
			ek.visible = false

func _oynat(ad: String) -> void:
	if ad == _anim or gorsel == null:
		return
	_anim = ad
	gorsel.oynatici.play("a/" + ad, 0.3)
	gorsel.oynatici.speed_scale = 1.0
	if ad == YURU_ANIM:
		gorsel.oynatici.speed_scale = clampf(YURUME / maxf(0.5, float(Anims.dogal_hiz.get(ad, YURUME))), 0.6, 1.6)

func ilerle(delta: float, oyuncu: Vector3) -> void:
	if not ezgi.is_empty():
		_ezgi_sure -= delta
		if _ezgi_sure <= 0.0 and gorsel != null and delta > 0.0:
			_ezgi_sure = 1.25
			_ezgi_no = (_ezgi_no + 1) % ezgi.size()
			_oynat(ezgi[_ezgi_no])
		return
	var uzak := oyuncu - position
	uzak.y = 0.0
	if konusuyor or agi.is_empty():
		# Konuşurken ya da biri yaklaşınca ona dön; yoksa kendi yönüne bak
		var hedef_aci := atan2(-uzak.x, -uzak.z) if konusuyor or uzak.length() < 4.0 else bakis
		rotation.y = lerp_angle(rotation.y, hedef_aci, minf(1.0, delta * 5.0))
		if not agi.is_empty():
			_oynat("serbest")
		return
	if _dur > 0.0:
		_dur -= delta
		_oynat("serbest")
		return
	var fark := _hedef - Vector2(position.x, position.z)
	var d := fark.length()
	var yon := fark / maxf(d, 0.001)
	# Oyuncunun içinden geçme: önündeyse dur
	if uzak.length() < 1.5 and Vector2(uzak.x, uzak.z).normalized().dot(yon) > 0.3:
		_oynat("serbest")
		return
	var adim := YURUME * delta
	if d <= adim:
		position = Vector3(_hedef.x, 0, _hedef.y)
		_yeni_hedef()
		if _r.randf() < 0.3:
			_dur = _r.randf_range(1.5, 5.0)
		return
	position += Vector3(yon.x, 0, yon.y) * adim
	rotation.y = lerp_angle(rotation.y, atan2(-yon.x, -yon.y), minf(1.0, delta * 6.0))
	_oynat(YURU_ANIM)
