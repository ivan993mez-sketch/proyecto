/* Echoes of the Forgotten World — HTML5 iPhone Main Engine & UI */
(function () {
  'use strict';

  const GD = window.GameData;
  const SC = window.SkinCatalog;
  const VC = window.VillageCatalog;
  const S = window.GameState;
  const Eco = window.Economy;
  const Spr = window.Sprites;
  const AFX = window.AudioFX;
  const P = GD.PROP, T = GD.TILE, TS = GD.TILE_SIZE;

  const $ = id => document.getElementById(id);
  const canvas = $('gameCanvas');
  const ctx = canvas.getContext('2d');

  let viewW = 390, viewH = 844, dpr = 1;
  let world = new window.WorldGen();
  let running = false, paused = false, isDead = false;
  let buildMode = false, selectedBuildId = 'campfire', buildRot = 0, activeChestIdx = -1;
  let activeModal = '', activeShopTab = 'skins', activeVillageTab = 'overview';
  let invFilter = -1, craftFilter = 'all';
  let previewSkin = 'traveler', previewEffect = 'none', previewAnim = 'idle', previewFrame = 0, previewTimer = 0;
  let fishingActive = false, fishProgress = 0, fishTimer = 0;

  let facing = { x: 0, y: 1 };
  let joyVec = { x: 0, y: 0 };
  let kbKeys = {};
  let playerAnim = { t: 0, f: 0, stepT: 0, dodgeT: 0, dodgeCd: 0, dodgeDir: { x: 0, y: 1 }, atkCd: 0, swingT: 0, hurtT: 0, invT: 0 };
  let enemies = [], npcs = [], projectiles = [], floatTexts = [], rings = [], weatherParts = [], auraParts = [];
  let spawnTimer = 2, farmTimer = 0, survTimer = 0, autosaveTimer = 0, turretTimer = 0, hudTimer = 0, exploreTimer = 0;
  let cam = { x: 1164, y: 1164 };
  let stormFlash = 0, toastTimer = 0, ctxInfo = null, activeBoss = null;
  let selectedDiff = 1, selectedSlot = 0;
  let lastTs = 0;

  function resize() {
    dpr = Math.min(window.devicePixelRatio || 1, 2);
    viewW = window.innerWidth;
    viewH = window.innerHeight;
    canvas.width = Math.floor(viewW * dpr);
    canvas.height = Math.floor(viewH * dpr);
    ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    ctx.imageSmoothingEnabled = false;
  }
  window.addEventListener('resize', resize);
  resize();

  function toast(msg, col) {
    const el = $('toastBox');
    el.textContent = msg;
    el.style.color = col || '#fff2b2';
    toastTimer = 2.6;
  }
  S.on((ev, data) => {
    if (ev === 'toast') toast(data.msg, data.color);
    else if (ev === 'inv') renderHotbar();
    else if (ev === 'coins') updateHud();
  });

  // Auto-save safely on iPhone Safari hide/close
  function handleHide() {
    if (running && !isDead && S.hasActive) {
      world.saveExplored(S);
      S.save(S.activeSlot);
    }
  }
  document.addEventListener('visibilitychange', () => { if (document.hidden) handleHide(); });
  window.addEventListener('pagehide', handleHide);

  // Unlock iOS Web Audio on first user touch/click
  ['touchstart', 'pointerdown', 'click'].forEach(ev =>
    window.addEventListener(ev, () => AFX.unlock(), { once: true, passive: true })
  );

  // === MAIN MENU ===
  function drawMenuArch() {
    const c = $('menuArchCanvas');
    if (!c) return;
    const g = c.getContext('2d');
    g.clearRect(0, 0, c.width, c.height);
    g.imageSmoothingEnabled = false;
    g.drawImage(Spr.prop(P.ANCIENT_ARCH), 0, 0, 112, 104);
  }

  function showMainMenu() {
    running = false; paused = false; isDead = false;
    $('hud').classList.add('hidden');
    $('modalOverlay').classList.add('hidden');
    $('menuOverlay').classList.remove('hidden');
    $('menuTitle').textContent = S.t('game_title');
    $('menuSub').textContent = S.t('game_sub');
    drawMenuArch();
    renderMenuMain();
  }

  function mkBtn(text, cls, onClick) {
    const b = document.createElement('button');
    b.type = 'button';
    b.className = 'btn ' + (cls || '');
    b.textContent = text;
    b.addEventListener('click', () => { AFX.unlock(); onClick(); });
    return b;
  }

  function renderMenuMain() {
    const body = $('menuBody'); body.innerHTML = '';
    let latest = -1;
    for (let i = 0; i < GD.MAX_SAVE_SLOTS; i++) if (S.slotSummary(i)) { latest = i; break; }
    if (latest >= 0) {
      body.appendChild(mkBtn(S.t('continue_game'), 'primary', () => {
        AFX.play('ui_open');
        if (S.load(latest)) startWorld();
      }));
    }
    body.appendChild(mkBtn(S.t('new_game'), 'blue', () => { AFX.play('ui_open'); renderNewGame(); }));
    body.appendChild(mkBtn(S.t('load_slot'), '', () => { AFX.play('ui_open'); renderSlots(); }));
    body.appendChild(mkBtn(S.t('settings'), 'dark', () => { AFX.play('ui_open'); renderMenuSettings(); }));
  }

  function renderNewGame() {
    const body = $('menuBody'); body.innerHTML = '';
    const ru = S.lang === 'ru';
    const l1 = document.createElement('div'); l1.style.textAlign = 'center'; l1.style.fontSize = '12px'; l1.textContent = ru ? 'Сложность:' : 'Difficulty:'; body.appendChild(l1);
    const dr = document.createElement('div'); dr.className = 'row';
    [0, 1, 2].forEach(d => {
      const b = mkBtn(S.t('diff_' + d), 'sm grow ' + (selectedDiff === d ? 'primary' : 'dark'), () => { selectedDiff = d; renderNewGame(); });
      dr.appendChild(b);
    });
    body.appendChild(dr);
    const l2 = document.createElement('div'); l2.style.textAlign = 'center'; l2.style.fontSize = '12px'; l2.textContent = ru ? 'Слот сохранения:' : 'Save slot:'; body.appendChild(l2);
    const sr = document.createElement('div'); sr.className = 'row';
    [0, 1, 2].forEach(s => sr.appendChild(mkBtn('#' + (s + 1), 'sm grow ' + (selectedSlot === s ? 'primary' : 'dark'), () => { selectedSlot = s; renderNewGame(); })));
    body.appendChild(sr);
    body.appendChild(mkBtn(S.t('start'), 'primary', () => {
      AFX.play('quest_done');
      S.newGame(selectedSlot, selectedDiff);
      startWorld();
    }));
    body.appendChild(mkBtn(S.t('back'), 'dark', renderMenuMain));
  }

  function renderSlots() {
    const body = $('menuBody'); body.innerHTML = '';
    for (let i = 0; i < GD.MAX_SAVE_SLOTS; i++) {
      const sum = S.slotSummary(i);
      if (!sum) {
        const b = mkBtn(`#${i + 1} — ${S.t('slot_empty')}`, 'dark', () => {}); b.disabled = true; body.appendChild(b);
      } else {
        body.appendChild(mkBtn(`#${i + 1} | ${S.t('day')} ${sum.day} | Lv.${sum.level} | ${sum.coins}🪙`, 'blue', () => {
          if (S.load(i)) startWorld();
        }));
      }
    }
    body.appendChild(mkBtn(S.t('back'), 'dark', renderMenuMain));
  }

  function renderMenuSettings() {
    const body = $('menuBody'); body.innerHTML = '';
    const mkChk = (key, label) => {
      const r = document.createElement('label'); r.className = 'check-row';
      const cb = document.createElement('input'); cb.type = 'checkbox'; cb.checked = !!S.settings[key];
      cb.onchange = () => { S.settings[key] = cb.checked; S.saveSettings(); };
      r.append(cb, document.createTextNode(label)); return r;
    };
    body.appendChild(mkChk('muted', S.t('muted')));
    body.appendChild(mkChk('low_perf', S.t('low_perf')));
    body.appendChild(mkBtn(`${S.t('language')}: ${S.lang.toUpperCase()}`, 'blue', () => {
      S.lang = S.lang === 'ru' ? 'en' : 'ru'; S.saveSettings(); showMainMenu();
    }));
    body.appendChild(mkBtn(S.t('back'), 'dark', renderMenuMain));
  }

  // === WORLD START ===
  function startWorld() {
    $('menuOverlay').classList.add('hidden');
    $('hud').classList.remove('hidden');
    paused = false; isDead = false; buildMode = false;
    $('buildBar').classList.add('hidden');
    buildNavRow();
    buildBuildBar();
    renderHotbar();
    applyJoystickStyle();
    if (S.inDungeonId) world.generateDungeon();
    else world.generateOverworld(S.worldSeed, S);
    cam.x = S.playerPos.x; cam.y = S.playerPos.y;
    const pt = playerTile();
    world.revealAround(pt.x, pt.y, 7);
    world.saveExplored(S);
    spawnVillageNpcs();
    enemies = []; projectiles = []; floatTexts = []; rings = []; weatherParts = []; activeBoss = null;
    if (S.inDungeonId) spawnDungeonBoss(S.inDungeonId);
    else maintainCreatures();
    running = true;
    updateHud();
  }

  function buildNavRow() {
    const row = $('navRow'); row.innerHTML = '';
    const items = [
      ['inv', S.t('inv'), ''],
      ['craft', S.t('craft'), ''],
      ['build', S.t('build'), ''],
      ['shop', S.t('shop'), 'shop'],
      ['village', S.t('village'), 'village'],
      ['npcs', S.t('npcs'), ''],
      ['map', S.t('map'), ''],
      ['skills', S.t('skills'), '']
    ];
    items.forEach(([id, lbl, cls]) => {
      const b = document.createElement('button');
      b.type = 'button'; b.className = 'nav-btn ' + cls; b.textContent = lbl;
      b.onclick = () => {
        AFX.play('ui_open');
        if (id === 'build') toggleBuildMode();
        else openModal(id);
      };
      row.appendChild(b);
    });
  }

  function isReadyHouse(id) { return !!(VC.READY_HOUSES && VC.READY_HOUSES[id]); }
  function readyHouseName(id) { const d = VC.READY_HOUSES[id]; return d ? (d['name_' + S.lang] || d.name_ru) : id; }
  function readyHouseReqs(id) { const d = VC.READY_HOUSES[id]; return d ? (d.req || {}) : {}; }

  function buildBuildBar() {
    const sc = $('buildScroll'); sc.innerHTML = '';
    const addChip = (id, name, cls, iconId, reqs) => {
      const c = document.createElement('button');
      c.type = 'button';
      c.className = 'build-chip ' + (cls || '') + (selectedBuildId === id ? ' active' : '');
      const img = document.createElement('img');
      img.src = Spr.buildingUrl(iconId || id, 1);
      const sp = document.createElement('span'); sp.textContent = name;
      c.append(img, sp);
      c.onclick = () => {
        selectedBuildId = id;
        AFX.play('ui_click');
        const rh = VC.READY_HOUSES[id];
        if (rh) toast((S.lang === 'ru' ? 'Готовый дом: ' : 'Ready house: ') + fmtReqs(reqs || rh.req || {}), '#aef2ff');
        else toast(fmtReqs(reqs || VC.getBuildingDef(id).req || {}), '#aef2ff');
        buildBuildBar();
      };
      sc.appendChild(c);
    };
    const rh = VC.READY_HOUSES || {};
    for (const k in rh) addChip(k, readyHouseName(k), 'ready', rh[k].icon || 'small_house', rh[k].req || {});
    for (const k in GD.BUILDINGS) addChip(k, GD.BUILDINGS[k]['name_' + S.lang] || GD.BUILDINGS[k].name_ru, '', k, GD.BUILDINGS[k].req || {});
    for (const k in VC.VILLAGE_BUILDINGS) addChip(k, VC.buildingName(k, S.lang), 'village', k, VC.VILLAGE_BUILDINGS[k].req || {});
  }

  function toggleBuildMode() {
    if (S.inDungeonId) { toast(S.lang === 'ru' ? 'Нельзя строить в святилище' : 'Cannot build in sanctum', '#ff8866'); return; }
    buildMode = !buildMode;
    $('buildBar').classList.toggle('hidden', !buildMode);
    if (buildMode) {
      $('atkBtn').textContent = S.t('place');
      $('actBtn').textContent = S.t('remove');
      $('heavyBtn').textContent = S.t('rotate');
      $('dodgeBtn').textContent = S.t('cancel');
      buildBuildBar();
    } else {
      $('atkBtn').textContent = S.t('attack');
      $('actBtn').textContent = S.t('interact');
      $('heavyBtn').textContent = S.t('heavy');
      $('dodgeBtn').textContent = S.t('dodge');
    }
  }

  function renderHotbar() {
    const hb = $('hotbar'); hb.innerHTML = '';
    for (let i = 0; i < 3; i++) {
      const id = S.hotbar[i];
      const b = document.createElement('button');
      b.type = 'button'; b.className = 'hot-btn';
      const cnt = id ? S.itemCount(id) : 0;
      if (id && cnt > 0) {
        const img = document.createElement('img'); img.src = Spr.itemUrl(id);
        const q = document.createElement('span'); q.className = 'qty'; q.textContent = cnt;
        b.append(img, q);
      } else b.textContent = '-';
      b.onclick = () => {
        if (id && S.itemCount(id) > 0) useOrEquip(id);
        else openModal('inv');
      };
      hb.appendChild(b);
    }
  }

  function applyJoystickStyle() {
    const sc = S.settings.joystick_scale || 1.0;
    const al = S.settings.joystick_opacity != null ? S.settings.joystick_opacity : 0.78;
    const base = $('joystickBase');
    base.style.transform = `scale(${sc})`;
    $('joystickArea').style.opacity = String(al);
  }

  // === ENTITIES ===
  function spawnVillageNpcs() {
    npcs = [];
    if (S.inDungeonId) return;
    S.villagers.forEach((v, i) => {
      const def = VC.getNpcDef(v.npc_id);
      const off = def.home_off || [i - 2, 1];
      const hx = world.npcPos.x + off[0] * 22;
      const hy = world.npcPos.y + off[1] * 22;
      npcs.push({ id: v.npc_id, role: def.role, name: v['name_' + S.lang] || def.name_ru, x: hx, y: hy, homeX: hx, homeY: hy, tx: hx, ty: hy, wpIdx: v.workplace_idx, wt: 1 + Math.random() * 2, at: 0, af: 0, atkCd: 0, flip: false });
    });
  }

  function spawnDungeonBoss(sid) {
    const bid = sid === 'shrine_swamp' ? 'boss_matriarch' : (sid === 'shrine_echo' ? 'boss_echo' : 'boss_warden');
    if (S.defeatedBosses.includes(bid)) { toast(S.lang === 'ru' ? 'Святилище очищено' : 'Shrine cleared', '#7dffaa'); return; }
    const b = createEnemy(bid, 12 * TS + 12, 9 * TS);
    enemies.push(b); activeBoss = b;
    toast(GD.enemyName(bid, S.lang), '#ff8566');
  }

  function createEnemy(id, x, y) {
    const d = GD.ENEMIES[id] || GD.ENEMIES.slime;
    const mod = GD.getDifficultyMods(S.difficulty);
    const isBoss = !!d.boss;
    const hp = d.hp * (isBoss ? 1 : mod.enemyHp);
    return {
      id, x, y, homeX: x, homeY: y, hp, maxHp: hp, dmg: d.dmg * mod.enemyDmg,
      speed: d.speed, xp: d.xp, peaceful: !!d.peaceful, boss: isBoss,
      ranged: !!d.ranged, poison: !!d.poison, phase: 1,
      state: 'patrol', stT: 1.5, atkCd: 0, teleT: 0, flashT: 0,
      animT: 0, animF: 0, px: 0, py: 0, kbX: 0, kbY: 0, flip: false
    };
  }

  function pickEnemy(biome, nearStart) {
    const r = Math.random();
    if (nearStart && !isNight()) return r < 0.55 ? 'rabbit' : (r < 0.8 ? 'deer' : 'slime');
    if (biome === 0) return r < 0.25 ? 'rabbit' : (r < 0.42 ? 'deer' : (r < 0.72 ? 'slime' : 'wolf'));
    if (biome === 1) return r < 0.4 ? 'rabbit' : (r < 0.65 ? 'deer' : 'beetle');
    if (biome === 2) return r < 0.55 ? 'spore' : 'frog';
    if (biome === 3) return r < 0.45 ? 'wolf' : 'golem';
    if (biome === 4) return r < 0.7 ? 'boar' : 'wolf';
    if (biome === 5) return r < 0.65 ? 'sentinel' : 'golem';
    return 'slime';
  }

  function maintainCreatures() {
    const maxE = S.settings.low_perf ? 8 : 14;
    if (enemies.length >= maxE || S.inDungeonId) return;
    const pt = playerTile();
    const ox = (world.w / 2) * TS, oy = (world.h / 2) * TS;
    for (let tries = 0; tries < 8 && enemies.length < maxE; tries++) {
      const a = Math.random() * Math.PI * 2, d = 7 + Math.random() * 7;
      const tx = Math.max(6, Math.min(world.w - 7, pt.x + Math.round(Math.cos(a) * d)));
      const ty = Math.max(6, Math.min(world.h - 7, pt.y + Math.round(Math.sin(a) * d)));
      if (world.isTileSolid(tx, ty)) continue;
      const wx = tx * TS + 12, wy = ty * TS + 12;
      if (Math.hypot(wx - world.npcPos.x, wy - world.npcPos.y) < 110) continue;
      enemies.push(createEnemy(pickEnemy(world.getBiome(tx, ty), Math.hypot(wx - ox, wy - oy) < 190), wx, wy));
    }
  }

  function spawnVillageRaid() {
    for (let i = 0; i < 3; i++) {
      const a = Math.random() * Math.PI * 2;
      enemies.push(createEnemy(i < 2 ? 'wolf' : 'golem', world.npcPos.x + Math.cos(a) * 145, world.npcPos.y + Math.sin(a) * 145));
    }
    toast(S.lang === 'ru' ? 'Рейд монстров на деревню!' : 'Monsters raiding the village!', '#ff6666');
  }

  // === HELPERS ===
  function playerTile() { return { x: Math.floor(S.playerPos.x / TS), y: Math.floor(S.playerPos.y / TS) }; }
  function isNight() { return S.timeOfDay < 0.22 || S.timeOfDay > 0.82; }
  function isNearCampfire(x, y) {
    if (!S.inDungeonId && Math.hypot(x - world.npcPos.x, y - world.npcPos.y) < 88) return true;
    return S.placedBuildings.some(b => ['campfire', 'furnace', 'torch', 'smithy', 'tavern'].includes(b.id) && Math.hypot(x - (b.tx * TS + 12), y - (b.ty * TS + 12)) < 88);
  }
  function isSheltered(x, y) {
    const tx = Math.floor(x / TS), ty = Math.floor(y / TS);
    return S.placedBuildings.some(b => ['foundation', 'wood_wall', 'stone_wall', 'door', 'small_house', 'big_house', 'stone_house'].includes(b.id) && Math.abs(b.tx - tx) <= 1 && Math.abs(b.ty - ty) <= 1);
  }
  function isSolidAt(tx, ty) {
    if (world.isTileSolid(tx, ty)) return true;
    if (!S.inDungeonId) {
      return S.placedBuildings.some(b => b.tx === tx && b.ty === ty && !!VC.getBuildingDef(b.id).solid);
    }
    return false;
  }
  function nearbyStations() {
    const res = [''];
    if (!S.inDungeonId && Math.hypot(S.playerPos.x - world.npcPos.x, S.playerPos.y - world.npcPos.y) < 92) res.push('campfire');
    S.placedBuildings.forEach(b => {
      const st = VC.getBuildingDef(b.id).station;
      if (st && Math.hypot(S.playerPos.x - (b.tx * TS + 12), S.playerPos.y - (b.ty * TS + 12)) < 84 && !res.includes(st)) res.push(st);
    });
    return res;
  }
  function addFloat(x, y, txt, col) { floatTexts.push({ x, y, txt, col: col || '#fff', life: 0.9 }); }
  function addRing(x, y, col) { rings.push({ x, y, r: 8, col, a: 1 }); }
  function fmtReqs(req) {
    return Object.keys(req).map(k => `${k === 'coins' ? '🪙' : GD.itemName(k, S.lang)} ${k === 'coins' ? S.coins : S.itemCount(k)}/${req[k]}`).join(', ');
  }
  function findNearestEnemy(x, y, maxD) {
    let best = null, bd = maxD;
    for (const e of enemies) {
      const d = Math.hypot(e.x - x, e.y - y);
      if (d < bd) { bd = d; best = e; }
    }
    return best;
  }

  // === ACTIONS ===
  function performAttack(heavy) {
    if (paused || isDead || playerAnim.atkCd > 0 || playerAnim.dodgeT > 0) return;
    const wid = S.equipment.weapon;
    const wd = wid ? GD.ITEMS[wid] : {};
    const wt = wd.weapon_type || 'melee';
    const baseDmg = wd.dmg || 8;
    const range = wd.range || 36;
    const cost = (wd.stam_cost || 10) * (heavy ? 1.7 : 1);
    if (S.stats.stamina < cost) { toast(S.lang === 'ru' ? 'Мало выносливости' : 'Low stamina', '#ffbe76'); return; }
    S.stats.stamina -= cost;
    playerAnim.atkCd = heavy ? 0.52 : 0.34;
    playerAnim.swingT = 0.2;
    const sk = (wt === 'ranged' || wt === 'magic') ? 'ranged' : 'melee';
    const crit = Math.random() < (0.1 + (S.unlockedPerks.includes('heavy_strike') ? 0.2 : 0));
    const dmg = baseDmg * (heavy ? 1.65 : 1) * (1 + (S.skills[sk] || 0) * 0.06) * (S.unlockedPerks.includes('heavy_strike') ? 1.2 : 1) * (crit ? 1.65 : 1);
    if (wt === 'ranged' || wt === 'magic') {
      projectiles.push({ x: S.playerPos.x + facing.x * 8, y: S.playerPos.y + facing.y * 8, vx: facing.x * (wt === 'magic' ? 190 : 215), vy: facing.y * (wt === 'magic' ? 190 : 215), dmg, fromPlayer: true, col: wt === 'magic' ? '#5ce8ff' : '#ffe6a3', life: 1.4 });
      AFX.play(wt === 'magic' ? 'magic' : 'bow');
      S.addSkillXp('ranged', 1);
    } else {
      AFX.play('attack');
      let hits = 0;
      for (let i = enemies.length - 1; i >= 0; i--) {
        const e = enemies[i];
        const dx = e.x - S.playerPos.x, dy = e.y - S.playerPos.y, d = Math.hypot(dx, dy);
        if (d <= range + (e.boss ? 12 : 4)) {
          if (d < 14 || (dx * facing.x + dy * facing.y) / Math.max(d, 1) > 0.1) {
            damageEnemy(e, dmg, (dx / Math.max(d, 1)) * 110, (dy / Math.max(d, 1)) * 110, crit);
            hits++;
          }
        }
      }
      if (hits) S.addSkillXp('melee', hits);
    }
    if (wid) S.damageTool('weapon', 1);
  }

  function performDodge() {
    if (paused || isDead || playerAnim.dodgeCd > 0 || playerAnim.dodgeT > 0) return;
    const cost = S.unlockedPerks.includes('swift_step') ? 16 : 22;
    if (S.stats.stamina < cost) return;
    S.stats.stamina -= cost;
    const len = Math.hypot(joyVec.x, joyVec.y);
    playerAnim.dodgeDir = len > 0.1 ? { x: joyVec.x / len, y: joyVec.y / len } : { x: facing.x, y: facing.y };
    playerAnim.dodgeT = 0.2; playerAnim.dodgeCd = 0.65; playerAnim.invT = 0.32;
    AFX.play('dodge');
  }

  function damageEnemy(e, dmg, kbX, kbY, crit) {
    e.hp -= dmg; e.flashT = 0.16;
    const km = e.boss ? 0.3 : 1;
    e.kbX = kbX * km; e.kbY = kbY * km;
    AFX.play('hit');
    addFloat(e.x, e.y - 18, Math.round(dmg) + (crit ? '!' : ''), crit ? '#ffe366' : '#fff');
    if (e.hp <= 0) {
      const idx = enemies.indexOf(e);
      if (idx >= 0) enemies.splice(idx, 1);
      S.enemiesKilled++;
      S.addXp(e.xp);
      if (!e.peaceful) Eco.addCoins(e.boss ? 120 : Math.max(4, Math.min(38, Math.floor(e.xp * 0.45))));
      VC.NPCS.forEach(n => {
        const qs = S.npcQuests[n.id];
        if (qs && qs.state === 'active' && n.quest.goal === 'kill') qs.progress = (qs.progress || 0) + 1;
      });
      const loot = (GD.ENEMIES[e.id] && GD.ENEMIES[e.id].loot) || {};
      for (const k in loot) spawnDrop(k, loot[k], e.x + (Math.random() - 0.5) * 18, e.y + (Math.random() - 0.5) * 18);
      if (e.boss) {
        if (!S.defeatedBosses.includes(e.id)) S.defeatedBosses.push(e.id);
        S.advanceQuest('boss', e.id, 1);
        activeBoss = null;
        addRing(e.x, e.y, '#5cf2ff');
        AFX.play('level_up');
        toast((S.lang === 'ru' ? 'Победа! ' : 'Victory! ') + GD.enemyName(e.id, S.lang), '#ffe466');
        world.saveExplored(S); S.save(S.activeSlot);
      } else S.advanceQuest('kill', e.id, 1);
    }
  }

  function damagePlayer(raw, poison, bleed) {
    if (playerAnim.invT > 0 || isDead) return;
    const armor = S.equipment.armor ? ((GD.ITEMS[S.equipment.armor] && GD.ITEMS[S.equipment.armor].armor) || 0) : 0;
    const dmg = Math.max(2, raw - armor * 0.45);
    S.stats.hp = Math.max(0, S.stats.hp - dmg);
    if (poison) S.stats.poison = 8;
    if (bleed) S.stats.bleed = 6;
    playerAnim.hurtT = 0.22; playerAnim.invT = 0.36;
    AFX.play('hurt');
    addFloat(S.playerPos.x, S.playerPos.y - 20, '-' + Math.round(dmg), '#ff6666');
    if (S.stats.hp <= 0) onPlayerDied('combat');
  }

  function onPlayerDied(cause) {
    if (isDead) return;
    isDead = true;
    AFX.play('death');
    const ratio = GD.getDifficultyMods(S.difficulty).deathDropRatio;
    if (ratio > 0) {
      S.deathMarkerPos = { x: S.playerPos.x, y: S.playerPos.y };
      S.hasDeathMarker = true;
      S.deathLoot = [];
      for (let i = S.inventory.length - 1; i >= 0; i--) {
        const e = S.inventory[i];
        if (GD.ITEMS[e.id] && GD.ITEMS[e.id].cat === 0 && Math.random() < ratio) {
          S.deathLoot.push(Object.assign({}, e));
          S.inventory.splice(i, 1);
        }
      }
    }
    openModal('death', cause);
  }

  function spawnDrop(id, qty, x, y) {
    if (S.inDungeonId) {
      const left = S.addItem(id, qty);
      if (left <= 0) { addFloat(x, y, `+${qty} ${GD.itemName(id, S.lang)}`, '#9effb8'); AFX.play('pickup'); return; }
    }
    S.groundDrops.push({ id, qty, dur: -1, x, y });
  }

  function buildTargetTile() {
    return { x: Math.floor((S.playerPos.x + facing.x * 26) / TS), y: Math.floor((S.playerPos.y + facing.y * 26) / TS) };
  }
  function buildingOccupied(tx, ty) {
    return S.placedBuildings.some(b => b.tx === tx && b.ty === ty);
  }
  function canPlaceSingle(bid, tx, ty) {
    if (S.inDungeonId || tx < 4 || ty < 4 || tx >= world.w - 4 || ty >= world.h - 4) return false;
    if (world.isTileSolid(tx, ty)) return false;
    for (const b of S.placedBuildings) {
      if (b.tx === tx && b.ty === ty && !(b.id === 'foundation' && bid !== 'foundation')) return false;
    }
    return true;
  }
  function readyHouseCells(id, anchorTx, anchorTy) {
    const rh = VC.READY_HOUSES[id];
    if (!rh) return [];
    const cells = [];
    for (let ry = 0; ry < rh.h; ry++) {
      for (let rx = 0; rx < rh.w; rx++) {
        const cellId = (rh.cells && rh.cells[ry] && rh.cells[ry][rx]) || null;
        if (!cellId) continue;
        cells.push({ id: cellId, tx: anchorTx + rx, ty: anchorTy + ry });
      }
    }
    return cells;
  }
  function canPlaceReady(id, anchor) {
    const rh = VC.READY_HOUSES[id];
    if (!rh) return false;
    if (!S.hasItems(rh.req || {})) return false;
    const cells = readyHouseCells(id, anchor.x, anchor.y);
    if (!cells.length) return false;
    for (const c of cells) {
      if (!canPlaceSingle(c.id, c.tx, c.ty)) return false;
    }
    return true;
  }
  function canPlace(bid, tile) {
    if (isReadyHouse(bid)) return canPlaceReady(bid, tile);
    if (!canPlaceSingle(bid, tile.x, tile.y)) return false;
    return S.hasItems(VC.getBuildingDef(bid).req || {});
  }
  function placeBuildingRecord(bid, tx, ty) {
    const def = VC.getBuildingDef(bid);
    const hp = Math.round((def.hp || 100) * (S.unlockedPerks.includes('master_builder') ? 1.4 : 1));
    S.placedBuildings.push({ id: bid, tx, ty, hp, max_hp: hp, level: 1, rot: buildRot, chest: [], crop: null });
    S.structuresBuilt++; S.addXp(18); S.addSkillXp('building', 2); S.advanceQuest('build', bid, 1);
    VC.NPCS.forEach(n => {
      const qs = S.npcQuests[n.id];
      if (qs && qs.state === 'active' && n.quest.goal === 'build' && (n.quest.target === '*' || n.quest.target === bid)) qs.progress = (qs.progress || 0) + 1;
    });
  }
  function tryPlaceBuilding() {
    const t = buildTargetTile();
    if (isReadyHouse(selectedBuildId)) {
      const rh = VC.READY_HOUSES[selectedBuildId];
      if (!canPlaceReady(selectedBuildId, t)) { AFX.play('ui_error'); toast(S.lang === 'ru' ? 'Нельзя поставить здесь (нужно свободное место и ресурсы)' : 'Cannot place here (need free space and resources)', '#ff7675'); return; }
      if (!S.consumeDict(rh.req || {})) return;
      const cells = readyHouseCells(selectedBuildId, t.x, t.y);
      for (const c of cells) placeBuildingRecord(c.id, c.tx, c.ty);
      AFX.play('build');
      toast((S.lang === 'ru' ? 'Готовый дом поставлен: ' : 'Ready house placed: ') + readyHouseName(selectedBuildId), '#9effb8');
      return;
    }
    if (!canPlace(selectedBuildId, t)) { AFX.play('ui_error'); toast(S.lang === 'ru' ? 'Нельзя построить здесь' : 'Cannot place here', '#ff7675'); return; }
    const def = VC.getBuildingDef(selectedBuildId);
    if (!S.consumeDict(def.req || {})) return;
    placeBuildingRecord(selectedBuildId, t.x, t.y);
    AFX.play('build');
    toast(VC.buildingName(selectedBuildId, S.lang), '#9effb8');
  }
  function tryDismantle() {
    const t = buildTargetTile();
    for (let i = S.placedBuildings.length - 1; i >= 0; i--) {
      const b = S.placedBuildings[i];
      if (b.tx === t.x && b.ty === t.y) {
        const req = VC.getBuildingDef(b.id).req || {};
        for (const k in req) spawnDrop(k, Math.max(1, Math.floor(req[k] * 0.5)), S.playerPos.x, S.playerPos.y);
        S.placedBuildings.splice(i, 1);
        AFX.play('chop');
        toast(S.lang === 'ru' ? 'Разобрано (50% возврат)' : 'Dismantled (50%)', '#ffe885');
        return;
      }
    }
  }

  function updateContext() {
    ctxInfo = null;
    const ru = S.lang === 'ru';
    const px = S.playerPos.x, py = S.playerPos.y;
    if (!S.inDungeonId) {
      for (const n of npcs) {
        if (Math.hypot(px - n.x, py - n.y) < 34) { ctxInfo = { type: 'vnpc', npcId: n.id, label: n.name }; return; }
      }
      if (Math.hypot(px - world.npcPos.x, py - world.npcPos.y) < 38) { ctxInfo = { type: 'npc', label: ru ? 'Говорить' : 'Talk' }; return; }
      for (let i = 0; i < S.placedBuildings.length; i++) {
        const b = S.placedBuildings[i];
        if (Math.hypot(px - (b.tx * TS + 12), py - (b.ty * TS + 12)) < 34) {
          if (b.id === 'chest') { ctxInfo = { type: 'chest', idx: i, label: ru ? 'Сундук' : 'Chest' }; return; }
          if (b.id === 'bed') { ctxInfo = { type: 'bed', label: ru ? 'Спать' : 'Sleep' }; return; }
          if (b.id === 'farm_plot') {
            if (!b.crop) ctxInfo = { type: 'farm_plant', idx: i, label: ru ? 'Посадить' : 'Plant' };
            else if (b.crop.stage >= 2) ctxInfo = { type: 'farm_harvest', idx: i, label: ru ? 'Урожай' : 'Harvest' };
            else ctxInfo = { type: 'farm_water', idx: i, label: ru ? 'Полить' : 'Water' };
            return;
          }
        }
      }
    }
    const pt = playerTile();
    let bestD = 42, bestP = 0, btx = 0, bty = 0;
    for (let dy = -2; dy <= 2; dy++) {
      for (let dx = -2; dx <= 2; dx++) {
        const tx = pt.x + dx, ty = pt.y + dy, pr = world.getProp(tx, ty);
        if (pr === P.NONE || pr === P.FLOWER_PATCH || pr === P.ANCIENT_ARCH || pr === P.ANCIENT_PILLAR) continue;
        const d = Math.hypot(px - (tx * TS + 12), py - (ty * TS + 12));
        if (d < bestD) { bestD = d; bestP = pr; btx = tx; bty = ty; }
      }
    }
    if (bestP) {
      let lbl = ru ? 'Взять' : 'Take';
      if ([P.OAK_TREE, P.PINE_TREE, P.SNOW_TREE, P.SWAMP_TREE, P.DEAD_TREE].includes(bestP)) lbl = ru ? 'Рубить' : 'Chop';
      else if ([P.ROCK_NODE, P.IRON_ORE, P.CRYSTAL_NODE, P.CLAY_NODE, P.SAND_NODE].includes(bestP)) lbl = ru ? 'Добыть' : 'Mine';
      else if (bestP === P.WATER_SPRING) lbl = ru ? 'Пить' : 'Drink';
      else if (bestP === P.LORE_NOTE) lbl = ru ? 'Читать' : 'Read';
      else if ([P.SHRINE_FOREST, P.SHRINE_SWAMP, P.SHRINE_ECHO].includes(bestP)) lbl = S.inDungeonId ? (ru ? 'Выход' : 'Exit') : (ru ? 'Войти' : 'Enter');
      ctxInfo = { type: 'prop', tx: btx, ty: bty, prop: bestP, label: lbl };
      return;
    }
    for (let dy = -1; dy <= 1; dy++) {
      for (let dx = -1; dx <= 1; dx++) {
        if (world.isWater(pt.x + dx, pt.y + dy)) {
          const rod = S.equipment.tool === 'fishing_rod' || S.itemCount('fishing_rod') > 0;
          ctxInfo = { type: rod ? 'fish' : 'water', label: rod ? (ru ? 'Рыбалка' : 'Fish') : (ru ? 'Вода' : 'Water') };
          return;
        }
      }
    }
  }

  function performContext() {
    if (fishingActive) {
      fishProgress = Math.min(100, fishProgress + 24);
      AFX.play('pickup');
      if (fishProgress >= 100) endFishing(true);
      return;
    }
    if (!ctxInfo) return;
    const ru = S.lang === 'ru';
    const c = ctxInfo;
    if (c.type === 'vnpc') { openModal('vnpc', c.npcId); return; }
    if (c.type === 'npc') { S.advanceQuest('talk', 'survivor', 1); openModal('npc'); return; }
    if (c.type === 'chest') { activeChestIdx = c.idx; openModal('inv', true); return; }
    if (c.type === 'bed') {
      S.stats.fatigue = 0; S.stats.hp = S.stats.max_hp; S.stats.stamina = S.stats.max_stamina;
      S.spawnPos = { x: S.playerPos.x, y: S.playerPos.y };
      if (isNight()) { S.timeOfDay = 0.27; S.dayCount++; Eco.processNewDay(S.dayCount); spawnVillageNpcs(); }
      AFX.play('quest_done');
      toast(ru ? 'Вы отдохнули! Точка возрождения обновлена.' : 'Well rested! Respawn set.', '#ffe885');
      world.saveExplored(S); S.save(S.activeSlot); return;
    }
    if (c.type === 'farm_plant') {
      if (S.removeItem('seeds', 1)) { S.placedBuildings[c.idx].crop = { stage: 0, timer: 0, watered: false }; AFX.play('build'); toast(ru ? 'Посажено!' : 'Planted!', '#9effb8'); }
      else toast(ru ? 'Нужны семена ягод' : 'Need berry seeds', '#ffbe76');
      return;
    }
    if (c.type === 'farm_water') { S.placedBuildings[c.idx].crop.watered = true; AFX.play('splash'); addFloat(S.playerPos.x, S.playerPos.y - 18, ru ? 'Полито' : 'Watered', '#6ccdff'); return; }
    if (c.type === 'farm_harvest') {
      S.placedBuildings[c.idx].crop = null;
      spawnDrop('berries', 3, S.playerPos.x, S.playerPos.y); spawnDrop('seeds', 2, S.playerPos.x + 6, S.playerPos.y);
      S.addXp(14); AFX.play('pickup'); return;
    }
    if (c.type === 'water') { S.addItem('dirty_water', 1); S.stats.thirst = Math.min(100, S.stats.thirst + 20); AFX.play('drink'); toast(ru ? 'Набрана грязная вода' : 'Collected dirty water', '#80d4ff'); return; }
    if (c.type === 'fish') {
      fishingActive = true; fishProgress = 30; fishTimer = 0;
      $('fishingBox').classList.remove('hidden');
      $('fishingTitle').textContent = ru ? 'Жми «Действ.»!' : 'Tap Act!';
      AFX.play('splash'); return;
    }
    if (c.type === 'prop') interactProp(c.tx, c.ty, c.prop);
  }

  function endFishing(won) {
    fishingActive = false;
    $('fishingBox').classList.add('hidden');
    if (won) { spawnDrop('raw_fish', 1, S.playerPos.x, S.playerPos.y); S.addXp(18); S.advanceQuest('gather', 'raw_fish', 1); AFX.play('quest_done'); toast(S.lang === 'ru' ? 'Поймана рыба!' : 'Caught a fish!', '#7dffaa'); }
    else toast(S.lang === 'ru' ? 'Рыба сорвалась...' : 'Fish escaped...', '#ff9977');
  }

  function interactProp(tx, ty, ptype) {
    const key = tx + ',' + ty;
    const meta = world.propMeta[key] || { hp: 2 };
    const wx = tx * TS + 12, wy = ty * TS + 12;
    if (ptype === P.WATER_SPRING) { S.stats.thirst = Math.min(100, S.stats.thirst + 45); S.addItem('clean_water', 1); AFX.play('drink'); addFloat(S.playerPos.x, S.playerPos.y - 18, '+45 💧', '#6ccdff'); return; }
    if (ptype === P.LORE_NOTE) {
      const nid = meta.note_id || 'note_1';
      if (!S.collectedNotes.includes(nid)) { S.collectedNotes.push(nid); S.advanceQuest('note', nid, 1); S.addXp(30); }
      world.props[ty * world.w + tx] = P.NONE;
      openModal('lore', nid); return;
    }
    if ([P.SHRINE_FOREST, P.SHRINE_SWAMP, P.SHRINE_ECHO].includes(ptype)) {
      if (meta.shrine_id === 'exit') {
        S.inDungeonId = ''; activeBoss = null; enemies = [];
        world.generateOverworld(S.worldSeed, S);
        S.playerPos = { x: S.overworldReturnPos.x, y: S.overworldReturnPos.y + 24 };
        spawnVillageNpcs(); maintainCreatures(); AFX.play('magic');
      } else {
        world.saveExplored(S); S.save(S.activeSlot);
        S.inDungeonId = meta.shrine_id; S.overworldReturnPos = { x: S.playerPos.x, y: S.playerPos.y };
        enemies = []; npcs = []; world.generateDungeon();
        S.playerPos = { x: 12 * TS + 12, y: 18 * TS };
        spawnDungeonBoss(meta.shrine_id); AFX.play('magic');
      }
      return;
    }
    const isTree = [P.OAK_TREE, P.PINE_TREE, P.SNOW_TREE, P.SWAMP_TREE, P.DEAD_TREE].includes(ptype);
    const isRock = [P.ROCK_NODE, P.IRON_ORE, P.CRYSTAL_NODE, P.CLAY_NODE, P.SAND_NODE].includes(ptype);
    const td = S.equipment.tool ? GD.ITEMS[S.equipment.tool] : {};
    let pow = 1;
    if (isTree && td.tool_type === 'axe') { pow = td.power || 2; S.damageTool('tool', 1); }
    else if (isRock && td.tool_type === 'pickaxe') { pow = td.power || 2; S.damageTool('tool', 1); }
    AFX.play(isTree ? 'chop' : (isRock ? 'mine' : 'pickup'));
    meta.hp -= pow; world.propMeta[key] = meta;
    if (meta.hp > 0) { addFloat(wx, wy - 14, '-' + pow, '#ffe366'); return; }
    const mult = GD.getDifficultyMods(S.difficulty).gatherMult;
    const bonus = (S.unlockedPerks.includes('keen_gatherer') && Math.random() < 0.25) ? 1 : 0;
    const dropMap = {
      [P.OAK_TREE]: { wood: 3, stick: 1 }, [P.PINE_TREE]: { wood: 3, stick: 1 }, [P.SNOW_TREE]: { wood: 3, stick: 1 },
      [P.SWAMP_TREE]: { wood: 3, stick: 1 }, [P.DEAD_TREE]: { wood: 2, stick: 2 }, [P.FALLEN_LOG]: { wood: 2, stick: 2 }, [P.STUMP]: { wood: 2, stick: 1 },
      [P.BERRY_BUSH]: { berries: 3, seeds: 1 }, [P.HERB_PLANT]: { herb: 2 }, [P.MUSHROOM_PATCH]: { mushroom: 2 },
      [P.ROCK_NODE]: { stone: 3 }, [P.IRON_ORE]: { iron_ore: 2, stone: 1 }, [P.CRYSTAL_NODE]: { crystal: 2 },
      [P.CLAY_NODE]: { clay: 3 }, [P.SAND_NODE]: { sand: 3 }, [P.STICK_PICKUP]: { stick: 2 }, [P.STONE_PICKUP]: { stone: 2 }, [P.FIBER_PLANT]: { fiber: 3 }
    }[ptype] || { stick: 1 };
    for (const k in dropMap) spawnDrop(k, Math.max(1, Math.round(dropMap[k] * mult)) + bonus, wx + (Math.random() - 0.5) * 12, wy + (Math.random() - 0.5) * 12);
    S.addXp((isTree || isRock) ? 10 : 6); S.addSkillXp('gathering', 1);
    world.props[ty * world.w + tx] = P.NONE;
    if (!S.inDungeonId) S.harvestedNodes[key] = S.dayCount + 2;
  }

  function useOrEquip(id) {
    const d = GD.ITEMS[id]; if (!d) return;
    if (d.cat === 3) { S.equipment.weapon = id; AFX.play('ui_click'); toast(GD.itemName(id, S.lang), '#9eeeff'); }
    else if (d.cat === 2) {
      if (d.bag_upgrade) { if (S.removeItem(id, 1)) { S.bagBonusSlots += 8; S.bagBonusWeight += 18; AFX.play('level_up'); toast('+8 слотов, +18 кг!', '#ffe885'); } }
      else { S.equipment.tool = id; AFX.play('ui_click'); toast(GD.itemName(id, S.lang), '#9eeeff'); }
    } else if (d.cat === 4) { S.equipment.armor = id; AFX.play('ui_click'); toast(GD.itemName(id, S.lang), '#9eeeff'); }
    else if ([5, 6, 7].includes(d.cat)) {
      if (!S.removeItem(id, 1)) return;
      const m = S.unlockedPerks.includes('alchemist') ? 1.35 : 1;
      S.stats.hp = Math.min(S.stats.max_hp, Math.max(0, S.stats.hp + (d.hp || 0) * m));
      S.stats.stamina = Math.min(S.stats.max_stamina, Math.max(0, S.stats.stamina + (d.stamina || 0) * m));
      S.stats.hunger = Math.min(100, Math.max(0, S.stats.hunger + (d.hunger || 0) * m));
      S.stats.thirst = Math.min(100, Math.max(0, S.stats.thirst + (d.thirst || 0) * m));
      S.stats.fatigue = Math.min(100, Math.max(0, S.stats.fatigue + (d.fatigue || 0)));
      S.stats.temp = Math.min(38, Math.max(32, S.stats.temp + (d.temp || 0)));
      if (d.cure) { S.stats.poison = 0; S.stats.bleed = 0; }
      AFX.play(d.cat === 6 ? 'drink' : 'eat');
    }
  }

  // === UPDATE LOOP ===
  function update(dt) {
    if (!running) return;
    if (toastTimer > 0) { toastTimer -= dt; if (toastTimer <= 0) $('toastBox').textContent = ''; }
    if (paused) {
      if (activeModal === 'shop' && previewAnim === 'walk') {
        previewTimer += dt;
        if (previewTimer >= 0.24) { previewTimer = 0; previewFrame = 1 - previewFrame; }
      }
      if (activeModal === 'shop') drawPreviewCanvas();
      return;
    }
    if (isDead) return;

    S.playTimeSec += dt;
    AFX.tickMusic(dt);

    // Day/Night
    if (!S.inDungeonId) {
      S.timeOfDay += dt / GD.DAY_DURATION_SEC;
      if (S.timeOfDay >= 1) {
        S.timeOfDay -= 1; S.dayCount++;
        toast(`${S.t('day')} ${S.dayCount}`, '#ffe48c');
        for (const k in S.harvestedNodes) if (S.dayCount >= S.harvestedNodes[k]) delete S.harvestedNodes[k];
        Eco.processNewDay(S.dayCount);
        spawnVillageNpcs();
      }
      AFX.setMood(isNight() ? 'night' : 'explore');
    } else AFX.setMood('combat');

    // Weather
    if (!S.inDungeonId) {
      S.weatherTimer -= dt;
      if (S.weatherTimer <= 0) {
        S.weatherTimer = 50 + Math.random() * 45;
        const pt = playerTile(), b = world.getBiome(pt.x, pt.y), r = Math.random();
        if (b === 4) S.weather = r < 0.6 ? 5 : 0;
        else if (b === 2) S.weather = r < 0.45 ? 4 : (r < 0.78 ? 2 : 1);
        else S.weather = r < 0.42 ? 0 : (r < 0.62 ? 1 : (r < 0.78 ? 2 : (r < 0.86 ? 3 : (r < 0.94 ? 4 : 6))));
      }
      if (S.weather === 3 && Math.random() < dt * 0.08) { stormFlash = 0.8; AFX.play('thunder'); }
    }
    if (stormFlash > 0) stormFlash = Math.max(0, stormFlash - dt * 3.5);

    // Player movement
    playerAnim.atkCd = Math.max(0, playerAnim.atkCd - dt);
    playerAnim.dodgeCd = Math.max(0, playerAnim.dodgeCd - dt);
    playerAnim.invT = Math.max(0, playerAnim.invT - dt);
    playerAnim.hurtT = Math.max(0, playerAnim.hurtT - dt);
    playerAnim.swingT = Math.max(0, playerAnim.swingT - dt);

    let ix = joyVec.x, iy = joyVec.y;
    if (Math.hypot(ix, iy) < 0.08) {
      ix = (kbKeys.ArrowRight || kbKeys.KeyD ? 1 : 0) - (kbKeys.ArrowLeft || kbKeys.KeyA ? 1 : 0);
      iy = (kbKeys.ArrowDown || kbKeys.KeyS ? 1 : 0) - (kbKeys.ArrowUp || kbKeys.KeyW ? 1 : 0);
    }
    const ilen = Math.hypot(ix, iy);
    if (ilen > 1) { ix /= ilen; iy /= ilen; }
    let vx = 0, vy = 0;
    if (playerAnim.dodgeT > 0) {
      playerAnim.dodgeT -= dt;
      vx = playerAnim.dodgeDir.x * 205; vy = playerAnim.dodgeDir.y * 205;
    } else {
      let spd = 88 * (S.unlockedPerks.includes('swift_step') ? 1.12 : 1);
      if (S.invWeight() > S.maxWeight()) spd *= 0.65;
      if (S.stats.fatigue > 85) spd *= 0.8;
      if (S.stats.temp < 34.5) spd *= 0.82;
      vx = ix * spd; vy = iy * spd;
      if (ilen > 0.1) { facing.x = ix / ilen; facing.y = iy / ilen; }
    }
    const nx = Math.max(12, Math.min(world.w * TS - 12, S.playerPos.x + vx * dt));
    const ny = Math.max(12, Math.min(world.h * TS - 12, S.playerPos.y + vy * dt));
    if (!isSolidAt(Math.floor(nx / TS), Math.floor(S.playerPos.y / TS))) S.playerPos.x = nx;
    if (!isSolidAt(Math.floor(S.playerPos.x / TS), Math.floor(ny / TS))) S.playerPos.y = ny;

    if (ilen > 0.1 || playerAnim.dodgeT > 0) {
      playerAnim.t += dt;
      if (playerAnim.t >= 0.18) { playerAnim.t = 0; playerAnim.f = 1 - playerAnim.f; }
      playerAnim.stepT -= dt;
      if (playerAnim.stepT <= 0 && playerAnim.dodgeT <= 0) { playerAnim.stepT = 0.34; AFX.play('step'); }
    } else { playerAnim.f = 0; }

    cam.x += (S.playerPos.x - cam.x) * Math.min(1, dt * 8);
    cam.y += (S.playerPos.y - cam.y) * Math.min(1, dt * 8);

    // Fishing decay
    if (fishingActive) {
      fishTimer += dt; fishProgress = Math.max(0, fishProgress - dt * 18);
      $('fishingFill').style.width = fishProgress + '%';
      if (fishTimer >= 9) endFishing(false);
    }

    // Survival tick (0.5s)
    survTimer += dt;
    if (survTimer >= 0.5) { updateSurvival(survTimer); survTimer = 0; }

    // Drops auto-pickup
    if (S.settings.auto_pickup) {
      for (let i = S.groundDrops.length - 1; i >= 0; i--) {
        const d = S.groundDrops[i], dist = Math.hypot(S.playerPos.x - d.x, S.playerPos.y - d.y);
        if (dist < 44) { d.x += ((S.playerPos.x - d.x) / Math.max(dist, 1)) * 140 * dt; d.y += ((S.playerPos.y - d.y) / Math.max(dist, 1)) * 140 * dt; }
        if (dist < 16) {
          const left = S.addItem(d.id, d.qty, d.dur);
          if (left < d.qty) {
            const pk = d.qty - left;
            AFX.play('pickup');
            addFloat(S.playerPos.x, S.playerPos.y - 18, `+${pk} ${GD.itemName(d.id, S.lang)}`, '#9effb8');
            S.advanceQuest('gather', d.id, pk);
          }
          if (left <= 0) S.groundDrops.splice(i, 1); else d.qty = left;
        }
      }
    }

    // Update NPCs (Guards defend!)
    for (const n of npcs) {
      if (Math.hypot(n.x - S.playerPos.x, n.y - S.playerPos.y) > 400) continue;
      n.atkCd = Math.max(0, n.atkCd - dt);
      if (n.role === 'guard') {
        const foe = findNearestEnemy(n.x, n.y, 140);
        if (foe) {
          const d = Math.hypot(foe.x - n.x, foe.y - n.y);
          if (d > 26) { n.x += ((foe.x - n.x) / d) * 56 * dt; n.y += ((foe.y - n.y) / d) * 56 * dt; n.flip = foe.x < n.x; }
          else if (n.atkCd <= 0) { n.atkCd = 1.05; damageEnemy(foe, 14, ((foe.x - n.x) / Math.max(d, 1)) * 70, ((foe.y - n.y) / Math.max(d, 1)) * 70, false); AFX.play('attack'); }
          continue;
        }
      }
      n.wt -= dt;
      if (n.wt <= 0) {
        n.wt = 2.2 + Math.random() * 2.6;
        let ax = n.homeX, ay = n.homeY;
        if (S.timeOfDay >= 0.25 && S.timeOfDay < 0.72 && n.wpIdx >= 0 && n.wpIdx < S.placedBuildings.length) {
          const b = S.placedBuildings[n.wpIdx]; ax = b.tx * TS + 12; ay = b.ty * TS + 30;
        } else if (S.timeOfDay >= 0.72 && S.timeOfDay < 0.85) { ax = world.npcPos.x; ay = world.npcPos.y; }
        n.tx = ax + (Math.random() - 0.5) * 56; n.ty = ay + (Math.random() - 0.5) * 40;
      }
      const dx = n.tx - n.x, dy = n.ty - n.y, d = Math.hypot(dx, dy);
      if (d > 6) {
        n.x += (dx / d) * 32 * dt; n.y += (dy / d) * 32 * dt; n.flip = dx < 0;
        n.at += dt; if (n.at >= 0.26) { n.at = 0; n.af = 1 - n.af; }
      } else n.af = 0;
    }

    // Enemies AI
    for (let i = enemies.length - 1; i >= 0; i--) {
      const e = enemies[i], dx = S.playerPos.x - e.x, dy = S.playerPos.y - e.y, d = Math.hypot(dx, dy);
      if (!e.boss && d > 390) continue;
      e.atkCd = Math.max(0, e.atkCd - dt); e.flashT = Math.max(0, e.flashT - dt);
      e.animT += dt; if (e.animT >= 0.28) { e.animT = 0; e.animF = 1 - e.animF; }
      if (e.boss && e.phase === 1 && e.hp <= e.maxHp * 0.5) {
        e.phase = 2; e.speed *= 1.18;
        addFloat(e.x, e.y - 28, S.lang === 'ru' ? 'ФАЗА 2!' : 'PHASE 2!', '#ff6e4a');
        addRing(e.x, e.y, '#ff6e4a');
      }
      let vx2 = 0, vy2 = 0;
      const aggro = e.boss ? 210 : (isNight() ? 140 : 108);
      const ar = e.boss ? (e.phase >= 2 && e.ranged ? 145 : 44) : (e.ranged ? 135 : 34);
      if (e.peaceful) {
        if (d < 68) { vx2 = -(dx / Math.max(d, 1)) * e.speed; vy2 = -(dy / Math.max(d, 1)) * e.speed; }
        else { e.stT -= dt; if (e.stT <= 0) { e.stT = 1.5 + Math.random() * 2; const a = Math.random() * Math.PI * 2; e.px = Math.random() < 0.4 ? 0 : Math.cos(a); e.py = Math.random() < 0.4 ? 0 : Math.sin(a); } vx2 = e.px * e.speed * 0.42; vy2 = e.py * e.speed * 0.42; }
      } else if (e.state === 'telegraph') {
        e.teleT -= dt;
        if (e.teleT <= 0) {
          if (e.boss && e.phase >= 2) {
            for (let k = 0; k < 6; k++) {
              const a = (Math.PI * 2 * k) / 6;
              projectiles.push({ x: e.x, y: e.y, vx: Math.cos(a) * 118, vy: Math.sin(a) * 118, dmg: e.dmg * 0.72, fromPlayer: false, poison: e.poison, col: e.poison ? '#9eff6b' : '#ff6e6e', life: 1.5 });
            }
            AFX.play('magic');
          } else if (e.ranged) {
            projectiles.push({ x: e.x, y: e.y, vx: (dx / Math.max(d, 1)) * 130, vy: (dy / Math.max(d, 1)) * 130, dmg: e.dmg, fromPlayer: false, poison: e.poison, col: e.poison ? '#9eff6b' : '#5ce8ff', life: 1.6 });
            AFX.play('magic');
          } else if (d <= (e.boss ? 50 : 40)) damagePlayer(e.dmg, e.poison, !e.boss && Math.random() < 0.18);
          e.state = 'chase'; e.atkCd = e.boss ? (e.phase >= 2 ? 0.95 : 1.25) : 1.25;
        }
      } else if (d <= aggro && (e.boss || Math.hypot(e.x - e.homeX, e.y - e.homeY) < 230)) {
        if (d <= ar && e.atkCd <= 0) { e.state = 'telegraph'; e.teleT = e.boss ? 0.5 : 0.38; }
        else { vx2 = (dx / Math.max(d, 1)) * e.speed; vy2 = (dy / Math.max(d, 1)) * e.speed; }
      } else {
        e.stT -= dt; if (e.stT <= 0) { e.stT = 1.5 + Math.random() * 2; const a = Math.random() * Math.PI * 2; e.px = Math.random() < 0.45 ? 0 : Math.cos(a); e.py = Math.random() < 0.45 ? 0 : Math.sin(a); }
        vx2 = e.px * e.speed * 0.4; vy2 = e.py * e.speed * 0.4;
      }
      e.kbX *= Math.max(0, 1 - dt * 8); e.kbY *= Math.max(0, 1 - dt * 8);
      const ex = e.x + (vx2 + e.kbX) * dt, ey = e.y + (vy2 + e.kbY) * dt;
      if (!world.isTileSolid(Math.floor(ex / TS), Math.floor(e.y / TS))) e.x = ex;
      if (!world.isTileSolid(Math.floor(e.x / TS), Math.floor(ey / TS))) e.y = ey;
      if (Math.abs(vx2) > 2) e.flip = vx2 < 0;
    }

    // Projectiles
    for (let i = projectiles.length - 1; i >= 0; i--) {
      const pr = projectiles[i];
      pr.life -= dt; pr.x += pr.vx * dt; pr.y += pr.vy * dt;
      if (pr.life <= 0) { projectiles.splice(i, 1); continue; }
      if (pr.fromPlayer) {
        const hit = enemies.find(e => Math.hypot(e.x - pr.x, e.y - pr.y) < (e.boss ? 22 : 13));
        if (hit) { damageEnemy(hit, pr.dmg, pr.vx * 0.3, pr.vy * 0.3, false); projectiles.splice(i, 1); }
      } else if (Math.hypot(S.playerPos.x - pr.x, S.playerPos.y - pr.y) < 14) {
        damagePlayer(pr.dmg, pr.poison, false); projectiles.splice(i, 1);
      }
    }

    // Turrets, Traps, Raids
    turretTimer += dt;
    if (turretTimer >= 1.25 && !S.inDungeonId) {
      turretTimer = 0;
      S.placedBuildings.forEach(b => {
        const bx = b.tx * TS + 12, by = b.ty * TS + 12, lv = b.level || 1;
        if (b.id === 'defense_tower') {
          const foe = findNearestEnemy(bx, by, 155 + lv * 20);
          if (foe) {
            const d = Math.hypot(foe.x - bx, foe.y - by);
            projectiles.push({ x: bx, y: by - 12, vx: ((foe.x - bx) / d) * 210, vy: ((foe.y - by) / d) * 210, dmg: 14 + lv * 8, fromPlayer: true, col: '#ffae42', life: 1.2 });
            AFX.play('bow');
          }
        } else if (b.id === 'spike_trap') {
          enemies.forEach(e => { if (Math.hypot(e.x - bx, e.y - by) < 20) damageEnemy(e, 10 + lv * 5, 0, 0, false); });
        }
      });
    }
    if (S.villageRaidPending && !S.inDungeonId) { S.villageRaidPending = false; spawnVillageRaid(); }

    // Farms
    farmTimer += dt;
    if (farmTimer >= 3 && !S.inDungeonId) {
      farmTimer = 0;
      const rb = S.weather === 2 ? 2.2 : 1;
      S.placedBuildings.forEach(b => {
        if (b.id === 'farm_plot' && b.crop) {
          b.crop.timer += 3 * (b.crop.watered ? 1.6 : 0.7) * rb;
          if (b.crop.timer >= 45) b.crop.stage = 2;
          else if (b.crop.timer >= 20) b.crop.stage = 1;
        }
      });
    }

    // Explore & Spawn & Autosave
    exploreTimer += dt;
    if (exploreTimer >= 0.45) {
      exploreTimer = 0;
      const pt = playerTile();
      if (world.revealAround(pt.x, pt.y, 7)) world.saveExplored(S);
    }
    spawnTimer -= dt; if (spawnTimer <= 0 && !S.inDungeonId) { spawnTimer = 6.5; maintainCreatures(); }
    autosaveTimer += dt; if (autosaveTimer >= 45) { autosaveTimer = 0; world.saveExplored(S); S.save(S.activeSlot); }

    // FX
    for (let i = floatTexts.length - 1; i >= 0; i--) {
      floatTexts[i].y -= 24 * dt; floatTexts[i].life -= dt;
      if (floatTexts[i].life <= 0) floatTexts.splice(i, 1);
    }
    for (let i = rings.length - 1; i >= 0; i--) {
      rings[i].r += 95 * dt; rings[i].a -= dt * 1.8;
      if (rings[i].a <= 0) rings.splice(i, 1);
    }
    updateWeatherParticles(dt);
    updateAuraParticles(dt, auraParts, S.selectedEffect, S.effectEnabled, S.playerPos.x, S.playerPos.y);

    updateContext();
    hudTimer += dt; if (hudTimer >= 0.14) { hudTimer = 0; updateHud(); }
  }

  function updateSurvival(dt) {
    const st = S.stats, mod = GD.getDifficultyMods(S.difficulty);
    const resist = (S.unlockedPerks.includes('warm_blood') ? 0.6 : 1) * Math.max(0.6, 1 - (S.skills.survival || 0) * 0.04);
    st.hunger = Math.max(0, st.hunger - 0.14 * mod.hungerRate * resist * dt);
    st.thirst = Math.max(0, st.thirst - 0.19 * mod.thirstRate * resist * dt);
    st.fatigue = Math.min(100, st.fatigue + 0.09 * mod.fatigueRate * dt);
    const pt = playerTile(), biome = world.getBiome(pt.x, pt.y);
    let tgt = 36.6;
    if (biome === 4) tgt -= 3.8; else if (biome === 3) tgt -= 1.8; else if (biome === 2) tgt -= 0.7; else if (biome === 5) tgt += 0.8;
    if (isNight()) tgt -= 1.6;
    if (S.weather === 2 || S.weather === 3) tgt -= 1.1; else if (S.weather === 5) tgt -= 2.0;
    if (S.equipment.armor && tgt < 36.6) tgt = Math.min(36.6, tgt + ((GD.ITEMS[S.equipment.armor] && GD.ITEMS[S.equipment.armor].warmth) || 0) * 0.45);
    if (isNearCampfire(S.playerPos.x, S.playerPos.y) || S.equipment.tool === 'torch') tgt = Math.max(tgt, 36.6);
    if (isSheltered(S.playerPos.x, S.playerPos.y)) tgt = tgt + (36.6 - tgt) * 0.65;
    st.temp += (tgt - st.temp) * Math.min(1, dt * 0.14);
    let sr = 16; if (st.hunger < 20) sr *= 0.55; if (st.thirst < 20) sr *= 0.55; if (st.fatigue > 80) sr *= 0.65;
    st.stamina = Math.min(st.max_stamina, st.stamina + sr * dt);
    if (st.poison > 0) { st.poison = Math.max(0, st.poison - dt); envDmg(2.2 * dt, 'poison'); }
    if (st.bleed > 0) { st.bleed = Math.max(0, st.bleed - dt); envDmg(1.8 * dt, 'bleed'); }
    if (st.hunger <= 0.1) envDmg(1.5 * dt, 'hunger');
    if (st.thirst <= 0.1) envDmg(1.8 * dt, 'thirst');
    if (st.temp < 33.8) envDmg(1.4 * dt, 'cold');
    if (st.hunger > 65 && st.thirst > 65 && st.temp > 35.5 && st.poison <= 0) st.hp = Math.min(st.max_hp, st.hp + dt);
  }
  function envDmg(a, c) { S.stats.hp -= a; if (S.stats.hp <= 0) { S.stats.hp = 0; onPlayerDied(c); } }

  function updateWeatherParticles(dt) {
    const maxP = S.settings.low_perf ? 16 : 44;
    if (!S.inDungeonId && weatherParts.length < maxP) {
      if (S.weather === 2 || S.weather === 3) weatherParts.push({ x: S.playerPos.x + (Math.random() - 0.5) * 420, y: S.playerPos.y - 280, vx: -55, vy: 280, life: 1.0, col: 'rgba(165,215,255,0.58)', sz: 2, line: true });
      else if (S.weather === 5) weatherParts.push({ x: S.playerPos.x + (Math.random() - 0.5) * 420, y: S.playerPos.y - 280, vx: (Math.random() - 0.5) * 32, vy: 46, life: 3.0, col: 'rgba(245,250,255,0.85)', sz: 2.3 });
      else if (S.weather === 6) weatherParts.push({ x: S.playerPos.x - 200, y: S.playerPos.y + (Math.random() - 0.5) * 440, vx: 115, vy: (Math.random() - 0.5) * 30, life: 2.2, col: 'rgba(190,220,130,0.65)', sz: 2.2 });
      else if (isNight() && Math.random() < 0.25) weatherParts.push({ x: S.playerPos.x + (Math.random() - 0.5) * 340, y: S.playerPos.y + (Math.random() - 0.5) * 440, vx: (Math.random() - 0.5) * 20, vy: (Math.random() - 0.5) * 20, life: 2.2, col: 'rgba(245,255,115,0.75)', sz: 2 });
    }
    for (let i = weatherParts.length - 1; i >= 0; i--) {
      const p = weatherParts[i]; p.x += p.vx * dt; p.y += p.vy * dt; p.life -= dt;
      if (p.life <= 0) weatherParts.splice(i, 1);
    }
  }

  function updateAuraParticles(dt, arr, eid, on, ox, oy) {
    if (!on || eid === 'none') { arr.length = 0; return; }
    const maxP = S.settings.low_perf ? 7 : 18;
    if (arr.length < maxP && Math.random() < dt * 16) {
      const a = Math.random() * Math.PI * 2, r = 5 + Math.random() * 10;
      const colMap = {
        fire_aura: '#ff762e', ice_aura: '#8ef2ff', shadow_aura: '#9c4dff',
        royal_aura: '#ffd84d', lightning_aura: '#94f2ff', ghost_trail: '#7dffd4',
        cosmic_aura: '#b0a6ff', dragon_flame: '#ff4242'
      };
      arr.push({ x: ox + Math.cos(a) * r, y: oy + Math.sin(a) * r - 6, vx: Math.cos(a) * 10, vy: eid === 'ice_aura' ? 18 : -24, life: 0.7, max: 0.7, col: colMap[eid] || '#ffd447', sz: eid === 'shadow_aura' ? 3 : 2 });
    }
    for (let i = arr.length - 1; i >= 0; i--) {
      const p = arr[i]; p.x += p.vx * dt; p.y += p.vy * dt; p.life -= dt;
      if (p.life <= 0) arr.splice(i, 1);
    }
  }

  // === RENDER ===
  function render() {
    ctx.fillStyle = '#0e1620';
    ctx.fillRect(0, 0, viewW, viewH);
    if (!running) return;

    const zoom = 1.65;
    const hw = viewW / (2 * zoom), hh = viewH / (2 * zoom);
    ctx.save();
    ctx.imageSmoothingEnabled = false;
    ctx.translate(viewW / 2, viewH / 2);
    ctx.scale(zoom, zoom);
    ctx.translate(-Math.round(cam.x), -Math.round(cam.y));

    const minX = Math.max(0, Math.floor((cam.x - hw) / TS) - 1);
    const maxX = Math.min(world.w - 1, Math.ceil((cam.x + hw) / TS) + 1);
    const minY = Math.max(0, Math.floor((cam.y - hh) / TS) - 1);
    const maxY = Math.min(world.h - 1, Math.ceil((cam.y + hh) / TS) + 1);
    const wf = Math.floor(Date.now() / 700) % 2;

    // 1. Tiles
    for (let y = minY; y <= maxY; y++) {
      for (let x = minX; x <= maxX; x++) {
        const tid = world.getTile(x, y);
        const v = tid === T.WATER ? wf : ((x * 7 + y * 13) % 3);
        ctx.drawImage(Spr.tile(tid, v), x * TS, y * TS);
      }
    }

    // 2. Ground layer buildings (foundation, farm plots, traps)
    if (!S.inDungeonId) {
      S.placedBuildings.forEach(b => {
        if (!['foundation', 'farm_plot', 'spike_trap'].includes(b.id)) return;
        const bx = b.tx * TS, by = b.ty * TS;
        ctx.drawImage(Spr.building(b.id, b.level || 1), b.id === 'spike_trap' ? bx - 10 : bx, b.id === 'spike_trap' ? by - 14 : by);
        if (b.id === 'farm_plot' && b.crop) {
          ctx.fillStyle = b.crop.stage >= 2 ? '#ff4757' : '#6be06b';
          ctx.beginPath(); ctx.arc(bx + 8, by + 12, 2.5 + b.crop.stage, 0, Math.PI * 2); ctx.fill();
          ctx.beginPath(); ctx.arc(bx + 16, by + 14, 2.5 + b.crop.stage, 0, Math.PI * 2); ctx.fill();
        }
      });
    }

    // 3. Y-sorted drawables
    const drawList = [];
    for (let y = minY; y <= maxY; y++) {
      for (let x = minX; x <= maxX; x++) {
        const pr = world.getProp(x, y);
        if (pr === P.NONE) continue;
        const img = Spr.prop(pr);
        const wx = x * TS + 12, wy = y * TS + 12;
        drawList.push({ sy: pr === P.FLOWER_PATCH ? -9999 : wy, draw: () => ctx.drawImage(img, Math.round(wx - img.width / 2), Math.round(wy - img.height + (img.height > 28 ? 8 : 6))) });
      }
    }
    if (!S.inDungeonId) {
      // Campfire at village square
      drawList.push({ sy: world.npcPos.y + 6, draw: () => ctx.drawImage(Spr.building('campfire', 1), Math.round(world.npcPos.x - 30), Math.round(world.npcPos.y - 10)) });
      // Solid buildings
      S.placedBuildings.forEach(b => {
        if (['foundation', 'farm_plot', 'spike_trap'].includes(b.id)) return;
        const img = Spr.building(b.id, b.level || 1);
        const wy = b.ty * TS + 16;
        drawList.push({ sy: wy, draw: () => ctx.drawImage(img, Math.round(b.tx * TS + 12 - img.width / 2), Math.round(wy - img.height + 6)) });
      });
      // Ground drops
      S.groundDrops.forEach(d => {
        const img = Spr.item(d.id);
        drawList.push({ sy: d.y, draw: () => ctx.drawImage(img, Math.round(d.x - 7), Math.round(d.y - 7), 14, 14) });
      });
      // Village NPCs
      npcs.forEach(n => drawList.push({
        sy: n.y,
        draw: () => {
          const img = Spr.npc(n.id, n.af);
          ctx.fillStyle = 'rgba(0,0,0,0.32)'; ctx.beginPath(); ctx.ellipse(n.x, n.y + 5, 7, 3, 0, 0, Math.PI * 2); ctx.fill();
          ctx.save(); ctx.translate(Math.round(n.x), Math.round(n.y - 8)); if (n.flip) ctx.scale(-1, 1); ctx.drawImage(img, -16, -18); ctx.restore();
          ctx.font = 'bold 7px sans-serif'; ctx.textAlign = 'center';
          ctx.fillStyle = '#e8f5ff'; ctx.fillText(n.name, n.x, n.y - 26);
          const qs = S.npcQuests[n.id];
          if (qs && qs.state === 'avail') { ctx.fillStyle = '#ffd447'; ctx.fillText('!', n.x, n.y - 34); }
          else if (qs && qs.state === 'active') { ctx.fillStyle = '#7cf2ff'; ctx.fillText('?', n.x, n.y - 34); }
        }
      }));
    }
    // Enemies
    enemies.forEach(e => drawList.push({
      sy: e.y,
      draw: () => {
        const img = Spr.enemy(e.id, e.animF);
        ctx.fillStyle = 'rgba(0,0,0,0.34)'; ctx.beginPath(); ctx.ellipse(e.x, e.y + 5, e.boss ? 14 : 8, 4, 0, 0, Math.PI * 2); ctx.fill();
        if (e.state === 'telegraph') { ctx.strokeStyle = 'rgba(255,80,60,0.9)'; ctx.lineWidth = 2; ctx.beginPath(); ctx.arc(e.x, e.y, e.boss ? 24 : 14, 0, Math.PI * 2); ctx.stroke(); }
        ctx.save(); ctx.translate(Math.round(e.x), Math.round(e.y - 6)); if (e.flip) ctx.scale(-1, 1);
        if (e.flashT > 0) ctx.filter = 'brightness(1.8) saturate(2)';
        ctx.drawImage(img, -img.width / 2, -img.height / 2);
        ctx.restore();
        if (e.hp < e.maxHp && !e.boss) {
          ctx.fillStyle = 'rgba(0,0,0,0.75)'; ctx.fillRect(e.x - 10, e.y - 20, 20, 3);
          ctx.fillStyle = '#e84c4c'; ctx.fillRect(e.x - 10, e.y - 20, 20 * Math.max(0, e.hp / e.maxHp), 3);
        }
      }
    }));
    // Player (+ VIP AuraFX!)
    drawList.push({
      sy: S.playerPos.y,
      draw: () => {
        const px = Math.round(S.playerPos.x), py = Math.round(S.playerPos.y);
        // Aura ring
        if (S.effectEnabled && S.selectedEffect !== 'none') {
          const ef = SC.getEffect(S.selectedEffect);
          ctx.strokeStyle = ef.color; ctx.globalAlpha = 0.35; ctx.lineWidth = 1.6;
          ctx.beginPath(); ctx.arc(px, py + 2, 11, 0, Math.PI * 2); ctx.stroke(); ctx.globalAlpha = 1;
          auraParts.forEach(p => { ctx.fillStyle = p.col; ctx.globalAlpha = Math.max(0, p.life / p.max); ctx.fillRect(p.x - p.sz / 2, p.y - p.sz / 2, p.sz, p.sz); });
          ctx.globalAlpha = 1;
        }
        ctx.fillStyle = 'rgba(0,0,0,0.34)'; ctx.beginPath(); ctx.ellipse(px, py + 5, 7, 3, 0, 0, Math.PI * 2); ctx.fill();
        const anim = isDead ? 'death' : (playerAnim.hurtT > 0 ? 'hurt' : (playerAnim.swingT > 0 ? 'attack' : (Math.hypot(joyVec.x, joyVec.y) > 0.1 || kbKeys.ArrowLeft || kbKeys.ArrowRight || kbKeys.ArrowUp || kbKeys.ArrowDown || kbKeys.KeyA || kbKeys.KeyD || kbKeys.KeyW || kbKeys.KeyS ? 'walk_' + playerAnim.f : 'idle')));
        const img = Spr.skin(S.selectedSkin, anim);
        ctx.save(); ctx.translate(px, py - 8); if (facing.x < -0.15) ctx.scale(-1, 1); ctx.drawImage(img, -16, -18); ctx.restore();
        if (playerAnim.swingT > 0) {
          const ang = Math.atan2(facing.y, facing.x);
          ctx.strokeStyle = 'rgba(255,244,180,0.85)'; ctx.lineWidth = 2.6;
          ctx.beginPath(); ctx.arc(px + facing.x * 8, py + facing.y * 8, 20, ang - 0.9, ang + 0.9); ctx.stroke();
        }
      }
    });

    drawList.sort((a, b) => a.sy - b.sy);
    drawList.forEach(it => it.draw());

    // Build preview
    if (buildMode) {
      if (isReadyHouse(selectedBuildId)) {
        const bt = buildTargetTile();
        const cells = readyHouseCells(selectedBuildId, bt.x, bt.y);
        const okAll = canPlaceReady(selectedBuildId, bt);
        for (const c of cells) {
          const ok = canPlaceSingle(c.id, c.tx, c.ty);
          const img = Spr.building(c.id, 1);
          const x = c.tx * TS + (TS - img.width) / 2;
          const y = c.ty * TS + (TS - img.height) / 2;
          ctx.save();
          ctx.globalAlpha = 0.45;
          ctx.drawImage(img, x, y);
          ctx.globalAlpha = 0.22;
          ctx.fillStyle = ok ? '#53e09b' : '#ff5a5a';
          ctx.fillRect(c.tx * TS + 2, c.ty * TS + 2, TS - 4, TS - 4);
          ctx.restore();
          ctx.strokeStyle = ok ? '#7effb0' : '#ff6b6b'; ctx.lineWidth = 1;
          ctx.strokeRect(c.tx * TS + 1, c.ty * TS + 1, TS - 2, TS - 2);
        }
        const rh = VC.READY_HOUSES[selectedBuildId];
        if (rh) {
          const name = readyHouseName(selectedBuildId);
          const label = (okAll ? '✔ ' : '✖ ') + name;
          ctx.save();
          ctx.font = 'bold 9px sans-serif'; ctx.textAlign = 'center'; ctx.textBaseline = 'bottom';
          const px = (bt.x + rh.w / 2) * TS, py = bt.y * TS - 4;
          const tw = ctx.measureText(label).width;
          ctx.fillStyle = 'rgba(0,0,0,0.6)'; ctx.fillRect(px - tw / 2 - 4, py - 12, tw + 8, 14);
          ctx.fillStyle = okAll ? '#9effb8' : '#ff9a9a'; ctx.fillText(label, px, py);
          ctx.restore();
        }
      } else {
        const bt = buildTargetTile(), ok = canPlace(selectedBuildId, bt);
        ctx.fillStyle = ok ? 'rgba(60,235,110,0.34)' : 'rgba(255,70,70,0.4)';
        ctx.fillRect(bt.x * TS, bt.y * TS, TS, TS);
        ctx.strokeStyle = ok ? '#7effb0' : '#ff6b6b'; ctx.lineWidth = 1.6;
        ctx.strokeRect(bt.x * TS, bt.y * TS, TS, TS);
        ctx.globalAlpha = 0.72;
        const bi = Spr.building(selectedBuildId, 1);
        ctx.drawImage(bi, bt.x * TS + 12 - bi.width / 2, bt.y * TS + 12 - bi.height / 2);
        ctx.globalAlpha = 1;
      }
    }

    // Projectiles, rings, weather, floating text
    projectiles.forEach(pr => {
      ctx.fillStyle = pr.col; ctx.beginPath(); ctx.arc(pr.x, pr.y, 3.8, 0, Math.PI * 2); ctx.fill();
      ctx.fillStyle = '#fff'; ctx.beginPath(); ctx.arc(pr.x, pr.y, 1.8, 0, Math.PI * 2); ctx.fill();
    });
    rings.forEach(r => {
      ctx.strokeStyle = r.col; ctx.globalAlpha = Math.max(0, r.a); ctx.lineWidth = 2.2;
      ctx.beginPath(); ctx.arc(r.x, r.y, r.r, 0, Math.PI * 2); ctx.stroke(); ctx.globalAlpha = 1;
    });
    weatherParts.forEach(p => {
      ctx.strokeStyle = p.col; ctx.fillStyle = p.col;
      if (p.line) { ctx.lineWidth = 1.2; ctx.beginPath(); ctx.moveTo(p.x, p.y); ctx.lineTo(p.x - 3, p.y + 10); ctx.stroke(); }
      else { ctx.beginPath(); ctx.arc(p.x, p.y, p.sz, 0, Math.PI * 2); ctx.fill(); }
    });
    floatTexts.forEach(ft => {
      ctx.globalAlpha = Math.max(0, ft.life / 0.9); ctx.font = 'bold 9px sans-serif'; ctx.textAlign = 'center';
      ctx.fillStyle = '#000'; ctx.fillText(ft.txt, ft.x + 1, ft.y + 1);
      ctx.fillStyle = ft.col; ctx.fillText(ft.txt, ft.x, ft.y);
      ctx.globalAlpha = 1;
    });

    ctx.restore();

    // Soft Day/Night atmosphere tint overlay
    let tintA = 0, tintCol = '20,28,62';
    if (S.inDungeonId) { tintA = 0.28; tintCol = '12,18,34'; }
    else if (S.timeOfDay < 0.22 || S.timeOfDay > 0.85) tintA = 0.44;
    else if (S.timeOfDay < 0.3 || S.timeOfDay > 0.76) { tintA = 0.2; tintCol = '120,62,38'; }
    if (S.weather === 3 && !S.inDungeonId) tintA = Math.max(tintA, 0.35);
    if (stormFlash > 0) { ctx.fillStyle = `rgba(255,255,255,${stormFlash * 0.45})`; ctx.fillRect(0, 0, viewW, viewH); }
    else if (tintA > 0) { ctx.fillStyle = `rgba(${tintCol},${tintA})`; ctx.fillRect(0, 0, viewW, viewH); }
  }

  function updateHud() {
    if (!running) return;
    const st = S.stats;
    $('hpFill').style.width = `${Math.max(0, (st.hp / st.max_hp) * 100)}%`;
    $('stamFill').style.width = `${Math.max(0, (st.stamina / st.max_stamina) * 100)}%`;
    $('hungerFill').style.width = `${Math.max(0, st.hunger)}%`;
    $('thirstFill').style.width = `${Math.max(0, st.thirst)}%`;
    const pt = playerTile(), hh = Math.floor(S.timeOfDay * 24) % 24, mm = Math.floor((S.timeOfDay * 24 % 1) * 60);
    $('infoLabel').textContent = `${S.t('day')} ${S.dayCount} ${String(hh).padStart(2, '0')}:${String(mm).padStart(2, '0')} • ${S.t('weather_' + S.weather)} • ${S.t('biome_' + world.getBiome(pt.x, pt.y))}`;
    $('coinLabel').textContent = `${st.temp.toFixed(1)}° ${S.coins}🪙`;
    const flags = [];
    if (st.poison > 0) flags.push(S.lang === 'ru' ? 'Яд' : 'Poison');
    if (st.bleed > 0) flags.push(S.lang === 'ru' ? 'Кровь' : 'Bleed');
    if (st.temp < 34.8) flags.push(S.lang === 'ru' ? 'Холод' : 'Cold');
    if (isNearCampfire(S.playerPos.x, S.playerPos.y)) flags.push(S.lang === 'ru' ? 'У огня' : 'Warm');
    $('statusBadges').textContent = flags.join(' · ');

    let qtxt = '';
    for (const qid in S.quests) {
      const qs = S.quests[qid];
      if (qs.state === 'active') { qtxt = `★ ${GD.questTitle(qid, S.lang)} (${qs.progress}/${GD.QUESTS[qid].count})`; break; }
    }
    $('questBanner').textContent = qtxt;

    if (activeBoss) {
      $('bossBox').classList.remove('hidden');
      $('bossLabel').textContent = `${GD.enemyName(activeBoss.id, S.lang)} (${Math.ceil(activeBoss.hp)}/${Math.ceil(activeBoss.maxHp)})`;
      $('bossFill').style.width = `${Math.max(0, (activeBoss.hp / activeBoss.maxHp) * 100)}%`;
    } else $('bossBox').classList.add('hidden');

    if (!buildMode && !fishingActive) {
      $('actBtn').textContent = ctxInfo ? ctxInfo.label : S.t('interact');
      $('actBtn').style.opacity = ctxInfo ? '1' : '0.72';
    }
  }

  // === MODALS ===
  function openModal(id, arg) {
    activeModal = id; paused = true;
    $('modalOverlay').classList.remove('hidden');
    $('modalTabs').classList.add('hidden'); $('modalTabs').innerHTML = '';
    $('modalFooter').classList.add('hidden'); $('modalFooter').innerHTML = '';
    $('modalCloseBtn').style.visibility = id === 'death' ? 'hidden' : 'visible';
    const body = $('modalBody'); body.innerHTML = '';
    if (id === 'inv') renderInvModal(!!arg);
    else if (id === 'craft') renderCraftModal();
    else if (id === 'shop') { previewSkin = S.selectedSkin; previewEffect = S.selectedEffect; renderShopModal(); }
    else if (id === 'village') renderVillageModal();
    else if (id === 'npcs') { activeVillageTab = 'npcs'; renderVillageModal(); }
    else if (id === 'map') renderMapModal();
    else if (id === 'skills') renderSkillsModal();
    else if (id === 'pause') renderPauseModal();
    else if (id === 'settings') renderGameSettingsModal();
    else if (id === 'lore') renderLoreModal(arg);
    else if (id === 'npc') renderSurvivorModal();
    else if (id === 'vnpc') renderVillageNpcModal(arg);
    else if (id === 'death') renderDeathModal(arg);
  }
  function closeModal() {
    if (activeModal === 'death') return;
    AFX.play('ui_click');
    activeModal = ''; paused = false; activeChestIdx = -1;
    $('modalOverlay').classList.add('hidden');
  }
  $('modalCloseBtn').onclick = closeModal;
  $('pauseBtn').onclick = () => { AFX.play('ui_open'); openModal('pause'); };

  function renderInvModal(chestMode) {
    const ru = S.lang === 'ru', body = $('modalBody');
    $('modalTitle').textContent = chestMode ? (ru ? 'Сундук и сумка' : 'Chest & Bag') : `${S.t('inv')} (${S.inventory.length}/${S.maxSlots()} • ${S.invWeight().toFixed(1)}/${S.maxWeight()} кг)`;
    const eq = document.createElement('div'); eq.className = 'card-desc'; eq.style.color = '#ffe082';
    eq.textContent = `${ru ? 'Оруж.' : 'Wpn'}: ${S.equipment.weapon ? GD.itemName(S.equipment.weapon, S.lang) : '-'} | ${ru ? 'Инстр.' : 'Tool'}: ${S.equipment.tool ? GD.itemName(S.equipment.tool, S.lang) : '-'} | ${ru ? 'Броня' : 'Arm'}: ${S.equipment.armor ? GD.itemName(S.equipment.armor, S.lang) : '-'}`;
    body.appendChild(eq);

    const frow = document.createElement('div'); frow.className = 'row';
    [[-1, ru ? 'Все' : 'All'], [0, ru ? 'Рес.' : 'Res'], [5, ru ? 'Еда' : 'Food'], [2, ru ? 'Вещи' : 'Gear']].forEach(([v, l]) =>
      frow.appendChild(mkBtn(l, 'xs grow ' + (invFilter === v ? 'active' : 'dark'), () => { invFilter = v; openModal('inv', chestMode); }))
    );
    frow.appendChild(mkBtn(S.t('sort'), 'xs', () => { S.sortInv(); openModal('inv', chestMode); }));
    body.appendChild(frow);

    if (chestMode && activeChestIdx >= 0 && S.placedBuildings[activeChestIdx]) {
      const ch = S.placedBuildings[activeChestIdx].chest || (S.placedBuildings[activeChestIdx].chest = []);
      const h = document.createElement('div'); h.className = 'card-title'; h.textContent = `${ru ? 'В сундуке' : 'In Chest'} (${ch.length})`; body.appendChild(h);
      ch.forEach((ce, idx) => {
        const card = document.createElement('div'); card.className = 'card card-row';
        const img = document.createElement('img'); img.className = 'sprite-icon sm'; img.src = Spr.itemUrl(ce.id);
        const t = document.createElement('div'); t.className = 'grow card-desc'; t.textContent = `${GD.itemName(ce.id, S.lang)} x${ce.qty}`;
        card.append(img, t, mkBtn(S.t('take'), 'xs primary', () => { const left = S.addItem(ce.id, ce.qty, ce.dur); if (left <= 0) ch.splice(idx, 1); else ce.qty = left; openModal('inv', true); }));
        body.appendChild(card);
      });
    }

    S.inventory.forEach((e, idx) => {
      const def = GD.ITEMS[e.id]; if (!def) return;
      if (invFilter === 0 && ![0, 1].includes(def.cat)) return;
      if (invFilter === 5 && ![5, 6, 7].includes(def.cat)) return;
      if (invFilter === 2 && ![2, 3, 4].includes(def.cat)) return;
      const card = document.createElement('div'); card.className = 'card card-row';
      const img = document.createElement('img'); img.className = 'sprite-icon sm'; img.src = Spr.itemUrl(e.id);
      const t = document.createElement('div'); t.className = 'grow card-desc';
      t.textContent = `${GD.itemName(e.id, S.lang)} x${e.qty}${def.durability ? ` [${e.dur}/${def.durability}]` : ''}`;
      card.append(img, t);
      if (chestMode && activeChestIdx >= 0) {
        card.appendChild(mkBtn(S.t('store'), 'xs gold', () => { S.placedBuildings[activeChestIdx].chest.push(Object.assign({}, e)); S.inventory.splice(idx, 1); renderHotbar(); openModal('inv', true); }));
      } else {
        if ([2, 3, 4, 5, 6, 7].includes(def.cat)) card.appendChild(mkBtn([2, 3, 4].includes(def.cat) ? S.t('equip') : S.t('use'), 'xs primary', () => { useOrEquip(e.id); openModal('inv', false); }));
        if ([5, 6, 7].includes(def.cat)) card.appendChild(mkBtn('★', 'xs gold', () => { S.hotbar[0] = e.id; renderHotbar(); toast(ru ? 'В быстром слоте!' : 'Pinned!', '#ffe885'); }));
        card.appendChild(mkBtn('x', 'xs danger', () => { if (S.removeItem(e.id, 1)) spawnDrop(e.id, 1, S.playerPos.x + facing.x * 18, S.playerPos.y + facing.y * 18); openModal('inv', false); }));
      }
      body.appendChild(card);
    });
  }

  function renderCraftModal() {
    const ru = S.lang === 'ru', body = $('modalBody');
    $('modalTitle').textContent = ru ? 'Крафт' : 'Craft';
    const sts = nearbyStations();
    const stL = document.createElement('div'); stL.className = 'card-desc'; stL.style.color = '#ffe082';
    stL.textContent = (ru ? 'Станции: ' : 'Stations: ') + (sts.length > 1 ? sts.filter(Boolean).join(', ') : (ru ? 'ручной крафт' : 'hand craft'));
    body.appendChild(stL);

    const frow = document.createElement('div'); frow.className = 'row';
    [['all', ru ? 'Все' : 'All'], ['tools', ru ? 'Инстр.' : 'Tools'], ['gear', ru ? 'Снар.' : 'Gear'], ['food', ru ? 'Еда' : 'Food'], ['mat', ru ? 'Мат.' : 'Mat']].forEach(([k, l]) =>
      frow.appendChild(mkBtn(l, 'xs grow ' + (craftFilter === k ? 'active' : 'dark'), () => { craftFilter = k; openModal('craft'); }))
    );
    body.appendChild(frow);

    GD.RECIPES.forEach(r => {
      if (craftFilter !== 'all' && r.cat !== craftFilter) return;
      const ok = (!r.station || sts.includes(r.station)) && S.hasItems(r.req);
      const card = document.createElement('div'); card.className = 'card card-row';
      card.style.borderColor = ok ? '#4ec28c' : '#334250';
      const img = document.createElement('img'); img.className = 'sprite-icon sm'; img.src = Spr.itemUrl(r.out);
      const info = document.createElement('div'); info.className = 'grow';
      info.innerHTML = `<div class="card-title">${GD.itemName(r.out, S.lang)} x${r.qty}</div><div class="card-desc">${fmtReqs(r.req)}${r.station ? ` [${r.station}]` : ''}</div>`;
      const btn = mkBtn(ok ? 'OK' : '-', 'xs ' + (ok ? 'primary' : 'dark'), () => {
        if (!S.consumeDict(r.req)) return;
        const left = S.addItem(r.out, r.qty);
        if (left > 0) spawnDrop(r.out, left, S.playerPos.x, S.playerPos.y);
        S.itemsCrafted++; S.addXp(r.xp || 10); S.advanceQuest('craft', r.out, 1);
        AFX.play('craft'); openModal('craft');
      });
      btn.disabled = !ok;
      card.append(img, info, btn); body.appendChild(card);
    });
  }

  function drawPreviewCanvas() {
    const c = $('shopPreviewCanvas'); if (!c) return;
    const g = c.getContext('2d'); g.clearRect(0, 0, c.width, c.height); g.imageSmoothingEnabled = false;
    const ef = SC.getEffect(previewEffect);
    if (previewEffect !== 'none') {
      g.strokeStyle = ef.color; g.lineWidth = 3; g.globalAlpha = 0.45;
      g.beginPath(); g.arc(42, 50, 26, 0, Math.PI * 2); g.stroke();
      for (let i = 0; i < 6; i++) {
        const a = (Date.now() * 0.003) + i * 1.05;
        g.fillStyle = ef.color; g.fillRect(42 + Math.cos(a) * 26, 44 + Math.sin(a) * 20, 4, 4);
      }
      g.globalAlpha = 1;
    }
    const ak = previewAnim === 'walk' ? 'walk_' + previewFrame : previewAnim;
    g.drawImage(Spr.skin(previewSkin, ak), 10, 6, 64, 68);
  }

  function renderShopModal() {
    const ru = S.lang === 'ru', body = $('modalBody'), tabs = $('modalTabs');
    $('modalTitle').textContent = (ru ? 'Магазин' : 'Shop') + ` • ${S.coins} 🪙`;
    tabs.classList.remove('hidden'); tabs.innerHTML = '';
    [['skins', ru ? 'Скины' : 'Skins'], ['vip', 'VIP'], ['fx', ru ? 'Эффекты' : 'FX'], ['items', ru ? 'Вещи' : 'Items'], ['offers', ru ? 'Акции' : 'Offers']].forEach(([k, l]) =>
      tabs.appendChild(mkBtn(l, 'xs grow ' + (activeShopTab === k ? 'active' : 'dark'), () => { AFX.play('ui_click'); activeShopTab = k; $('modalBody').innerHTML = ''; renderShopModal(); }))
    );
    body.innerHTML = '';
    $('modalFooter').classList.add('hidden');

    if (['skins', 'vip', 'fx'].includes(activeShopTab)) {
      const sd = SC.getSkin(previewSkin);
      const stg = document.createElement('div'); stg.className = 'preview-stage';
      const cv = document.createElement('canvas'); cv.id = 'shopPreviewCanvas'; cv.width = 84; cv.height = 84; cv.className = 'preview-canvas';
      const rbox = document.createElement('div'); rbox.className = 'grow';
      const pt = document.createElement('div'); pt.className = 'card-title'; pt.style.color = SC.rarityColor(sd.rarity);
      pt.textContent = `${sd['name_' + S.lang]} (${SC.rarityName(sd.rarity, S.lang)})`;
      const ar = document.createElement('div'); ar.className = 'row wrap'; ar.style.marginTop = '6px';
      [['idle', ru ? 'Жд.' : 'Idle'], ['walk', ru ? 'Ход' : 'Walk'], ['attack', ru ? 'Атк' : 'Atk'], ['hurt', ru ? 'Урн' : 'Hit'], ['death', ru ? 'См.' : 'Die']].forEach(([ak, al]) =>
        ar.appendChild(mkBtn(al, 'xs ' + (previewAnim === ak ? 'active' : 'dark'), () => { previewAnim = ak; drawPreviewCanvas(); }))
      );
      rbox.append(pt, ar); stg.append(cv, rbox); body.appendChild(stg);
      drawPreviewCanvas();
    }

    if (activeShopTab === 'skins' || activeShopTab === 'vip') {
      const vipOnly = activeShopTab === 'vip';
      if (vipOnly) {
        const note = document.createElement('div'); note.className = 'card-desc'; note.style.color = '#ffd95c';
        note.textContent = ru ? 'Бета-версия: доступен просмотр и примерка всех 30 VIP-скинов. Оплата отключена до релиза.' : 'Beta mode: preview & try-on all 30 VIP skins. Payments unlock after release.';
        body.appendChild(note);
      }
      SC.SKINS.filter(s => !!s.vip === vipOnly).forEach(s => {
        const owned = S.ownedSkins.includes(s.id), eq = S.selectedSkin === s.id;
        const card = document.createElement('div'); card.className = 'card card-row';
        card.style.borderColor = SC.rarityColor(s.rarity);
        const img = document.createElement('img'); img.className = 'sprite-icon'; img.src = Spr.skinUrl(s.id, 'idle');
        const info = document.createElement('div'); info.className = 'grow';
        info.innerHTML = `<div class="card-title" style="color:${SC.rarityColor(s.rarity)}">${s['name_' + S.lang]}</div><div class="card-desc">[${SC.rarityName(s.rarity, S.lang)}] ${s['desc_' + S.lang]}</div>`;
        const btns = document.createElement('div'); btns.style.display = 'flex'; btns.style.flexDirection = 'column'; btns.style.gap = '3px';
        btns.appendChild(mkBtn(ru ? 'Примерка' : 'Try', 'xs blue', () => { previewSkin = s.id; AFX.play('ui_click'); renderShopModal(); }));
        if (vipOnly) {
          btns.appendChild(mkBtn(window.BillingService.vipButtonText(S.lang), 'xs gold', () => {
            const res = window.BillingService.requestVipPurchase(s.id); AFX.play('ui_error'); toast(res['msg_' + S.lang], '#ffd95c');
          }));
        } else if (eq) {
          const b = mkBtn(ru ? 'Надет' : 'On', 'xs primary', () => {}); b.disabled = true; btns.appendChild(b);
        } else if (owned) {
          btns.appendChild(mkBtn(ru ? 'Надеть' : 'Equip', 'xs primary', () => { Eco.buySkin(s.id); previewSkin = s.id; renderShopModal(); }));
        } else {
          btns.appendChild(mkBtn(`${s.price} 🪙`, 'xs gold', () => showConfirmBuy(s)));
        }
        card.append(img, info, btns); body.appendChild(card);
      });
    } else if (activeShopTab === 'fx') {
      const lbl = document.createElement('label'); lbl.className = 'check-row';
      const cb = document.createElement('input'); cb.type = 'checkbox'; cb.checked = S.effectEnabled;
      cb.onchange = () => { S.effectEnabled = cb.checked; };
      lbl.append(cb, document.createTextNode(ru ? 'Отображать ауру на персонаже' : 'Show aura on character'));
      body.appendChild(lbl);
      SC.VIP_EFFECTS.forEach(ef => {
        const card = document.createElement('div'); card.className = 'card card-row'; card.style.borderColor = ef.color;
        const info = document.createElement('div'); info.className = 'grow';
        info.innerHTML = `<div class="card-title" style="color:${ef.color}">${ef['name_' + S.lang]}${ef.vip ? ' (VIP)' : ''}</div><div class="card-desc">${ef['desc_' + S.lang]}</div>`;
        card.append(info,
          mkBtn(ru ? 'Тест' : 'Test', 'xs blue', () => { previewEffect = ef.id; drawPreviewCanvas(); AFX.play('ui_click'); }),
          mkBtn(S.selectedEffect === ef.id ? '✓' : (ru ? 'Выбр.' : 'Use'), 'xs ' + (S.selectedEffect === ef.id ? 'primary' : 'dark'), () => { S.selectedEffect = ef.id; previewEffect = ef.id; S.effectEnabled = ef.id !== 'none'; AFX.play('ui_click'); renderShopModal(); })
        );
        body.appendChild(card);
      });
    } else if (activeShopTab === 'items') {
      const h1 = document.createElement('div'); h1.className = 'card-title'; h1.textContent = ru ? 'Купить за монеты:' : 'Buy with coins:'; body.appendChild(h1);
      VC.SHOP_ITEMS.forEach(it => {
        const row = document.createElement('div'); row.className = 'card card-row';
        const img = document.createElement('img'); img.className = 'sprite-icon sm'; img.src = Spr.itemUrl(it.id);
        const t = document.createElement('div'); t.className = 'grow card-desc'; t.textContent = `${GD.itemName(it.id, S.lang)} x${it.qty}`;
        row.append(img, t, mkBtn(`${it.price} 🪙`, 'xs gold', () => { Eco.buyItem(it.id, it.qty, it.price); renderShopModal(); }));
        body.appendChild(row);
      });
      const h2 = document.createElement('div'); h2.className = 'card-title'; h2.style.color = '#ffe082'; h2.textContent = ru ? 'Продать ресурсы:' : 'Sell resources:'; body.appendChild(h2);
      Object.keys(VC.SELL_PRICES).forEach(id => {
        const cnt = S.itemCount(id); if (cnt <= 0) return;
        const row = document.createElement('div'); row.className = 'card card-row';
        const t = document.createElement('div'); t.className = 'grow card-desc'; t.textContent = `${GD.itemName(id, S.lang)} (x${cnt}) — +${VC.SELL_PRICES[id]} 🪙`;
        row.append(t, mkBtn(ru ? 'Прод.' : 'Sell', 'xs primary', () => { Eco.sellItem(id, 1); renderShopModal(); }));
        body.appendChild(row);
      });
    } else if (activeShopTab === 'offers') {
      VC.SPECIAL_OFFERS.forEach(o => {
        const bought = S.specialOffersBought.includes(o.id);
        const card = document.createElement('div'); card.className = 'card'; card.style.borderColor = '#ffd447';
        card.innerHTML = `<div class="card-title" style="color:#ffd447">${o['name_' + S.lang]}${bought ? ' ✓' : ''}</div><div class="card-desc">${o['desc_' + S.lang]}</div>`;
        const b = mkBtn(bought ? (ru ? 'Куплено' : 'Bought') : `${o.price} 🪙`, 'sm ' + (bought ? 'dark' : 'gold'), () => { if (Eco.buyOffer(o.id)) renderShopModal(); });
        b.disabled = bought; card.appendChild(b); body.appendChild(card);
      });
    }
  }

  function showConfirmBuy(s) {
    const ru = S.lang === 'ru', ft = $('modalFooter');
    ft.classList.remove('hidden'); ft.innerHTML = '';
    const r = document.createElement('div'); r.className = 'row';
    const t = document.createElement('div'); t.className = 'grow card-desc'; t.textContent = `${ru ? 'Купить' : 'Buy'} «${s['name_' + S.lang]}» ${ru ? 'за' : 'for'} ${s.price} 🪙?`;
    r.append(t,
      mkBtn(ru ? 'Да' : 'Yes', 'xs primary', () => { const res = Eco.buySkin(s.id); toast(res['msg_' + S.lang], res.ok ? '#9effb8' : '#ff7675'); previewSkin = S.selectedSkin; renderShopModal(); }),
      mkBtn(ru ? 'Нет' : 'No', 'xs danger', () => ft.classList.add('hidden'))
    );
    ft.appendChild(r);
  }

  function renderVillageModal() {
    const ru = S.lang === 'ru', body = $('modalBody'), tabs = $('modalTabs');
    $('modalTitle').textContent = ru ? 'Деревня и жители' : 'Village & NPCs';
    tabs.classList.remove('hidden'); tabs.innerHTML = '';
    [['overview', ru ? 'Обзор' : 'Info'], ['buildings', ru ? 'Здания' : 'Build'], ['villagers', ru ? 'Жители' : 'Folk'], ['npcs', 'NPC']].forEach(([k, l]) =>
      tabs.appendChild(mkBtn(l, 'xs grow ' + (activeVillageTab === k ? 'active' : 'dark'), () => { AFX.play('ui_click'); activeVillageTab = k; renderVillageModal(); }))
    );
    body.innerHTML = '';

    if (activeVillageTab === 'overview') {
      const s = Eco.villageSummary();
      const card = document.createElement('div'); card.className = 'card'; card.style.borderColor = '#58968a';
      card.innerHTML = `<div class="card-title" style="color:#9eeeff">${ru ? 'Деревня' : 'Village'} «${S.villageName}» (Ур. ${s.level})</div>
        <div class="card-desc">👥 ${ru ? 'Жители' : 'Residents'}: ${s.pop}/${s.housingCap} • 🏠 ${ru ? 'Здания' : 'Buildings'}: ${s.buildings}</div>
        <div class="card-desc">🍎 ${ru ? 'Еда' : 'Food'}: ${S.villageFood} (+${s.foodProd}/-${s.foodNeed}) • 🪵 ${ru ? 'Мат.' : 'Mat'}: ${S.villageMaterials} (+${s.matProd})</div>
        <div class="card-desc">🪙 ${ru ? 'Доход' : 'Income'}: +${s.income} | ${ru ? 'Расходы' : 'Upkeep'}: -${s.upkeep} | ${ru ? 'Итог' : 'Net'}: ${s.netIncome}</div>
        <div class="card-desc">😊 ${ru ? 'Счастье' : 'Happiness'}: ${s.happiness}% • 🛡 ${ru ? 'Защита' : 'Defense'}: ${s.defense}</div>`;
      body.appendChild(card);
      if (S.activeVillageEvent && S.activeVillageEvent.id) {
        const ev = document.createElement('div'); ev.className = 'card'; ev.style.borderColor = '#ffd95c';
        ev.innerHTML = `<div class="card-title" style="color:#ffd95c">${S.activeVillageEvent['name_' + S.lang]}</div><div class="card-desc">${S.activeVillageEvent['desc_' + S.lang]}</div>`;
        body.appendChild(ev);
      }
      body.appendChild(mkBtn(ru ? 'Пригласить жителя (45 🪙)' : 'Invite Villager (45 🪙)', 'sm primary', () => { if (Eco.inviteVillager(false)) { spawnVillageNpcs(); renderVillageModal(); } }));
      body.appendChild(mkBtn(ru ? 'Защитить деревню (вызвать рейд)' : 'Defend Village (Raid)', 'sm danger', () => { closeModal(); spawnVillageRaid(); }));
    } else if (activeVillageTab === 'buildings') {
      let found = 0;
      S.placedBuildings.forEach((b, i) => {
        if (!VC.isVillageBuilding(b.id)) return;
        found++;
        const lv = b.level || 1, def = VC.getBuildingDef(b.id);
        const card = document.createElement('div'); card.className = 'card card-row';
        const img = document.createElement('img'); img.className = 'sprite-icon'; img.src = Spr.buildingUrl(b.id, lv);
        const info = document.createElement('div'); info.className = 'grow';
        info.innerHTML = `<div class="card-title" style="color:#ffe082">${VC.buildingName(b.id, S.lang)} (Ур. ${lv}/3)</div><div class="card-desc">${ru ? 'Раб.' : 'Work'}: ${Eco.workersAt(i)}/${def.max_workers || 0} • +${Math.round((def.income || 0) * VC.levelMult(lv))} 🪙</div>`;
        const up = mkBtn(lv < 3 ? (ru ? 'Улучш.' : 'Upgr.') : 'MAX', 'xs ' + (lv < 3 ? 'primary' : 'dark'), () => { if (Eco.upgradeBuilding(i)) renderVillageModal(); });
        up.disabled = lv >= 3;
        card.append(img, info, up); body.appendChild(card);
      });
      if (!found) { const e = document.createElement('div'); e.className = 'card-desc'; e.textContent = ru ? 'Постройте здания деревни в режиме «Стр».' : 'Place village buildings via Build mode.'; body.appendChild(e); }
    } else if (activeVillageTab === 'villagers') {
      const workBlds = S.placedBuildings.map((b, i) => ({ b, i })).filter(x => (VC.getBuildingDef(x.b.id).max_workers || 0) > 0);
      S.villagers.forEach((v, vi) => {
        const def = VC.getNpcDef(v.npc_id);
        const wpName = (v.workplace_idx >= 0 && S.placedBuildings[v.workplace_idx]) ? VC.buildingName(S.placedBuildings[v.workplace_idx].id, S.lang) : (ru ? 'Отдыхает' : 'Idle');
        const card = document.createElement('div'); card.className = 'card card-row';
        const img = document.createElement('img'); img.className = 'sprite-icon'; img.src = Spr.npcUrl(v.npc_id);
        const info = document.createElement('div'); info.className = 'grow';
        info.innerHTML = `<div class="card-title">${v['name_' + S.lang]} — ${def['title_' + S.lang]}</div><div class="card-desc">${ru ? 'Место' : 'Job'}: ${wpName} • ${v.happiness}%</div>`;
        card.append(img, info, mkBtn(ru ? 'Назн.' : 'Job', 'xs blue', () => {
          if (!workBlds.length) { toast(ru ? 'Сначала постройте рабочее здание!' : 'Build a workplace first!', '#ff9977'); return; }
          const cp = workBlds.findIndex(x => x.i === v.workplace_idx);
          v.workplace_idx = cp >= workBlds.length - 1 ? -1 : workBlds[cp + 1].i;
          spawnVillageNpcs(); AFX.play('ui_click'); renderVillageModal();
        }));
        body.appendChild(card);
      });
    } else if (activeVillageTab === 'npcs') {
      VC.NPCS.forEach(n => {
        const rel = S.npcRelations[n.id] || 10, qs = S.npcQuests[n.id] || { state: 'avail', progress: 0 }, q = n.quest;
        const card = document.createElement('div'); card.className = 'card card-row';
        const img = document.createElement('img'); img.className = 'sprite-icon'; img.src = Spr.npcUrl(n.id);
        const info = document.createElement('div'); info.className = 'grow';
        info.innerHTML = `<div class="card-title" style="color:#ffe082">${n['name_' + S.lang]} (${n['title_' + S.lang]}) ♥${rel}</div><div class="card-desc">${q['desc_' + S.lang]} (${qs.progress}/${q.count}) +${q.reward_coins}🪙</div>`;
        const btns = document.createElement('div'); btns.style.display = 'flex'; btns.style.flexDirection = 'column'; btns.style.gap = '3px';
        btns.appendChild(mkBtn(`Куп. ${n.trade_price}🪙`, 'xs gold', () => { if (Eco.buyItem(n.trade_buy, 1, n.trade_price)) { S.npcRelations[n.id] = Math.min(100, rel + 4); renderVillageModal(); } }));
        if (qs.state === 'avail') btns.appendChild(mkBtn(ru ? 'Взять' : 'Take', 'xs blue', () => { S.npcQuests[n.id] = { state: 'active', progress: 0 }; AFX.play('ui_click'); renderVillageModal(); }));
        else if (qs.state === 'active') {
          const ready = q.goal === 'gather' ? S.itemCount(q.target) >= q.count : qs.progress >= q.count;
          const b = mkBtn(ready ? (ru ? 'Сдать' : 'Claim') : (ru ? 'Идёт' : 'Active'), 'xs ' + (ready ? 'primary' : 'dark'), () => {
            if (q.goal === 'gather') S.removeItem(q.target, q.count);
            S.npcQuests[n.id] = { state: 'done', progress: q.count };
            S.npcRelations[n.id] = Math.min(100, rel + 15);
            Eco.addCoins(q.reward_coins, n['name_' + S.lang]); S.addXp(40); AFX.play('quest_done'); renderVillageModal();
          });
          b.disabled = !ready; btns.appendChild(b);
        } else { const b = mkBtn('✓', 'xs dark', () => {}); b.disabled = true; btns.appendChild(b); }
        card.append(img, info, btns); body.appendChild(card);
      });
    }
  }

  function renderMapModal() {
    $('modalTitle').textContent = S.lang === 'ru' ? 'Карта мира' : 'World Map';
    const body = $('modalBody');
    const c = document.createElement('canvas'); c.width = 288; c.height = 288; c.className = 'map-canvas';
    const g = c.getContext('2d'); g.fillStyle = '#0d1218'; g.fillRect(0, 0, 288, 288);
    const cell = 288 / world.w;
    const cols = ['#266080', '#266080', '#467542', '#6f9946', '#997752', '#46543a', '#737882', '#dce8f2', '#735b4e', '#8998a3', '#997752', '#3b4454', '#1d232c', '#c9b37c'];
    for (let y = 0; y < world.h; y++) for (let x = 0; x < world.w; x++) {
      if (!world.isExplored(x, y)) continue;
      g.fillStyle = cols[world.getTile(x, y)] || '#467542';
      g.fillRect(x * cell, y * cell, cell + 0.5, cell + 0.5);
    }
    world.landmarks.forEach(lm => {
      g.fillStyle = lm.color; g.beginPath(); g.arc(lm.tx * cell, lm.ty * cell, 4, 0, Math.PI * 2); g.fill();
    });
    if (S.hasDeathMarker && !S.inDungeonId) {
      g.strokeStyle = '#ff4757'; g.lineWidth = 2;
      const dx = (S.deathMarkerPos.x / TS) * cell, dy = (S.deathMarkerPos.y / TS) * cell;
      g.beginPath(); g.moveTo(dx - 4, dy - 4); g.lineTo(dx + 4, dy + 4); g.moveTo(dx + 4, dy - 4); g.lineTo(dx - 4, dy + 4); g.stroke();
    }
    g.fillStyle = '#fff'; g.beginPath(); g.arc((S.playerPos.x / TS) * cell, (S.playerPos.y / TS) * cell, 3.8, 0, Math.PI * 2); g.fill();
    body.appendChild(c);
    world.landmarks.forEach(lm => {
      const l = document.createElement('div'); l.className = 'card-desc'; l.style.color = lm.color;
      l.textContent = '● ' + lm['name_' + S.lang]; body.appendChild(l);
    });
  }

  function renderSkillsModal() {
    const ru = S.lang === 'ru', body = $('modalBody');
    $('modalTitle').textContent = `${ru ? 'Навыки и задания' : 'Skills & Quests'} (${S.skillPoints})`;
    const lv = document.createElement('div'); lv.className = 'card-title'; lv.style.color = '#ffe082';
    lv.textContent = `Lv.${S.stats.level} • XP ${S.stats.xp}/${S.stats.xp_next} • ${ru ? 'Врагов' : 'Kills'}: ${S.enemiesKilled} • ${ru ? 'Боссов' : 'Bosses'}: ${S.defeatedBosses.length}/3`;
    body.appendChild(lv);
    Object.keys(S.skills).forEach(sk => { const l = document.createElement('div'); l.className = 'card-desc'; l.textContent = `• ${S.t('skill_' + sk)}: ${S.skills[sk]}/10`; body.appendChild(l); });
    const ph = document.createElement('div'); ph.className = 'card-title'; ph.style.color = '#9eeeff'; ph.textContent = ru ? 'Таланты:' : 'Talents:'; body.appendChild(ph);
    GD.PERKS.forEach(p => {
      const owned = S.unlockedPerks.includes(p.id), can = !owned && S.skillPoints >= p.cost;
      const card = document.createElement('div'); card.className = 'card card-row';
      const info = document.createElement('div'); info.className = 'grow';
      info.innerHTML = `<div class="card-title" style="color:${owned ? '#7dffaa' : '#fff'}">${p['name_' + S.lang]}${owned ? ' ✓' : ` (${p.cost})`}</div><div class="card-desc">${p['desc_' + S.lang]}</div>`;
      const b = mkBtn(owned ? '✓' : '+', 'xs ' + (can ? 'primary' : 'dark'), () => { S.skillPoints -= p.cost; S.unlockedPerks.push(p.id); AFX.play('level_up'); openModal('skills'); });
      b.disabled = !can; card.append(info, b); body.appendChild(card);
    });
    const qh = document.createElement('div'); qh.className = 'card-title'; qh.style.color = '#ffe082'; qh.textContent = S.t('quests'); body.appendChild(qh);
    for (const qid in S.quests) {
      const qs = S.quests[qid], qd = GD.QUESTS[qid], done = qs.state === 'done';
      const card = document.createElement('div'); card.className = 'card'; card.style.borderColor = done ? '#4bc47a' : '#4a6b82';
      card.innerHTML = `<div class="card-title" style="color:${done ? '#80ffae' : '#ffe082'}">${done ? '✓' : '★'} ${GD.questTitle(qid, S.lang)} (${qs.progress}/${qd.count})</div><div class="card-desc">${GD.questDesc(qid, S.lang)}</div>`;
      body.appendChild(card);
    }
  }

  function renderPauseModal() {
    $('modalTitle').textContent = S.t('pause');
    const body = $('modalBody');
    body.appendChild(mkBtn(S.t('resume'), 'primary', closeModal));
    body.appendChild(mkBtn(S.t('save'), 'blue', () => { world.saveExplored(S); if (S.save(S.activeSlot)) toast(S.t('saved_ok'), '#7dffaa'); }));
    body.appendChild(mkBtn(S.t('settings'), '', () => openModal('settings')));
    body.appendChild(mkBtn(S.t('main_menu'), 'danger', () => { world.saveExplored(S); S.save(S.activeSlot); showMainMenu(); }));
  }

  function renderGameSettingsModal() {
    $('modalTitle').textContent = S.t('settings');
    const body = $('modalBody');
    const mkSlider = (k, lbl, min, max) => {
      const r = document.createElement('div'); r.className = 'slider-row';
      const t = document.createElement('span'); t.textContent = `${lbl}: ${Number(S.settings[k]).toFixed(2)}`;
      const sl = document.createElement('input'); sl.type = 'range'; sl.min = min; sl.max = max; sl.step = 0.05; sl.value = S.settings[k];
      sl.oninput = () => { S.settings[k] = Number(sl.value); t.textContent = `${lbl}: ${S.settings[k].toFixed(2)}`; applyJoystickStyle(); S.saveSettings(); };
      r.append(t, sl); return r;
    };
    body.appendChild(mkSlider('vol_music', S.t('vol_music'), 0, 1));
    body.appendChild(mkSlider('vol_sfx', S.t('vol_sfx'), 0, 1));
    body.appendChild(mkSlider('joystick_scale', S.t('joy_size'), 0.65, 1.35));
    body.appendChild(mkSlider('joystick_opacity', S.t('joy_alpha'), 0.3, 1));
    [['muted', S.t('muted')], ['auto_pickup', S.t('auto_pickup')], ['low_perf', S.t('low_perf')]].forEach(([k, l]) => {
      const r = document.createElement('label'); r.className = 'check-row';
      const cb = document.createElement('input'); cb.type = 'checkbox'; cb.checked = !!S.settings[k];
      cb.onchange = () => { S.settings[k] = cb.checked; S.saveSettings(); };
      r.append(cb, document.createTextNode(l)); body.appendChild(r);
    });
    body.appendChild(mkBtn(`${S.t('language')}: ${S.lang.toUpperCase()}`, 'blue', () => { S.lang = S.lang === 'ru' ? 'en' : 'ru'; S.saveSettings(); buildNavRow(); openModal('settings'); }));
  }

  function renderLoreModal(nid) {
    const n = GD.LORE_NOTES.find(x => x.id === nid) || GD.LORE_NOTES[0];
    $('modalTitle').textContent = n['title_' + S.lang];
    const p = document.createElement('div'); p.style.fontSize = '13px'; p.style.lineHeight = '1.45'; p.textContent = n['text_' + S.lang];
    $('modalBody').append(p, mkBtn(S.t('close'), 'primary', closeModal));
  }
  function renderSurvivorModal() {
    const ru = S.lang === 'ru';
    $('modalTitle').textContent = ru ? 'Выживший путник' : 'Survivor Traveler';
    const p = document.createElement('div'); p.className = 'card-desc'; p.style.fontSize = '12px';
    p.textContent = ru ? '«Ты тоже очнулся у арки? Держись костра ночью. На севере, юге и западе скрыты три святилища — победи их Стражей, чтобы пробудить Эхо!»' : '"You woke by the arch too? Stay near fire at night. Three shrines hide north, south and west!"';
    $('modalBody').append(p,
      mkBtn(ru ? 'Обмен: 3 ягоды → 2 чист. воды' : 'Trade: 3 berries → 2 water', 'primary', () => { if (S.removeItem('berries', 3)) { S.addItem('clean_water', 2); AFX.play('craft'); toast(ru ? 'Обмен завершён!' : 'Done!', '#80ffae'); } else toast(ru ? 'Не хватает ягод' : 'Need 3 berries', '#ff8866'); }),
      mkBtn(ru ? 'Открыть деревню и NPC' : 'Open Village & NPCs', 'blue', () => openModal('village')),
      mkBtn(S.t('close'), 'dark', closeModal)
    );
  }
  function renderVillageNpcModal(nid) {
    const ru = S.lang === 'ru', d = VC.getNpcDef(nid), rel = S.npcRelations[nid] || 10;
    $('modalTitle').textContent = `${d['name_' + S.lang]} — ${d['title_' + S.lang]} (♥${rel})`;
    const r = document.createElement('div'); r.className = 'card-row';
    const img = document.createElement('img'); img.className = 'sprite-icon'; img.src = Spr.npcUrl(nid);
    const t = document.createElement('div'); t.className = 'grow card-desc'; t.textContent = ru ? '«Рад видеть! Деревня растёт. У меня есть товар и поручение.»' : '"Good to see you! I have goods and a task for you."';
    r.append(img, t);
    $('modalBody').append(r,
      mkBtn(`${ru ? 'Купить' : 'Buy'} ${GD.itemName(d.trade_buy, S.lang)} (${d.trade_price} 🪙)`, 'gold', () => { if (Eco.buyItem(d.trade_buy, 1, d.trade_price)) { S.npcRelations[nid] = Math.min(100, rel + 5); openModal('vnpc', nid); } }),
      mkBtn(ru ? 'Все жители и задания' : 'All NPCs & Quests', 'blue', () => openModal('npcs')),
      mkBtn(S.t('close'), 'dark', closeModal)
    );
  }
  function renderDeathModal(cause) {
    const ru = S.lang === 'ru';
    $('modalTitle').textContent = S.t('you_died');
    const p = document.createElement('div'); p.style.fontSize = '13px';
    p.textContent = ru ? `Причина: ${cause}. Экипировка сохранена. Вы возродитесь в безопасной точке.` : `Cause: ${cause}. Gear is safe. Respawn at your safe point.`;
    $('modalBody').append(p, mkBtn(S.t('respawn'), 'primary', () => {
      isDead = false;
      if (S.inDungeonId) { S.inDungeonId = ''; activeBoss = null; enemies = []; world.generateOverworld(S.worldSeed, S); spawnVillageNpcs(); }
      S.playerPos = { x: S.spawnPos.x, y: S.spawnPos.y };
      S.stats.hp = S.stats.max_hp * 0.8; S.stats.stamina = S.stats.max_stamina;
      S.stats.hunger = Math.max(55, S.stats.hunger); S.stats.thirst = Math.max(55, S.stats.thirst);
      S.stats.temp = 36.6; S.stats.poison = 0; S.stats.bleed = 0;
      activeModal = ''; paused = false; $('modalOverlay').classList.add('hidden');
      world.saveExplored(S); S.save(S.activeSlot);
    }));
  }

  // === MULTI-TOUCH CONTROLS (iPhone Safari!) ===
  const joyArea = $('joystickArea'), joyKnob = $('joystickKnob');
  let joyTouchId = null;
  function updateJoy(clientX, clientY) {
    const rect = joyArea.getBoundingClientRect();
    const cx = rect.left + rect.width / 2, cy = rect.top + rect.height / 2;
    const maxR = 40;
    let dx = clientX - cx, dy = clientY - cy, d = Math.hypot(dx, dy);
    if (d > maxR) { dx = (dx / d) * maxR; dy = (dy / d) * maxR; }
    joyKnob.style.transform = `translate(${dx}px, ${dy}px)`;
    joyVec.x = d > 6 ? dx / maxR : 0;
    joyVec.y = d > 6 ? dy / maxR : 0;
  }
  function resetJoy() { joyTouchId = null; joyVec.x = 0; joyVec.y = 0; joyKnob.style.transform = 'translate(0,0)'; }
  joyArea.addEventListener('touchstart', e => {
    e.preventDefault(); AFX.unlock();
    if (joyTouchId === null) { const t = e.changedTouches[0]; joyTouchId = t.identifier; updateJoy(t.clientX, t.clientY); }
  }, { passive: false });
  joyArea.addEventListener('touchmove', e => {
    e.preventDefault();
    for (const t of e.changedTouches) if (t.identifier === joyTouchId) updateJoy(t.clientX, t.clientY);
  }, { passive: false });
  joyArea.addEventListener('touchend', e => { for (const t of e.changedTouches) if (t.identifier === joyTouchId) resetJoy(); });
  joyArea.addEventListener('touchcancel', resetJoy);

  // Mouse fallback for joystick
  let mouseJoy = false;
  joyArea.addEventListener('mousedown', e => { mouseJoy = true; updateJoy(e.clientX, e.clientY); });
  window.addEventListener('mousemove', e => { if (mouseJoy) updateJoy(e.clientX, e.clientY); });
  window.addEventListener('mouseup', () => { if (mouseJoy) { mouseJoy = false; resetJoy(); } });

  function bindAct(id, fn) {
    const el = $(id);
    el.addEventListener('touchstart', e => { e.preventDefault(); AFX.unlock(); fn(); }, { passive: false });
    el.addEventListener('mousedown', e => { e.preventDefault(); AFX.unlock(); fn(); });
  }
  bindAct('atkBtn', () => buildMode ? tryPlaceBuilding() : performAttack(false));
  bindAct('actBtn', () => buildMode ? tryDismantle() : performContext());
  bindAct('dodgeBtn', () => buildMode ? toggleBuildMode() : performDodge());
  bindAct('heavyBtn', () => { if (buildMode) { buildRot = (buildRot + 1) % 4; toast(`Поворот ${buildRot * 90}°`, '#ffe885'); } else performAttack(true); });

  window.addEventListener('keydown', e => {
    kbKeys[e.code] = true;
    if (!running || paused) return;
    if (e.code === 'Space') performAttack(false);
    if (e.code === 'KeyE') performContext();
    if (e.code === 'ShiftLeft') performDodge();
  });
  window.addEventListener('keyup', e => { kbKeys[e.code] = false; });

  function loop(ts) {
    const dt = Math.min(0.05, Math.max(0.001, (ts - lastTs) / 1000 || 0.016));
    lastTs = ts;
    update(dt);
    render();
    requestAnimationFrame(loop);
  }

  S.loadSettings();
  showMainMenu();
  requestAnimationFrame(loop);
})();
