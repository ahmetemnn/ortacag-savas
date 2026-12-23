/* Web yükleyicisinin denetimi. Kullanım: node araclar/web_yukle_test.js <hazır web klasörü>
   Playwright gerekir. Açma kodu node'da, saklama ve hata yolları Chromium'da sınanır. */
const { chromium } = require('playwright');
const http = require('http'), fs = require('fs'), path = require('path'), zlib = require('zlib');
const D = process.argv[2];
let sayac = 0, hata = 0;
const denetle = (ok, ad) => { sayac++; if (!ok) { hata++; console.log('BAŞARISIZ ·', ad); } };
const TUR = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png' };
const P = JSON.parse(fs.readFileSync(path.join(D, 'index.html'), 'utf8').match(/const PARCALAR = (\{.*\});/)[1]);

function sunucu(ayar) {  // ayar.boz(ad, kac) -> 'kes' | 'yok' | null
	const s = { istek: {}, ayar };
	s.srv = http.createServer((q, r) => {
		const ad = q.url.split('?')[0].slice(1) || 'index.html';
		s.istek[ad] = (s.istek[ad] || 0) + 1;
		const ne = ayar.boz ? ayar.boz(ad, s.istek[ad]) : null;
		fs.readFile(path.join(D, ad), (e, b) => {
			if (e || ne === 'yok') { r.writeHead(404); r.end(); return; }
			r.writeHead(200, { 'Content-Type': TUR[path.extname(ad)] || 'application/octet-stream', 'Content-Length': b.length });
			if (ne === 'kes') { r.write(b.subarray(0, b.length >> 1), () => setTimeout(() => r.destroy(), 50)); return; }
			if (ayar.yavas && /^(motor|oyun)/.test(ad)) { setTimeout(() => r.end(b), ayar.yavas * (s.sira = (s.sira || 0) + 1)); return; }
			r.end(b);
		});
	});
	return new Promise((c) => s.srv.listen(0, () => { s.adres = 'http://localhost:' + s.srv.address().port + '/'; c(s); }));
}
const parcaIstegi = (s) => Object.entries(s.istek).filter(([a]) => /^(motor|oyun|muzik)-/.test(a)).reduce((t, [, n]) => t + n, 0);
const basladi = (p, sure = 80000) => p.waitForFunction(() => !document.getElementById('status'), null, { timeout: sure }).then(() => true, () => false);

async function sayfa(b, dil = 'tr-TR') {
	const c = await b.newContext({ viewport: { width: 844, height: 390 }, locale: dil });
	const p = await c.newPage();
	p.gunluk = [];
	p.on('pageerror', (e) => p.gunluk.push(e.message));
	return [c, p];
}

async function olagan(b) {
	const s = await sunucu({ yavas: 250 });
	const [c, p] = await sayfa(b);
	await p.goto(s.adres);
	await p.waitForFunction(() => /MB/.test(document.getElementById('yukleme-yazi').textContent));
	await p.waitForTimeout(700);
	const yazi = await p.textContent('#yukleme-yazi');
	denetle(/^İndiriliyor · \d+,\d \/ \d+,\d MB · %\d+$/.test(yazi), 'ilerleme yazısı: ' + yazi);
	denetle((await p.textContent('#yukleme-ipucu')).length > 10, 'ipucu');
	await p.screenshot({ path: '/tmp/ss/yukle.png' });
	denetle(await basladi(p), 'ilk açılış ' + p.gunluk);
	await p.waitForFunction(async () => (await (await caches.open('ortacag-savas-dosyalar')).keys()).some((k) => /muzik-\w+-01/.test(k.url)), null, { timeout: 40000 }).catch(() => {});
	await p.waitForTimeout(2500);
	const adet = P.motor.adet + P.oyun.adet + P.muzik.adet;
	denetle(parcaIstegi(s) === adet, 'her parça bir kez iner ' + parcaIstegi(s) + '/' + adet);
	// Eski sürümden kalan parça ve bozuk bir parça: biri silinmeli, öteki yeniden inmeli
	await p.evaluate(async (ad) => {
		const k = await caches.open('ortacag-savas-dosyalar');
		await k.put('oyun-00000000-00', new Response(new Uint8Array(9)));
		const v = new Uint8Array(await (await k.match(ad)).arrayBuffer());
		v.fill(7, 1000, 5000);
		await k.put(ad, new Response(v));
	}, P.oyun.ad + '-01');
	const once = parcaIstegi(s), t = Date.now();
	s.ayar.yavas = 0;
	await p.reload();
	denetle(await basladi(p), 'bozuk saklanmış parçayla açılış ' + p.gunluk);
	denetle(parcaIstegi(s) - once === P.oyun.adet, 'yalnız bozuk dosya yeniden iner ' + (parcaIstegi(s) - once));
	await p.waitForTimeout(9000);
	const kalan = await p.evaluate(async () => (await (await caches.open('ortacag-savas-dosyalar')).keys()).map((k) => k.url.split('/').pop()));
	denetle(kalan.length === adet && !kalan.includes('oyun-00000000-00'), 'eski sürümün parçası silinir ' + kalan.length);
	await p.evaluate(async () => { const k = await caches.open('ortacag-savas-dosyalar'); await k.put('oyun-11111111-00', new Response('yeni')); await Yukle.temizle(Object.values(PARCALAR)); });
	denetle(await p.evaluate(async () => !!(await (await caches.open('ortacag-savas-dosyalar')).match('oyun-11111111-00'))), 'başka sekmenin yeni dosyası silinmez');
	const once2 = parcaIstegi(s), t2 = Date.now();
	await p.reload();
	denetle(await basladi(p), 'ikinci açılış');
	console.log('  saklanan dosyalarla açılış %d ms', Date.now() - t2);
	denetle(parcaIstegi(s) === once2, 'ikinci açılışta parça inmez ' + (parcaIstegi(s) - once2));
	await c.close(); s.srv.close();
}

async function kopan(b) {
	const s = await sunucu({ boz: (ad, n) => (/^(motor-\w+-01|oyun-\w+-02)$/.test(ad) && n < 3 ? 'kes' : null) });
	const [c, p] = await sayfa(b, 'en-US');
	await p.addInitScript(() => { delete window.DecompressionStream; });  // eski Safari yolu
	await p.goto(s.adres);
	denetle(await basladi(p), 'kopan bağlantı ve küçük açıcıyla açılış ' + p.gunluk);
	await c.close(); s.srv.close();
}

async function olmayan(b) {
	const s = await sunucu({ boz: (ad) => (/^oyun-\w+-02$/.test(ad) ? 'yok' : null) });
	const [c, p] = await sayfa(b);
	await p.goto(s.adres);
	await p.waitForFunction(() => document.getElementById('status-notice').textContent.length > 0, null, { timeout: 60000 }).catch(() => {});
	denetle(/Oyun indirilemedi/.test(await p.textContent('#status-notice')), 'inmeyen dosyada açık hata');
	await p.screenshot({ path: '/tmp/ss/yukle_hata.png' });
	const once = parcaIstegi(s);
	s.ayar.boz = null;
	await p.click('#yeniden-dene');
	await p.waitForSelector('#yukleme');
	denetle(await basladi(p), 'Yeniden dene düğmesiyle sürer');
	denetle(parcaIstegi(s) - once <= P.oyun.adet + P.muzik.adet, 'inmiş parçalar yeniden inmez ' + (parcaIstegi(s) - once));
	await c.close(); s.srv.close();
}

(async () => {
	const src = fs.readFileSync(path.join(__dirname, 'web/yukle.js'), 'utf8');
	const m = { exports: {} };
	new Function('module', src)(m);
	for (const p of Object.values(P)) {
		const g = Buffer.concat(Array.from({ length: p.adet }, (_, i) => fs.readFileSync(path.join(D, p.ad + '-' + String(i).padStart(2, '0')))));
		const c = new Uint8Array(p.boy), t = Date.now();
		denetle(m.exports.sisir(g, c) === p.boy && Buffer.compare(Buffer.from(c.buffer), zlib.gunzipSync(g)) === 0, 'küçük açıcı ' + p.ad);
		console.log('  küçük açıcı %s %d ms', p.ad, Date.now() - t);
	}
	const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	await Promise.all([olagan(b), kopan(b), olmayan(b)].map((x) => x.catch((e) => denetle(false, e.message))));
	await b.close();
	console.log('WEB YÜKLE · %d denetim · %d hata', sayac, hata);
	process.exit(hata ? 1 : 0);
})();
