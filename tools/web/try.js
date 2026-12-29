#!/usr/bin/env node
/* Opens the served build (tools/web/serve.py) in Chromium as a phone, for looks and for numbers (docs/web.md). It needs Playwright.

     node tools/web/try.js [query, as perf=12] [slow=4: the processor so many times slower] [out=shot.png] [tap=X,Y;X,Y: in points, a second apart, X,Y>X,Y drags]
          [size=844x390] [ratio=3] [wait=SECONDS after the taps] [again: load it twice, for saves] [port=8060] [net=4g] [edges=LEFT,TOP,RIGHT,BOTTOM: what a notch and a home bar take, in points] */
const { chromium } = require('playwright');

const opts = {};
for (const a of process.argv.slice(2)) opts[a.split('=')[0]] = a.includes('=') ? a.slice(a.indexOf('=') + 1) : '1';
const own = ['slow', 'out', 'tap', 'size', 'ratio', 'wait', 'again', 'port', 'net', 'edges'];
const query = Object.entries(opts).filter(([k]) => !own.includes(k)).map(([k, v]) => `${k}=${v}`).join('&');
const [width, height] = (opts.size || '844x390').split('x').map(Number);
const pause = (s) => new Promise((r) => setTimeout(r, s * 1000));

(async () => {
	const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const context = await browser.newContext({ viewport: { width, height }, deviceScaleFactor: Number(opts.ratio || 3), isMobile: true, hasTouch: true,
		userAgent: 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.5 Mobile/15E148 Safari/604.1' });
	const page = await context.newPage();
	let told;
	const done = new Promise((r) => { told = r; });
	page.on('console', (m) => { console.log(m.text()); if (m.text().startsWith('perf done')) told(); });
	page.on('pageerror', (e) => { console.log('PAGE ERROR', e.message); told(); });
	page.on('response', (r) => r.status() >= 400 && console.log(r.status(), r.url()));
	const cdp = await context.newCDPSession(page);
	if (opts.slow) await cdp.send('Emulation.setCPUThrottlingRate', { rate: Number(opts.slow) });
	const [left, top, right, bottom] = (opts.edges || '0,0,0,0').split(',').map(Number);
	if (opts.edges) await cdp.send('Emulation.setSafeAreaInsetsOverride', { insets: { left, top, right, bottom } });
	if (opts.net) await cdp.send('Network.emulateNetworkConditions', { offline: false, latency: 60, downloadThroughput: 20e6 / 8, uploadThroughput: 5e6 / 8 });
	for (let i = 0; i <= (opts.again ? 1 : 0); i++) {
		await page.goto(`http://localhost:${opts.port || 8060}/?${query}`);
		await page.waitForFunction('window.screepTook', null, { timeout: 170000 });
		console.log('ready after', Math.round(await page.evaluate('window.screepTook')), 'ms');
		if (/perf=|prints=|bench=/.test(query)) await done;
		for (const t of i === 0 && opts.tap ? opts.tap.split(';') : []) {
			await pause(1);
			const [from, to] = t.split('>').map((at) => at.split(',').map(Number));
			if (!to) {
				await page.touchscreen.tap(...from);
				continue;
			}
			const finger = (type, x, y) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] });
			await finger('touchStart', ...from);
			for (let k = 1; k <= 10; k++) {
				await finger('touchMove', from[0] + (to[0] - from[0]) * k / 10, from[1] + (to[1] - from[1]) * k / 10);
				await pause(0.1);
			}
			await finger('touchEnd');
		}
		await pause(Number(opts.wait || 1));
	}
	const kept = await page.evaluate(async () => {
		const db = await new Promise((r) => { const q = indexedDB.open('/userfs'); q.onsuccess = () => r(q.result); q.onerror = () => r(null); });
		return db && db.objectStoreNames.length ? new Promise((r) => { const q = db.transaction(db.objectStoreNames[0]).objectStore(db.objectStoreNames[0]).getAllKeys(); q.onsuccess = () => r(q.result); }) : [];
	});
	console.log('kept:', kept.filter((k) => /\.\w+$/.test(k)).join(' '));
	if (opts.out) await page.screenshot({ path: opts.out });
	await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
