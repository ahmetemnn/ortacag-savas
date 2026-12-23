class_name Hakkinda
extends PanelContainer
## Ayarlar → Hakkında: yapımcılar, üçüncü taraf lisansları ve gizlilik. LISANSLAR.md ve GIZLILIK.md ile aynı bilgiyi verir.

const BOLUMLER := [
	["Gizlilik", "Oyun hesap istemez, reklam göstermez, izleme yapmaz ve hiçbir yere veri göndermez. Kayıtların, ayarların ve hata raporun yalnız bu cihazda durur. Raporu ya da kayıt dosyasını ancak sen dışarı çıkarırsın. Sayfayı sunan GitHub Pages, her web sitesi gibi bağlantı kayıtları tutabilir."],
	["Sesler ve müzik", "OpenGameArt yapımcıları, hepsi CC0: RandomMind (müzikler), StarNinjas, HaelDB, rubberduck, artisticdude, TinyWorlds, thebardofblasphemy, ezduzziteh, eXpl0it3r, yd. Kırpıldı ve düzeyleri değiştirildi."],
	["Simgeler", "game-icons.net yapımcıları (Lorc, Delapouite ve katkı verenler), CC BY 3.0. Renkleri değiştirildi.\ncreativecommons.org/licenses/by/3.0"],
	["Karakterler ve hareketler", "Adobe Mixamo"],
	["At modeli", "Quaternius, CC0"],
	["Dokular, kayalar, eşyalar ve gökyüzü", "Poly Haven, CC0"],
	["Yazı tipleri", "Cinzel ve Alegreya Sans, SIL Open Font License 1.1\nopenfontlicense.org"],
	["Sesler ve müzik", "Bu oyun için kodla üretildi."],
]
var _u := 80.0

func _init(u: float) -> void:
	_u = u

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var b := get_viewport().get_visible_rect().size
	var pay := GuvenliAlan.pay(b)
	position = Vector2(pay.x + _u * 0.5, pay.y + _u * 0.2)
	size = Vector2(b.x - pay.x * 2.0 - _u, b.y - pay.y - pay.z - _u * 0.4)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(_u * 0.12))
	add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var l := _yazi(h, "Hakkında · Sürüm %s" % AnaSahne.SURUM, Tema.ALTIN_ACIK)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var d := Button.new()
	d.text = "Kapat"
	d.custom_minimum_size = Vector2(_u * 1.5, _u * 0.55)
	d.pressed.connect(queue_free)
	h.add_child(d)
	var k := ScrollContainer.new()
	k.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	k.scroll_deadzone = int(_u * 0.1)
	v.add_child(k)
	var ic := VBoxContainer.new()
	ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ic.add_theme_constant_override("separation", int(_u * 0.06))
	k.add_child(ic)
	for x in BOLUMLER:
		_yazi(ic, x[0], Tema.ALTIN_ACIK)
		_yazi(ic, x[1], Tema.YAZI)
	# Motorun ve içindeki kütüphanelerin lisansı özgün diliyle gösterilir
	_yazi(ic, "Oyun motoru: Godot Engine", Tema.ALTIN_ACIK)
	_yazi(ic, "godotengine.org/license\n\n" + Engine.get_license_text(), Tema.SOLUK).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var ucuncu: PackedStringArray = []
	for c in Engine.get_copyright_info():
		var lis := {}
		for p in c["parts"]:
			lis[p["license"]] = true
		ucuncu.append("%s · %s" % [c["name"], ", ".join(lis.keys())])
	_yazi(ic, "\n".join(ucuncu), Tema.SOLUK).auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED

func _yazi(kok: Control, metin: String, renk: Color) -> Label:
	var l := Label.new()
	l.text = metin
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", renk)
	kok.add_child(l)
	return l

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
