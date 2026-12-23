class_name Rehber
extends PanelContainer
## Haritadaki ilk günlerin rehberi: sırayla küçük işler gösterir, yapılınca kendiliğinden ilerler.
## İlerleme kampanya kaydında değil Ayarlar'dadır; eski oyuncuya kendiliğinden açılmaz.
const ADIMLAR := [
	["yuru", "Haritada boş bir yere dokun. Ordun oraya yürür, zaman da akmaya başlar."],
	["yerlesim", "Yakındaki bir köye ya da şehre dokun. Ordun varınca kapısı açılır."],
	["asker", "Bir köyden asker topla. Her asker her gün maaş ve yemek ister."],
	["ordu", "Alttaki Ordu düğmesine bas. Askerlerini, maaşlarını ve moralini gör."],
	["zaman", "Alttaki çift oka bas, zamanı hızlandır. İki çizgili düğme zamanı durdurur."],
	["zafer", "Küçük bir haydut çetesi bul ve yen. Önce mevcutlarına bak: senden az olsunlar."],
]
const BITTI := 99

static var ornek: Rehber
var ui: HaritaArayuz
var _baslik: Label
var _metin: Label
var _adim := -1
var _konum := Vector2.ZERO
var _asker := 0

## Haydut statüsünde çeteler dosttur: hedef başka bir ordudur.
static func metin(adim: int) -> String:
	if ADIMLAR[adim][0] == "zafer" and Kampanya.statu == "haydut":
		return "Yolda zayıf bir kervan ya da ordu bul ve yen. Önce mevcutlarına bak: senden az olsunlar."
	return ADIMLAR[adim][1]

static func acik() -> bool:
	return Ayarlar.rehber_adim < ADIMLAR.size()

## Oyunun herhangi bir yerinden: sıradaki iş buysa adım tamamlanır.
static func oldu(is_: String) -> void:
	if acik() and ADIMLAR[maxi(0, Ayarlar.rehber_adim)][0] == is_:
		Ayarlar.rehber_adim = maxi(0, Ayarlar.rehber_adim) + 1
		if not acik():
			Ayarlar.rehber_adim = BITTI
		Ayarlar.kaydet()
		if is_instance_valid(ornek):
			ornek.tamamlandi()

func _init(a: HaritaArayuz) -> void:
	ui = a

func _ready() -> void:
	ornek = self
	var u := ui.u
	var pay := GuvenliAlan.pay(get_viewport().get_visible_rect().size)
	add_theme_stylebox_override("panel", Tema.panel(u, false, 0.92))
	position = Vector2(pay.x + u * 0.25, pay.y + u * 0.75)
	custom_minimum_size = Vector2(u * 6.2, 0)
	var v := VBoxContainer.new()
	add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	_baslik = Label.new()
	_baslik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_baslik.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	_baslik.add_theme_font_size_override("font_size", Tema.boy(u * 0.26))
	h.add_child(_baslik)
	var g := Button.new()
	g.name = "RehberKapat"
	g.text = "Rehberi kapat"
	g.focus_mode = Control.FOCUS_NONE
	g.add_theme_font_size_override("font_size", Tema.boy(u * 0.2))
	g.custom_minimum_size = Vector2(u * 1.7, u * 0.6)
	g.pressed.connect(func():
		Ayarlar.ata("rehber_adim", BITTI)
		hide())
	h.add_child(g)
	_metin = Label.new()
	_metin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_metin.custom_minimum_size = Vector2(u * 5.8, 0)
	_metin.add_theme_font_size_override("font_size", Tema.boy(u * 0.27))
	v.add_child(_metin)
	for c in [self, v, h, _baslik, _metin]:  # altındaki harita dokunulabilir kalsın
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goster()

func _goster() -> void:
	_adim = maxi(0, Ayarlar.rehber_adim)
	if not acik():
		return
	_baslik.text = "Rehber %d/%d" % [_adim + 1, ADIMLAR.size()]
	_metin.text = metin(_adim)
	reset_size()
	if not Kampanya.ordular.is_empty():
		_konum = Kampanya.oyuncu()["konum"]
		_asker = Kampanya.toplam(Kampanya.oyuncu()["birlik"])

func tamamlandi() -> void:
	ui.kisa_mesaj("Rehber bitti. Yolun açık olsun!" if not acik() else "Güzel, sıradaki iş hazır.", 2.5)
	_goster()

func _process(_d: float) -> void:
	var K := Kampanya
	visible = acik() and K.aktif and not K.ordular.is_empty() and not ui.pencere_acik()
	if not acik() or K.ordular.is_empty():
		return
	if _adim != maxi(0, Ayarlar.rehber_adim):
		_goster()
	var o: Dictionary = K.oyuncu()
	var n: int = K.toplam(o["birlik"])
	_asker = mini(_asker, n)  # ölen ya da dağılan asker sayılmaz, sonraki alım yine geçer
	match ADIMLAR[_adim][0]:
		"yuru":
			if (o["konum"] as Vector2).distance_to(_konum) > 2.0:
				oldu("yuru")
		"asker":
			if n > _asker:
				oldu("asker")
		"zaman":
			if is_instance_valid(HaritaSahne.ornek) and HaritaSahne.ornek.zaman_hizi == 3:
				oldu("zaman")
