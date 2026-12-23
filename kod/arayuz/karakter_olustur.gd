extends Control
## Yeni kampanya: karakter oluşturma, bir hayat hikâyesi gibi ilerler.
## Köken → aile → çocukluk → gençlik → yetişkinlik → yola çıkış olayı (ilk görev) → görünüm → özellikler → ad.
## Her seçim özelliklere, yeteneklere, altına ya da üne etki eder; sonunda hikâye tek metin olarak yazılır.

const ADIMLAR := ["Köken", "Aile", "Çocukluk", "Gençlik", "Yetişkinlik", "Yola çıkış", "Yüz", "Beden", "Özellikler", "Ad ve sancak"]
const EK_PUAN := 2
## Hayat evreleri: [kimlik, başlık, hikâye cümlesi, özellik etkisi, yetenek etkisi, ek (altin, un, iliski)]
const EVRELER := {
	"aile": ["Doğduğun aile", "Her hikâye bir ocağın başında başlar. Hangi ocakta doğdun?", [
		["asker", "Asker ailesi", "{k} topraklarında, babasının kalkanı duvarda asılı duran bir asker ailesinde doğdun; ilk oyuncağın tahta bir kılıçtı.", {"kuvvet": 1}, {"tek_el": 10}, {}],
		["tuccar", "Tüccar ailesi", "{k} pazarlarının gürültüsünde, terazi ve hesap defteri başında büyüyen bir tüccar ailesinin çocuğu oldun.", {"karizma": 1}, {"ticaret": 10}, {"altin": 150}],
		["koylu", "Köylü ailesi", "{k} ovalarında toprağı süren bir köylü ailesinde doğdun; sabanın ve hasadın yorgunluğu seni dayanıklı yaptı.", {"dayaniklilik": 1}, {"mizrak": 10}, {}],
		["avci", "Avcı ailesi", "{k} ormanlarının kıyısında yaşayan bir avcı ailesinde doğdun; yayın gerginliğini yürümeden önce tanıdın.", {"ceviklik": 1}, {"okculuk": 10}, {}],
		["soylu", "Küçük soylu hane", "{k} krallığında, eski ama yoksullaşmış bir soylu hanenin çocuğu olarak doğdun; adını ağır bir mirasla taşıdın.", {"karizma": 1}, {"liderlik": 10}, {"iliski": 5}],
	]],
	"cocukluk": ["Çocukluk", "Çocukken günlerin nasıl geçerdi?", [
		["at", "Atların arasında", "Çocukluğun ahırlarda geçti; daha boyun yetişmeden eyersiz atlara binip tarlalar boyunca dörtnala koştun.", {"ceviklik": 1}, {"binicilik": 10}, {}],
		["kitap", "Bir rahibin yanında", "Köyün yaşlı rahibi sana okumayı, yazmayı ve şifalı otları öğretti; mumun ışığında eski kitaplara gömüldün.", {"zeka": 1}, {"hekimlik": 10}, {}],
		["sokak", "Sokaklarda", "Kalabalık sokaklarda büyüdün; yumruğunu ve dilini kullanmayı, kimin yalan söylediğini anlamayı erken öğrendin.", {"kurnazlik": 1}, {"tek_el": 5, "taktik": 5}, {}],
		["coban", "Çobanlık", "Sürüleri yaylalarda otlattın; kurtları sapanla kovaladın, soğuk gecelerde ateşsiz uyumayı öğrendin.", {"dayaniklilik": 1}, {"okculuk": 10}, {}],
	]],
	"genclik": ["Gençlik", "Gençliğinde hangi yola girdin?", [
		["silahtar", "Bir lordun silahtarı", "Bir lordun silahtarı oldun; zırhını taşıdın, atını tımar ettin, savaş meydanını ilk kez onun arkasından gördün.", {"kuvvet": 1}, {"binicilik": 5, "iki_el": 5}, {}],
		["kervan", "Kervanlarla yollarda", "Kervanlara katılıp diyar diyar dolaştın; yolları, hanları ve pazarlığın inceliklerini öğrendin.", {"kurnazlik": 1}, {"ticaret": 10}, {"altin": 100}],
		["milis", "Köy milisi", "Köyünün milisine yazıldın; mızrak duvarında omuz omuza durmayı ve haydutlara karşı sınırı tutmayı öğrendin.", {"dayaniklilik": 1}, {"mizrak": 10}, {}],
		["hekim", "Bir hekimin çırağı", "Gezgin bir hekimin çırağı oldun; kırık kemik sarmayı, ok çekmeyi ve ateşli hastayı yaşatmayı öğrendin.", {"zeka": 1}, {"hekimlik": 10}, {}],
		["kacak", "Kanun kaçağı", "Bir haksızlığa karşı çıktın ve kanun kaçağı oldun; ormanlarda saklanıp pusu kurmayı öğrendin.", {"kurnazlik": 1}, {"taktik": 10}, {}],
	]],
	"yetiskinlik": ["Yetişkinlik", "Yetişkin biri olarak ne iş yaptın?", [
		["sinir", "Sınır savaşları", "Sınır savaşlarında savaştın; birçok arkadaşını toprağa verdin ama savaşın nasıl kazanıldığını öğrendin.", {"kuvvet": 1}, {"taktik": 10}, {"un": 5}],
		["turnuva", "Turnuva dövüşçüsü", "Şehirden şehre turnuvalarda dövüştün; kalabalıkların alkışıyla adın duyulmaya başladı.", {"ceviklik": 1}, {"iki_el": 10}, {"un": 5}],
		["parali", "Paralı asker bölüğü", "Bir paralı asker bölüğünde çavuşluğa kadar yükseldin; adamlarını yönetmeyi ve maaş pazarlığını öğrendin.", {"karizma": 1}, {"liderlik": 10}, {"altin": 100}],
		["han", "Han işletmeciliği", "Yol üstünde bir han işlettin; yolcuların dedikodusundan krallıkların sırlarını öğrendin.", {"karizma": 1}, {"ticaret": 5, "liderlik": 5}, {"altin": 200}],
	]],
	"olay": ["Yola çıkış", "Bir gün her şey değişti. Seni yola çıkaran ne oldu? (Bu olay ilk görevin olur.)", [
		["intikam", "Kül ve intikam", "Bir gece Kara Pençe çetesi köyünü bastı ve yaktı. Küllerin arasından kalkıp onların izini sürmeye yemin ettin.", {}, {}, {}],
		["kardes", "Kayıp kardeş", "Köle tüccarları kardeşini kaçırdı. {kd} şimdi zincirler içinde; kılıcını kuşanıp onu geri getirmek için yola düştün.", {}, {}, {}],
		["borc", "Tefecinin defteri", "Bir ordu kurmak için bir tefeciden 1500 altın borç aldın. Kırk gün içinde faiziyle ödemezsen adın her yerde lekelenecek.", {}, {}, {}],
		["mektup", "Mühürlü mektup", "Baban ölmeden önce sana mühürlü bir mektup bıraktı; onu uzak bir şehirdeki eski dostuna ulaştırmanı istedi.", {}, {}, {}],
		["san", "Şan ve servet", "Kimse seni zorlamadı; sadece şarkılarda adının söylenmesini ve kesenin dolmasını istedin.", {}, {}, {"un": 5}],
	]],
}
const EVRE_SIRASI := ["aile", "cocukluk", "genclik", "yetiskinlik", "olay"]
## Hikâye seçeneğine göre önizlemede duruş: [animasyon, elde ne var, kıyafet rütbesi (-1: kültür kıyafeti yok), yanında at]
const POZLAR := {
	"asker": ["bekle", "kilic", 1, false], "tuccar": ["incele", "", 0, false], "koylu": ["serbest", "mizrak", 0, false],
	"avci": ["ok_bekle", "yay", 0, false], "soylu": ["bakin", "", 2, false],
	"at": ["serbest", "", 0, true], "kitap": ["incele", "", 0, false], "sokak": ["bakin", "", 0, false], "coban": ["serbest", "mizrak", 0, false],
	"silahtar": ["bekle", "kilic", 1, false], "kervan": ["bakin", "", 0, true], "milis": ["bekle", "mizrak", 1, false],
	"hekim": ["incele", "", 0, false], "kacak": ["bekle", "balta", 0, false],
	"sinir": ["bekle", "kilic", 2, false], "turnuva": ["ik_bekle", "iki_elli", 1, false], "parali": ["bekle", "balta", 1, false],
	"han": ["incele", "", 0, false],
	"intikam": ["bekle", "kilic", 1, false], "kardes": ["bakin", "", 0, true], "borc": ["incele", "", 0, false],
	"mektup": ["bakin", "", 1, true], "san": ["bekle", "kilic", 2, false],
}
const OLAY_ETKI := {"intikam": "Görev: çeteyi yok et · Ödül: +15 ün, +400 altın", "kardes": "Görev: köle tüccarlarını yen · Ödül: kardeşin yoldaşın olur",
	"borc": "+1500 altın şimdi · Görev: 40 günde 2000 altın öde", "mektup": "Görev: mektubu uzak bir şehre götür · Ödül: +600 altın, dostluk",
	"san": "Görev yok · +5 ün"}
const YASLAR := [["Genç (20)", "+1 Çeviklik"], ["Olgun (30)", "Etki yok"], ["Yaşlı (45)", "+1 Zekâ, +1 Karizma, −1 Kuvvet"]]
const TEN_ADLARI := ["Açık", "Buğday", "Esmer", "Koyu"]
const TEN_RENKLERI := ["e8c4a8", "c99a74", "9a6a48", "6a4630"]
const KIL_ADLARI := ["Siyah", "Kahve", "Kızıl", "Sarı", "Kır"]
const KIL_RENKLERI := ["1e1a17", "5a3a22", "8a3e1a", "c0a060", "a8a8a4"]
const GOZ_ADLARI := ["Kahve", "Ela", "Yeşil", "Mavi", "Gri", "Kara"]
const GOZ_RENKLERI := ["4a2c16", "7a5a2a", "3f6a34", "3d6890", "6c7880", "1a1512"]
const BOLUMLER := ["Düz", "Dikey yarım", "Yatay yarım", "Dörde bölünmüş", "Çapraz bant"]
const ANA_RENKLER := ["41587f", "3f5537", "8e4630", "5a3b5c", "6e5536", "5e6873", "a8853f", "2e2826", "3e6a64", "7a2c25", "4f4a3e", "8a7a5a"]
const IKINCI_RENKLER := ["d6ccb6", "b3913f", "cdbb92", "7a2c25", "221f1c", "8a9aa8", "b07a40", "e8dcc0"]
const ZIRHLAR := [["paladin", "Zırhlı savaşçı"], ["sovalye", "Pelerinli şövalye"]]
const ADLAR := ["Aren", "Bors", "Caldan", "Doran", "Edric", "Fenric", "Garran", "Halvar", "Ivor", "Joren", "Kael", "Loric",
	"Marden", "Noran", "Orvik", "Perrin", "Raskel", "Seran", "Torvald", "Ulric", "Varen", "Wendel", "Yorick", "Zarek"]
const LAKAPLAR := ["Demirel", "Kızılsakal", "Taşyürek", "Kurtoğlu", "Akdoğan", "Karayel", "Ulubey", "Sarıyele", "Dağlı", "Gökbörü"]

const Gecmis := preload("res://kod/kampanya/gecmis.gd")
var K = Kampanya
var _u := 60.0
var _adim := 0
var _gecmis := "parali"
var _bas: String:  # geçmişin dayandığı eski başlangıç türü
	get: return Gecmis.LISTE[_gecmis]["bas"]
var _koken := 7
var _model := "paladin"
var _silah := 0
var _renk := Color("41587f")
var _renk2 := Color("b3913f")
var _desen := 8
var _ek := {}
var _ad := ""
var _evre := {"aile": "asker", "cocukluk": "at", "genclik": "silahtar", "yetiskinlik": "sinir", "olay": "intikam"}
var _gorunus := {"bas": 1.0, "boyun": 1.0, "omuz": 1.0, "yara": 0, "dovme": 0, "yas": 1, "boy": 1.0, "irilik": 1.0, "ten": 0, "sac": 1, "kas": 1, "sakal_renk": 1, "goz": 0,
	"sac_tipi": 0, "sakal_tipi": 0, "bolum": 0, "renk3": Color("2e2826")}
var _kardes := ""
var _yakin := false
var _rutbe_onizleme := -1
var _hazir_no := 0
var _onceki_adim := 0
var _kam: Camera3D
var _hikaye_etiket: Label

var _icerik: VBoxContainer
var _kaydir: ScrollContainer
var _adim_etiket: Label
var _ileri: Button
var _geri: Button
var _doner: Node3D
var _gorsel: AskerGorsel
var _arma: Arma
var _ad_etiket: Label
var _pay := Vector3.ZERO  # çentik payı

## "Hızlı başla": hazır bir karakterle doğrudan haritaya (ana menü ayarlar, bir kez okunur).
static var hizli := false

func _ready() -> void:
	Ses.savas_ugultusu(false)
	Ses.ortam_muzik("", "sakin")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var b := get_viewport().get_visible_rect().size
	_u = GuvenliAlan.arayuz_birimi(b)
	_pay = GuvenliAlan.pay(b)
	theme = Tema.olustur(_u)
	_silah = Ayarlar.silah_indisi()
	for o in K.OZELLIKLER:
		_ek[o] = 0
	_ad = _rastgele_ad()
	_kardes = ADLAR[randi() % ADLAR.size()]
	if hizli:
		hizli = false
		_hizli_hazirla()
		if await _hizli_basla():
			return  # yer yoksa aşağıdaki ekran açılır, karakter hazır durur
	var zemin := TextureRect.new()
	zemin.texture = Tema.ahsap_dokusu()
	zemin.stretch_mode = TextureRect.STRETCH_TILE
	zemin.set_anchors_preset(Control.PRESET_FULL_RECT)
	zemin.modulate = Color(0.3, 0.24, 0.19)
	add_child(zemin)
	_onizleme_kur(b)
	_baslik_kur(b)
	_panel_kur(b)
	_kokene_gore_renk()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ko_adim="):
			_adim = int(a.get_slice("=", 1))
		if a.begins_with("--ko_gor="):
			for kv in a.get_slice("=", 1).split(","):
				var dv := kv.get_slice(":", 1)
				_gorunus[kv.get_slice(":", 0)] = float(dv) if "." in dv else int(dv)
		if a.begins_with("--ko_evre="):
			_evre[a.get_slice("=", 1).get_slice(":", 0)] = a.get_slice("=", 1).get_slice(":", 1)
		if a.begins_with("--ko_desen="):
			_desen = int(a.get_slice("=", 1))
		if a.begins_with("--ko_kaydir="):
			get_tree().create_timer(2.0).timeout.connect(func(): _kaydir.scroll_vertical = int(a.get_slice("=", 1)))
		if a.begins_with("--ko_koken="):
			_koken = int(a.get_slice("=", 1))
		if a.begins_with("--ko_model="):
			_model = a.get_slice("=", 1)
		if a.begins_with("--ko_olay="):
			_evre["olay"] = a.get_slice("=", 1)
		if a == "--ko_basla":
			get_tree().create_timer(3.0).timeout.connect(_basla)
	_goster()

func _baslik_kur(b: Vector2) -> void:
	var l := Label.new()
	l.text = "Karakterini oluştur"
	l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(_u * 0.55))
	l.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	l.position = Vector2(_pay.x + _u * 0.5, _pay.y + _u * 0.2)
	add_child(l)
	_adim_etiket = Label.new()
	_adim_etiket.add_theme_font_override("font", Tema.baslik_fontu())
	_adim_etiket.add_theme_font_size_override("font_size", Tema.boy(_u * 0.27))
	_adim_etiket.position = Vector2(_pay.x + _u * 0.5, _pay.y + _u * 0.95)
	add_child(_adim_etiket)

func _onizleme_kur(b: Vector2) -> void:
	# Bütün ekranı kaplayan 3D sahne: seçilen krallığın topraklarında bir ordugâh.
	var kap := SubViewportContainer.new()
	kap.stretch = true
	kap.mouse_filter = Control.MOUSE_FILTER_STOP
	kap.gui_input.connect(_onizleme_girdi)
	add_child(kap)
	kap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.size = Vector2i(b)
	Ayarlar.vitrin(true)
	Ayarlar.vitrin_alani(_vp)
	kap.add_child(_vp)
	var dolgu := DirectionalLight3D.new()
	dolgu.rotation_degrees = Vector3(-10, 30, 0)
	dolgu.light_color = Color("c8b49a")
	dolgu.light_energy = 0.35
	_vp.add_child(dolgu)
	var kam := Camera3D.new()
	kam.fov = 30.0
	_vp.add_child(kam)
	kam.current = true
	_kam = kam
	# Yazıların okunması için sol alt ve üst köşeyi karartan geçişler
	for ust in [true, false]:
		var g := Gradient.new()
		g.set_color(0, Color(0.03, 0.02, 0.01, 0.82))
		g.set_color(1, Color(0.03, 0.02, 0.01, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.width = 4
		gt.height = 128
		gt.fill_from = Vector2(0, 0.0 if ust else 1.0)
		gt.fill_to = Vector2(0, 1.0 if ust else 0.0)
		var golge := TextureRect.new()
		golge.texture = gt
		golge.stretch_mode = TextureRect.STRETCH_SCALE
		golge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		golge.position = Vector2(0, 0 if ust else b.y - _u * 2.0)
		golge.size = Vector2(b.x * 0.46, _u * 2.0)
		add_child(golge)
	var yk := _dugme("Yüze yakınlaş", func():
		_yakin = not _yakin
		_kamera_ayarla()
		_kask_goster())
	yk.position = Vector2(_pay.x + _u * 0.5, _pay.y + _u * 1.55)
	yk.custom_minimum_size = Vector2(_u * 2.4, _u * 0.55)
	yk.add_theme_font_size_override("font_size", Tema.boy(_u * 0.22))
	add_child(yk)
	_doner = Node3D.new()
	_doner.rotation.y = _donus
	var uzama := _u * 0.12 + _u * 0.8 * (Tema.yazi - 1.0)  # büyük yazıda hikâye yine iki satır görünsün
	# Arma ve ad
	_arma = Arma.new()
	_arma.custom_minimum_size = Vector2(_u * 1.0, _u * 1.15)
	_arma.size = _arma.custom_minimum_size
	_arma.position = Vector2(_pay.x + _u * 0.5, b.y - _pay.z - _u * 1.35 - uzama)
	add_child(_arma)
	_ad_etiket = Label.new()
	_ad_etiket.add_theme_font_override("font", Tema.baslik_fontu())
	_ad_etiket.add_theme_font_size_override("font_size", Tema.boy(_u * 0.32))
	_ad_etiket.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	_ad_etiket.position = Vector2(_pay.x + _u * 1.65, b.y - _pay.z - _u * 1.3 - uzama)
	_ad_etiket.size.x = b.x * 0.43 - _pay.x - _u * 1.7
	_ad_etiket.clip_text = true
	_ad_etiket.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_ad_etiket)
	_hikaye_etiket = Label.new()
	_hikaye_etiket.add_theme_font_size_override("font_size", Tema.boy(_u * 0.19))
	_hikaye_etiket.add_theme_color_override("font_color", Color(0.85, 0.79, 0.68))
	_hikaye_etiket.position = Vector2(_pay.x + _u * 1.65, b.y - _pay.z - _u * 0.78 - uzama)
	_hikaye_etiket.size = Vector2(b.x * 0.43 - _pay.x - _u * 1.7, _u * 0.65 + uzama)
	_hikaye_etiket.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hikaye_etiket.clip_text = true
	_hikaye_etiket.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_hikaye_etiket)

## Önizleme: karakter parmakla döndürülür, bırakınca hafifçe salınır.
var _donus := -PI * 0.5 + 0.3
var _vp: SubViewport
var _dunya: Dunya
var _sahne_biyom := ""
var _sahne_krallik := -1
const DURUS := Vector3(-9.2, 0, 29.6)  # karakterin durduğu yer: ordugâhın içi, ateş ve çadırlar arkada

## Seçilen krallığın biyomunda ve renginde ordugâh sahnesi kurar (krallık değişince yeniden).
func _sahne_kur() -> void:
	var kd: Dictionary = K.KRALLIKLAR[_koken]
	if _dunya != null and _sahne_krallik == _koken:
		return
	_sahne_krallik = _koken
	if _doner.get_parent() != null:
		_doner.get_parent().remove_child(_doner)
	if _dunya != null:
		_dunya.queue_free()
		_yan_at = null
	Dunya.biyom = {"dag": "kar", "kiyi": "kiyi"}.get(kd["biyom"], kd["biyom"])
	Dunya.kusatma = ""
	Dunya.arena = false
	Dunya.kamp_rengi = kd["renk"]
	Dunya.vitrin = true
	_dunya = Dunya.new()
	_vp.add_child(_dunya)
	_dunya.kur(11)
	Dunya.kamp_rengi = Color(0, 0, 0, 0)
	# Yumuşak, alçak akşam ışığı
	_dunya.gunes.look_at_from_position(Vector3.ZERO, Vector3(-0.62, -0.42, -0.45).normalized(), Vector3.UP)
	_dunya.gunes.light_color = Color("ffc28a")
	_dunya.gunes.light_energy = 1.1
	_dunya.gunes.directional_shadow_max_distance = 20
	_dunya.ortam.fog_density *= 1.4
	_dunya.ortam.adjustment_brightness = 0.92
	# Arkadaki ateşin sıcak yansıması
	var ates := OmniLight3D.new()
	ates.light_color = Color("ffa04a")
	ates.light_energy = 1.4
	ates.omni_range = 7.0
	ates.position = Vector3(-14, 1.0, 31)
	_dunya.add_child(ates)
	_dunya.add_child(_doner)
	_doner.position = DURUS + Vector3(0, _dunya.yukseklik(DURUS.x, DURUS.z), 0)
	_kamera_ayarla()
var _surukleniyor := false
var _zaman := 0.0

func _onizleme_girdi(e: InputEvent) -> void:
	if e is InputEventScreenDrag:
		_donus += e.relative.x * 0.012
		_surukleniyor = true
	elif e is InputEventMouseMotion and (e.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_donus += e.relative.x * 0.012
		_surukleniyor = true
	elif (e is InputEventScreenTouch or e is InputEventMouseButton) and not e.pressed:
		_surukleniyor = false

func _process(delta: float) -> void:
	if _doner == null:
		return
	_zaman += delta
	var hedef := _donus + (0.0 if _surukleniyor else sin(_zaman * 0.45) * 0.09)
	_doner.rotation.y = lerp_angle(_doner.rotation.y, hedef, minf(1.0, delta * 6.0))

## Hikâye adımlarında (1-5) o adımda seçilen hayata göre duruş ve kıyafet; yoksa boş.
func _poz() -> Array:
	if _adim >= 1 and _adim <= 5:
		return POZLAR.get(_evre[EVRE_SIRASI[_adim - 1]], [])
	if _adim == 0:
		return ["serbest", "", 1, false]
	if _adim == 7 and _rutbe_onizleme >= 0:
		return ["serbest", "", _rutbe_onizleme, false]
	return []

## Önizlemede eldeki silah sınıfı: hikâye adımında seçeneğe göre, Beden adımında seçilen silah.
func _onizleme_sinifi() -> String:
	var pz := _poz()
	if not pz.is_empty() and pz[1] in Ayarlar.SILAH_SINIFLARI:
		return pz[1]
	return Ayarlar.SILAH_SINIFLARI[_silah]

## Duruş, eldeki eşya, kültür kıyafeti ve yanındaki at.
## Silah yalnız Beden adımında ya da hikâye seçeneği gerektiriyorsa elde; diğer adımlarda karakter rahat durur.
var _yan_at: Node3D
var _kultur_kiyafeti := false
func _durus_ayarla() -> void:
	if _gorsel == null or _gorsel.oynatici == null:
		return
	var pz := _poz()
	var elde: String = "" if pz.is_empty() else pz[1]
	var silahli := _adim == 7 or (elde != "" and elde != "yay")
	for ek in [_gorsel._kilic_ek, _gorsel._kalkan_ek, _gorsel._yay_ek]:
		if ek != null:
			ek.visible = silahli
	if elde == "yay":
		_gorsel.yay_kus(true)
	if _adim == 7:
		pass
	elif not pz.is_empty():
		_gorsel._oynat(pz[0])
	else:
		_gorsel._oynat("serbest")
	_kultur_kiyafeti = not pz.is_empty() and int(pz[2]) >= 0
	var at_gerek := not pz.is_empty() and bool(pz[3])
	if at_gerek and _yan_at == null:
		_yan_at = AtModeli.olustur(_renk)
		_dunya.add_child(_yan_at)
		_yan_at.position = _doner.position + Vector3(-1.7, 0, 1.5)
		_yan_at.rotation.y = -0.35
	if _yan_at != null:
		_yan_at.visible = at_gerek

## Yüze yakınlaşınca paladin'in kapalı kaskı çıkarılır ki ten ve sakal görünsün.
func _kask_goster() -> void:
	if _gorsel == null or _gorsel.model == null:
		return
	if _kultur_kiyafeti:
		# Yakın yüz görünümünde kültür miğferini de çıkar; asıl kask hep gizli.
		for ek in _gorsel.model.find_children("MigferEk", "BoneAttachment3D", true, false):
			ek.visible = not _yakin
		_gorsel.bas_parcalari_goster(not _gorsel._kask_gorunur())
		return
	for mi: MeshInstance3D in _gorsel.model.find_children("Paladin_J_Nordstrom", "MeshInstance3D", true, false):
		mi.visible = not _yakin
	_gorsel.bas_parcalari_goster(_yakin or _gorsel.model_adi != "paladin")

## Kamera karakterin önünde (ordugâha bakar); karakter ekranın sol yarısında kalsın diye kaydırılır.
func _kamera_ayarla() -> void:
	if _doner == null or not _doner.is_inside_tree():
		return
	var boy := float(_gorunus["boy"])
	var p := _doner.global_position
	if _yakin:
		_kam.fov = 22.0
		_kam.h_offset = 0.42
		_kam.look_at_from_position(p + Vector3(1.75, 1.62 * boy, 0), p + Vector3(0, 1.57 * boy, 0), Vector3.UP)
	else:
		_kam.fov = 32.0
		_kam.h_offset = 1.25
		_kam.look_at_from_position(p + Vector3(5.0, 1.1, 0), p + Vector3(0, 0.92, 0), Vector3.UP)
		if OS.get_cmdline_user_args().has("--ko_genis"):
			_kam.fov = 75.0
			_kam.h_offset = 0.0
			print("KAM ", _kam.global_position, " DONER ", p)

func _panel_kur(b: Vector2) -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Tema.panel(_u))
	panel.position = Vector2(b.x * 0.45, _pay.y + _u * 0.3)
	panel.size = Vector2(b.x * 0.55 - _pay.x - _u * 0.3, b.y - _pay.y - _pay.z - _u * 0.6)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", int(_u * 0.12))
	panel.add_child(v)
	_kaydir = ScrollContainer.new()
	_kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_kaydir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_kaydir)
	_icerik = VBoxContainer.new()
	_icerik.add_theme_constant_override("separation", int(_u * 0.12))
	_icerik.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kaydir.add_child(_icerik)
	# Özellik ve yetenek özeti: bu adımdaki seçimin kazandırdıkları yeşil görünür.
	v.add_child(Tema.ayrac(_u))
	_ozet_ozellik = HBoxContainer.new()
	_ozet_ozellik.add_theme_constant_override("separation", int(_u * 0.08))
	v.add_child(_ozet_ozellik)
	_ozet_yetenek = RichTextLabel.new()
	_ozet_yetenek.bbcode_enabled = true
	_ozet_yetenek.fit_content = true
	_ozet_yetenek.scroll_active = false
	_ozet_yetenek.add_theme_font_size_override("normal_font_size", Tema.boy(_u * 0.2))
	_ozet_yetenek.add_theme_color_override("default_color", Color(0.85, 0.79, 0.68))
	v.add_child(_ozet_yetenek)
	var alt := HBoxContainer.new()
	alt.add_theme_constant_override("separation", int(_u * 0.2))
	v.add_child(alt)
	_geri = _dugme("Geri", func():
		if _adim == 0:
			get_tree().change_scene_to_file("res://sahneler/ana_menu.tscn")
		else:
			_adim -= 1
			_goster())
	_geri.custom_minimum_size = Vector2(_u * 2.2, _u * 0.75)
	alt.add_child(_geri)
	var bos := Control.new()
	bos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	alt.add_child(bos)
	_ileri = _dugme("İleri", func():
		if _adim < ADIMLAR.size() - 1:
			_adim += 1
			_goster()
		else:
			_basla())
	_ileri.custom_minimum_size = Vector2(_u * 3.2, _u * 0.75)
	alt.add_child(_ileri)

var _ozet_ozellik: HBoxContainer
var _ozet_yetenek: RichTextLabel
const YESIL := Color(0.55, 0.85, 0.45)

## Hikâye seçimlerinden gelen yetenek kazançları.
func _hikaye_yetenekleri(yalniz_evre := "") -> Dictionary:
	var y := {}
	for evre in EVRE_SIRASI:
		if yalniz_evre != "" and evre != yalniz_evre:
			continue
		var sec := _secim(evre)
		for k in sec[4]:
			y[k] = int(y.get(k, 0)) + int(sec[4][k])
	return y

func _ozet_guncelle() -> void:
	if _ozet_ozellik == null:
		return
	for c in _ozet_ozellik.get_children():
		c.queue_free()
	var oz := _temel_ozellik()
	var bu_evre: String = EVRE_SIRASI[_adim - 1] if _adim >= 1 and _adim <= 5 else ""
	var fark: Dictionary = _secim(bu_evre)[3] if bu_evre != "" else {}
	for o in K.OZELLIKLER:
		var kutu := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.1, 0.07, 0.05, 0.7)
		sb.border_color = Color(0.55, 0.43, 0.25, 0.7)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		sb.content_margin_top = _u * 0.04
		sb.content_margin_bottom = _u * 0.04
		kutu.add_theme_stylebox_override("panel", sb)
		kutu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 0)
		kutu.add_child(vb)
		var ad := Label.new()
		ad.text = String(K.OZELLIKLER[o][0])
		ad.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ad.add_theme_font_size_override("font_size", Tema.boy(_u * 0.17))
		ad.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
		vb.add_child(ad)
		var d := Label.new()
		var f := int(fark.get(o, 0))
		d.text = str(int(oz[o]) + int(_ek.get(o, 0))) + ("  +%d" % f if f > 0 else "")
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		d.add_theme_font_override("font", Tema.baslik_fontu())
		d.add_theme_font_size_override("font_size", Tema.boy(_u * 0.3))
		d.add_theme_color_override("font_color", YESIL if f > 0 else Color(0.92, 0.88, 0.8))
		vb.add_child(d)
		_ozet_ozellik.add_child(kutu)
	var hepsi := _hikaye_yetenekleri()
	var bu := _hikaye_yetenekleri(bu_evre) if bu_evre != "" else {}
	var parca := []
	for k in K.YETENEKLER:
		if hepsi.has(k):
			var t := "%s %d" % [K.YETENEKLER[k][0], int(hepsi[k])]
			if bu.has(k):
				t = "[color=#%s]%s (+%d)[/color]" % [YESIL.to_html(false), t, int(bu[k])]
			parca.append(t)
	_ozet_yetenek.text = "Yetenekler: " + (" · ".join(parca) if not parca.is_empty() else "henüz yok")

# ---------------------------------------------------------------- yardımcılar

func _dugme(metin: String, eylem: Callable) -> Button:
	var b := Button.new()
	b.text = metin
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", Tema.boy(_u * 0.28))
	b.pressed.connect(eylem)
	return b

func _baslik(metin: String) -> void:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(_u * 0.3))
	l.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	_icerik.add_child(l)

func _metin(metin: String, olcek := 0.24, renk := Color(0.92, 0.87, 0.76)) -> Label:
	var l := Label.new()
	l.text = metin
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(_u * 6, 0)
	l.add_theme_font_size_override("font_size", Tema.boy(_u * olcek))
	l.add_theme_color_override("font_color", renk)
	_icerik.add_child(l)
	return l

func _izgara(sutun: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = sutun
	g.add_theme_constant_override("h_separation", int(_u * 0.1))
	g.add_theme_constant_override("v_separation", int(_u * 0.1))
	_icerik.add_child(g)
	return g

## Seçilebilir düğme: seçiliyse altın çerçeveli ve açık zeminli.
func _secenek(ebeveyn: Control, metin: String, secili: bool, eylem: Callable, boyut: Vector2, zemin := Color(0, 0, 0, 0)) -> Button:
	var b := _dugme(metin, eylem)
	b.custom_minimum_size = boyut
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", Tema.boy(_u * 0.24))
	b.add_theme_font_override("font", Tema.govde_fontu())
	if zemin.a > 0.0 or secili:
		var st := StyleBoxFlat.new()
		st.bg_color = zemin if zemin.a > 0.0 else Color(0.42, 0.3, 0.15, 0.95)
		st.border_color = Tema.ALTIN_ACIK if secili else Color(0, 0, 0, 0.6)
		st.set_border_width_all(int(_u * (0.07 if secili else 0.025)))
		st.set_corner_radius_all(4)
		st.set_content_margin_all(_u * 0.1)
		for d in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(d, st)
	ebeveyn.add_child(b)
	return b

# ---------------------------------------------------------------- adımlar

func _goster() -> void:
	_model = _model if GorunumProfili.MODELLER.has(_model) else "paladin"
	_gorunus = GorunumProfili.duzelt(_gorunus, _model)
	for c in _icerik.get_children():
		_icerik.remove_child(c)
		c.queue_free()
	_kaydir.scroll_vertical = 0
	var noktalar := ""
	for i in ADIMLAR.size():
		noktalar += "◆ " if i <= _adim else "· "
	_adim_etiket.text = "Adım %d / %d · %s      %s" % [_adim + 1, ADIMLAR.size(), ADIMLAR[_adim], noktalar]
	_ileri.text = "Maceraya başla" if _adim == ADIMLAR.size() - 1 else "İleri"
	_geri.text = "Ana menü" if _adim == 0 else "Geri"
	if _adim != 6 and _onceki_adim == 6:
		_yakin = false
	_onceki_adim = _adim
	match _adim:
		0: _koken_adimi()
		1, 2, 3, 4, 5: _evre_adimi(EVRE_SIRASI[_adim - 1])
		6: _yuz_adimi()
		7: _gorunum_adimi()
		8: _ozellik_adimi()
		9: _ad_adimi()
	# Parmak bir seçeneğin üstünden kaysa da liste kaysın
	for c in _icerik.find_children("*", "Control", true, false):
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
	_onizleme()

func _koken_adimi() -> void:
	_baslik("Nasıl başlıyorsun?")
	var g := _izgara(2)
	for a in Gecmis.LISTE:
		var bilgi: Dictionary = Gecmis.LISTE[a]
		var bb := _secenek(g, "%s\n%s\n» %s" % [bilgi["ad"], bilgi["tarif"], bilgi["iz"]], _gecmis == a, func():
			_gecmis = a
			_goster_kaydirmadan(), Vector2(_u * 3.45, _u * 1.75))
		bb.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_baslik("Bağlı olacağın krallık" if _bas == "lord" else "Nereden geliyorsun?")
	_metin("Küçük lord olarak bu krallığın bir köyüyle başlarsın." if _bas == "lord" else "Tahtını elinden alan krallık. İlişkin −40 başlar." if _gecmis == "prens" else "Bu krallıkla ilişkin +10 başlar; ilk renklerin oradan gelir.", 0.21, Color(0.8, 0.75, 0.65))
	var g2 := _izgara(4)
	for i in K.KRALLIKLAR.size():
		var kr: Dictionary = K.KRALLIKLAR[i]
		_secenek(g2, kr["ad"], _koken == i, func():
			_koken = i
			_kokene_gore_renk()
			_goster_kaydirmadan(), Vector2(_u * 1.68, _u * 0.62), (kr["renk"] as Color).darkened(0.15))
	_metin("%s\nKültür özelliği · %s: %s" % [K.KRALLIKLAR[_koken]["tarif"], Gecmis.KULTUR[_koken][0], Gecmis.KULTUR[_koken][1]], 0.22)

func _secim(evre: String) -> Array:
	for o in EVRELER[evre][2]:
		if o[0] == _evre[evre]:
			return o
	return EVRELER[evre][2][0]

func _cumle(o: Array) -> String:
	return String(o[2]).replace("{k}", String(K.KRALLIKLAR[_koken]["ad"])).replace("{kd}", _kardes)

func _etki_metni(o: Array) -> String:
	var p := []
	for oz in o[3]:
		p.append("%+d %s" % [int(o[3][oz]), K.OZELLIKLER[oz][0]])
	for y in o[4]:
		p.append("%+d %s" % [int(o[4][y]), K.YETENEKLER[y][0]])
	var ek: Dictionary = o[5]
	if ek.has("altin"): p.append("+%d altın" % int(ek["altin"]))
	if ek.has("un"): p.append("+%d ün" % int(ek["un"]))
	if ek.has("iliski"): p.append("ilişki +%d" % int(ek["iliski"]))
	return ", ".join(p)

## Seçilen evrelerden hayat hikâyesi (ilk 'son' evre)
func _hikaye(son := 99) -> String:
	var parcalar := []
	for i in EVRE_SIRASI.size():
		if i < son:
			parcalar.append(_cumle(_secim(EVRE_SIRASI[i])))
	return " ".join(parcalar)

func _evre_adimi(evre: String) -> void:
	var e: Array = EVRELER[evre]
	_baslik(e[0])
	_metin(e[1], 0.23, Color(0.85, 0.8, 0.7))
	for o in e[2]:
		var secili: bool = _evre[evre] == o[0]
		var etki: String = OLAY_ETKI[o[0]] if evre == "olay" else _etki_metni(o)
		var b := _secenek(_icerik, "%s\n%s\n» %s" % [o[1], _cumle(o), etki], secili, func():
			_evre[evre] = o[0]
			_goster(), Vector2(_u * 7.0, _u * 1.5))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", Tema.boy(_u * 0.235))

func _kokene_gore_renk() -> void:
	var kr: Dictionary = K.KRALLIKLAR[_koken]
	_renk = kr["renk"]
	_renk2 = kr["renk2"]

## Hazır görünüm fiziksel özellikleri kültürden bağımsız seçer, armaya dokunmaz.
func _hazir_gorunum(rutbe: int) -> void:
	_hazir_no += 1
	var profil := GorunumProfili.hazir(_koken, rutbe, _hazir_no)
	_model = profil.model
	for k in ["yas", "ten", "sac", "kas", "sakal_renk", "goz", "sac_tipi", "sakal_tipi", "yara", "dovme", "ifade", "boy", "irilik", "omuz", "bas", "boyun"]:
		_gorunus[k] = profil[k]
	_rutbe_onizleme = rutbe

func _gorunum_adimi() -> void:
	_baslik("Kültürel donanım önizlemesi")
	var gr := _izgara(4)
	for i in range(-1, 3):
		_secenek(gr, ["Kendi", "Acemi", "Asker", "Elit"][i + 1], _rutbe_onizleme == i, func():
			_rutbe_onizleme = i
			_goster_kaydirmadan(), Vector2(_u * 1.68, _u * 0.55))
	_metin("Yalnız görünüşü gösterir; savaş donanımını değiştirmez.", 0.2)
	var hazir := _dugme("Hazır görünüm değiştir", func():
		_hazir_gorunum(maxi(0, _rutbe_onizleme))
		_goster_kaydirmadan())
	_icerik.add_child(hazir)
	_baslik("Yaş")
	var gy := _izgara(3)
	for i in YASLAR.size():
		_secenek(gy, "%s\n%s" % YASLAR[i], int(_gorunus["yas"]) == i, func():
			_gorunus["yas"] = i
			_goster(), Vector2(_u * 2.28, _u * 0.85))
	_ayar_satiri("Boy", "boy", 0.92, 1.08, 0.02)
	_ayar_satiri("Kilo", "irilik", 0.9, 1.12, 0.02)
	_ayar_satiri("Omuz", "omuz", 0.9, 1.12, 0.02)
	_baslik("Zırh")
	var g := _izgara(2)
	for z in ZIRHLAR:
		_secenek(g, z[1], _model == z[0], func():
			_model = z[0]
			_goster(), Vector2(_u * 3.45, _u * 0.6))
	_baslik("Silah")
	var g2 := _izgara(4)
	for i in Ayarlar.SILAHLAR.size():
		_secenek(g2, Ayarlar.SILAHLAR[i], _silah == i, func():
			_silah = i
			_goster(), Vector2(_u * 1.68, _u * 0.6))
	_baslik("Ana renk")
	var g3 := _izgara(6)
	for r in ANA_RENKLER:
		var c := Color(r)
		_secenek(g3, "", _renk.is_equal_approx(c), func():
			_renk = c
			_goster(), Vector2(_u * 1.08, _u * 0.55), c)
	_baslik("İkinci renk")
	var g4 := _izgara(8)
	for r in IKINCI_RENKLER:
		var c := Color(r)
		_secenek(g4, "", _renk2.is_equal_approx(c), func():
			_renk2 = c
			_goster(), Vector2(_u * 0.8, _u * 0.55), c)

## Klan adı: verilmediyse adın lakabı (Karayel, Gökbörü...).
func _klan() -> String:
	var k := String(_gorunus.get("klan", ""))
	if k == "" and " " in _ad:
		k = _ad.get_slice(" ", _ad.get_slice_count(" ") - 1)
	return k

func _ad_metni() -> String:
	return _ad + ("  ·  " + _klan() + " klanı" if _klan() != "" else "")

## Sancak: büyük önizleme, simge (çizilen işaretler ve hayvan-nesne simgeleri), boyut, konum, çerçeve, zemin bölünmesi.
func _sancak_duzenleyici() -> void:
	_baslik("Sancağın")
	var ust := HBoxContainer.new()
	ust.add_theme_constant_override("separation", int(_u * 0.3))
	_icerik.add_child(ust)
	var buyuk := _arma_kucuk(_desen, int(_gorunus["bolum"]))
	buyuk.set_anchors_preset(Control.PRESET_TOP_LEFT)
	buyuk.custom_minimum_size = Vector2(_u * 2.2, _u * 2.5)
	ust.add_child(buyuk)
	var ayar := VBoxContainer.new()
	ayar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ayar.add_theme_constant_override("separation", int(_u * 0.1))
	ust.add_child(ayar)
	for sat in [["Simge boyu", "olcek", 0.6, 1.3, 0.1], ["Simge yeri", "kayma", -0.3, 0.3, 0.1]]:
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", int(_u * 0.12))
		ayar.add_child(hb)
		var l := Label.new()
		l.text = sat[0]
		l.custom_minimum_size = Vector2(_u * 1.7, 0)
		l.add_theme_font_size_override("font_size", Tema.boy(_u * 0.24))
		hb.add_child(l)
		var anahtar: String = sat[1]
		var deger := float(_gorunus.get(anahtar, 1.0 if anahtar == "olcek" else 0.0))
		for yon in [-1.0, 1.0]:
			var d := _dugme("−" if yon < 0 else "+", func():
				_gorunus[anahtar] = clampf(snappedf(deger + yon * float(sat[4]), 0.01), float(sat[2]), float(sat[3]))
				_goster_kaydirmadan())
			d.custom_minimum_size = Vector2(_u * 0.6, _u * 0.55)
			hb.add_child(d)
	var cs := HBoxContainer.new()
	cs.add_theme_constant_override("separation", int(_u * 0.1))
	ayar.add_child(cs)
	for i in 3:
		_secenek(cs, ["Altın", "Gümüş", "Demir"][i], int(_gorunus.get("cerceve", 0)) == i, func():
			_gorunus["cerceve"] = i
			_goster_kaydirmadan(), Vector2(_u * 1.25, _u * 0.55))
	_baslik("Simge")
	var g5 := _izgara(7)
	for d in range(10 + Arma.SIMGELER.size()):
		var b := _secenek(g5, "", _desen == d, func():
			_desen = d
			_goster_kaydirmadan(), Vector2(_u * 0.95, _u * 0.95), Color(0.16, 0.12, 0.08, 0.9))
		b.add_child(_arma_kucuk(d, int(_gorunus["bolum"])))
	_baslik("Arma zemini")
	var gb := _izgara(5)
	for i in BOLUMLER.size():
		var bb := _secenek(gb, "", int(_gorunus["bolum"]) == i, func():
			_gorunus["bolum"] = i
			_goster_kaydirmadan(), Vector2(_u * 1.1, _u * 1.1), Color(0.16, 0.12, 0.08, 0.9))
		bb.add_child(_arma_kucuk(_desen, i))
	if int(_gorunus["bolum"]) > 0:
		_baslik("Zemin bölümünün rengi")
		var g6 := _izgara(6)
		for rr in ANA_RENKLER:
			var c3 := Color(rr)
			_secenek(g6, "", (_gorunus["renk3"] as Color).is_equal_approx(c3), func():
				_gorunus["renk3"] = c3
				_goster_kaydirmadan(), Vector2(_u * 1.08, _u * 0.55), c3)


## Seçim yapınca listeyi en üste atmadan yeniden çiz.
func _goster_kaydirmadan() -> void:
	var k := _kaydir.scroll_vertical
	_goster()
	await get_tree().process_frame
	await get_tree().process_frame
	_kaydir.scroll_vertical = k

func _arma_kucuk(desen: int, bolum: int) -> Arma:
	var a := Arma.new()
	a.renk = _renk
	a.renk2 = _renk2
	a.renk3 = _gorunus["renk3"]
	a.bolum = bolum
	a.desen = desen
	a.olcek = float(_gorunus.get("olcek", 1.0))
	a.kayma = float(_gorunus.get("kayma", 0.0))
	a.cerceve = int(_gorunus.get("cerceve", 0))
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.set_anchors_preset(Control.PRESET_FULL_RECT)
	a.offset_left = _u * 0.15
	a.offset_right = -_u * 0.15
	a.offset_top = _u * 0.08
	a.offset_bottom = -_u * 0.08
	return a

func _renk_secimi(baslik: String, anahtar: String, adlar: Array, renkler: Array, sutun: int) -> void:
	_baslik(baslik)
	var g := _izgara(sutun)
	for i in adlar.size():
		var c := Color(renkler[i])
		var b := _secenek(g, adlar[i], int(_gorunus[anahtar]) == i, func():
			_gorunus[anahtar] = i
			_goster_kaydirmadan(), Vector2(_u * 6.9 / sutun - _u * 0.1, _u * 0.55), c.darkened(0.15))
		if c.get_luminance() > 0.55:
			b.add_theme_color_override("font_color", Color(0.1, 0.08, 0.06))

func _tip_secimi(baslik: String, anahtar: String, adlar: Array, sutun: int) -> void:
	_baslik(baslik)
	var g := _izgara(sutun)
	for i in adlar.size():
		_secenek(g, adlar[i], int(_gorunus[anahtar]) == i, func():
			_gorunus[anahtar] = i
			_goster_kaydirmadan(), Vector2(_u * 6.9 / sutun - _u * 0.1, _u * 0.55))

## Yüz: ten, saç, kaş, sakal ve göz. Kamera yüze yaklaşır, kask çıkarılır.
func _yuz_adimi() -> void:
	_yakin = true
	var uyum := GorunumProfili.uyum(_model, _gorunus, false)
	if _model == "sovalye":
		_metin("Pelerinli şövalyenin başı kukuleta altında ve sakalı modelin kendisinde: saç ve sakal biçimi yerine renkleri değişir. Biçimleri görmek için Beden adımında Zırhlı savaşçıyı seç.", 0.2, Color(1.0, 0.75, 0.45))
	_renk_secimi("Ten", "ten", [Ceviri.sec("Açık", "Light")] + TEN_ADLARI.slice(1), TEN_RENKLERI, 4)
	if uyum.sac_bicim:
		_tip_secimi("Saç biçimi", "sac_tipi", Kiyafet.SAC_TIPLERI, 4)
	_renk_secimi("Saç rengi", "sac", KIL_ADLARI, KIL_RENKLERI, 5)
	_renk_secimi("Kaş rengi", "kas", KIL_ADLARI, KIL_RENKLERI, 5)
	if uyum.sakal_bicim:
		_tip_secimi("Sakal biçimi", "sakal_tipi", Kiyafet.SAKAL_TIPLERI, 3)
	_renk_secimi("Sakal rengi", "sakal_renk", KIL_ADLARI, KIL_RENKLERI, 5)
	_renk_secimi("Göz rengi", "goz", GOZ_ADLARI, GOZ_RENKLERI, 6)
	_baslik("Yüz ve boyun")
	_ayar_satiri("Baş", "bas", 0.92, 1.08, 0.02)
	_ayar_satiri("Boyun", "boyun", 0.86, 1.2, 0.04)
	if uyum.ifade:
		_tip_secimi("Yüz ifadesi", "ifade", GorunumProfili.IFADE_ADLARI, 4)
	if uyum.yara:
		_tip_secimi("Yara izi", "yara", ["Yok", "Yanakta", "Kaşta", "Çenede"], 4)
		_tip_secimi("Dövme", "dovme", ["Yok", "Alında", "Yanaklarda", "Çenede"], 4)
	if int(_gorunus["yas"]) == 2:
		_metin("Yaşlı seçtiğin için saç ve sakal kırlaşır, yüzde kırışıklar olur.", 0.2, Color(0.85, 0.79, 0.68))

func _ayar_satiri(ad: String, anahtar: String, en_az: float, en_cok: float, adim: float) -> void:
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", int(_u * 0.12))
	_icerik.add_child(satir)
	var l := Label.new()
	l.text = ad
	l.custom_minimum_size = Vector2(_u * 1.4, 0)
	l.add_theme_font_override("font", Tema.baslik_fontu())
	l.add_theme_font_size_override("font_size", Tema.boy(_u * 0.26))
	l.add_theme_color_override("font_color", Tema.ALTIN_ACIK)
	satir.add_child(l)
	var deger := float(_gorunus[anahtar])
	var eksi := _dugme("−", func():
		_gorunus[anahtar] = maxf(en_az, snappedf(float(_gorunus[anahtar]) - adim, 0.01))
		_goster_kaydirmadan())
	eksi.custom_minimum_size = Vector2(_u * 0.6, _u * 0.55)
	eksi.disabled = deger <= en_az + 0.001
	satir.add_child(eksi)
	var v := Label.new()
	if anahtar == "boy":
		v.text = "%d cm" % roundi(176.0 * deger)
	elif anahtar == "irilik":
		# Kilo hem boya hem iriliğe bağlı
		v.text = "%d kg" % roundi(78.0 * pow(deger, 2.2) * pow(float(_gorunus["boy"]), 2.0))
	else:
		v.text = "%d%%" % roundi(deger * 100.0)
	v.custom_minimum_size = Vector2(_u * 1.0, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_theme_font_size_override("font_size", Tema.boy(_u * 0.26))
	satir.add_child(v)
	var arti := _dugme("+", func():
		_gorunus[anahtar] = minf(en_cok, snappedf(float(_gorunus[anahtar]) + adim, 0.01))
		_goster_kaydirmadan())
	arti.custom_minimum_size = Vector2(_u * 0.6, _u * 0.55)
	arti.disabled = deger >= en_cok - 0.001
	satir.add_child(arti)

func _kalan_puan() -> int:
	var t := 0
	for o in _ek:
		t += int(_ek[o])
	return EK_PUAN - t

func _temel_ozellik() -> Dictionary:
	var oz := {"kuvvet": 2, "ceviklik": 2, "dayaniklilik": 2, "kurnazlik": 2, "karizma": 2, "zeka": 2}
	var ek: Dictionary = Gecmis.LISTE[_gecmis]["ozellik"]
	for o in ek:
		oz[o] += ek[o]
	for evre in EVRE_SIRASI:
		var sec := _secim(evre)
		for o in sec[3]:
			oz[o] += int(sec[3][o])
	match int(_gorunus["yas"]):
		0: oz["ceviklik"] += 1
		2:
			oz["zeka"] += 1
			oz["karizma"] += 1
			oz["kuvvet"] = maxi(1, oz["kuvvet"] - 1)
	return oz

func _ozellik_adimi() -> void:
	_baslik("Özellikler")
	_metin("Başlangıcından, hayat hikâyenden ve yaşından gelen değerlerin üstüne %d puan dağıt. Kalan: %d" % [EK_PUAN, _kalan_puan()], 0.23)
	var temel := _temel_ozellik()
	for o in K.OZELLIKLER:
		var bilgi: Array = K.OZELLIKLER[o]
		var satir := HBoxContainer.new()
		satir.add_theme_constant_override("separation", int(_u * 0.12))
		_icerik.add_child(satir)
		var eksi := _dugme("−", func():
			_ek[o] = maxi(0, int(_ek[o]) - 1)
			_goster())
		eksi.custom_minimum_size = Vector2(_u * 0.6, _u * 0.6)
		eksi.disabled = int(_ek[o]) <= 0
		satir.add_child(eksi)
		var deger := Label.new()
		deger.text = str(int(temel[o]) + int(_ek[o]))
		deger.custom_minimum_size = Vector2(_u * 0.5, 0)
		deger.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		deger.add_theme_font_override("font", Tema.baslik_fontu())
		deger.add_theme_font_size_override("font_size", Tema.boy(_u * 0.34))
		deger.add_theme_color_override("font_color", Tema.ALTIN_ACIK if int(_ek[o]) > 0 else Color(0.95, 0.9, 0.8))
		satir.add_child(deger)
		var arti := _dugme("+", func():
			if _kalan_puan() > 0:
				_ek[o] = int(_ek[o]) + 1
				_goster())
		arti.custom_minimum_size = Vector2(_u * 0.6, _u * 0.6)
		arti.disabled = _kalan_puan() <= 0
		satir.add_child(arti)
		var yazi := Label.new()
		var yet: Array = (bilgi[2] as Array).map(func(y): return K.YETENEKLER[y][0])
		yazi.text = "%s — %s\nYetenekler: %s" % [bilgi[0], bilgi[1], ", ".join(yet)]
		yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		yazi.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		yazi.add_theme_font_size_override("font_size", Tema.boy(_u * 0.23))
		satir.add_child(yazi)

func _ad_adimi() -> void:
	_baslik("Adın")
	var satir := HBoxContainer.new()
	satir.add_theme_constant_override("separation", int(_u * 0.12))
	_icerik.add_child(satir)
	var kg := AdGiris.new()
	var giris := AdGiris.new()
	giris.soru = "Karakterinin adı"
	giris.text = _ad
	giris.max_length = 24
	giris.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	giris.custom_minimum_size = Vector2(0, _u * 0.7)
	giris.add_theme_font_size_override("font_size", Tema.boy(_u * 0.32))
	giris.text_changed.connect(func(t: String):
		_ad = t.strip_edges()
		kg.text = _klan()  # elle yazılmadıysa klan soyadından gelir
		_ad_etiket.text = _ad_metni())
	satir.add_child(giris)
	var r := _dugme("Rastgele", func():
		_ad = _rastgele_ad()
		_goster())
	r.custom_minimum_size = Vector2(_u * 2.0, _u * 0.7)
	satir.add_child(r)
	_baslik("Klanının adı")
	var ks := HBoxContainer.new()
	ks.add_theme_constant_override("separation", int(_u * 0.12))
	_icerik.add_child(ks)
	kg.soru = "Klanının adı"
	kg.text = _klan()
	kg.max_length = 20
	kg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kg.custom_minimum_size = Vector2(0, _u * 0.7)
	kg.add_theme_font_size_override("font_size", Tema.boy(_u * 0.32))
	kg.text_changed.connect(func(t: String):
		_gorunus["klan"] = t.strip_edges()
		_ad_etiket.text = _ad_metni())
	ks.add_child(kg)
	var kl := Label.new()
	kl.text = "klanı"
	kl.add_theme_font_size_override("font_size", Tema.boy(_u * 0.3))
	ks.add_child(kl)
	_sancak_duzenleyici()
	_baslik("Hayat hikâyen")
	_metin(_ad + ".\n" + _hikaye(), 0.22, Color(0.9, 0.85, 0.74))
	_baslik("Özet")
	var bilgi: Dictionary = Gecmis.LISTE[_gecmis]
	var kr: Dictionary = K.KRALLIKLAR[_koken]
	var oz := _temel_ozellik()
	var oz_metin := []
	for o in K.OZELLIKLER:
		oz_metin.append("%s %d" % [K.OZELLIKLER[o][0], int(oz[o]) + int(_ek[o])])
	_metin("%s · %s %s\n%s · %s\n%d altın, %d asker\n%s" % [bilgi["ad"], kr["ad"], "krallığına bağlı" if _bas == "lord" else "kökenli",
		ZIRHLAR[0][1] if _model == ZIRHLAR[0][0] else ZIRHLAR[1][1], Ayarlar.SILAHLAR[_silah],
		int(bilgi["altin"]), K.toplam(bilgi["birlik"]), " · ".join(oz_metin)], 0.24)
	if _kalan_puan() > 0:
		_metin("Dağıtılmamış %d özellik puanın var (Özellikler adımı)." % _kalan_puan(), 0.22, Color(1.0, 0.7, 0.4))

func _rastgele_ad() -> String:
	return "%s %s" % [ADLAR[randi() % ADLAR.size()], LAKAPLAR[randi() % LAKAPLAR.size()]]

# ---------------------------------------------------------------- önizleme ve başlangıç

func _onizleme() -> void:
	_sahne_kur()
	if is_instance_valid(_gorsel):
		_gorsel.hide()
		if _gorsel.get_parent() == _doner:
			_doner.remove_child(_gorsel)
		_gorsel.queue_free()
	_gorsel = AskerGorsel.new()
	_doner.add_child(_gorsel)
	_gorsel.kur(_model, _renk, 0.4, false, _onizleme_sinifi())
	_gorsel.oynatici.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
	_gorsel._seyrek = false
	_arma.renk = _renk
	_arma.renk2 = _renk2
	_arma.desen = _desen
	_arma.olcek = float(_gorunus.get("olcek", 1.0))
	_arma.kayma = float(_gorunus.get("kayma", 0.0))
	_arma.cerceve = int(_gorunus.get("cerceve", 0))
	_arma.queue_redraw()
	_ad_etiket.text = _ad_metni()
	_arma.bolum = int(_gorunus["bolum"])
	_arma.renk3 = _gorunus["renk3"]
	_arma.queue_redraw()
	var pz := _poz()
	if not pz.is_empty() and int(pz[2]) >= 0:
		_gorsel.gorunum_uygula(_koken, int(pz[2]), _renk, _renk2, _adim == 7)
	_gorsel.beden_uygula(_gorunus)
	_durus_ayarla()
	_kamera_ayarla()
	_kask_goster()
	_ozet_guncelle()
	_hikaye_etiket.text = _hikaye(_adim) if _adim >= 2 else ("%s kökenli · %s" % [K.KRALLIKLAR[_koken]["ad"], Gecmis.LISTE[_gecmis]["ad"]])

## Dengeli bir savaşçı: rastgele kültür ve yüz, iki puan da dağıtılmış.
func _hizli_hazirla() -> void:
	_koken = randi() % K.KRALLIKLAR.size()
	_hazir_no = randi() % 1000
	_hazir_gorunum(1)
	_rutbe_onizleme = -1
	_kokene_gore_renk()
	_ek["kuvvet"] = 1
	_ek["dayaniklilik"] = 1

func _hizli_basla() -> bool:
	await get_tree().process_frame
	return _basla()

func _basla() -> bool:
	if _ad == "":
		_ad = _rastgele_ad()
	K.oyuncu_adi = _ad
	K.oyuncu_model = _model
	K.oyuncu_renk = _renk
	K.oyuncu_renk2 = _renk2
	K.oyuncu_simge = _desen
	var klan_yazili := String(_gorunus.get("klan", "")) != ""
	_gorunus["klan"] = _klan()
	K.oyuncu_gorunus = GorunumProfili.duzelt(_gorunus, _model)
	K.oyuncu_koken = _koken
	K.oyuncu_hikaye = _ad + ". " + _hikaye()
	Ayarlar.ata("oyuncu_silah", _silah)
	K.yeni_oyun(_bas, _koken if _bas == "lord" else -1, false, _gecmis)
	var temel := _temel_ozellik()
	for o in K.OZELLIKLER:
		K.ozellik[o] = clampi(int(temel[o]) + int(_ek[o]), 1, K.OZELLIK_SINIRI)
	for evre in EVRE_SIRASI:
		var sec := _secim(evre)
		for y in sec[4]:
			K.yetenek[y] = int(K.yetenek.get(y, 0)) + int(sec[4][y])
		var ek: Dictionary = sec[5]
		K.altin += int(ek.get("altin", 0))
		K.un += int(ek.get("un", 0))
		if ek.has("iliski"):
			K.iliski_degistir(_koken, int(ek["iliski"]))
	if _bas != "lord":
		K.iliski_degistir(_koken, -40 if _gecmis == "prens" else 10)
	K.gorev_baslat(_evre["olay"], {"kardes": _kardes})
	if not K.yeni_kampanya_kaydet():  # yer yoksa yuvadaki eski kampanyanın üstüne yazma
		K._kayit_hatasi()
		if not klan_yazili:
			_gorunus.erase("klan")  # klan yine soyadı izlesin
		return false
	get_tree().change_scene_to_file("res://sahneler/harita.tscn")
	return true
