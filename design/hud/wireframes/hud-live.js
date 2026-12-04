// Live HUD wireframe v8 (one player per boss, 2–8 players, prep/fight loop + end scoreboard). Mounts into <div id="hudLive">.
{
	const root = document.getElementById('hudLive');
	root.innerHTML = `
	<div class="panel">
		<div class="grp"><span class="lbl">Round:</span>
			<button id="bPlay" class="on">Pause</button>
			<button data-speed="1" class="spd on">1×</button><button data-speed="5" class="spd">5×</button><button data-speed="20" class="spd">20×</button>
			<button id="bRestart">Restart</button>
			<button id="bSkip">Skip phase</button>
		</div>
		<div class="grp"><span class="lbl">Players:</span>
			<button data-n="2" class="pn">2</button><button data-n="4" class="pn">4</button><button data-n="6" class="pn">6</button><button data-n="8" class="pn on">8</button>
		</div>
		<div class="grp"><button id="bNums" class="on">Numbers</button></div>
	</div>
	<div class="panel">
		<div class="grp"><span class="lbl">Events:</span>
			<button id="eHit">My boss gets hit</button>
			<button id="eOff">Boss off-screen: on</button>
			<button id="eDrop">Rare drop spawns</button>
			<button id="eLook">Look at crate</button>
			<button id="eTake">Pick up</button>
			<button id="eEnemy">Enemy boss hit</button>
			<button id="eKill">Kill enemy boss</button>
			<button id="eDie">I die</button>
			<button id="eMyBoss">My boss dies</button>
			<button id="eTime">Skip to 20:00</button>
		</div>
	</div>
	<div class="stage-outer" id="hlOuter"><div class="stage" id="hlStage">
		<div class="notours" style="left:38px; top:930px; width:420px; height:120px;">HL2 health / armor (not ours)</div>
		<div class="notours" style="left:1462px; top:930px; width:420px; height:120px;">HL2 ammo (not ours)</div>
		<div class="notours" style="left:38px; top:640px; width:360px; height:220px;">Chat (not ours)</div>
		<div class="crate" id="crate" hidden>crate</div>
		<div class="crosshair"></div>
		<div class="el" id="own" style="left:38px; top:32px; width:460px;">
			<span class="num">1</span>
			<div class="row"><span class="t"><span class="badge">1</span> YOUR BOSS<span class="atk">⚠ UNDER ATTACK</span><span class="crit">CRITICAL</span></span><span class="t" id="ownPct">100%</span></div>
			<div class="bar"><div class="chunk" id="ownChunk"></div><div class="fill" id="ownFill"></div></div>
			<div class="muted" id="ownNote" style="margin-top:6px">&nbsp;</div>
		</div>
		<div class="el" id="feed" style="left:38px; top:230px; width:460px;"></div>
		<div class="el" id="timer" style="left:810px; top:32px; width:300px; text-align:center;">
			<span class="num">2</span><div class="t" id="timerTxt">WAITING</div><div class="muted" id="timerSub">players 1 / 2</div>
		</div>
		<div id="enemies"></div>
		<div class="el off" id="hint" style="left:610px; top:330px; width:700px;"></div>
		<div class="el off" id="banner" style="left:510px; top:220px; width:900px;"><span class="num">6</span><span id="bannerTxt"></span></div>
		<div class="el off" id="score" style="left:510px; top:250px; width:900px;"><span class="num">11</span><div id="scoreTxt"></div></div>
		<div class="el off" id="prompt" style="left:735px; top:590px; width:450px;"><span class="num">7</span><b>[E] Pick up <span id="pItem"></span></b><span class="chip" id="pCat"></span></div>
		<div class="el off" id="arrow" style="left:20px; top:500px; width:130px;"><span class="num">8</span>◀ YOUR BOSS<div class="muted">42 m</div></div>
		<div class="el off" id="status" style="left:660px; top:880px; width:600px;"><span class="num">9</span><b id="statusTxt"></b></div>
	</div></div>
	<div class="log" id="hlLog">The round plays on its own. Use the buttons to trigger events.</div>`;

	const $ = id => document.getElementById(id);
	const outer = $('hlOuter'), stage = $('hlStage');
	const fit = () => { stage.style.transform = 'scale(' + (outer.clientWidth / 1920) + ')'; };
	const hlResize = new ResizeObserver(fit); hlResize.observe(outer); fit();

	// Sample names, including long ones to test truncation.
	const NAMES = ['You', 'Garrett', 'xX_Sn1per_Xx_1337', 'Mika', 'BossHog', 'Lunchbox', 'Dr. Kleiner Fan', 'Pixel'];
	const cut = s => s.length > 14 ? s.slice(0, 13) + '…' : s;
	const tag = i => `[${i + 1}] ${i === 0 ? 'You' : cut(NAMES[i])}`;
	const ITEMS = [['Rocket Launcher', '✕ OFFENSE'], ['Turret', '⛨ DEFENSE'], ['Pistol ammo ×60', '⁞ AMMO'], ['Medkit', '✚ UTILITY'], ['[TFA] M1911 (Cust…', '✕ OFFENSE']];
	// Round: first prep 30 s, then fight 2 min / prep 1 min repeating until 20:00 (the last fight runs to the end), then the scoreboard.
	const FIRST_PREP = 30, PREP = 60, FIGHT = 120, ROUND = 20 * 60, DROP = 30, END = 10, ROW = 48;
	const HINTS = ['Your boss never fights back. That\'s your job.', 'Every other player is hunting your boss.', 'Your 5 items wait at your spot. Press E to grab them.', 'If your boss dies, you can\'t respawn.', 'Spawn menu is locked. Items come at prep, plus a rare drop.'];

	let S, speed = 1, playing = true, offscreen = true;
	const show = id => $(id).classList.remove('off'), hide = id => $(id).classList.add('off');
	const fmt = s => { s = Math.max(0, Math.ceil(s)); return Math.floor(s / 60) + ':' + String(s % 60).padStart(2, '0'); };
	const log = m => { $('hlLog').textContent = m; };

	function reset(n) {
		S = { state: 'WAITING', t: 4, n: n || (S && S.n) || 8, own: 1000, lastHit: -99, now: 0,
			enemies: [], left: ROUND, first: true, cycle: 0, stats: [], result: null, nextDrop: DROP, crate: null, looking: false, dead: 0, eliminated: false, banners: [], banner: null, feed: [] };
		for (let i = 1; i < S.n; i++) S.enemies.push({ slot: i, hp: 1000, alive: true, lastHit: -99 });
		$('enemies').innerHTML = S.enemies.map((e, i) =>
			`<div class="el enemy erow" id="en${i}" style="left:1502px; top:${32 + i * ROW}px; width:380px; height:${ROW - 4}px;">` +
			(i === 0 ? '<span class="num">4</span>' : '') +
			`<span class="badge">${e.slot + 1}</span><span class="ename">${cut(NAMES[e.slot])}</span><span class="lowtag" id="enl${i}">LOWEST</span>` +
			`<div class="bar"><div class="fill" id="enf${i}" style="width:100%"></div></div><span class="epct" id="enp${i}">100%</span></div>`).join('');
		['banner', 'prompt', 'status', 'hint', 'score'].forEach(hide);
		$('crate').hidden = true;
		$('eLook').classList.remove('on');
	}
	function feed(txt) { S.feed.unshift({ txt, at: S.now }); S.feed = S.feed.slice(0, 4); }
	function banner(txt, sub, dur) { S.banners.push({ txt, sub, dur: dur || 3 }); }
	function setStatus(txt) { if (txt) { $('statusTxt').textContent = txt; show('status'); } else hide('status'); }

	function newRound() {
		S.own = 1000; S.enemies.forEach(e => { e.hp = 1000; e.alive = true; }); S.eliminated = false; S.dead = 0;
		S.crate = null; $('crate').hidden = true; setStatus(''); hide('score');
		S.left = ROUND; S.first = true; S.cycle = 0; S.result = null;
		S.stats = Array.from({ length: S.n }, () => ({ k: 0, d: 0 }));
		S.state = 'PREP'; S.t = FIRST_PREP;
		feed('5 items spawned at your spot');
	}
	// A fight lasts 2 min, unless there isn't room for another prep + fight after it: then it runs to 20:00.
	function startFight() {
		S.first = false; S.state = 'ACTIVE'; S.cycle++;
		S.t = S.left - FIGHT < PREP + 30 ? S.left : FIGHT;
		hide('hint');
	}
	function startPrep() { S.state = 'PREP'; S.t = PREP; feed('Prep: build and set up'); }
	function hitOwn(dmg) {
		if (S.state !== 'ACTIVE' || S.own <= 0) return;
		S.own = Math.max(0, S.own - dmg); S.lastHit = S.now;
		if (S.own === 0) ownBossDies();
	}
	function ownBossDies() {
		S.own = 0; S.eliminated = true;
		banner('YOUR BOSS HAS FALLEN', 'No more respawns', 3);
		feed(`${tag(0)}'s boss killed by ${tag(1)}`);
		setStatus(S.dead > 0 ? 'ELIMINATED: spectating. Round ends when one boss is left.' : 'LAST STAND: your boss is dead, you can\'t respawn');
		checkWin();
	}
	function hitEnemy(i, dmg, byMe) {
		const e = S.enemies[i]; if (!e || !e.alive || S.state !== 'ACTIVE') return;
		e.hp = Math.max(0, e.hp - dmg); e.lastHit = S.now;
		if (e.hp === 0) {
			e.alive = false;
			const killer = byMe ? 0 : S.enemies.filter(x => x.alive)[0]?.slot ?? 0;
			feed(`${tag(e.slot)}'s boss killed by ${tag(killer)}`);
			banner(`BOSS DOWN: ${cut(NAMES[e.slot])}`, '', 2); checkWin();
		}
	}
	function checkWin() {
		const alive = [{ slot: 0, ok: S.own > 0 }, ...S.enemies.map(e => ({ slot: e.slot, ok: e.alive }))].filter(x => x.ok);
		if (alive.length <= 1) endRound(alive.length ? alive[0].slot : -1, 'Last boss standing');
	}
	function endRound(winner, reason) {
		if (S.state === 'ENDED') return;
		S.state = 'ENDED'; S.t = END;
		S.banners = []; S.banner = null;
		S.result = { winner, title: winner < 0 ? 'DRAW' : winner === 0 ? 'YOU WIN' : `${cut(NAMES[winner])} WINS`, reason };
		hide('prompt'); S.crate = null; $('crate').hidden = true;
	}
	function spawnDrop() {
		S.nextDrop = DROP;
		S.crate = ITEMS[Math.floor(Math.random() * ITEMS.length)];
		$('crate').hidden = false;
		feed(`Rare drop: ${S.crate[1]}`);
	}

	function tick(dt) {
		S.now += dt; S.t -= dt;
		if ((S.state === 'PREP' || S.state === 'ACTIVE') && !S.first) S.left -= dt;
		if (S.state === 'WAITING' && S.t <= 0) { feed(`${tag(1)} joined`); newRound(); }
		else if (S.state === 'PREP') {
			show('hint'); $('hint').textContent = 'PREP tip: ' + HINTS[Math.floor(S.now / 6) % HINTS.length];
			if (S.t <= 0) startFight();
		}
		else if (S.state === 'ACTIVE') {
			// ambient damage and player kills so the HUD moves on its own
			if (Math.random() < 0.9 * dt) hitEnemy(Math.floor(Math.random() * S.enemies.length), 10 + Math.random() * 30);
			if (Math.random() < 0.25 * dt) for (let k = 0; k < 4; k++) setTimeout(() => hitOwn(20 + Math.random() * 20), k * 300 / speed);
			if (Math.random() < 0.3 * dt) { const a = 1 + Math.floor(Math.random() * (S.n - 1)), b = (a % (S.n - 1)) + 1; S.stats[a].k++; S.stats[b].d++; }
			if (S.dead > 0) { S.dead -= dt; if (S.dead <= 0) { S.dead = 0; setStatus(S.eliminated ? 'ELIMINATED: spectating. Round ends when one boss is left.' : ''); } }
			if (S.left <= 0) {
				const all = [{ slot: 0, hp: S.own }, ...S.enemies.filter(e => e.alive).map(e => ({ slot: e.slot, hp: e.hp }))].filter(x => x.hp > 0).sort((a, b) => b.hp - a.hp);
				const tie = all.length > 1 && all[0].hp === all[1].hp;
				endRound(tie ? -1 : all[0].slot, 'Time\'s up: highest boss health wins');
			}
			else if (S.t <= 0) startPrep();
		}
		else if (S.state === 'ENDED' && S.t <= 0) newRound();

		if (S.banner) { S.banner.dur -= dt; if (S.banner.dur <= 0) S.banner = null; }
		if (!S.banner && S.banners.length) S.banner = S.banners.shift();
		if (S.banner) { $('bannerTxt').innerHTML = S.banner.txt + (S.banner.sub ? `<span class="muted">${S.banner.sub}</span>` : ''); show('banner'); } else hide('banner');
	}

	function render() {
		// #10 phase text box removed in v8 (owner decision): the timer (#2) names the phase.
		const pct = Math.round(S.own / 10);
		$('ownPct').textContent = pct + '%';
		$('ownFill').style.width = pct + '%'; $('ownChunk').style.width = pct + '%';
		const attacked = S.state === 'ACTIVE' && S.own > 0 && S.now - S.lastHit < 3;
		$('own').classList.toggle('attack', attacked);
		$('own').classList.toggle('critical', S.own > 0 && pct < 25);
		$('ownNote').textContent = S.state === 'PREP' ? '[shield] invincible during prep' : S.own <= 0 ? '[skull] dead: no respawns' : ' ';
		$('own').style.opacity = S.state === 'WAITING' ? .35 : 1;
		$('arrow').classList.toggle('off', !(attacked && offscreen));

		const alive = S.enemies.filter(e => e.alive);
		const low = alive.length > 1 ? alive.reduce((a, b) => b.hp < a.hp ? b : a) : null;
		S.enemies.forEach((e, i) => {
			const p = Math.round(e.hp / 10);
			$('enp' + i).textContent = e.alive ? p + '%' : '☠ 0%';
			$('enf' + i).style.width = p + '%';
			$('en' + i).classList.toggle('dead', !e.alive);
			$('en' + i).classList.toggle('hit', e.alive && S.now - e.lastHit < 1.5);
			$('enl' + i).style.visibility = S.state === 'ACTIVE' && e === low && e.hp < 1000 ? 'visible' : 'hidden';
		});

		// #2 timer: total round time left (20:00 counts from the end of the first prep), phase time underneath.
		const left = (S.own > 0 ? 1 : 0) + alive.length;
		$('timerTxt').textContent = S.state === 'WAITING' ? 'WAITING' : S.state === 'ENDED' ? 'NEXT ROUND · ' + fmt(S.t) : S.first ? 'PREP · ' + fmt(S.t) : 'ROUND · ' + fmt(S.left);
		$('timerSub').textContent = S.state === 'WAITING' ? 'players 1 / 2' : S.state === 'ENDED' ? 'scoreboard' : S.first ? 'round starts in ' + fmt(S.t)
			: S.state === 'PREP' ? 'prep · next fight in ' + fmt(S.t) : (S.t >= S.left - 0.01 ? 'last fight · ' : 'fight ' + S.cycle + ' · ') + fmt(S.t) + ' · ' + left + ' bosses';

		// #11 end-of-round scoreboard, shown for the whole end pause.
		if (S.state === 'ENDED' && S.result) {
			const hpOf = slot => slot === 0 ? S.own : S.enemies[slot - 1].hp;
			const rows = Array.from({ length: S.n }, (_, slot) => ({ slot, hp: hpOf(slot), ...S.stats[slot] }))
				.sort((a, b) => (b.slot === S.result.winner) - (a.slot === S.result.winner) || b.hp - a.hp || b.k - a.k);
			$('scoreTxt').innerHTML = `<div class="t" style="font-size:36px; text-align:center">${S.result.title}</div>` +
				`<div class="muted" style="text-align:center; margin-bottom:12px">${S.result.reason} · next round in ${fmt(S.t)}</div>` +
				`<table style="width:100%; border-collapse:collapse; font-size:20px"><tr class="muted"><td>#</td><td>Player</td><td>Boss</td><td>Kills</td><td>Deaths</td></tr>` +
				rows.map((r, i) => `<tr style="border-top:1px solid #888${r.slot === 0 ? '; font-weight:bold' : ''}"><td>${i + 1}</td><td><span class="badge">${r.slot + 1}</span> ${r.slot === 0 ? 'You' : cut(NAMES[r.slot])}</td>` +
					`<td>${r.hp > 0 ? Math.round(r.hp / 10) + '%' : '☠ 0%'}</td><td>${r.k}</td><td>${r.d}</td></tr>`).join('') + '</table>';
			show('score');
		} else hide('score');


		const canLook = S.looking && S.crate && S.state === 'ACTIVE' && S.dead <= 0;
		$('prompt').classList.toggle('off', !canLook);
		if (canLook) { $('pItem').textContent = S.crate[0]; $('pCat').textContent = S.crate[1]; }

		S.feed = S.feed.filter(f => S.now - f.at < 6);
		$('feed').innerHTML = (S.feed.length ? '<span class="num">5</span>' : '') +
			S.feed.map(f => `<div class="line" style="opacity:${S.now - f.at > 5 ? .3 : 1}">${f.txt}</div>`).join('');

		if (S.dead > 0) setStatus(`Respawning in ${Math.ceil(S.dead)} · your boss: ${pct}%`);
	}

	let last = performance.now();
	function loop(now) {
		const dt = Math.min(.1, (now - last) / 1000); last = now;
		if (playing) tick(dt * speed);
		render();
		requestAnimationFrame(loop);
	}

	const toActive = fn => () => { if (S.state === 'WAITING' || S.state === 'ENDED') newRound(); if (S.state !== 'ACTIVE') startFight(); fn(); };
	$('bPlay').onclick = e => { playing = !playing; e.target.textContent = playing ? 'Pause' : 'Play'; e.target.classList.toggle('on', playing); };
	root.querySelectorAll('.spd').forEach(b => { b.onclick = () => { speed = +b.dataset.speed; root.querySelectorAll('.spd').forEach(x => x.classList.toggle('on', x === b)); }; });
	root.querySelectorAll('.pn').forEach(b => { b.onclick = () => { root.querySelectorAll('.pn').forEach(x => x.classList.toggle('on', x === b)); reset(+b.dataset.n); }; });
	$('bRestart').onclick = () => reset();
	$('bSkip').onclick = () => { S.t = Math.min(S.t, 0.05); if (S.state === 'ACTIVE' && S.t >= S.left - 0.1) S.left = 0.05; log('Skipped to the next phase.'); };
	$('bNums').onclick = e => { stage.classList.toggle('hideNums'); e.target.classList.toggle('on'); };
	$('eHit').onclick = toActive(() => { for (let k = 0; k < 5; k++) setTimeout(() => hitOwn(25 + Math.random() * 25), k * 250); log('Own boss takes 5 hits: outline + UNDER ATTACK, a lighter chunk shows the damage then drains. Edge arrow appears if the boss is off-screen.'); });
	$('eOff').onclick = e => { offscreen = !offscreen; e.target.textContent = 'Boss off-screen: ' + (offscreen ? 'on' : 'off'); };
	$('eDrop').onclick = toActive(() => { spawnDrop(); log('Rare drop: feed line only, no countdown on the HUD. (The world marker on the crate is out of HUD scope.)'); });
	$('eLook').onclick = toActive(() => { if (!S.crate) spawnDrop(); S.looking = !S.looking; $('eLook').classList.toggle('on', S.looking); log('Pickup prompt sits under the crosshair while you look at a crate.'); });
	$('eTake').onclick = toActive(() => { if (!S.crate) return log('No crate on the map.'); feed(`+ ${S.crate[0]} (you)`); S.crate = null; S.looking = false; $('eLook').classList.remove('on'); $('crate').hidden = true; log('Picked up: feed confirms, prompt disappears.'); });
	$('eEnemy').onclick = toActive(() => { const i = S.enemies.findIndex(e => e.alive); if (i >= 0) hitEnemy(i, 120, true); log('Enemy row gets outlined while it is being hit. The lowest alive enemy carries a LOWEST tag; rows never move.'); });
	$('eKill').onclick = toActive(() => { const i = S.enemies.findIndex(e => e.alive); if (i >= 0) hitEnemy(i, 9999, true); log('Killed enemy boss: row greys out with skull + 0% in the same place, banner + feed line.'); });
	$('eDie').onclick = toActive(() => { feed(`${tag(2)} killed ${tag(0)}`); S.stats[0].d++; S.stats[2 % S.n].k++; if (S.own > 0) { S.dead = 5; log('Status line: respawn countdown plus your boss HP.'); } else setStatus('ELIMINATED: spectating. Round ends when one boss is left.'); });
	$('eMyBoss').onclick = toActive(() => { if (S.own > 0) ownBossDies(); log('Own boss killed: banner, then LAST STAND (alive) or ELIMINATED (dead).'); });
	$('eTime').onclick = toActive(() => { S.left = 3; S.t = 3; log('20:00 reached: the scoreboard shows the winner, every boss\'s health, kills and deaths.'); });

	reset(8);
	requestAnimationFrame(loop);
}
