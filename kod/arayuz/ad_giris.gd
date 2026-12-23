class_name AdGiris
extends LineEdit
## Telefonda da çalışan ad kutusu. Oyun dokunuşu fareye çevirmez; bu yüzden düz LineEdit dokunuşla
## odak almaz. Web'de sistem klavyesi tuvalde güvenilir açılmadığından tarayıcının kendi sorusu çıkar.

var soru := "Ad"
var _basildi := Vector2.INF

func _init() -> void:
	virtual_keyboard_enabled = true
	context_menu_enabled = false

func _gui_input(olay: InputEvent) -> void:
	if not olay is InputEventScreenTouch:
		return
	if olay.pressed:
		_basildi = olay.position
	elif _basildi.is_finite() and _basildi.distance_to(olay.position) < 24.0:
		_basildi = Vector2.INF
		accept_event()
		_yazdir.call_deferred()

func _yazdir() -> void:
	if not OS.has_feature("web"):
		grab_focus()
		edit()
		return
	var yanit = JavaScriptBridge.eval("window.prompt(%s, %s)" % [JSON.stringify(Ceviri.y(soru)), JSON.stringify(text)], true)
	if yanit is String:
		yaz(yanit)

## Dışarıdan gelen metni kutunun sınırına uydurup işler.
func yaz(t: String) -> void:
	var temiz := ""
	for c in t.strip_edges():
		if c.unicode_at(0) >= 32:
			temiz += c
	temiz = temiz.left(max_length) if max_length > 0 else temiz
	if temiz == "":
		return
	text = temiz
	text_changed.emit(temiz)
