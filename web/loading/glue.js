// Hometown Pals loading screen: starts the Godot engine and drives the
// loading screen above. The page's design provides `window.LoadingUI`:
//   progress(fraction 0..1)   move the progress art
//   phase('download'|'starting'|'done')
//   error(title, detail)       show a problem and a Try again button
// The game calls window.hometownPalsReady() once its title screen is drawn,
// so the loading screen stays up until there is something to see.
(function () {
	'use strict';

	const ui = window.LoadingUI;
	const overlay = document.getElementById('loading');
	const DOWNLOAD_SHARE = 0.9; // the last 10% is the game starting up
	const READY_FALLBACK_MS = 12000;

	let shown = 0;
	let target = 0;
	let frame = 0;
	let finished = false;
	let creep = 0;

	function draw() {
		shown += (target - shown) * 0.14;
		if (Math.abs(target - shown) < 0.002) {
			shown = target;
		}
		ui.progress(shown);
		frame = shown === target ? 0 : requestAnimationFrame(draw);
	}

	function setTarget(fraction) {
		if (finished) {
			return;
		}
		target = Math.max(target, Math.min(1, fraction));
		if (!frame) {
			frame = requestAnimationFrame(draw);
		}
	}

	function startCreeping() {
		// While the engine starts up there is no real progress to report, so
		// edge toward 99% to show that something is still happening.
		ui.phase('starting');
		setTarget(DOWNLOAD_SHARE + 0.02);
		creep = setInterval(function () {
			setTarget(target + (0.99 - target) * 0.12);
		}, 400);
	}

	function finish() {
		if (finished) {
			return;
		}
		finished = true;
		clearInterval(creep);
		cancelAnimationFrame(frame);
		// Run the rest of the way in a set time: the game is running now and
		// its frames can be slow, so easing frame by frame could take a while.
		const from = shown;
		const start = performance.now();
		requestAnimationFrame(function step(now) {
			const t = Math.min(1, (now - start) / 450);
			shown = from + (1 - from) * (1 - Math.pow(1 - t, 3));
			ui.progress(shown);
			if (t < 1) {
				requestAnimationFrame(step);
				return;
			}
			ui.phase('done');
			setTimeout(function () {
				overlay.classList.add('is-leaving');
				setTimeout(function () {
					overlay.remove();
				}, 900);
			}, 800);
		});
	}

	function fail(title, detail, err) {
		if (err) {
			console.error(err);
		}
		finished = true;
		clearInterval(creep);
		ui.error(title, detail);
	}

	window.hometownPalsReady = function () {
		if (!finished && target >= DOWNLOAD_SHARE) {
			finish();
		} else {
			window.hometownPalsReady.early = true;
		}
	};

	const missing = Engine.getMissingFeatures({ threads: GODOT_THREADS_ENABLED });
	if (missing.length !== 0) {
		if (GODOT_CONFIG['serviceWorker'] && GODOT_CONFIG['ensureCrossOriginIsolationHeaders'] && 'serviceWorker' in navigator) {
			// As in Godot's own page: installing the service worker may supply
			// what's missing (only used if threads or the web app option are on).
			new Engine(GODOT_CONFIG).installServiceWorker().then(function () {
				window.location.reload();
			}, function (err) {
				fail("This browser can't play Hometown Pals",
					'Try the newest Chrome, Edge, Firefox or Safari.', err);
			});
			return;
		}
		fail("This browser can't play Hometown Pals",
			'Try the newest Chrome, Edge, Firefox or Safari. Missing: ' + missing.join(', '));
		return;
	}

	ui.phase('download');
	ui.progress(0);
	const engine = new Engine(GODOT_CONFIG);
	let downloaded = false;
	engine.startGame({
		onProgress: function (current, total) {
			if (total > 0) {
				setTarget((current / total) * DOWNLOAD_SHARE);
				if (current >= total && !downloaded) {
					downloaded = true;
					startCreeping();
				}
			} else {
				setTarget(target + (DOWNLOAD_SHARE - target) * 0.02);
			}
		},
	}).then(function () {
		if (!downloaded) {
			downloaded = true;
			startCreeping();
		}
		if (window.hometownPalsReady.early) {
			finish();
		} else {
			setTimeout(finish, READY_FALLBACK_MS);
		}
	}, function (err) {
		fail("Hometown Pals didn't finish loading",
			'Check your internet connection, then try again.', err);
	});
}());
