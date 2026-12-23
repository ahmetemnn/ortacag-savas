class_name Tani
extends Node
## Beta tanı kaydı: hataları, kare akışını ve beklenmedik kapanışları yalnız cihazda tutar.
## Hiçbir yere kendiliğinden gönderilmez; oyuncu Ayarlar → Sorun bildir ekranında görür, isterse kopyalar.
## Rapor oyuncu adı ya da kayıt dosyası taşımaz; kampanyadan yalnız gün, statü ve ordu sayıları girer.
## Yayın derlemesinde GDScript çalışma hataları motorca bildirilmez: orada yalnız motor ve push_error hataları görünür.

const DOSYA := "user://tani.cfg"
const EN_COK := 30
## Web'de motor arkaya geçişi bildirmez, user:// de geç yazılır: kapanış işaretini tarayıcı tutar.
const WEB_ISARET := "(function(){if(window.__tani)return;window.__tani=1;var y=function(v){try{localStorage.setItem('tani_acik',v)}catch(e){}};y('1');addEventListener('pagehide',function(){y('0')});addEventListener('pageshow',function(){y('1')});document.addEventListener('visibilitychange',function(){y(document.hidden?'0':'1')})})()"
const AGIR := 0.05  # bu süreden uzun kare takılma sayılır

class Yakala extends Logger:
	func _log_error(_islev: String, dosya: String, satir: int, kod: String, neden: String, _duzen: bool, tur: int, izler: Array) -> void:
		if tur == ERROR_TYPE_WARNING:
			return
		var yer := "%s:%d" % [dosya.get_file(), satir]
		for iz: ScriptBacktrace in izler:  # motor hatasını oyunda kim tetikledi
			if iz != null and iz.get_frame_count() > 0:
				yer = "%s:%d" % [iz.get_frame_file(0).get_file(), iz.get_frame_line(0)]
				break
		Tani._hata_ekle((neden if neden != "" else kod).replace(OS.get_user_data_dir(), "user:/").left(200), yer)

static var ornek: Tani
static var _kilit := Mutex.new()  # hatalar başka iş parçacıklarından da gelebilir
static var _hatalar := {}  # "yer · metin" -> [sayı, sahne]
static var _kirli := false
static var _sahne := "açılış"

var kapanis := 0  # beklenmedik kapanış sayısı
var son_kapanis := ""
var kareler := {}  # sahne -> [kare, süre, takılma, en uzun]
var _bekle := 0.0
var _yakala: Yakala
var _acik := true

static func _hata_ekle(metin: String, yer: String) -> void:
	_kilit.lock()
	var a := "%s · %s" % [yer, metin]
	if _hatalar.has(a):
		_hatalar[a][0] += 1
	elif _hatalar.size() < EN_COK:
		_hatalar[a] = [1, _sahne]
	_kirli = true
	_kilit.unlock()

func _ready() -> void:
	ornek = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	_oku()
	_yakala = Yakala.new()
	OS.add_logger(_yakala)
	if OS.has_feature("web"):
		# Safari uzun süre açılmayan sitelerin verisini silebilir: kayıtlar için kalıcı alan iste.
		JavaScriptBridge.eval(WEB_ISARET, true)
		JavaScriptBridge.eval("try{navigator.storage&&navigator.storage.persist&&navigator.storage.persist()}catch(e){}", true)
	_yaz()

func _exit_tree() -> void:
	OS.remove_logger(_yakala)
	_acik = false
	_yaz()
	if ornek == self:
		ornek = null

func _oku() -> void:
	var c := ConfigFile.new()
	if c.load(DOSYA) != OK:
		return
	kapanis = maxi(0, _tam(c.get_value("oturum", "kapanis", 0)))
	son_kapanis = str(c.get_value("oturum", "son", "")).left(60)
	var acik_kaldi: bool = c.get_value("oturum", "acik", false) is bool and c.get_value("oturum", "acik", false)
	if OS.has_feature("web"):
		acik_kaldi = str(JavaScriptBridge.eval("(function(){try{return localStorage.getItem('tani_acik')}catch(e){return null}})()", true)) == "1"
	if acik_kaldi:
		kapanis += 1
		son_kapanis = "%s · %s" % [str(c.get_value("oturum", "surum", "?")).left(12), str(c.get_value("oturum", "sahne", "?")).left(30)]
	var h = c.get_value("oturum", "hatalar", {})
	if h is Dictionary and c.get_value("oturum", "surum", "") == AnaSahne.SURUM:  # eski sürümün hataları taşınmaz
		_kilit.lock()
		for a in h:
			if a is String and _hatalar.size() < EN_COK and h[a] is Array and h[a].size() == 2:
				_hatalar[a.left(300)] = [maxi(1, _tam(h[a][0])), str(h[a][1]).left(30)]
		_kilit.unlock()

static func _tam(v) -> int:
	return int(v) if (v is int or v is float) and is_finite(v) else 0

func _yaz() -> void:
	var c := ConfigFile.new()
	c.set_value("oturum", "acik", _acik)
	c.set_value("oturum", "surum", AnaSahne.SURUM)
	c.set_value("oturum", "sahne", _sahne)
	c.set_value("oturum", "kapanis", kapanis)
	c.set_value("oturum", "son", son_kapanis)
	_kilit.lock()
	c.set_value("oturum", "hatalar", _hatalar.duplicate(true))
	_kirli = false
	_kilit.unlock()
	c.save(DOSYA)

## Telefonda sekme ya da uygulama kapanınca haber gelmez; arkaya geçiş düzgün kapanış sayılır.
func _notification(olay: int) -> void:
	var yeni := _acik
	match olay:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			yeni = false
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			yeni = true
	if yeni != _acik:
		_acik = yeni
		if is_node_ready():
			_yaz()

var _son_us := 0

## Süre gerçek saatten: motor uzun kareyi kırpar, 3 saniyelik donma 0,3 görünürdü.
func _process(delta: float) -> void:
	var simdi := Time.get_ticks_usec()
	var g := (simdi - _son_us) / 1000000.0 if _son_us > 0 else 0.0
	_son_us = simdi if _acik else 0
	var s := get_tree().current_scene
	var ad := s.scene_file_path.get_file().get_basename() if s != null else "geçiş"
	if ad != _sahne:
		_sahne = ad
		_kirli = true
		_bekle = 1.0
	elif _acik and g > 0.0 and g < 30.0:  # daha uzunu: sekme arkadaydı
		if not kareler.has(ad):
			kareler[ad] = [0, 0.0, 0, 0.0]
		var k: Array = kareler[ad]
		k[0] += 1
		k[1] += g
		k[2] += 1 if g > AGIR else 0
		k[3] = maxf(k[3], g)
	_bekle -= delta
	if _kirli and _bekle <= 0.0:
		_bekle = 10.0
		_yaz()

func temizle() -> void:
	_kilit.lock()
	_hatalar.clear()
	_kilit.unlock()
	kareler.clear()
	kapanis = 0
	son_kapanis = ""
	_yaz()

func rapor() -> String:
	var b := get_viewport().get_visible_rect().size
	var s: Array[String] = ["Ortaçağ Savaş %s · %s" % [AnaSahne.SURUM, Time.get_datetime_string_from_system(false, true)]]
	var cihaz := "%s %s" % [OS.get_name(), OS.get_version()]
	if OS.has_feature("web"):
		var ua = JavaScriptBridge.eval("navigator.userAgent", true)
		cihaz = "Web · " + (str(ua).left(200) if ua != null else "?")
	s.append("Cihaz: " + cihaz)
	s.append("Ekran: %d×%d · pencere %s · ölçek %.2f" % [b.x, b.y, DisplayServer.window_get_size(), get_viewport().scaling_3d_scale])
	s.append("Çizici: %s · %s" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name()])
	s.append("Ayar: kalite %d · asker %.2f · kare sınırı %d · yazı %.1f%s" % [Ayarlar.kalite, Ayarlar.asker_sayisi, Ayarlar.KARE_HIZLARI[Ayarlar.kare_siniri], Ayarlar.yazi_boyu, " · solak" if Ayarlar.solak else ""])
	if not Kampanya.ordular.is_empty():
		s.append("Kampanya: %d. gün · %s · %d asker · %d ordu" % [Kampanya.gun(), Kampanya.statu, Kampanya.toplam(Kampanya.oyuncu()["birlik"]), Kampanya.ordular.size()])
	s.append("Beklenmedik kapanış: %d%s" % [kapanis, " (son: %s)" % son_kapanis if son_kapanis != "" else ""])
	for ad in kareler:
		var k: Array = kareler[ad]
		if k[1] > 2.0:
			s.append("Akış %s: ortalama %d kare/sn · %d takılma · en uzun %d ms · %d sn" % [ad, roundi(k[0] / k[1]), k[2], roundi(k[3] * 1000.0), int(k[1])])
	_kilit.lock()
	var h := _hatalar.duplicate(true)
	_kilit.unlock()
	s.append("Hata: %d çeşit%s" % [h.size(), "" if OS.is_debug_build() else " (yayın sürümünde betik hataları görünmez)"])
	for a in h:
		s.append("  %d× [%s] %s" % [h[a][0], h[a][1], a])
	return "\n".join(s)
