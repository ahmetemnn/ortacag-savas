class_name Dokunmatik
extends Node
## Dokunmatik kontroller (yatay ekran, koordinatlar ekran pikseli, y aşağı):
## Yerler DugmeDuzeni'nden gelir; solak düzende sol ve sağ yer değiştirir.
##  - Sol bölge: yüzen joystick (yürüme)
##  - Sağ bölge: parmakla sürükleyerek bakış
##  - SALDIR: bas, yön için kaydır (yukarı tepeden, sol, sağ, aşağı dürtme),
##    basılı tut = güç topla, bırak = vur. Kaydırmadan dokunursan son yön kullanılır.
##  - BLOK: basılı tut, kaydırarak blok yönünü seç.
##  - KAMERA: birinci / üçüncü şahıs arası geçiş.
## Bilgisayarda: WASD, fare ile bakış, sol tık saldırı, sağ tık blok, V kamera.

const Cubuk := preload("res://kod/oyuncu/joystick.gd")
static var ornek: Dokunmatik

var hareket := Vector2.ZERO
var bakis := Vector2.ZERO  # bu karede derece cinsinden

var saldiri_iptal := false
var saldiri_basildi := false
var saldiri_tutuluyor := false
var saldiri_birakildi := false
var saldiri_kaydirma := Vector2.ZERO
var blok_tutuluyor := false
var blok_kaydirma := Vector2.ZERO
var kamera_degisti := false
## Seçilen emir (Birlik.Emir), yoksa -1. Savaş yöneticisi okuyup sıfırlar.
var emir_secimi := -1
## Seçilen grup (0 hepsi, 1 piyade, 2 okçu, 3 süvari), yoksa -1.
var grup_secimi := -1
var duzen_istendi := false
var devral_istendi := false
var nara_istendi := false

## Bütün komutlar tek bir "Komutlar" düğmesinin arkasında: basınca panel açılır.
var komut_acik := false
var emir_sayfasi := 0
var taktik_harita: TaktikHarita
var _onceki_fare := Input.MOUSE_MODE_VISIBLE
var _harita_fare_birak := false

func harita_alani() -> Rect2:
	return DugmeDuzeni.alan("harita", get_viewport().get_visible_rect().size)

func harita_ac(s: Savas) -> bool:
	if taktik_harita != null or not is_instance_valid(s) or not s.savasiyor() or s.mevzi != null or s.kurulum.get("turnuva", false) or not is_instance_valid(s.oyuncu) or not s.oyuncu.savasci.canli():
		return false
	taktik_harita = TaktikHarita.new()
	taktik_harita.boyut(get_viewport().get_visible_rect().size)
	komut_acik = false
	emir_secimi = -1
	grup_secimi = -1
	taktik = -1
	duzen_istendi = false
	nara_istendi = false
	devral_istendi = false
	ayar_istendi = false
	sifirla()
	_onceki_fare = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Ayarlar.taktik_zaman(true)
	return true

func harita_kapat() -> void:
	if taktik_harita == null:
		return
	if taktik_harita.parmak == -2:
		_harita_fare_birak = true
	taktik_harita = null
	Ayarlar.taktik_zaman(false)
	Input.mouse_mode = _onceki_fare
	sifirla()

func _exit_tree() -> void:
	harita_kapat()

func _harita_yavas() -> void:
	Ayarlar.taktik_yavas = not Ayarlar.taktik_yavas
	Ayarlar.taktik_zaman(true)
	Ayarlar.kaydet()

func _harita_girdi(s: Savas, e: InputEvent) -> void:
	var h := taktik_harita
	h.boyut(get_viewport().get_visible_rect().size)
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_M, KEY_ESCAPE]:
			harita_kapat()
		elif e.keycode == KEY_Y:
			_harita_yavas()
	elif e is InputEventScreenDrag:
		h.surukle(e.index, e.position)
	elif e is InputEventMouseMotion:
		h.surukle(-2, e.position)
	elif e is InputEventScreenTouch or (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT):
		var i: int = e.index if e is InputEventScreenTouch else -2
		if e is InputEventScreenTouch:
			_dokunma_var = true
		if e.pressed:
			if h.parmak == -1 and h.kapat_alani().has_point(e.position):
				_harita_fare_birak = e is InputEventMouseButton
				harita_kapat()
			elif h.parmak == -1 and h.yavas_alani().has_point(e.position):
				_harita_yavas()
			else:
				h.bas(s, i, e.position)
		else:
			h.bitir(s, i, e.position, e.canceled if e is InputEventScreenTouch else false)


## Komut panelindeki bir yer (birim cinsinden): çentik payı ve solak kayması eklenir.
func _panel_yeri(x: float, y: float, en: float, boy: float) -> Rect2:
	var b := get_viewport().get_visible_rect().size
	var u := birim()
	return Rect2(DugmeDuzeni.sol_kayma(b, DugmeDuzeni.PANEL_EN) + u * x, DugmeDuzeni.ust(b) + u * y, u * en, u * boy)

func joy_bolgesinde(p: Vector2) -> bool:
	var en := get_viewport().get_visible_rect().size.x
	return p.x > en * 0.58 if Ayarlar.solak else p.x < en * 0.42

func emir_sayfa_sayisi() -> int:
	return ceili(float(Savas.EMIR_ADLARI.size()) / 4.0)

func emir_sayfa_alani() -> Rect2:
	return _panel_yeri(3.65, 3.0, 0.89, 0.5)

func emir_sayfa_degistir() -> void:
	emir_sayfasi = (emir_sayfasi + 1) % maxi(1, emir_sayfa_sayisi())
var taktik := -1

func taktik_alani(i: int) -> Rect2:
	return _panel_yeri(0.3 + i * 1.46, 3.6, 1.38, 0.53)


func komut_alani() -> Rect2:
	return DugmeDuzeni.alan("komut", get_viewport().get_visible_rect().size)

## Açık komut panelinin arka planı (grup, emir, düzen ve nara satırları).
func komut_paneli() -> Rect2:
	return DugmeDuzeni.komut_paneli(get_viewport().get_visible_rect().size)

## Panelin son satırında "Nara" düğmesi: yakındaki askerleri toparlar.
func nara_alani() -> Rect2:
	return _panel_yeri(2.05, 3.0, 1.5, 0.5)

## Oyuncu ölünce ekranın ortasında "askerine geç" düğmesi.
func devral_alani() -> Rect2:
	var b := get_viewport().get_visible_rect().size
	var u := birim()
	return Rect2(b.x * 0.5 - u * 1.9, b.y * 0.58, u * 3.8, u * 0.8)
## Ayarlar düğmesine basıldı (HUD menüyü açar).
var ayar_istendi := false
## Kılıç / yay geçişi istendi.
var silah_degisti := false
var silah_istegi := -1  # 0 yakın silah, 1 yay
## Klavye kısayolları listesi (H)
var kisayol_acik := false
## Ata bin / attan in istendi; düğme yalnız binilebilir at yakındayken görünür.
var binek_degisti := false
var binek_gorunur := false
## Tekme (kalkanın arkasındaki rakibi sendeletir).
var tekme_basildi := false

var joy_aktif := false
var joy_merkez := Vector2.ZERO
var joy_topuz := Vector2.ZERO

var hassasiyet := 0.17

var _joy := -1
var _bak := -1
var _saldiri := -1
var _blok := -1
var _bak_son := Vector2.ZERO
var _saldiri_bas := Vector2.ZERO
var _blok_bas := Vector2.ZERO
var _fare_yon := Vector2.ZERO
var _dokunma_var := false
## Test sürücüsü girdiyi kendisi verir; klavye okuması devre dışı kalır.
var disaridan_surulur := false

func _ready() -> void:
	ornek = self

func birim() -> float:
	return DugmeDuzeni.birim(get_viewport().get_visible_rect().size)

func joy_yaricap() -> float:
	return birim() * 0.9

func saldiri_alani() -> Rect2:
	return DugmeDuzeni.alan("saldiri", get_viewport().get_visible_rect().size)

func blok_alani() -> Rect2:
	return DugmeDuzeni.alan("blok", get_viewport().get_visible_rect().size)

## BLOK düğmesinin üstünde küçük tekme düğmesi.
func tekme_alani() -> Rect2:
	return DugmeDuzeni.alan("tekme", get_viewport().get_visible_rect().size)

func kamera_alani() -> Rect2:
	return DugmeDuzeni.alan("kamera", get_viewport().get_visible_rect().size)

## Panelde emir düğmeleri: Tut, İlerle, Saldır, Takip (Birlik.Emir sırasıyla)
func emir_alani(i: int) -> Rect2:
	return _panel_yeri(0.3 + i * 1.1, 2.4, 1.02, 0.52)

## Panelin ilk satırında grup seçimi: Hepsi, Piyade, Okçu, Süvari.
func grup_alani(i: int) -> Rect2:
	return _panel_yeri(0.3 + i * 1.1, 1.8, 1.02, 0.52)

## Panelin son satırında saf düzeni düğmesi.
func duzen_alani() -> Rect2:
	return _panel_yeri(0.3, 3.0, 1.65, 0.5)

## Sağ üstte ayarlar (dişli) düğmesi, kamera düğmesinin solunda.
func ayar_alani() -> Rect2:
	return DugmeDuzeni.alan("ayar", get_viewport().get_visible_rect().size)

## Kamera düğmesinin altında silah (kılıç / yay) düğmesi.
func silah_alani() -> Rect2:
	return DugmeDuzeni.alan("silah", get_viewport().get_visible_rect().size)

## Silah düğmesinin altında ata bin / in düğmesi.
func binek_alani() -> Rect2:
	return DugmeDuzeni.alan("binek", get_viewport().get_visible_rect().size)

## Menü açılırken yarım kalan dokunuşları unut (joystick takılı kalmasın).
func _notification(olay: int) -> void:
	if olay == NOTIFICATION_APPLICATION_FOCUS_OUT or olay == NOTIFICATION_APPLICATION_PAUSED:
		harita_kapat()
		sifirla()
		# Bu istekler kare_sonu yerine tüketen sistemde temizlenir.
		# Kesinti sırasında okunmazlarsa dönüşte eski bir emir verilmesin.
		emir_secimi = -1
		grup_secimi = -1
		taktik = -1
		duzen_istendi = false
		devral_istendi = false
		nara_istendi = false
		ayar_istendi = false
		komut_acik = false

func sifirla() -> void:
	kare_sonu()
	saldiri_iptal = true
	saldiri_kaydirma = Vector2.ZERO
	blok_kaydirma = Vector2.ZERO
	_joy = -1; _bak = -1; _saldiri = -1; _blok = -1
	joy_aktif = false; hareket = Vector2.ZERO
	saldiri_tutuluyor = false; blok_tutuluyor = false
	kisayol_acik = false

var _blok_kilitliydi := false
var blok_basildi := false  # bu karede BLOK düğmesine dokunuldu

## Kilit yalnız kılıçta geçerli: yayda aynı düğme nefes tutar ve basılı tutulur.
func blok_kilitli() -> bool:
	return Ayarlar.blok_kilit and not (is_instance_valid(Savas.ornek) and is_instance_valid(Savas.ornek.oyuncu) and Savas.ornek.oyuncu.yay_elde)

func blok_birak() -> void:
	blok_tutuluyor = false
	blok_kaydirma = Vector2.ZERO

func esik() -> float:
	return birim() * 0.28

func dokunmatik_mi() -> bool:
	return _dokunma_var or OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android")

# Kare başına sıfırlananlar oyuncu tarafından okunduktan sonra temizlenir.
func kare_sonu() -> void:
	saldiri_iptal = false
	saldiri_basildi = false
	saldiri_birakildi = false
	kamera_degisti = false
	silah_degisti = false
	silah_istegi = -1
	blok_basildi = false
	binek_degisti = false
	tekme_basildi = false
	bakis = Vector2.ZERO

func _input(e: InputEvent) -> void:
	var s := Savas.ornek
	if taktik_harita != null:
		if is_instance_valid(s) and s.savasiyor() and is_instance_valid(s.oyuncu) and s.oyuncu.savasci.canli():
			_harita_girdi(s, e)
		else:
			harita_kapat()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseButton and _harita_fare_birak and e.button_index == MOUSE_BUTTON_LEFT:
		_harita_fare_birak = false
		if not e.pressed:
			return
	if is_instance_valid(s) and s.savasiyor():
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_M:
			harita_ac(s)
			get_viewport().set_input_as_handled()
			return
		if e is InputEventScreenTouch and e.pressed and not e.canceled and harita_alani().has_point(e.position) and harita_ac(s):
			_dokunma_var = true
			get_viewport().set_input_as_handled()
			return
	if is_instance_valid(s) and s.mevzi != null:
		s.mevzi.boyut(get_viewport().get_visible_rect().size)
		if e is InputEventScreenTouch and e.pressed:
			_dokunma_var = true
			s.mevzi.dokun(s, e.position)
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			s.mevzi.dokun(s, e.position)
		elif e is InputEventKey and e.pressed and not e.echo:
			if e.keycode == KEY_ENTER:
				s.mevzi_onayla()
			elif e.keycode == KEY_ESCAPE:
				ayar_istendi = true
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		_dokunma_var = true
		_dokunus(e)
	elif e is InputEventScreenDrag:
		_dokunma_var = true
		_surukleme(e)
	else:
		_masaustune_don(e)
	if not _dokunma_var and not (e is InputEventScreenTouch or e is InputEventScreenDrag):
		_fare_klavye(e)

func _dokunus(e: InputEventScreenTouch) -> void:
	var p := e.position
	if e.pressed and not e.canceled:
		var emir_dugmesi := -1
		var emirsiz: bool = Savas.ornek != null and Savas.ornek.kurulum.get("turnuva", false)
		var panel := komut_acik and not emirsiz
		if panel:
			if emir_sayfa_alani().has_point(p):
				emir_sayfa_degistir()
				return
			for i in 3:
				if taktik_alani(i).has_point(p):
					taktik = i
					komut_acik = false
					return
		for i in 4:
			if panel and emir_alani(i).grow(birim() * 0.04).has_point(p):
				emir_dugmesi = emir_sayfasi * 4 + i
		var grup_dugmesi := -1
		for i in 4:
			if panel and grup_alani(i).grow(birim() * 0.03).has_point(p):
				grup_dugmesi = i
		if Savas.ornek != null and Savas.ornek.devir_adayi != null and devral_alani().has_point(p):
			devral_istendi = true
		elif not emirsiz and komut_alani().grow(birim() * 0.05).has_point(p):
			komut_acik = not komut_acik
		elif emir_dugmesi >= 0:
			emir_secimi = emir_dugmesi
			komut_acik = false  # emir verildi: panel kapanır
		elif grup_dugmesi >= 0:
			grup_secimi = grup_dugmesi
		elif panel and duzen_alani().grow(birim() * 0.04).has_point(p):
			duzen_istendi = true
		elif panel and nara_alani().grow(birim() * 0.04).has_point(p):
			nara_istendi = true
			komut_acik = false
		elif panel and komut_paneli().has_point(p):
			pass  # panelin boş yerine dokunuş joystick'e / bakışa gitmesin
		elif kamera_alani().has_point(p):
			kamera_degisti = true
		elif ayar_alani().grow(birim() * 0.05).has_point(p):
			ayar_istendi = true
		elif not emirsiz and silah_alani().grow(birim() * 0.05).has_point(p):
			silah_degisti = true
		elif tekme_alani().has_point(p):
			tekme_basildi = true
		elif binek_gorunur and binek_alani().grow(birim() * 0.05).has_point(p):
			binek_degisti = true
		elif _saldiri < 0 and saldiri_alani().grow(birim() * 0.15).has_point(p):
			_saldiri = e.index; _saldiri_bas = p
			saldiri_basildi = true; saldiri_tutuluyor = true; saldiri_kaydirma = Vector2.ZERO
		elif _blok < 0 and blok_alani().grow(birim() * 0.15).has_point(p):
			_blok = e.index; _blok_bas = p
			blok_basildi = true
			_blok_kilitliydi = blok_tutuluyor and not saldiri_tutuluyor  # vuruş sırasında dokunuş sahte hamledir
			blok_tutuluyor = true; blok_kaydirma = Vector2.ZERO
		elif _joy < 0 and joy_bolgesinde(p):
			_joy = e.index; joy_merkez = p; joy_topuz = p; joy_aktif = true
		elif _bak < 0:
			_bak = e.index; _bak_son = p
	else:
		if e.index == _saldiri:
			_saldiri = -1
			saldiri_tutuluyor = false
			saldiri_birakildi = not e.canceled
			if e.canceled:
				saldiri_iptal = true
				saldiri_basildi = false
				saldiri_kaydirma = Vector2.ZERO
		elif e.index == _blok:
			_blok = -1
			# Kilitliyken kısa dokunuş gardı indirir, kaydırmak yalnız yönü değiştirir
			if not blok_kilitli() or e.canceled or (_blok_kilitliydi and blok_kaydirma.length() < esik()):
				blok_birak()
		elif e.index == _joy:
			_joy = -1; joy_aktif = false; hareket = Vector2.ZERO
		elif e.index == _bak:
			_bak = -1

func _surukleme(e: InputEventScreenDrag) -> void:
	var p := e.position
	if e.index == _saldiri:
		saldiri_kaydirma = p - _saldiri_bas
	elif e.index == _blok:
		blok_kaydirma = p - _blok_bas
	elif e.index == _joy:
		var r := joy_yaricap()
		var fark := p - joy_merkez
		joy_topuz = joy_merkez + fark.limit_length(r) if fark.is_finite() else joy_merkez
		hareket = Cubuk.hareket(fark, r)
	elif e.index == _bak:
		var olcek := 720.0 / maxf(1.0, get_viewport().get_visible_rect().size.y)
		var dd := (p - _bak_son) * hassasiyet * Ayarlar.hassasiyet * olcek
		if Ayarlar.dikey_ters:
			dd.y = -dd.y
		bakis += dd
		_bak_son = p

## Dokunmatik ekranlı bilgisayarda fare ya da klavyeye geçilince parmak düğmeleri kalkar.
func _masaustune_don(e: InputEvent) -> void:
	if not _dokunma_var or OS.has_feature("mobile") or OS.has_feature("web_ios") or OS.has_feature("web_android"):
		return
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if e is InputEventKey or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0):
		_dokunma_var = false
		sifirla()

## Tarayıcı Esc ile fare kilidini kendisi çözer: basılı kalan saldırı ve blok bırakılır.
var _kilitliydi := false
var _kilit_an := 0
func _kilit_izle() -> void:
	var kilitli := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if _kilitliydi and not kilitli and not dokunmatik_mi():
		sifirla()
	elif kilitli and not _kilitliydi:
		_kilit_an = Time.get_ticks_msec()
	_kilitliydi = kilitli

func fare_serbest() -> bool:
	return not dokunmatik_mi() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED

func _fare_klavye(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		# Kilit anında tarayıcı imlecin eski yerinden farkı da hareket diye yollar: bakış sıçramasın
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and _kilitliydi and Time.get_ticks_msec() - _kilit_an > 150:
			bakis += e.relative * 0.12 * Ayarlar.hassasiyet
		_fare_yon = _fare_yon.lerp(e.relative, 0.35)
		if blok_tutuluyor and _fare_yon.length() > 2.0:
			blok_kaydirma = _fare_yon.normalized() * 100.0
	elif e is InputEventMouseButton:
		if e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed:
				saldiri_basildi = true; saldiri_tutuluyor = true
				saldiri_kaydirma = _fare_yon.normalized() * 100.0 if _fare_yon.length() > 1.0 else Vector2.ZERO
			else:
				saldiri_tutuluyor = false; saldiri_birakildi = true
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			blok_tutuluyor = e.pressed
			blok_kaydirma = Vector2.ZERO
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE and kisayol_acik:
			kisayol_acik = false
		elif e.keycode == KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			ayar_istendi = true
		elif e.keycode == KEY_H:
			kisayol_acik = not kisayol_acik
		elif e.keycode >= KEY_F1 and e.keycode <= KEY_F4:
			emir_secimi = e.keycode - KEY_F1
			get_viewport().set_input_as_handled()
		elif e.keycode == KEY_V:
			kamera_degisti = true
		elif e.keycode == KEY_Q:
			silah_degisti = true
		elif e.keycode == KEY_F:
			binek_degisti = true
		elif e.keycode == KEY_E:
			tekme_basildi = true
		elif komut_acik and e.keycode >= KEY_1 and e.keycode <= KEY_4:
			emir_secimi = e.keycode - KEY_1 + emir_sayfasi * 4
		elif e.keycode in [KEY_1, KEY_2]:
			silah_istegi = e.keycode - KEY_1
		elif e.keycode == KEY_3:
			binek_degisti = true
		elif e.keycode >= KEY_5 and e.keycode <= KEY_8:
			grup_secimi = e.keycode - KEY_5
		elif e.keycode == KEY_9:
			duzen_istendi = true
		elif e.keycode in [KEY_Z, KEY_X, KEY_B]:
			taktik = [KEY_Z, KEY_X, KEY_B].find(e.keycode)
			komut_acik = false
		elif e.keycode == KEY_PAGEDOWN and komut_acik:
			emir_sayfa_degistir()
		elif e.keycode == KEY_C:
			komut_acik = not komut_acik
		elif e.keycode == KEY_R:
			nara_istendi = true
		elif e.keycode == KEY_SPACE or e.keycode == KEY_ENTER:
			devral_istendi = true

func _process(_d: float) -> void:
	_kilit_izle()
	if taktik_harita != null:
		var s := Savas.ornek
		if not is_instance_valid(s) or not s.savasiyor() or not is_instance_valid(s.oyuncu) or not s.oyuncu.savasci.canli():
			harita_kapat()
		else:
			hareket = Vector2.ZERO
			bakis = Vector2.ZERO
			return
	if not _dokunma_var and not disaridan_surulur:
		var h := Vector2(
			float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
			float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
		hareket = h.limit_length(1.0)

## Ekran kaydırmasını yöne çevirir (y aşağı).
static func kaydirmadan_yon(v: Vector2) -> int:
	if absf(v.x) > absf(v.y):
		return Savasci.Yon.SOL if v.x < 0 else Savasci.Yon.SAG
	return Savasci.Yon.TEPE if v.y < 0 else Savasci.Yon.DURT
