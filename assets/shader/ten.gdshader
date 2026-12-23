shader_type spatial;
// Oyuncu karakteri: model dokusunda yüz bölgesindeki ten, kaş/sakal, kafa derisindeki saç ve göz rengini değiştirir.
// Maskeler algı (sRGB) uzayında hesaplanır.
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_doku : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool normal_var = false;
uniform vec4 boya : source_color = vec4(1.0);
uniform vec4 bolge = vec4(0.0);   // yüz: x0, y0, x1, y1 (UV)
uniform vec4 sac1 = vec4(-1.0);   // kafa derisi bölgeleri (saç)
uniform vec4 sac2 = vec4(-1.0);
uniform vec3 ten = vec3(1.0);     // ten çarpanı
uniform vec3 kil = vec3(0.3, 0.2, 0.12);  // kaş (ve dokuya çizili sakal)
uniform float kil_guc = 0.0;
uniform vec3 sac_renk = vec3(0.3, 0.2, 0.12);
uniform float sac_mod = 0.0;      // 0 boya, 1 kazıtılmış (tene çevir)
uniform vec3 deri_renk = vec3(0.64, 0.55, 0.5);
uniform vec3 goz = vec3(0.35, 0.22, 0.1);
// Boyalı sakal (paladin yüz dokusu): 0 yok, 1 kirli, 2 bıyık, 3 keçi, 4 kısa, 5+ dolu
uniform int sakal_tip = 0;
uniform vec3 sakal_renk = vec3(0.2, 0.14, 0.09);
uniform vec4 sakal_yer = vec4(-1.0); // ağız merkezi (x, y), yüz ölçeği (sx, sy)
uniform vec3 goz_merkez = vec3(-1.0); // x, y, yarıçap (UV)
// Yara izi (0 yok, 1 yanak, 2 kaş, 3 çene), dövme (0 yok, 1 alın, 2 yanak çizgileri, 3 çene), yaşlılık kırışıkları
uniform int ifade = 0; // 0 nötr, 1 ciddi, 2 sert, 3 neşeli
uniform int yara = 0;
uniform int dovme = 0;
uniform float kirisik = 0.0;
uniform float metal = 0.0;
uniform float puruz = 0.85;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable; // G pürüz, B metal
uniform bool orm_var = false;
uniform vec3 kumas : source_color = vec3(1.0); // ORM R kanalındaki renksiz kumaşın boyası (şövalye)

float gurultu(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float cizgi(vec2 p, vec2 a, vec2 b, float k) {
	vec2 pa = p - a, ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return 1.0 - smoothstep(k * 0.5, k, length(pa - ba * h));
}

float elips(vec2 d, vec2 r) { return 1.0 - smoothstep(0.75, 1.0, length(d / r)); }

bool icinde(vec2 uv, vec4 r) {
	return uv.x >= r.x && uv.x <= r.z && uv.y >= r.y && uv.y <= r.w;
}

// Yüz dokusundaki ağız ve kaş çevresinde küçük yerel ifade değişimi.
// Nötr ve desteklenmeyen modellerde UV kesinlikle değişmez.
vec2 ifade_uv(vec2 uv) {
	if (ifade == 0 || sakal_yer.x < 0.0 || !icinde(uv, bolge)) {
		return uv;
	}
	vec2 d = (uv - sakal_yer.xy) / sakal_yer.zw;
	float agiz = elips(d, vec2(1.65, 1.2));
	float kose = smoothstep(0.2, 1.1, abs(d.x));
	float kas = elips(vec2(abs(d.x) - 1.15, d.y + 3.8), vec2(1.2, 0.9));
	float orta = 1.0 - smoothstep(0.3, 1.6, abs(d.x));
	float dy = 0.0;
	if (ifade == 1) { dy = -0.12 * agiz * kose - 0.10 * kas; }
	else if (ifade == 2) { dy = -0.24 * agiz * kose - 0.33 * kas * orta; }
	else if (ifade == 3) { dy = 0.36 * agiz * kose + 0.12 * kas; }
	return uv + vec2(0.0, dy * sakal_yer.w);
}

void fragment() {
	vec2 duv = ifade_uv(UV);
	vec4 t = texture(doku, duv);
	vec3 c = pow(max(t.rgb, vec3(0.0)), vec3(1.0 / 2.2));
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.0001);
	float lum = dot(c, vec3(0.3, 0.55, 0.15));
	if (icinde(UV, sac1) || icinde(UV, sac2)) {
		float s = 1.0 - smoothstep(0.2, 0.32, sat);
		vec3 hedef = sac_mod > 0.5 ? mix(deri_renk * ten * (0.8 + lum * 0.35), sac_renk * 0.8, 0.12) : sac_renk * (0.45 + lum * 0.95);
		hedef = mix(vec3(dot(hedef, vec3(0.3, 0.59, 0.11))), hedef, 0.78);
		c = mix(c, clamp(hedef, 0.0, 1.0), s);
	} else if (icinde(UV, bolge)) {
		float deri = step(c.b, c.g + 0.02) * step(c.g, c.r + 0.02) * smoothstep(0.25, 0.4, mx)
			* smoothstep(0.05, 0.14, sat) * (1.0 - smoothstep(0.55, 0.7, sat));
		c = mix(c, clamp(c * ten, 0.0, 1.0), deri);
		float kilmi = (1.0 - smoothstep(0.3, 0.5, mx)) * (1.0 - deri * 0.8) * kil_guc;
		c = mix(c, clamp(kil * (0.45 + mx * 1.4), 0.0, 1.0), kilmi);
	}
	if (sakal_tip > 0 && sakal_yer.x >= 0.0) {
		vec2 d = (UV - sakal_yer.xy) / sakal_yer.zw; // ağız merkezli, yüz birimi
		float bi = elips(d - vec2(0.0, -0.55), vec2(1.15, 0.33));          // bıyık: ağzın üstü
		float ke = elips(d - vec2(0.0, 1.35), vec2(1.0, 1.05));            // keçi: çene ucu
		float dolu = elips(d - vec2(0.0, 0.9), vec2(3.3, 2.2)) * smoothstep(-1.2, -0.2, d.y + abs(d.x) * 0.15);
		float dudak = elips(d, vec2(1.0, 0.34));
		float m = 0.0;
		float guc = 0.85;
		if (sakal_tip == 1) { m = dolu; guc = 0.32; }
		else if (sakal_tip == 2) { m = bi; }
		else if (sakal_tip == 3) { m = max(bi, ke); }
		else { m = max(dolu, bi); guc = sakal_tip >= 5 ? 0.95 : 0.8; }
		m *= (1.0 - dudak);
		float tel = gurultu(floor(UV * 2048.0)) * 0.5 + 0.5;
		c = mix(c, sakal_renk * (0.55 + tel * 0.6), clamp(m * guc * (0.75 + tel * 0.35), 0.0, 1.0));
	}
	if (sakal_yer.x >= 0.0 && (yara > 0 || dovme > 0 || kirisik > 0.0)) {
		vec2 d = (UV - sakal_yer.xy) / sakal_yer.zw; // ağız merkezli; y eksi = yukarı
		if (kirisik > 0.0) {
			// Alında üç ince çizgi, göz kenarlarında kaz ayağı
			float k = 0.0;
			for (int i = 0; i < 3; i++) { k = max(k, cizgi(d, vec2(-1.5, -5.2 + float(i) * 0.38), vec2(1.5, -5.25 + float(i) * 0.38), 0.07)); }
			for (int j = -1; j <= 1; j += 2) { for (int i = 0; i < 2; i++) {
				k = max(k, cizgi(d, vec2(float(j) * 2.05, -3.15 + float(i) * 0.3), vec2(float(j) * 2.45, -3.3 + float(i) * 0.45), 0.06)); } }
			k = max(k, cizgi(d, vec2(-1.05, -1.6), vec2(-0.75, 0.3), 0.08));  // ağız kenarı
			k = max(k, cizgi(d, vec2(1.05, -1.6), vec2(0.75, 0.3), 0.08));
			c *= 1.0 - k * 0.16 * kirisik;
		}
		if (dovme > 0) {
			float t = 0.0;
			if (dovme == 1) {
				t = cizgi(d, vec2(0.0, -5.7), vec2(0.0, -4.3), 0.15);
				t = max(t, cizgi(d, vec2(-0.6, -5.0), vec2(0.6, -5.0), 0.13));
				t = max(t, 1.0 - smoothstep(0.2, 0.32, length(d - vec2(0.0, -5.95))));
			} else if (dovme == 2) {
				for (int j = -1; j <= 1; j += 2) { for (int i = 0; i < 3; i++) {
					t = max(t, cizgi(d, vec2(float(j) * (1.3 + float(i) * 0.3), -2.4), vec2(float(j) * (1.15 + float(i) * 0.3), -0.9), 0.11)); } }
			} else {
				for (int i = -1; i <= 1; i++) { t = max(t, cizgi(d, vec2(float(i) * 0.45, 0.75), vec2(float(i) * 0.45, 2.1), 0.12)); }
			}
			c = mix(c, c * vec3(0.38, 0.45, 0.58), t * 0.8);
		}
		if (yara > 0) {
			vec2 a = vec2(-1.95, -2.9), b = vec2(-1.15, -0.7);
			if (yara == 2) { a = vec2(0.85, -4.5); b = vec2(1.45, -3.1); }
			else if (yara == 3) { a = vec2(0.45, 0.9); b = vec2(1.35, 1.9); }
			float y = cizgi(d, a, b, 0.15);
			float kenar = cizgi(d, a, b, 0.27) - y;
			float l = dot(c, vec3(0.3, 0.59, 0.11));
			c = mix(c, vec3(l * 1.12 + 0.05, l * 1.0 + 0.03, l * 0.97 + 0.03), y * 0.7);
			c *= 1.0 - kenar * 0.18;
		}
	}
	if (goz_merkez.z > 0.0) {
		float d = distance(UV, goz_merkez.xy);
		float r = goz_merkez.z;
		float iris = 1.0 - smoothstep(r * 0.85, r, d);
		float bebek = 1.0 - smoothstep(r * 0.36, r * 0.46, d);
		vec3 gz = goz * (0.45 + lum * 1.2);
		c = mix(c, mix(gz, c, bebek), iris);
	}
	ALBEDO = pow(c, vec3(2.2)) * boya.rgb;
	vec3 om = orm_var ? texture(orm, UV).rgb : vec3(0.0, 1.0, 1.0);
	ALBEDO *= mix(vec3(1.0), kumas, om.r);
	vec2 pm = om.gb;
	METALLIC = metal * pm.y;
	ROUGHNESS = clamp(puruz * pm.x, 0.05, 1.0);
	if (normal_var) {
		NORMAL_MAP = texture(normal_doku, duv).rgb;
	}
}
