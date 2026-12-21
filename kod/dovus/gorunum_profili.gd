class_name GorunumProfili
extends RefCounted
## Karakter görünümü için saf doğrulama ve hazır görünüm modülü (OC-0040).
## Sahne, düğüm ve genel rastgele akış kullanmaz; girdi sözlüğünü değiştirmez.
## Alanlar karakter_olustur.gd / AskerGorsel.beden_uygula / Kampanya.oyuncu_gorunus ile uyumludur.

const IFADE_ADLARI := ["Nötr", "Ciddi", "Sert", "Neşeli"]
const MODELLER := ["paladin", "sovalye"]
const KULTUR_SAYISI := 8
const RUTBE_SAYISI := 3
const VARSAYILAN_RENK3 := Color("2e2826")

## Tamsayı alanlar: [en az, en çok, varsayılan]
const TAM_ALANLAR := {
	"yara": [0, 3, 0], "dovme": [0, 3, 0], "yas": [0, 2, 1], "ten": [0, 3, 0],
	"sac": [0, 4, 1], "kas": [0, 4, 1], "sakal_renk": [0, 4, 1], "goz": [0, 5, 0],
	"sac_tipi": [0, 6, 0], "sakal_tipi": [0, 6, 0], "bolum": [0, 4, 0],
	"ifade": [0, 3, 0], "cerceve": [0, 2, 0],
}
## Ondalık alanlar: [en az, en çok, varsayılan] (karakter oluşturma kaydırıcı aralıkları)
const ONDALIK_ALANLAR := {
	"bas": [0.92, 1.08, 1.0], "boyun": [0.86, 1.2, 1.0], "omuz": [0.9, 1.12, 1.0],
	"boy": [0.92, 1.08, 1.0], "irilik": [0.9, 1.12, 1.0],
	"olcek": [0.6, 1.3, 1.0], "kayma": [-0.3, 0.3, 0.0],
}

# Kültüre göre yalnız kuaför/moda havuzları (fiziksel özellik değil). Her havuz 7 biçimden 4-5 tanesi.
const SAC_HAVUZLARI := [
	[0, 2, 4, 6], [1, 3, 5, 0], [2, 3, 5, 6], [0, 1, 4, 5],
	[3, 4, 6, 2], [1, 0, 2, 5], [4, 5, 3, 0], [6, 1, 2, 3],
]
const SAKAL_HAVUZLARI := [
	[0, 1, 4, 5], [0, 2, 3, 6], [0, 4, 5, 6], [0, 1, 2, 3],
	[0, 3, 5, 6], [0, 2, 4, 5], [0, 1, 3, 6], [0, 4, 2, 1],
]
const SOVALYE_ORANI := [0.2, 0.3, 0.25, 0.35, 0.3, 0.2, 0.35, 0.25]
const EKIPMAN_ONERI := ["hafif_er", "orta_cavus", "agir_komutan"]

static func varsayilan() -> Dictionary:
	var d := {}
	for k in TAM_ALANLAR:
		d[k] = int(TAM_ALANLAR[k][2])
	for k in ONDALIK_ALANLAR:
		d[k] = float(ONDALIK_ALANLAR[k][2])
	d["renk3"] = VARSAYILAN_RENK3
	return d

## Sayıya çevirir; NaN, INF, bool, boş ve sayısal olmayan değerde varsayılan döner.
static func _sayi(v: Variant, yedek: float) -> float:
	var t := typeof(v)
	var f := yedek
	if t == TYPE_INT or t == TYPE_FLOAT:
		f = float(v)
	elif t == TYPE_STRING or t == TYPE_STRING_NAME:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			f = s.to_float()
	if is_nan(f) or is_inf(f):
		return yedek
	return f

static func _renk(v: Variant, yedek: Color) -> Color:
	var r := yedek
	match typeof(v):
		TYPE_COLOR:
			r = v
		TYPE_STRING, TYPE_STRING_NAME:
			var s := String(v).strip_edges()
			if Color.html_is_valid(s):
				r = Color.html(s)
		TYPE_ARRAY:
			var a: Array = v
			if a.size() >= 3 and a.size() <= 4:
				var k := [0.0, 0.0, 0.0, 1.0]
				for i in a.size():
					k[i] = _sayi(a[i], -1.0)
					if k[i] < 0.0:
						return yedek
				r = Color(k[0], k[1], k[2], k[3])
	if not (is_finite(r.r) and is_finite(r.g) and is_finite(r.b) and is_finite(r.a)):
		return yedek
	return Color(clampf(r.r, 0.0, 1.0), clampf(r.g, 0.0, 1.0), clampf(r.b, 0.0, 1.0), 1.0)

## Görünümü UI güvenli sınırlara getirir. Bilinmeyen alanlar (arma, klan vb.) aynen korunur.
## Girdi değişmez; sonuç yeni bir sözlüktür. [param _model] ileride modele özel sınırlar için ayrılmıştır.
static func duzelt(g: Dictionary, _model: String = "") -> Dictionary:
	var s := g.duplicate(true)
	for k in TAM_ALANLAR:
		var a: Array = TAM_ALANLAR[k]
		var f := clampf(_sayi(s.get(k), float(a[2])), float(a[0]), float(a[1]))
		s[k] = int(roundf(f))
	for k in ONDALIK_ALANLAR:
		var a: Array = ONDALIK_ALANLAR[k]
		s[k] = clampf(_sayi(s.get(k), float(a[2])), float(a[0]), float(a[1]))
	# Eski kayıtta bağımsız kaş/sakal rengi yoksa saç rengini koru.
	if not g.has("kas"):
		s["kas"] = s["sac"]
	if not g.has("sakal_renk"):
		s["sakal_renk"] = s["sac"]
	s["renk3"] = _renk(s.get("renk3"), VARSAYILAN_RENK3)
	return s

## Modelin gerçekten desteklediği görünüm parçaları. Kayıttaki tercihler silinmez; yalnız yetenek bildirir.
## Paladin: yüz shader'ı, saç/sakal parçaları, yara ve ifade. Pelerinli şövalye: yalnız ten, göz ve kıl rengi;
## başı kukuleta altında, sakalı modelde. Bilinmeyen model: hepsi kapalı (güvenli fallback).
static func uyum(model: String, g: Dictionary, kask: bool) -> Dictionary:
	var s := duzelt(g, model)
	var paladin := model == "paladin"
	var sovalye := model == "sovalye"
	var sac_bicim := paladin
	var sakal_bicim := paladin
	return {
		"yuz": paladin or sovalye,
		"sac_bicim": sac_bicim,
		"sakal_bicim": sakal_bicim,
		"yara": paladin,
		"ifade": paladin,
		"sac_gorunur": sac_bicim and not kask,
		"sakal_gorunur": sakal_bicim and not kask and int(s["sakal_tipi"]) > 0,
	}

static func _karistir(a: int, b: int, c: int) -> int:
	var h := 1469598103934665603
	for v in [a, b, c]:
		h = (h ^ int(v)) * 1099511628211
		h ^= h >> 29
	return h

static func _agirlikli(r: RandomNumberGenerator, agirlik: Array) -> int:
	var toplam := 0.0
	for w in agirlik:
		toplam += float(w)
	var x := r.randf() * toplam
	for i in agirlik.size():
		x -= float(agirlik[i])
		if x < 0.0:
			return i
	return agirlik.size() - 1

static func _adim(r: RandomNumberGenerator, en_az: float, en_cok: float) -> float:
	return snappedf(r.randf_range(en_az, en_cok), 0.02)

## 8 kültür × 3 rütbe için belirlenimli hazır görünüm. Yerel RandomNumberGenerator kullanır;
## genel rastgele akışa dokunmaz. Ten, saç, göz ve beden kültürden bağımsız dağılır.
static func hazir(kultur: int, rutbe: int, tohum: int) -> Dictionary:
	var k := clampi(kultur, 0, KULTUR_SAYISI - 1)
	var u := clampi(rutbe, 0, RUTBE_SAYISI - 1)
	var r := RandomNumberGenerator.new()
	r.seed = _karistir(k, u, tohum)
	var d := varsayilan()
	d["model"] = "sovalye" if r.randf() < float(SOVALYE_ORANI[k]) else "paladin"
	d["yas"] = _agirlikli(r, [[3, 5, 1], [2, 5, 2], [0, 5, 4]][u])
	d["ten"] = r.randi_range(0, 3)
	var kil := r.randi_range(0, 4)
	d["sac"] = kil
	d["kas"] = kil if r.randf() < 0.8 else r.randi_range(0, 4)
	d["sakal_renk"] = kil if r.randf() < 0.8 else r.randi_range(0, 4)
	d["goz"] = r.randi_range(0, 5)
	d["sac_tipi"] = int(SAC_HAVUZLARI[k][r.randi_range(0, 3)])
	d["sakal_tipi"] = int(SAKAL_HAVUZLARI[k][r.randi_range(0, 3)])
	var yara_sans: float = [0.12, 0.3, 0.5][u]
	d["yara"] = r.randi_range(1, 3) if r.randf() < yara_sans else 0
	d["dovme"] = r.randi_range(1, 3) if r.randf() < 0.15 else 0
	d["ifade"] = _agirlikli(r, [[4, 2, 1, 3], [3, 4, 2, 2], [2, 5, 4, 1]][u])
	d["boy"] = _adim(r, 0.94, 1.06)
	d["irilik"] = _adim(r, 0.92, 1.1)
	d["omuz"] = _adim(r, 0.92, 1.1)
	d["bas"] = _adim(r, 0.94, 1.06)
	d["boyun"] = _adim(r, 0.9, 1.16)
	d["ekipman_oneri"] = EKIPMAN_ONERI[u]
	return duzelt(d, String(d["model"]))
