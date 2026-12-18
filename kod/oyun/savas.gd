class_name Savas
extends Node3D
## Bir meydan savaşını yönetir: iki orduyu dizer, geri sayım, zafer / yenilgi, yeniden başlatma.

enum Evre { GERI_SAYIM, SAVAS, BITTI }

static var ornek: Savas

const MAVI := Color("3d5fb0")
const KIRMIZI := Color("a8322a")

var muttefik_sayisi := 10  # oyuncu hariç
var dusman_sayisi := 11
var muttefik_okcu := 5
var dusman_okcu := 5
var dusman_becerisi := 0.45
var muttefik_becerisi := 0.4

var evre := Evre.GERI_SAYIM
var evre_suresi := 0.0
var kazandi := false
var oldurulen := 0
var oyuncu: Oyuncu
var muttefik_canli := 0
var dusman_canli := 0
var _kok: Node3D
var _oyuncu_olum := -1.0

func _ready() -> void:
	ornek = self

func savasiyor() -> bool: return evre == Evre.SAVAS
func geri_sayimda() -> bool: return evre == Evre.GERI_SAYIM
func bitti() -> bool: return evre == Evre.BITTI

func baslat() -> void:
	if _kok != null:
		remove_child(_kok)
		_kok.queue_free()
	_kok = Node3D.new()
	_kok.name = "Ordular"
	add_child(_kok)
	oldurulen = 0
	_oyuncu_olum = -1.0

	oyuncu = Oyuncu.olustur(0, MAVI)
	_kok.add_child(oyuncu)
	oyuncu.global_position = Vector3(0, 0.1, 14)
	oyuncu.savasci.isabet_etti.connect(func(h: Savasci, _m): if not h.canli(): oldurulen += 1)

	_hat(0, muttefik_sayisi, 14.0, 0.0, "paladin", MAVI, "Müttefik", muttefik_becerisi, true)
	_hat(1, dusman_sayisi, -14.0, PI, "sovalye", KIRMIZI, "Düşman", dusman_becerisi, false)
	_okcu_hatti(0, muttefik_okcu, 21.0, 0.0, MAVI, "Müttefik okçu", 0.5)
	_okcu_hatti(1, dusman_okcu, -21.0, PI, KIRMIZI, "Düşman okçu", 0.55)
	_say()
	evre = Evre.GERI_SAYIM
	evre_suresi = 0.0
	Ses.cal_2d("boru")
	Ses.savas_ugultusu(false)

func _okcu_hatti(takim: int, sayi: int, z: float, yon: float, renk: Color, ad: String, beceri: float) -> void:
	for i in sayi:
		var x := (i - (sayi - 1) * 0.5) * 3.0
		var o := Okcu.olustur(takim, renk, "%s %d" % [ad, i + 1], beceri)
		_kok.add_child(o)
		o.global_position = Vector3(x + randf_range(-0.4, 0.4), 0.1, z + randf_range(-0.5, 0.5))
		o.rotation.y = yon

func _hat(takim: int, sayi: int, z: float, yon: float, model: String, renk: Color, ad: String, beceri: float, orta_bos: bool) -> void:
	var aralik := 2.0
	var sira := 0
	for i in sayi:
		var s := sira
		sira += 1
		if orta_bos and s == 0:
			s = sira
			sira += 1
		var kayma := (s + 1) / 2 * (-1 if s % 2 == 0 else 1)
		var p := Vector3(kayma * aralik + randf_range(-0.3, 0.3), 0.1, z + randf_range(-0.4, 0.4))
		var a := Asker.olustur(model, takim, renk, "%s %d" % [ad, i + 1], beceri)
		_kok.add_child(a)
		a.global_position = p
		a.rotation.y = yon

func _say() -> void:
	var m := 0
	var d := 0
	for s in Savasci.hepsi:
		if not s.canli():
			continue
		if s.takim == 0: m += 1
		else: d += 1
	muttefik_canli = m
	dusman_canli = d

func _process(delta: float) -> void:
	evre_suresi += delta
	match evre:
		Evre.GERI_SAYIM:
			if evre_suresi >= 3.0:
				evre = Evre.SAVAS
				evre_suresi = 0.0
				Ses.savas_ugultusu(true)
		Evre.SAVAS:
			_say()
			if dusman_canli == 0:
				_bitir(true)
			elif muttefik_canli == 0:
				_bitir(false)
			elif not oyuncu.savasci.canli():
				if _oyuncu_olum < 0.0:
					_oyuncu_olum = 0.0
				_oyuncu_olum += delta
				if _oyuncu_olum > 3.0:
					_bitir(false)

func _bitir(k: bool) -> void:
	kazandi = k
	Ses.savas_ugultusu(false)
	Ses.cal_2d("zafer" if k else "yenilgi")
	evre = Evre.BITTI
	evre_suresi = 0.0
