extends RefCounted

## Kıyı çizgileri atlas koordinatlarında. Batıdaki fiyortlar, ortadaki iç deniz
## ve doğudaki volkanik yarımada iki dar kara geçidiyle birbirine bağlanır.
const KARALAR := [
	[Vector2(-168,-103), Vector2(65,64)], [Vector2(-126,-39), Vector2(66,78)],
	[Vector2(-145,40), Vector2(84,76)], [Vector2(-106,101), Vector2(40,48)],
	[Vector2(-14,-102), Vector2(71,64)], [Vector2(12,-21), Vector2(53,92)],
	[Vector2(6,86), Vector2(59,81)], [Vector2(45,126), Vector2(37,38)],
	[Vector2(155,-29), Vector2(78,93)], [Vector2(132,65), Vector2(53,84)],
	[Vector2(169,112), Vector2(57,42)], [Vector2(204,-87), Vector2(29,53)],
	[Vector2(-220,126), Vector2(17,25)], [Vector2(80,-151), Vector2(14,20)],
	[Vector2(225,41), Vector2(15,21)], [Vector2(-82,-159), Vector2(12,14)]
]
const KOYLAR := [
	[Vector2(-215,-76), Vector2(49,10)], [Vector2(-102,-34), Vector2(13,19)],
	[Vector2(-170,93), Vector2(17,45)], [Vector2(30,52), Vector2(18,25)],
	[Vector2(41,-128), Vector2(15,36)], [Vector2(202,-25), Vector2(36,14)],
	[Vector2(148,51), Vector2(15,9)], [Vector2(194,144), Vector2(20,18)]
]

const GECITLER := [[Vector2(-111,-86), Vector2(-46,-91)], [Vector2(37,5), Vector2(128,-15)]]

static func kiyi(p: Vector2, n: float, detay: float) -> float:
	var q := p + Vector2(n * 13.0, detay * 10.0)
	var d := INF
	for alan in KARALAR:
		d = minf(d, ((q - alan[0]) / alan[1]).length_squared())
	var v := 1.0 - sqrt(d) + n * 0.19 + detay * 0.09
	for alan in KOYLAR:
		v = minf(v, ((q - alan[0]) / alan[1]).length() - 1.0)
	# Geçitler daima açık, kervan ve orduların kullanabileceği genişlikte.
	for hat in GECITLER:
		var yakin := Geometry2D.get_closest_point_to_segment(p, hat[0], hat[1])
		v = maxf(v, 0.21 - p.distance_to(yakin) / 32.0 + detay * 0.06)
	return minf(v, (minf(260 - absf(p.x), 188 - absf(p.y))) * 0.04)
## Her sırada önce dört şehir, sonra altı kale, ardından on beş köy.
## Noktalar açık yol ağından, önce başkente en yakın, ardından önceki
## seçimlerden en uzak uygun hücreler seçilerek sabitlendi.
const YERLER := [
	[
		Vector2(-388, 68), Vector2(-692, 212), Vector2(-460, 276), Vector2(-596, 44),
		Vector2(-284, 252), Vector2(-556, 180), Vector2(-252, 124), Vector2(-508, -36), Vector2(-380, 188), Vector2(-364, 340),
		Vector2(-596, 284), Vector2(-492, 92), Vector2(-676, 108), Vector2(-468, 180), Vector2(-300, 52),
		Vector2(-212, 196), Vector2(-332, 124), Vector2(-204, 68), Vector2(-604, 124), Vector2(-364, 260),
		Vector2(-588, -28), Vector2(-668, 36), Vector2(-436, 348), Vector2(-436, -4), Vector2(-620, 212),
	],
	[
		Vector2(-76, -324), Vector2(148, -284), Vector2(60, -476), Vector2(-116, -492),
		Vector2(-228, -308), Vector2(28, -252), Vector2(-204, -420), Vector2(44, -364), Vector2(-60, -220), Vector2(-28, -452),
		Vector2(100, -196), Vector2(-132, -260), Vector2(-156, -340), Vector2(-92, -428), Vector2(84, -308),
		Vector2(-84, -156), Vector2(-4, -316), Vector2(36, -188), Vector2(-148, -444), Vector2(20, -420),
		Vector2(-36, -364), Vector2(-44, -276), Vector2(84, -252), Vector2(148, -228), Vector2(-20, -188),
	],
	[
		Vector2(44, 356), Vector2(-316, 444), Vector2(204, 460), Vector2(-140, 380),
		Vector2(36, 204), Vector2(36, 484), Vector2(-60, 292), Vector2(-252, 356), Vector2(-44, 420), Vector2(140, 380),
		Vector2(140, 212), Vector2(-156, 284), Vector2(92, 284), Vector2(124, 476), Vector2(-36, 180),
		Vector2(12, 276), Vector2(212, 364), Vector2(76, 420), Vector2(-76, 356), Vector2(-220, 276),
		Vector2(-12, 332), Vector2(-76, 236), Vector2(12, 404), Vector2(-268, 412), Vector2(132, 324),
	],
	[
		Vector2(452, -4), Vector2(668, -388), Vector2(676, -132), Vector2(436, -372),
		Vector2(500, -196), Vector2(708, 116), Vector2(604, 4), Vector2(308, -292), Vector2(620, -260), Vector2(348, 36),
		Vector2(412, -260), Vector2(428, -116), Vector2(532, -324), Vector2(524, 76), Vector2(588, -164),
		Vector2(612, 108), Vector2(364, -52), Vector2(676, -44), Vector2(692, -308), Vector2(692, -220),
		Vector2(500, -76), Vector2(444, 76), Vector2(348, -212), Vector2(364, -348), Vector2(596, -364),
	],
	[
		Vector2(-300, -172), Vector2(-340, -396), Vector2(-436, -260), Vector2(-220, -4),
		Vector2(-148, -180), Vector2(-452, -148), Vector2(-332, -284), Vector2(-220, -108), Vector2(-228, -220), Vector2(-380, -196),
		Vector2(-356, -124), Vector2(-284, -36), Vector2(-500, -100), Vector2(-292, -236), Vector2(-436, -84),
		Vector2(-316, -340), Vector2(-444, -204), Vector2(-244, -164), Vector2(-508, -156), Vector2(-188, -260),
		Vector2(-380, -252), Vector2(-276, -124), Vector2(-284, -300), Vector2(-236, -60), Vector2(-196, -156),
	],
	[
		Vector2(-564, -356), Vector2(-572, -148), Vector2(-692, -276), Vector2(-508, -492),
		Vector2(-452, -380), Vector2(-668, -396), Vector2(-580, -252), Vector2(-420, -468), Vector2(-588, -444), Vector2(-500, -212),
		Vector2(-508, -292), Vector2(-396, -324), Vector2(-628, -316), Vector2(-516, -420), Vector2(-396, -412),
		Vector2(-684, -340), Vector2(-612, -388), Vector2(-508, -364), Vector2(-636, -260), Vector2(-468, -444),
		Vector2(-596, -196), Vector2(-564, -300), Vector2(-636, -436), Vector2(-548, -204), Vector2(-548, -468),
	],
	[
		Vector2(356, 284), Vector2(668, 356), Vector2(548, 180), Vector2(484, 436),
		Vector2(196, 292), Vector2(396, 140), Vector2(340, 428), Vector2(492, 300), Vector2(620, 260), Vector2(300, 196),
		Vector2(284, 348), Vector2(572, 356), Vector2(460, 212), Vector2(396, 364), Vector2(268, 268),
		Vector2(324, 116), Vector2(372, 212), Vector2(412, 444), Vector2(548, 252), Vector2(428, 276),
		Vector2(508, 372), Vector2(620, 324), Vector2(636, 404), Vector2(340, 340), Vector2(276, 148),
	],
	[
		Vector2(52, 12), Vector2(-116, 188), Vector2(252, 100), Vector2(156, -100),
		Vector2(-84, 44), Vector2(132, 116), Vector2(252, -28), Vector2(-100, -68), Vector2(156, 12), Vector2(-4, 108),
		Vector2(-20, -36), Vector2(76, -68), Vector2(-140, 108), Vector2(236, -108), Vector2(180, -172),
		Vector2(-12, 36), Vector2(76, 76), Vector2(-76, 124), Vector2(84, -132), Vector2(244, 36),
		Vector2(132, -44), Vector2(-116, -4), Vector2(-52, -100), Vector2(132, 60), Vector2(164, 164),
	],
]
const BAGIMSIZ := [
	Vector2(484, -268), Vector2(420, -188), Vector2(532, -4), Vector2(668, 60),
	Vector2(-428, 124), Vector2(484, 132), Vector2(-292, 180), Vector2(556, -236),
	Vector2(-532, 28), Vector2(-380, 404), Vector2(540, -124), Vector2(660, 156),
]
