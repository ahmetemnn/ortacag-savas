class_name SehirArayuz
extends HaritaArayuz
## Şehir sahnesinin arayüzü: kampanya pencerelerini (pazar, silahçı, taverna, arena...) aynen kullanır,
## harita çubuğu yerine küçük bir üst bilgi, joystick, etkileşim düğmesi ve mekân listesi gösterir.

var sahne: Node3D
var _yer: Label
var _bilgi: Label
var _etkilesim: Button
var _liste_b: Button
var _cik_b: Button
var _ayar_b: Button
var ortam := "sehir"
var joy_aktif := false
var joy_merkez := Vector2.ZERO
var joy_topuz := Vector2.ZERO

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_olcu = get_viewport().get_visible_rect().size
	_olcu_pay = GuvenliAlan.pay(_olcu)
	u = GuvenliAlan.arayuz_birimi(_olcu)
	var kenar := GuvenliAlan.pay(get_viewport().get_visible_rect().size)
	_tema = Tema.olustur(u)
	theme = _tema
	_yer = _yazi(Vector2(kenar.x + u * 0.3, kenar.y + u * 0.15), 0.42, Tema.ALTIN_ACIK)
	_yer.add_theme_font_override("font", Tema.baslik_fontu())
	_bilgi = _yazi(Vector2(kenar.x + u * 0.3, kenar.y + u * 0.75), 0.27, Tema.YAZI)
	_mesaj = _yazi(Vector2.ZERO, 0.32, Tema.ALTIN_ACIK)
	_mesaj.z_index = 10  # açık pencerenin üstünde de okunur
	_mesaj.anchor_right = 1.0
	_mesaj.offset_top = u * 1.4
	_mesaj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sag := HBoxContainer.new()
	sag.anchor_left = 1.0
	sag.anchor_right = 1.0
	sag.offset_left = -u * 9.2
	sag.offset_right = -u * 0.25 - kenar.x
	sag.offset_top = u * 0.2 + kenar.y
	sag.alignment = BoxContainer.ALIGNMENT_END
	sag.add_theme_constant_override("separation", int(u * 0.15))
	add_child(sag)
	_ayar_b = _dugme(sag, "Ayarlar", func():
		sahne._birak()
		AyarMenusu.ac(get_parent()))
	_liste_b = _dugme(sag, "Mekânlar", func(): sahne.mekan_listesi())
	_cik_b = _dugme(sag, "Haritaya dön", func(): sahne.cik())
	_etkilesim = _dugme(self, "", func(): sahne.etkiles())
	_etkilesim.anchor_top = 1.0
	_etkilesim.anchor_bottom = 1.0
	_taraf()
	if not Ayarlar.degisti.is_connected(_taraf):
		Ayarlar.degisti.connect(_taraf)
	_etkilesim.offset_top = -u * 1.7
	_etkilesim.offset_bottom = -u * 0.6
	_etkilesim.hide()

## Etkileşim düğmesi joystick'in karşı tarafında durur.
func _taraf() -> void:
	var x := GuvenliAlan.pay(get_viewport().get_visible_rect().size).x + u * 0.4
	_etkilesim.anchor_left = 0.0 if Ayarlar.solak else 1.0
	_etkilesim.anchor_right = _etkilesim.anchor_left
	_etkilesim.offset_left = x if Ayarlar.solak else -x - u * 4.2
	_etkilesim.offset_right = _etkilesim.offset_left + u * 4.2

func joy_bolgesinde(p: Vector2) -> bool:
	return p.x > size.x * 0.55 if Ayarlar.solak else p.x < size.x * 0.45

func _yazi(p: Vector2, boyut: float, renk: Color) -> Label:
	var l := Label.new()
	l.position = p
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", Tema.boy(u * boyut))
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", int(u * 0.08))
	add_child(l)
	return l

func _process(delta: float) -> void:
	_olcu_denetle()
	var K := Kampanya
	var serbest := not pencere_acik()
	for d in [_liste_b, _cik_b, _ayar_b, _yer, _bilgi]:
		d.visible = serbest
	if not serbest:
		_etkilesim.hide()
	if sahne != null and not sahne.y.is_empty():
		_yer.text = sahne.y["ad"]
		_bilgi.text = "%d altın  ·  %d. gün %02d:00  ·  moral %d  ·  %d gün yemek" % [K.altin, K.gun(), int(fmod(K.saat, 24.0)), int(K.moral), K.yiyecek_gunu()]
	if _mesaj_sure > 0.0:
		_mesaj_sure -= delta
		_mesaj.modulate.a = clampf(_mesaj_sure, 0.0, 1.0)
	queue_redraw()

func etkilesim_goster(metin: String) -> void:
	_etkilesim.visible = metin != "" and not pencere_acik()
	_etkilesim.text = metin

func _draw() -> void:
	if pencere_acik():
		return
	var m := joy_merkez if joy_aktif else Vector2(size.x - u * 1.9 if Ayarlar.solak else u * 1.9, size.y - u * 1.9)
	var y := joy_yaricap()
	draw_circle(m, y, Color(0, 0, 0, 0.25 if joy_aktif else 0.14))
	draw_arc(m, y, 0, TAU, 40, Color(Tema.ALTIN, 0.7 if joy_aktif else 0.35), maxf(2.0, u * 0.035))
	draw_circle(joy_topuz if joy_aktif else m, y * 0.42, Color(Tema.ALTIN, 0.65 if joy_aktif else 0.3))

func joy_yaricap() -> float:
	return u * 1.25

func _pencere_kapat() -> void:
	super()
	Ses.ortam_muzik(ortam, "sakin")

## Haritadaki pencerelerin "Geri" düğmeleri buraya gelir: şehirde pencere kapanır, sokağa dönülür.
func yerlesim_ac(_y: Dictionary) -> void:
	_pencere_kapat()
