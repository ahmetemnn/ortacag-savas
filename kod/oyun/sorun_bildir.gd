class_name SorunBildir
extends PanelContainer
## Ayarlar içinden açılan tanı raporu: oyuncu ne paylaşacağını görür, kopyalar ya da dosyaya kaydeder.

const NOT_ := "Bu rapor yalnız cihazında durur, kendiliğinden gönderilmez. Sorun anlatırken ne yaptığını da ekle."
var _metin := ""
var _durum: Label
var _yazi: Label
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
	h.add_theme_constant_override("separation", int(_u * 0.12))
	v.add_child(h)
	for t in [["Kopyala", kopyala], ["Dosyaya kaydet", dosyaya], ["Metni seç", metni_sec], ["Temizle", _temizle], ["Kapat", queue_free]]:
		if t[0] == "Metni seç" and not OS.has_feature("web"):
			continue
		var d := Button.new()
		d.text = t[0]
		d.custom_minimum_size = Vector2(_u * 1.5, _u * 0.55)
		d.pressed.connect(t[1])
		h.add_child(d)
	_durum = Label.new()
	_durum.text = NOT_
	_durum.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_durum.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	v.add_child(_durum)
	var k := ScrollContainer.new()
	k.size_flags_vertical = Control.SIZE_EXPAND_FILL
	k.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(k)
	_yazi = Label.new()
	_yazi.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED  # rapor her dilde aynı
	_yazi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	k.add_child(_yazi)
	_doldur()

func _doldur() -> void:
	_metin = Tani.ornek.rapor() if Tani.ornek != null else "Tanı kaydı yok."
	_yazi.text = _metin

func _temizle() -> void:
	if Tani.ornek != null:
		Tani.ornek.temizle()
	_doldur()
	_durum.text = "Kayıt temizlendi."

func kopyala() -> void:
	if not OS.has_feature("web"):
		DisplayServer.clipboard_set(_metin)
		_durum.text = "Kopyalandı."
		return
	# Tarayıcı izin vermeyebilir: sonucu bekleyip doğrusunu söyle.
	JavaScriptBridge.eval("window.__kopya='';try{navigator.clipboard.writeText(%s).then(function(){window.__kopya='1'},function(){window.__kopya='0'})}catch(e){window.__kopya='0'}" % JSON.stringify(_metin), true)
	await get_tree().create_timer(0.6, true, false, true).timeout
	if is_inside_tree():
		_durum.text = "Kopyalandı." if str(JavaScriptBridge.eval("window.__kopya", true)) == "1" else "Tarayıcı kopyalamaya izin vermedi. Metni seç düğmesini dene."

## Pano ve indirme engellenirse: telefonun kendi seçimiyle kopyalanabilen tarayıcı metin kutusu.
func metni_sec() -> void:
	JavaScriptBridge.eval("(function(){var k=document.createElement('div');k.style.cssText='position:fixed;inset:0;z-index:9999;background:#1a120b;padding:12px 60px;display:flex;flex-direction:column;gap:8px';var b=document.createElement('button');b.textContent=%s;b.style.cssText='font-size:18px;padding:10px';b.onclick=function(){k.remove()};var t=document.createElement('textarea');t.readOnly=true;t.style.cssText='flex:1;font-size:16px;background:#f0e2c0;user-select:text;-webkit-user-select:text';t.value=%s;k.appendChild(b);k.appendChild(t);document.body.appendChild(k);t.focus();t.select()})()" % [JSON.stringify(Ceviri.y("Kapat")), JSON.stringify(_metin)], true)

func dosyaya() -> void:
	var ad := "ortacag-savas-rapor-%s.txt" % AnaSahne.SURUM
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(_metin.to_utf8_buffer(), ad, "text/plain")
		_durum.text = "İndirme başlatıldı. Dosya gelmezse Metni seç düğmesini dene."
		return
	var f := FileAccess.open("user://" + ad, FileAccess.WRITE)
	if f == null:
		_durum.text = "Dosya yazılamadı."
		return
	f.store_string(_metin)
	f.close()
	_durum.text = "Kaydedildi: " + ProjectSettings.globalize_path("user://" + ad)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		queue_free()
