// Stand-in for Godot's engine so the loading screen can be previewed without
// the game. URL options: ?freeze=0.42 holds the download at 42%,
// ?phase=starting holds the "starting" step, ?phase=error and ?phase=browser
// show the two problem messages, ?secs=7 sets how long the fake download takes,
// and ?splash reports nothing (splash.js then draws the boot splash picture).
(function () {
	const q = new URLSearchParams(location.search);
	class Engine {
		static getMissingFeatures() {
			return q.get('phase') === 'browser' ? ['WebGL2'] : [];
		}
		startGame(opts) {
			const report = opts.onProgress;
			const total = 72000000;
			if (q.has('splash')) {
				return new Promise(function () {});
			}
			if (q.get('phase') === 'error') {
				return new Promise(function (_, reject) {
					setTimeout(function () {
						report(total * 0.37, total);
						setTimeout(function () { reject(new Error('Failed to fetch')); }, 600);
					}, 300);
				});
			}
			if (q.has('freeze')) {
				report(total * Number(q.get('freeze')), total);
				return new Promise(function () {});
			}
			if (q.get('phase') === 'starting') {
				report(total, total);
				return new Promise(function () {});
			}
			const secs = Number(q.get('secs') || 7);
			return new Promise(function (resolve) {
				const start = performance.now();
				let done = 0;
				(function step() {
					const t = (performance.now() - start) / (secs * 1000);
					// Uneven chunks, like a real download.
					done = Math.min(total, Math.max(done, total * Math.min(1, t + Math.sin(t * 9) * 0.03)));
					report(done, total);
					if (done < total) {
						setTimeout(step, 120 + Math.random() * 180);
					} else {
						setTimeout(function () {
							resolve();
							setTimeout(function () { window.hometownPalsReady(); }, 1400);
						}, 1500);
					}
				}());
			});
		}
	}
	window.Engine = Engine;
}());
