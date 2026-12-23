/* Web yükleyicisi: sıkıştırılmış parçaları indirir, tarayıcıda saklar, açar ve motoru başlatır.
   PARCALAR (index.html, web_yayinla.py yazar): {motor|oyun|muzik: {ad, adet, gz, boy, parca}}.
   Dosya adları içeriğin özetidir: değişmeyen dosya (ör. motor) yeni sürümde yeniden inmez. */
'use strict';
const Yukle = (function () {
	const KOVA = 'ortacag-savas-dosyalar';
	const DENEME = 4;
	const SESSIZLIK_MS = 30000;
	let kova = null;
	let eskiler = [];  // sayfa açılırken saklı olanlar; başka sekmenin sonradan indirdiği yeni sürüm silinmez
	const bekle = (ms) => new Promise((r) => { setTimeout(r, ms); });
	const adlar = (p) => Array.from({ length: p.adet }, (_, i) => p.ad + '-' + String(i).padStart(2, '0'));
	const boyu = (p, i) => Math.min(p.parca, p.gz - i * p.parca);

	async function kovaAc() {
		try {
			kova = await caches.open(KOVA);
			eskiler = await kova.keys();
		} catch (e) { kova = null; }  // gizli sekme, kapalı depolama
	}

	async function kovadan(ad, boy) {
		if (!kova) { return null; }
		try {
			const y = await kova.match(ad);
			if (!y) { return null; }
			const v = new Uint8Array(await y.arrayBuffer());
			if (v.length === boy) { return v; }
			await kova.delete(ad);
		} catch (e) { /* okunamayan kayıt yeniden iner */ }
		return null;
	}

	async function indir(ad, boy, ilerle) {
		for (let d = 1; ; d++) {
			const iptal = new AbortController();
			let alinan = 0;
			let saat = setTimeout(() => iptal.abort(), SESSIZLIK_MS);
			try {
				const y = await fetch(ad, { signal: iptal.signal, cache: kova ? 'no-store' : 'default' });
				if (!y.ok) { throw new Error('HTTP ' + y.status); }
				const v = new Uint8Array(boy);
				const okur = y.body.getReader();
				for (;;) {
					const { done, value } = await okur.read();
					if (done) { break; }
					if (alinan + value.length > boy) { throw new Error('boy'); }
					v.set(value, alinan);
					alinan += value.length;
					ilerle(value.length);
					clearTimeout(saat);
					saat = setTimeout(() => iptal.abort(), SESSIZLIK_MS);
				}
				if (alinan !== boy) { throw new Error('eksik'); }
				clearTimeout(saat);
				if (kova) { kova.put(ad, new Response(v.slice())).catch(() => {}); }
				return v;
			} catch (e) {
				clearTimeout(saat);
				iptal.abort();
				ilerle(-alinan);
				if (d >= DENEME) { throw e; }
				await bekle(700 * d * d);
			}
		}
	}

	/* Birkaç dosyanın bütün parçaları, en çok 4'ü aynı anda. Her dosya için ayrı söz döner. */
	function topla(liste, ilerle) {
		const isler = [];
		const sozler = liste.map((p) => {
			const parcalar = adlar(p).map((ad, i) => new Promise((coz, red) => { isler.push({ ad, boy: boyu(p, i), coz, red }); }));
			return Promise.all(parcalar);
		});
		let sira = 0;
		let durdu = false;
		async function isci() {
			while (sira < isler.length && !durdu) {
				const is = isler[sira++];
				try {
					let v = await kovadan(is.ad, is.boy);
					if (v) { ilerle(is.boy, true); } else { v = await indir(is.ad, is.boy, ilerle); }
					is.coz(v);
				} catch (e) { durdu = true; is.red(e); }
			}
		}
		for (let i = 0; i < 4; i++) { isci(); }
		return sozler;
	}

	/* gzip açma: tarayıcının kendi açıcısı, yoksa (eski Safari) aşağıdaki küçük açıcı */
	async function ac(parcalar, boy) {
		const cikti = new Uint8Array(boy);
		let yer = 0;
		if (typeof DecompressionStream === 'function') {
			const ds = new DecompressionStream('gzip');
			const yazar = ds.writable.getWriter();
			const yazma = (async () => {
				for (const p of parcalar) { await yazar.write(p); }
				await yazar.close();
			})();
			yazma.catch(() => {});
			const okur = ds.readable.getReader();
			for (;;) {
				const { done, value } = await okur.read();
				if (done) { break; }
				cikti.set(value, yer);
				yer += value.length;
			}
			await yazma;
		} else {
			const tum = new Uint8Array(parcalar.reduce((t, p) => t + p.length, 0));
			let k = 0;
			for (const p of parcalar) { tum.set(p, k); k += p.length; }
			yer = sisir(tum, cikti);
		}
		if (yer !== boy) { throw new Error('açılamadı'); }
		return cikti;
	}

	/* RFC 1951. web_yayinla.py başlığı 10 bayt, ek alansız yazar. */
	function sisir(g, c) {
		let p = 10, bit = 0, say = 0, yer = 0;
		const al = (n) => {
			while (say < n) { bit |= g[p++] << say; say += 8; }
			const v = bit & ((1 << n) - 1);
			bit >>>= n; say -= n;
			return v;
		};
		const agac = (uz) => {
			const adet = new Uint16Array(16), ilk = new Uint16Array(16), sem = new Uint16Array(uz.length);
			for (const u of uz) { adet[u]++; }
			adet[0] = 0;
			for (let i = 1; i < 16; i++) { ilk[i] = ilk[i - 1] + adet[i - 1]; }
			for (let i = 0; i < uz.length; i++) { if (uz[i]) { sem[ilk[uz[i]]++] = i; } }
			return { adet, sem };
		};
		const oku = (a) => {
			let kod = 0, ilk = 0, dizin = 0;
			for (let u = 1; u < 16; u++) {
				kod |= al(1);
				const n = a.adet[u];
				if (kod - n < ilk) { return a.sem[dizin + (kod - ilk)]; }
				dizin += n; ilk = (ilk + n) << 1; kod <<= 1;
			}
			throw new Error('bozuk');
		};
		const UB = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258];
		const UE = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0];
		const MB = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577];
		const ME = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13];
		const SI = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15];
		let son = 0;
		while (!son) {
			son = al(1);
			const tur = al(2);
			if (tur === 0) {
				bit = 0; say = 0;
				const n = g[p] | (g[p + 1] << 8);
				p += 4;
				c.set(g.subarray(p, p + n), yer);
				p += n; yer += n;
				continue;
			}
			let L, M;
			if (tur === 1) {
				const u = new Uint8Array(288).fill(8);
				u.fill(9, 144, 256); u.fill(7, 256, 280);
				L = agac(u); M = agac(new Uint8Array(30).fill(5));
			} else if (tur === 2) {
				const nl = al(5) + 257, nm = al(5) + 1, nk = al(4) + 4;
				const k = new Uint8Array(19);
				for (let i = 0; i < nk; i++) { k[SI[i]] = al(3); }
				const K = agac(k);
				const u = new Uint8Array(nl + nm);
				for (let i = 0; i < nl + nm;) {
					const s = oku(K);
					if (s < 16) { u[i++] = s; continue; }
					const deger = s === 16 ? u[i - 1] : 0;
					let n = s === 16 ? 3 + al(2) : (s === 17 ? 3 + al(3) : 11 + al(7));
					while (n--) { u[i++] = deger; }
				}
				L = agac(u.subarray(0, nl)); M = agac(u.subarray(nl));
			} else { throw new Error('bozuk'); }
			for (;;) {
				const s = oku(L);
				if (s < 256) { c[yer++] = s; continue; }
				if (s === 256) { break; }
				let n = UB[s - 257] + al(UE[s - 257]);
				const m = oku(M);
				const u = MB[m] + al(ME[m]);
				while (n--) { c[yer] = c[yer - u]; yer++; }
			}
		}
		return yer;
	}

	/* Bozuk saklanmış parça açılamazsa kovadan silinip bir kez daha indirilir */
	async function hazirla(p, soz) {
		const parcalar = await soz;  // ağ hatası buradan çıkar, saklanan sağlam parçalara dokunulmaz
		try {
			return await ac(parcalar, p.boy);
		} catch (e) {
			if (!kova) { throw e; }
			await Promise.all(adlar(p).map((ad) => kova.delete(ad).catch(() => {})));
			return ac(await topla([p], () => {})[0], p.boy);
		}
	}

	async function temizle(liste) {
		if (!kova) { return; }
		const kalan = new Set(liste.flatMap(adlar));
		for (const istek of eskiler) {
			if (!kalan.has(istek.url.split('/').pop())) { await kova.delete(istek); }
		}
	}

	return { kovaAc, topla, hazirla, temizle, ac, sisir };
})();
if (typeof module !== 'undefined') { module.exports = Yukle; }
