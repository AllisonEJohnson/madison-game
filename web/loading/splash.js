// Draws Godot's boot splash picture (web/boot_splash.png) from the loading
// screen, so the picture shown while the engine starts matches the web page.
// Run build.py first, then:  node web/loading/splash.js   (needs Playwright)
const path = require('path');
const { chromium } = require('playwright');

const root = path.resolve(__dirname, '..', '..');

(async () => {
	const browser = await chromium.launch();
	const page = await browser.newPage({ viewport: { width: 1920, height: 1080 } });
	await page.goto('file://' + path.join(root, 'build', 'loading-preview.html') + '?splash');
	await page.evaluate(() => document.fonts.ready);
	await page.evaluate(() => {
		window.LoadingUI.progress(1);
		document.getElementById('loading').classList.add('is-splash');
	});
	await page.waitForTimeout(400);
	await page.screenshot({ path: path.join(root, 'web', 'boot_splash.png') });
	await browser.close();
	console.log('web/boot_splash.png');
})();
