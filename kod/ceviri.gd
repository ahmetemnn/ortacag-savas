class_name Ceviri
extends Translation
## İngilizce arayüz (0.96). Oyunun mantığı, adları ve kayıtları Türkçe kalır; çeviri yalnız ekrana yazılırken yapılır.
## Label, Button ve seçim kutuları TranslationServer üzerinden kendiliğinden, elle çizilen yazılar Ceviri.y() ile gelir.
## Kaynak: ceviri/en.json → araclar/metin_cikar.py --derle → assets/ceviri_en.json: [kaynak, çeviri, yer tutucu türleri].

const DOSYA := "res://assets/ceviri_en.json"
const AYRAC := ["\n", "  ·  ", " · ", " — ", " → ", ". ", "; ", ": ", " (", ", ", " + ", "/", " ile ", "   "]
const ONBELLEK := 6000
const COGUL := {"archer": "archers", "horse archer": "horse archers", "mule": "mules", "tool": "tools"}
const TEKIL := {"troops": "soldier", "sheep": "sheep", "wounded": "wounded", "cities": "city", "men": "man", "children": "child", "spies": "spy", "horses": "horse", "villages": "village", "castles": "castle", "battles": "battle", "axes": "axe", "companies": "company", "caravans": "caravan", "branches": "branch", "pieces": "piece", "places": "place", "oaths": "oath", "victories": "victory", "candidates": "candidate", "provinces": "province", "families": "family", "properties": "property", "supplies": "supply", "allies": "ally", "enemies": "enemy", "businesses": "business"}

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
var _sayi_bas := RegEx.create_from_string("^([%×~]?[+-]?[\\d.,]+%?\\s+)(\\p{L}.*)$")
var _sayi_son := RegEx.create_from_string("^(.*\\p{L}[)]?)(\\s+[%×~+-]*[\\d.,]+)$")
static var _yz := RegEx.create_from_string("%([\\d.,]*\\d)")
var _bir := RegEx.create_from_string("(^|[^\\d.,×+/-])1 (days|hours|lands|holdings|cities|castles|villages|volunteers|units|mules|carts|horses|bundles|battles|soldiers|men|points|levels|targets|arrows|quests|companions|prisoners|workers|provinces|wars|enemies|allies|rounds|seats|votes|children|candidates|caravans|businesses|clans|lords|families|spies|exiles|steps|meters|types|victories|opponents|suspects|clues|contracts|letters|tiers|kinds|places|members|veterans|troops|archers|lords|weapons|tools|prizes|items|scouts|spies|fights|sheep|wounded)\\b")
var _etiket := RegEx.create_from_string("\\[/?[a-z_]+(=[^\\]]*)?\\]")
var _gun := RegEx.create_from_string("^Gün (\\d+): ([\\s\\S]*)$")
var _kucukharf := RegEx.create_from_string("(^|\\s)\\p{Ll}{3,}")
static var _ondalik := RegEx.create_from_string("(\\d),(\\d{1,2})(?!\\d)")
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

## Türkçesi tek, İngilizcesi yere göre değişen kısa sözcükler: Ceviri.sec("Al", "Take")
static func sec(tr_: String, en: String) -> String:
	return en if ingilizce() else tr_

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
	for x in v:  # "   ·   Ganimet…" gibi ayraçla yazılmış ekler ayraçsız da bulunsun
		if x[2] == "":
			var a := _kirp(x[0])
			if a != x[0] and a != "" and not _tam.has(a):
				_tam[a] = _kirp(x[1])
	# "Brunvale" + " haydut kampı" gibi ada eklenen parçalar kalıp olur
	var ekler := []
	for x in v:
		var k: String = x[0]
		if x[2] == "" and _kirp(k).length() > 3 and _harf.search(k) != null:
			if k.begins_with(" ") and _kirp(k) == k.strip_edges() and not k[1] in "(+-%":
				ekler.append(["{1}" + k, "{1}" + x[1], "s", true])
			elif k.ends_with(" ") and _kirp(k) == k.strip_edges() and not k.strip_edges().right(1) in ".:!?":
				ekler.append([k + "{1}", x[1] + "{1}", "s", true])
	for x in v:  # ayraçla başlayan kalıp, metin bölününce ayraçsız kalır
		if x[2] != "":
			var a := _kirp(x[0])
			if a != x[0] and _harf.search(_yer.sub(a, "", true)) != null:
				ekler.append([a, _kirp(x[1]), x[2]])
	v = v + ekler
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
		_kalip.append([x[0], x[1], x[2], _yer.sub(x[0], "", true).length(), null, x.size() > 3])

static func _kirp(s: String) -> String:
	return s.lstrip(" ·\n,;").rstrip(" ·\n")

func _bitisik(k: String, w: String) -> bool:
	return ("}" + w) in k or (w + "{") in k

static func _yuzde(s: String) -> String:
	return _ondalik.sub(_yz.sub(s, "$1%", true), "$1.$2", true)

static func _kucult(s: String) -> String:
	return s.replace("I", "ı").replace("İ", "i").to_lower()

func cevir(metin: String) -> String:
	if _bellek.has(metin):
		return _bellek[metin]
	var s := _tekil(_cevir(metin, 0)) if _harf.search(metin) != null else _yuzde(metin)
	if _bellek.size() >= ONBELLEK:
		_bellek.clear()
	_bellek[metin] = s
	return s

## Boşlukla ayrılan iki değeri, iki yanı da tanınan yerden böler (tanınmazsa ilk boşluk kalır).
func _bol(d: Array[String], n: int) -> void:
	var w := (d[n] + " " + d[n + 1]).split(" ")
	var en := -1
	for i in range(1, w.size()):
		var a := " ".join(w.slice(0, i))
		var b := " ".join(w.slice(i))
		var puan := int(_bilinen(a)) * 2 + int(_bilinen(b)) * 2 + int(_ek.search(a) != null) * 3
		if puan > en:
			en = puan
			d[n] = a
			d[n + 1] = b

func _bilinen(s: String) -> bool:
	var e := _ek.search(s)
	return _tam.has(s) or _kucuk.has(s) or _ad_mi(s if e == null else e.get_string(1))

## Dünyadaki adlar (yerleşim, ordu, lord) ve oyuncunun yazdığı adlar
var _adlar := {}
var _yazilan := {}
var _ad_an := -100000

func _adlari_oku() -> void:
	var simdi := Time.get_ticks_msec()
	if simdi - _ad_an < 3000:
		return
	_ad_an = simdi
	var agac := Engine.get_main_loop() as SceneTree
	var k: Node = agac.root.get_node_or_null("Kampanya") if agac != null else null
	if k == null:
		return
	_adlar.clear()
	for y in k.yerlesimler:
		_adlar[y["ad"]] = true
	for o in k.ordular:
		_adlar[o["ad"]] = true
	for i in k.KRALLIKLAR.size():
		_adlar[k.kr(i)["ad"]] = true
	var once := _yazilan.keys()
	_yazilan.clear()
	for ad in [k.oyuncu_adi, k.klan_adi(), k.oyuncu_krallik_adi] + k.aile.get("cocuklar", []).map(func(c): return c.get("ad", "") if c is Dictionary else ""):
		if str(ad).length() > 1 and ad != "Adsız":
			_yazilan[str(ad)] = true
	if once != _yazilan.keys():
		_bellek.clear()

func _ad_mi(s: String) -> bool:
	_adlari_oku()
	return _adlar.has(s) or _yazilan.has(s)

func _ozel(s: String) -> bool:
	_adlari_oku()
	return _yazilan.has(s)

## [color=…]Tek elli 10[/color]: etiketler durur, aradaki yazı çevrilir
func _etiketli(m: String, derin: int) -> String:
	var s := ""
	var i := 0
	for e in _etiket.search_all(m):
		s += _cevir(m.substr(i, e.get_start() - i), derin + 1) + e.get_string()
		i = e.get_end()
	return s + _cevir(m.substr(i), derin + 1)

## "1 days" → "1 day"
func _tekil(s: String) -> String:
	if not "1 " in s:
		return s
	for m in _bir.search_all(s):
		var w := m.get_string(2)
		s = s.replace(m.get_string(), m.get_string(1) + "1 " + String(TEKIL.get(w, w.trim_suffix("s"))))
	return s

func _cevir(m: String, derin: int) -> String:
	if derin > 0 and _ozel(m):  # oyuncunun yazdığı ad sözlükte de olsa çevrilmez
		return m
	if _tam.has(m):
		return _tam[m]
	if derin > 7 or _harf.search(m) == null:
		return _yuzde(m)
	if "[" in m and _etiket.search(m) != null:
		return _etiketli(m, derin)
	# "Gün 5: Aldrenhal…" önündeki tarih cümlenin parçası değildir: önce tarihli kalıplar, sonra kalanı ayrı
	var g := _gun.search(m)
	if g != null:
		var t := _kalipla(m, derin, true)
		return t if t != "" else "Day %s: %s" % [g.get_string(1), _cevir(g.get_string(2), derin + 1)]
	var k := _kalipla(m, derin)
	if k != "":
		return k
	# Baştaki ve sondaki boşluk ile madde işareti; sonra artı, ayraç ve tırnak
	for kume: Array in [[" \n\t»•◆·▲▼~", " \n\t"], ["+–-(\"", "\"):"]]:
		var bas := 0
		while bas < m.length() and m[bas] in kume[0]:
			bas += 1
		var son := m.length()
		while son > bas and m[son - 1] in kume[1]:
			son -= 1
		if bas > 0 or son < m.length():
			return m.substr(0, bas) + _cevir(m.substr(bas, son - bas), derin + 1) + m.substr(son)
	for a: String in AYRAC:
		if m.find(a) <= 0:
			continue
		var p := m.split(a)
		var c := _parcala(p, a, derin)
		if a == " ile ":  # "A ile B"; "ile savaştayız" gibi cümle parçasında dokunma
			if range(p.size()).all(func(n): return c[n] != p[n] or _ad_mi(p[n])):
				return " and ".join(c)
			continue
		var birlesik := a.join(c)
		if birlesik != m:
			return birlesik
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
		var on := m.left(-1)
		var c := _cevir(on, derin + 1)
		if c != on:
			return c + m.right(1)
	# "5 piyade", "30   Ordu sınırı", "Zırh 50", "Kaba %11"
	var n := _sayi_bas.search(m)
	if n != null:
		var c := _cevir(n.get_string(2), derin + 1)
		if c != n.get_string(2):
			var on := n.get_string(1)
			return _yuzde(on) + (String(COGUL.get(c, c)) if on.strip_edges() != "1" else c)
	n = _sayi_son.search(m)
	if n != null:
		var c := _cevir(n.get_string(1), derin + 1)
		if c != n.get_string(1):
			return c + _yuzde(n.get_string(2))
	# Hepsi bilinen iki üç sözcük: "Acemi piyade"
	var w := m.split(" ", false)
	if w.size() > 1 and w.size() < 4:
		var c: PackedStringArray = []
		for x in w:
			var e2: String = _tam.get(x, _kucuk.get(_kucult(x), ""))
			if e2 == "" or " " in e2:
				break
			c.append(e2)
		if c.size() == w.size():
			var b := " ".join(c)
			return b.left(1).to_upper() + b.substr(1).to_lower() if m[0] != _kucult(m[0]) else b.to_lower()
	if denetim and not AYRAC.any(func(a): return a in m):
		eksikler[m] = eksikler.get(m, 0) + 1
	return m

## Parçaları çevirir. Kaynakta ayraç taşıyan uzun metin ("A, b. C") bölünmeden bulunsun diye yan yana parçalar
## önce birlikte, en uzunundan başlayarak aranır.
func _parcala(p: PackedStringArray, a: String, derin: int) -> PackedStringArray:
	var c: PackedStringArray = []
	var i := 0
	while i < p.size():
		var bulundu := ""
		var j := mini(p.size(), i + 9)
		while j > i:
			var ham := a.join(p.slice(i, j))
			if j - i < p.size():
				bulundu = _bul(ham, a, derin)
			if bulundu != "":
				break
			j -= 1
		if bulundu != "":
			c.append(bulundu)
			i = j
		else:
			c.append(_cevir(p[i], derin + 1))
			i += 1
	return c

func _bul(x: String, a: String, derin: int) -> String:
	if x == "":
		return ""
	if _tam.has(x):
		return _tam[x]
	var ic := x.strip_edges()
	if ic != x:
		var c := _bul(ic, a, derin)
		return "" if c == "" else x.left(x.find(ic)) + c + x.substr(x.find(ic) + ic.length())
	if a == ". ":  # bölünen cümlenin noktası ayraçta kaldı
		var e: String = _tam.get(x + ".", "")
		if e == "" and x.length() < 300:
			e = _kalipla(x + ".", derin)
		if e.ends_with("."):
			return e.trim_suffix(".")
	# ", tekel kurdun" gibi ayracıyla birlikte yazılmış ek parça
	for on: String in [a, a.strip_edges(false, true)]:
		var e: String = _tam.get(on + x, "")
		if e != "" and on != "" and e.begins_with(on):
			return e.trim_prefix(on)
	return _kalipla(x, derin) if x.length() < 300 else ""

func _kalipla(m: String, derin: int, tarihli := false) -> String:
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
		if x[3] > m.length() or (tarihli and not String(x[0]).begins_with("Gün {1}: ")):
			continue
		if x[4] == null:
			x[4] = _derle(x[0], x[2])
		var r: RegExMatch = x[4].search(m)
		if r == null:
			continue
		var d: Array[String] = []
		for n in range(1, r.get_group_count() + 1):
			d.append(r.get_string(n))
		for n in d.size() - 1:  # yan yana iki ad: "Lord Aldwyn'in Redwick" doğru yerden bölünsün
			if x[2][n] == "s" and x[2][n + 1] == "s" and "{%d} {%d}" % [n + 1, n + 2] in x[0]:
				_bol(d, n)
		var s: String = x[1]
		var gecer := true
		for n in d.size():
			var c := _cevir(d[n], derin + 1) if x[2][n] == "s" else d[n]
			if x[5] and c == d[n] and not _ad_mi(c) and _kucukharf.search(c) != null:
				gecer = false  # ek kalıbı ("{1} klanı") çevrilemeyen bir cümlenin ortasına takıldı
				break
			s = s.replace("{%d}" % (n + 1), "\u0002%d\u0003" % n)
			s = s.replace("\u0002%d\u0003" % n, c)
		if gecer:
			return s
	return ""

func _derle(k: String, turler: String) -> RegEx:
	# Yer tutucu, kalıpta olmayan satır sonunu ve " · " ayracını aşamaz: yoksa komşu yazıyı da yutar
	var ic := "(?:(?!%s)[\\s\\S])*?" % "|".join([["\n", "\\n"], [" · ", " · "], [". ", "\\. "]].filter(func(a): return not a[0] in k).map(func(a): return a[1]))
	if "\n" in k and " · " in k and ". " in k:
		ic = "[\\s\\S]*?"
	var s := "^"
	var i := 0
	for m in _yer.search_all(k):
		s += _kacis(k.substr(i, m.get_start() - i))
		s += "([+-]?[\\d.]+)" if turler[int(m.get_string(1)) - 1] == "d" else "(%s)" % ic
		i = m.get_end()
	return RegEx.create_from_string(s + _kacis(k.substr(i)) + "\\z")

static func _kacis(s: String) -> String:
	var c := ""
	for h in s:
		c += "\\" + h if h in "\\^$.|?*+()[]{}" else h
	return c
