class_name AraziProfili
extends RefCounted
## Saha dekoru ve fizik için ortak, deterministik akarsu/yol geometrisi.
## Merkezi cephe ve ordugâhlar korunur; akarsu yan kanattan geçer.
const SU_BIYOMLARI := ["ova", "orman", "bozkir", "kar", "kiyi", "dag"]
const UZUNLUK := 46.0
const YATAK_YARI := 6.0
const SU_YARI := 3.0
const DERINLIK := 0.85
const SU_YUKSEKLIK := -0.28
const KOPRU_YARI := Vector2(8.0, 2.8)

## Aynı 5 birimlik kampanya hücresi, aynı biyom ve aynı arazi.
static func sefer_tohumu(konum: Vector2, biyom: String) -> int:
	if not konum.is_finite():
		return 7
	return 7 + posmod(hash([floori(konum.x / 5.0), floori(konum.y / 5.0), biyom]), 1000000)

static func akarsu_var(biyom: String, kusatma: bool, arena: bool, vitrin: bool) -> bool:
	return not kusatma and not arena and not vitrin and SU_BIYOMLARI.has(biyom)

static func akarsu_x(tohum: int, z: float) -> float:
	# Tohumdan faz ve kanat; küresel RNG'ye dokunulmaz.
	var faz := float(posmod(tohum, 97)) / 97.0 * TAU
	var isaret := 1.0 if posmod(tohum, 2) == 0 else -1.0
	return isaret * (35.0 + sin(z * 0.075 + faz) * 2.0)

static func yatak(tohum: int, x: float, z: float) -> float:
	if not is_finite(x) or not is_finite(z) or absf(z) >= UZUNLUK:
		return 0.0
	var uzak := absf(x - akarsu_x(tohum, z))
	var yan := 1.0 - smoothstep(SU_YARI, YATAK_YARI, uzak)
	var uc := 1.0 - smoothstep(UZUNLUK - 5.0, UZUNLUK, absf(z))
	return -DERINLIK * yan * uc

static func kopru(tohum: int) -> Vector2:
	return Vector2(akarsu_x(tohum, 0.0), 0.0)

static func yol_mesafesi(x: float, z: float) -> float:
	# Doğu-batı patikası köprüyü izler. Hafif kıvrımlar sahne ortasında kalır.
	return absf(z - sin(x * 0.085) * 1.5 * smoothstep(8.0, 25.0, 48.0 - absf(x)))

static func su_kenarlari(tohum: int, z: float) -> Vector2:
	var x := akarsu_x(tohum, z)
	var uc := 1.0 - smoothstep(UZUNLUK - 6.0, UZUNLUK, absf(z))
	return Vector2(x - SU_YARI * uc, x + SU_YARI * uc)

## Savaş alanındaki tepeler: Vector3(x, z, yarıçap). Tek tepe yüksek mevzi, iki tepe aralarında dar geçittir.
## Ordugâhların, safların ve akarsuyun yerine taşmaz.
const TEPE_H := 2.6
const TEPE_SANSI := {"dag": 80, "orman": 50, "kar": 55, "volkan": 60, "col": 40, "bozkir": 35, "ova": 35, "kiyi": 30}

static func tepeler(tohum: int, biyom: String) -> Array[Vector3]:
	var l: Array[Vector3] = []
	var h := posmod(hash([tohum, "tepe"]), 1000)
	var sans := int(TEPE_SANSI.get(biyom, 0)) * 10
	if h >= sans:
		return l
	if h < sans * 0.35:
		l.append(Vector3(-18.5, -1.0, 9.5))
		l.append(Vector3(18.5, -1.0, 9.5))
	else:
		l.append(Vector3(14.0 if h % 2 == 0 else -14.0, -2.0, 10.5))
	return l

static func tepe_yuksekligi(l: Array[Vector3], x: float, z: float) -> float:
	var y := 0.0
	for t in l:
		var d := Vector2(x - t.x, z - t.y).length() / t.z
		if d < 1.0:
			y = maxf(y, TEPE_H * (1.0 - smoothstep(0.3, 1.0, d)))
	return y
