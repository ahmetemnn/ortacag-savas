class_name Ceviri
extends Translation
## İngilizce arayüz (0.96). Oyunun mantığı, adları ve kayıtları Türkçe kalır; çeviri yalnız ekrana yazılırken yapılır.
## Label, Button ve seçim kutuları TranslationServer üzerinden kendiliğinden, elle çizilen yazılar Ceviri.y() ile gelir.
## Kaynak: ceviri/en.json → araclar/metin_cikar.py --derle → assets/ceviri_en.json: [kaynak, çeviri, yer tutucu türleri].

const DOSYA := "res://assets/ceviri_en.json"
const AYRAC := ["\n", "  ·  ", " · ", " — ", " → ", ". ", "; ", ": ", " (", ", ", " + ", "/", " ile "]
const ONBELLEK := 6000

static var _tek: Ceviri
static var _etkin := false

var _tam := {}  # kaynak -> çeviri
var _kucuk := {}  # küçük harfli kaynak -> küçük harfli çeviri
var _kalip := []  # [kaynak, çeviri, türler, sabit uzunluk, RegEx ya da null]
var _dizin := {}  # sözcük -> kalıp sıraları
var _bellek := {}
var _harf := RegEx.create_from_string("\\p{L}{2}")
var _sozcuk := RegEx.create_from_string("\\p{L}+")
var _ek := RegEx.create_from_string("^(.*[^\\s])'(\\p{Ll}{1,5})$")
var _yer := RegEx.create_from_string("\\{(\\d+)\\}")
## Denetim: çevrilemeyen metinler burada toplanır (yalnız testler açar).
var denetim := false
var eksikler := {}

## Ayarlar.uygula() çağırır. "tr" ya da "en"
static func dil_sec(dil: String) -> void:
	if dil == "en" and _tek == null:
		_tek = Ceviri.new()
		_tek.locale = "en"
		_tek._yukle()
	# Motor, karşılığı olmayan dilde "en"e düşer: Türkçede çeviri kayıtlı kalmamalı
	if dil == "en" and not _etkin:
		TranslationServer.add_translation(_tek)
	elif dil != "en" and _etkin:
		TranslationServer.remove_translation(_tek)
	_etkin = dil == "en"
	if TranslationServer.get_locale() != dil:
		TranslationServer.set_locale(dil)

static func ingilizce() -> bool:
	return _etkin

## Elle çizilen yazı için: seçili dilde metin
static func y(metin: String) -> String:
	return _tek.cevir(metin) if ingilizce() else metin

func _get_message(m: StringName, _baglam: StringName) -> StringName:
	return StringName(cevir(String(m)))

func _yukle() -> void:
	var v = JSON.parse_string(FileAccess.get_file_as_string(DOSYA))
	if v is Array:
		kur(v)

func kur(v: Array) -> void:
	for x in v:
		if x[2] == "":
			_tam[x[0]] = x[1]
			_kucuk[_kucult(x[0])] = String(x[1]).to_lower()
	# Dizin: kalıbın en seyrek sözcüğü. Önce sözcük sıklığı sayılır.
	var sayi := {}
	var sozler := []
	for x in v:
		if x[2] == "":
			continue
		var s := {}
		for m in _sozcuk.search_all(_yer.sub(x[0], "\u0001", true)):
			s[m.get_string()] = true
		for w in s:
			sayi[w] = sayi.get(w, 0) + 1
		sozler.append([x, s.keys()])
	for z in sozler:
		var x: Array = z[0]
		var en := ""
		for w in z[1]:
			# Yer tutucuya bitişik sözcük metinde başka harflerle birleşebilir; dizine girmez
			if (en == "" or sayi[w] < sayi[en]) and not _bitisik(x[0], w):
				en = w
		if not _dizin.has(en):
			_dizin[en] = []
		_dizin[en].append(_kalip.size())
		_kalip.append([x[0], x[1], x[2], _yer.sub(x[0], "", true).length(), null])

func _bitisik(k: String, w: String) -> bool:
	return ("}" + w) in k or (w + "{") in k

static func _kucult(s: String) -> String:
	return s.replace("I", "ı").replace("İ", "i").to_lower()

func cevir(metin: String) -> String:
	if _bellek.has(metin):
		return _bellek[metin]
	var s := _cevir(metin, 0)
	if _bellek.size() >= ONBELLEK:
		_bellek.clear()
	_bellek[metin] = s
	return s

func _cevir(m: String, derin: int) -> String:
	if _tam.has(m):
		return _tam[m]
	if derin > 7 or _harf.search(m) == null:
		return m
	# Baştaki ve sondaki boşluk, madde işareti
	var bas := 0
	while bas < m.length() and m[bas] in " \n\t»•◆·+–-":
		bas += 1
	var son := m.length()
	while son > bas and m[son - 1] in " \n\t":
		son -= 1
	if bas > 0 or son < m.length():
		return m.substr(0, bas) + _cevir(m.substr(bas, son - bas), derin + 1) + m.substr(son)
	var k := _kalipla(m, derin)
	if k != "":
		return k
	for a: String in AYRAC:
		var i := m.find(a)
		if i <= 0:
			continue
		var p := m.split(a)
		var c: PackedStringArray = []
		var degisti := false
		for x in p:
			# Cümle sonu noktası parçada kalmaz; kaynakta noktalı olabilir
			var e := _parca(x, a, derin)
			degisti = degisti or e != x
			c.append(e)
		if degisti:
			return a.join(c) if a != " ile " else " and ".join(c)
	var kk := _kucult(m)
	if _kucuk.has(kk):
		if m == kk:
			return _kucuk[kk]
		var b: String = _kucuk[kk]
		return b.to_upper() if m.length() > 1 and m == Turkce.buyuk(m) else b.left(1).to_upper() + b.substr(1)
	var e := _ek.search(m)
	if e != null:
		return _cevir(e.get_string(1), derin + 1)
	if m.ends_with(".") or m.ends_with(")") or m.ends_with("!") or m.ends_with(":") or m.ends_with(","):
		var g := m.left(-1)
		var c := _cevir(g, derin + 1)
		if c != g:
			return c + m.right(1)
	if denetim:
		eksikler[m] = eksikler.get(m, 0) + 1
	return m

func _parca(x: String, a: String, derin: int) -> String:
	if a == ". ":
		var n := x + "."
		if _tam.has(n):
			return String(_tam[n]).trim_suffix(".")
		var k := _kalipla(n, derin)
		if k != "":
			return k.trim_suffix(".")
	# ", tekel kurdun" gibi ayracıyla birlikte yazılmış ek parça
	for on: String in [a, a.strip_edges(false, true)]:
		var t: String = on + x
		var e: String = _tam.get(t, "")
		if e == "" and a != "\n":
			e = _kalipla(t, derin)
		if e != "" and on != "" and e.begins_with(on):
			return e.trim_prefix(on)
	return _cevir(x, derin + 1)

func _kalipla(m: String, derin: int) -> String:
	var aday := {}
	for w in _sozcuk.search_all(m):
		for i in _dizin.get(w.get_string(), []):
			aday[i] = true
	for i in _dizin.get("", []):
		aday[i] = true
	var l := aday.keys()
	l.sort_custom(func(p, q): return _kalip[p][3] > _kalip[q][3])
	for i in l:
		var x: Array = _kalip[i]
		if x[3] > m.length():
			continue
		if x[4] == null:
			x[4] = _derle(x[0], x[2])
		var r: RegExMatch = x[4].search(m)
		if r == null:
			continue
		var s: String = x[1]
		for n in range(1, r.get_group_count() + 1):
			var g := r.get_string(n)
			s = s.replace("{%d}" % n, "\u0002%d\u0002" % n)
			s = s.replace("\u0002%d\u0002" % n, _cevir(g, derin + 1) if x[2][n - 1] == "s" else g)
		return s
	return ""

func _derle(k: String, turler: String) -> RegEx:
	var s := "(?s)^"
	var i := 0
	for m in _yer.search_all(k):
		s += _kacis(k.substr(i, m.get_start() - i))
		s += "([+-]?[\\d.]+)" if turler[int(m.get_string(1)) - 1] == "d" else "(.*?)"
		i = m.get_end()
	return RegEx.create_from_string(s + _kacis(k.substr(i)) + "$")

static func _kacis(s: String) -> String:
	var c := ""
	for h in s:
		c += "\\" + h if h in "\\^$.|?*+()[]{}" else h
	return c
