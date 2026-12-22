/* Echoes of the Forgotten World — State, Save/Load (with backup & migration) & Economy */
(function (root) {
  'use strict';

  const GD = root.GameData;
  const SC = root.SkinCatalog;
  const VC = root.VillageCatalog;
  const SAVE_PREFIX = 'echoes_fw_slot_';
  const SETTINGS_KEY = 'echoes_fw_settings';

  const listeners = [];
  function emit(ev, payload) { listeners.forEach(fn => fn(ev, payload)); }

  const State = {
    on(fn) { listeners.push(fn); },
    activeSlot: 0,
    hasActive: false,
    lang: 'ru',
    settings: {
      muted: false, vol_music: 0.4, vol_sfx: 0.72,
      joystick_scale: 1.0, joystick_opacity: 0.78,
      auto_pickup: true, low_perf: false, lang: 'ru'
    },
    worldSeed: 12345,
    difficulty: 1,
    dayCount: 1,
    timeOfDay: 0.28,
    weather: 0,
    weatherTimer: 65,
    playerPos: { x: 1164, y: 1164 },
    spawnPos: { x: 1164, y: 1164 },
    hasDeathMarker: false,
    deathMarkerPos: { x: 0, y: 0 },
    deathLoot: [],
    stats: {},
    inventory: [],
    equipment: { weapon: '', tool: '', armor: '' },
    hotbar: ['berries', 'clean_water', ''],
    bagBonusSlots: 0,
    bagBonusWeight: 0,
    skills: { survival: 0, gathering: 0, building: 0, melee: 0, ranged: 0, alchemy: 0 },
    skillPoints: 0,
    unlockedPerks: [],
    quests: {},
    collectedNotes: [],
    defeatedBosses: [],
    inDungeonId: '',
    overworldReturnPos: { x: 1164, y: 1164 },
    playTimeSec: 0,
    enemiesKilled: 0,
    itemsCrafted: 0,
    structuresBuilt: 0,
    harvestedNodes: {},
    placedBuildings: [],
    groundDrops: [],
    exploredB64: '',

    // v2 Economy, Skins, VIP FX, Village & NPCs
    coins: 150,
    ownedSkins: ['traveler'],
    selectedSkin: 'traveler',
    selectedEffect: 'none',
    effectEnabled: true,
    specialOffersBought: [],
    villageName: 'Рассвет',
    villageFood: 25,
    villageMaterials: 18,
    villageHappiness: 75,
    lastIncomeDay: 1,
    villagers: [],
    npcRelations: {},
    npcQuests: {},
    activeVillageEvent: {},
    villageRaidPending: false,

    t(key) { return GD.t(key, this.lang); },
    toast(msg, color) { emit('toast', { msg, color: color || '#fff2b2' }); },

    loadSettings() {
      try {
        const raw = localStorage.getItem(SETTINGS_KEY);
        if (raw) Object.assign(this.settings, JSON.parse(raw));
        this.lang = this.settings.lang || 'ru';
      } catch (e) {}
    },
    saveSettings() {
      this.settings.lang = this.lang;
      try { localStorage.setItem(SETTINGS_KEY, JSON.stringify(this.settings)); } catch (e) {}
    },

    newGame(slot, diff, seed) {
      this.activeSlot = slot;
      this.difficulty = diff;
      this.worldSeed = seed || (Math.floor(Date.now() / 1000) % 999999) + 137;
      this.dayCount = 1;
      this.timeOfDay = 0.28;
      this.weather = GD.WEATHER.CLEAR;
      this.weatherTimer = 75;
      this.playTimeSec = 0;
      this.enemiesKilled = 0;
      this.itemsCrafted = 0;
      this.structuresBuilt = 0;
      this.inDungeonId = '';
      const c = Math.floor(GD.WORLD_W / 2) * GD.TILE_SIZE + 12;
      this.playerPos = { x: c, y: c };
      this.spawnPos = { x: c, y: c };
      this.overworldReturnPos = { x: c, y: c };
      this.hasDeathMarker = false;
      this.deathLoot = [];
      this.stats = {
        hp: 100, max_hp: 100, stamina: 100, max_stamina: 100,
        hunger: 100, thirst: 100, temp: 36.6, fatigue: 0,
        poison: 0, bleed: 0, level: 1, xp: 0, xp_next: 100
      };
      this.inventory = [];
      this.equipment = { weapon: '', tool: '', armor: '' };
      this.hotbar = ['berries', 'clean_water', ''];
      this.bagBonusSlots = 0;
      this.bagBonusWeight = 0;
      this.addItem('berries', 4);
      this.addItem('clean_water', 2);
      this.addItem('stick', 2);
      this.addItem('torch', 1);

      this.skills = { survival: 0, gathering: 0, building: 0, melee: 0, ranged: 0, alchemy: 0 };
      this.skillPoints = 0;
      this.unlockedPerks = [];
      this.quests = {};
      for (const qid in GD.QUESTS) {
        if (GD.QUESTS[qid].start_active) this.quests[qid] = { state: 'active', progress: 0 };
      }
      this.collectedNotes = [];
      this.defeatedBosses = [];
      this.harvestedNodes = {};
      this.placedBuildings = [];
      this.groundDrops = [];
      this.exploredB64 = '';

      this.coins = 150;
      this.ownedSkins = ['traveler'];
      this.selectedSkin = 'traveler';
      this.selectedEffect = 'none';
      this.effectEnabled = true;
      this.specialOffersBought = [];
      this.villageName = this.lang === 'ru' ? 'Рассвет' : 'Dawnrest';
      this.villageFood = 25;
      this.villageMaterials = 18;
      this.villageHappiness = 75;
      this.lastIncomeDay = 1;
      this.villagers = [
        { npc_id: 'merchant', name_ru: 'Борис', name_en: 'Boris', role: 'merchant', skill: 1, happiness: 82, workplace_idx: -1 },
        { npc_id: 'guard', name_ru: 'Сокол', name_en: 'Falcon', role: 'guard', skill: 1, happiness: 80, workplace_idx: -1 }
      ];
      this.npcRelations = {};
      this.npcQuests = {};
      VC.NPCS.forEach(n => {
        this.npcRelations[n.id] = 10;
        this.npcQuests[n.id] = { state: 'avail', progress: 0 };
      });
      this.activeVillageEvent = {};
      this.villageRaidPending = false;
      this.hasActive = true;
      this.save(slot);
    },

    maxSlots() { return GD.BASE_INVENTORY_SLOTS + this.bagBonusSlots + (this.unlockedPerks.includes('pack_mule') ? 4 : 0); },
    maxWeight() { return GD.BASE_MAX_WEIGHT + this.bagBonusWeight + (this.unlockedPerks.includes('pack_mule') ? 12 : 0); },
    invWeight() {
      return this.inventory.reduce((s, e) => s + ((GD.ITEMS[e.id] && GD.ITEMS[e.id].weight) || 0.1) * e.qty, 0);
    },
    itemCount(id) {
      return this.inventory.reduce((s, e) => s + (e.id === id ? e.qty : 0), 0);
    },
    hasItems(req) {
      for (const k in req) { if (this.itemCount(k) < req[k]) return false; }
      return true;
    },
    addItem(id, qty, dur) {
      if (qty <= 0 || !GD.ITEMS[id]) return qty;
      const def = GD.ITEMS[id];
      const maxStack = def.stack || 1;
      const actualDur = dur >= 0 ? dur : (def.durability || 0);
      let rem = qty;
      if (maxStack > 1) {
        for (const e of this.inventory) {
          if (e.id === id && e.qty < maxStack) {
            const put = Math.min(maxStack - e.qty, rem);
            e.qty += put; rem -= put;
            if (rem <= 0) { emit('inv'); return 0; }
          }
        }
      }
      const ms = this.maxSlots();
      while (rem > 0 && this.inventory.length < ms) {
        const put = Math.min(maxStack, rem);
        this.inventory.push({ id, qty: put, dur: actualDur });
        rem -= put;
      }
      emit('inv');
      return rem;
    },
    removeItem(id, qty) {
      if (this.itemCount(id) < qty) return false;
      let need = qty;
      for (let i = this.inventory.length - 1; i >= 0; i--) {
        const e = this.inventory[i];
        if (e.id === id) {
          const take = Math.min(need, e.qty);
          e.qty -= take; need -= take;
          if (e.qty <= 0) this.inventory.splice(i, 1);
          if (need <= 0) break;
        }
      }
      emit('inv');
      return true;
    },
    consumeDict(req) {
      if (!this.hasItems(req)) return false;
      for (const k in req) this.removeItem(k, req[k]);
      return true;
    },
    damageTool(slot, amt) {
      const id = this.equipment[slot];
      if (!id) return true;
      const def = GD.ITEMS[id];
      if (!def || !def.durability) return true;
      for (let i = 0; i < this.inventory.length; i++) {
        if (this.inventory[i].id === id) {
          this.inventory[i].dur -= (amt || 1);
          if (this.inventory[i].dur <= 0) {
            this.inventory.splice(i, 1);
            this.equipment[slot] = '';
            this.toast((this.lang === 'ru' ? 'Сломалось: ' : 'Broken: ') + GD.itemName(id, this.lang), '#ff7870');
            emit('inv'); return false;
          }
          emit('inv'); return true;
        }
      }
      this.equipment[slot] = '';
      return false;
    },
    sortInv() {
      this.inventory.sort((a, b) => {
        const ca = (GD.ITEMS[a.id] && GD.ITEMS[a.id].cat) || 99;
        const cb = (GD.ITEMS[b.id] && GD.ITEMS[b.id].cat) || 99;
        return ca !== cb ? ca - cb : a.id.localeCompare(b.id);
      });
      emit('inv');
    },
    addXp(amt) {
      if (amt <= 0) return;
      this.stats.xp += amt;
      let lvled = false;
      while (this.stats.xp >= this.stats.xp_next) {
        this.stats.xp -= this.stats.xp_next;
        this.stats.level++;
        this.skillPoints++;
        this.stats.xp_next = Math.floor(this.stats.xp_next * 1.32) + 25;
        this.stats.max_hp += 8; this.stats.hp = this.stats.max_hp;
        this.stats.max_stamina += 4; this.stats.stamina = this.stats.max_stamina;
        lvled = true;
      }
      if (lvled) {
        root.AudioFX.play('level_up');
        this.toast((this.lang === 'ru' ? 'Новый уровень: ' : 'Level Up: ') + this.stats.level + '!', '#ffe85c');
      }
    },
    addSkillXp(sk, pts) {
      if (this.skills[sk] == null || this.skills[sk] >= 10) return;
      const k = 'sx_' + sk;
      this.stats[k] = (this.stats[k] || 0) + (pts || 1);
      const req = 5 + this.skills[sk] * 4;
      if (this.stats[k] >= req) {
        this.stats[k] -= req;
        this.skills[sk]++;
        this.toast(this.t('skill_' + sk) + ' ур.' + this.skills[sk], '#8cf2ff');
      }
    },
    advanceQuest(goal, target, amt) {
      for (const qid in this.quests) {
        const qs = this.quests[qid];
        if (qs.state !== 'active') continue;
        const d = GD.QUESTS[qid];
        if (!d || d.goal_type !== goal) continue;
        if (d.target !== '*' && d.target !== target) continue;
        qs.progress = Math.min(d.count, (qs.progress || 0) + (amt || 1));
        if (qs.progress >= d.count) this.completeQuest(qid);
      }
    },
    completeQuest(qid) {
      const qs = this.quests[qid];
      if (!qs || qs.state === 'done') return;
      const d = GD.QUESTS[qid];
      qs.state = 'done'; qs.progress = d.count;
      this.addXp(d.xp || 40);
      Economy.addCoins(Math.max(15, Math.floor((d.xp || 40) * 0.7)), this.lang === 'ru' ? 'Задание' : 'Quest');
      const rew = d.reward_items || {};
      for (const k in rew) {
        const left = this.addItem(k, rew[k]);
        if (left > 0) this.groundDrops.push({ id: k, qty: left, dur: -1, x: this.playerPos.x, y: this.playerPos.y });
      }
      (d.unlocks || []).forEach(uq => { if (!this.quests[uq]) this.quests[uq] = { state: 'active', progress: 0 }; });
      root.AudioFX.play('quest_done');
      this.toast((this.lang === 'ru' ? 'Задание готово: ' : 'Quest Done: ') + GD.questTitle(qid, this.lang), '#8cffb0');
    },

    slotSummary(slot) {
      try {
        const raw = localStorage.getItem(SAVE_PREFIX + slot) || localStorage.getItem(SAVE_PREFIX + slot + '_bak');
        if (!raw) return null;
        const d = JSON.parse(raw);
        return { slot, day: d.dayCount || 1, level: (d.stats && d.stats.level) || 1, coins: d.coins || 0 };
      } catch (e) { return null; }
    },
    save(slot) {
      if (!this.hasActive) return false;
      const s = slot >= 0 ? slot : this.activeSlot;
      this.activeSlot = s;
      const payload = {
        version: GD.SAVE_VERSION, savedAt: new Date().toISOString(),
        worldSeed: this.worldSeed, difficulty: this.difficulty, dayCount: this.dayCount,
        timeOfDay: this.timeOfDay, weather: this.weather, weatherTimer: this.weatherTimer,
        playerPos: this.playerPos, spawnPos: this.spawnPos, overworldReturnPos: this.overworldReturnPos,
        hasDeathMarker: this.hasDeathMarker, deathMarkerPos: this.deathMarkerPos, deathLoot: this.deathLoot,
        stats: this.stats, inventory: this.inventory, equipment: this.equipment, hotbar: this.hotbar,
        bagBonusSlots: this.bagBonusSlots, bagBonusWeight: this.bagBonusWeight,
        skills: this.skills, skillPoints: this.skillPoints, unlockedPerks: this.unlockedPerks,
        quests: this.quests, collectedNotes: this.collectedNotes, defeatedBosses: this.defeatedBosses,
        inDungeonId: this.inDungeonId, playTimeSec: this.playTimeSec,
        enemiesKilled: this.enemiesKilled, itemsCrafted: this.itemsCrafted, structuresBuilt: this.structuresBuilt,
        harvestedNodes: this.harvestedNodes, placedBuildings: this.placedBuildings,
        groundDrops: this.groundDrops, exploredB64: this.exploredB64,
        coins: this.coins, ownedSkins: this.ownedSkins, selectedSkin: this.selectedSkin,
        selectedEffect: this.selectedEffect, effectEnabled: this.effectEnabled,
        specialOffersBought: this.specialOffersBought,
        villageName: this.villageName, villageFood: this.villageFood, villageMaterials: this.villageMaterials,
        villageHappiness: this.villageHappiness, lastIncomeDay: this.lastIncomeDay,
        villagers: this.villagers, npcRelations: this.npcRelations, npcQuests: this.npcQuests,
        activeVillageEvent: this.activeVillageEvent, villageRaidPending: this.villageRaidPending
      };
      try {
        const key = SAVE_PREFIX + s;
        const prev = localStorage.getItem(key);
        if (prev) localStorage.setItem(key + '_bak', prev);
        localStorage.setItem(key, JSON.stringify(payload));
        return true;
      } catch (e) { return false; }
    },
    load(slot) {
      let d = null;
      try { d = JSON.parse(localStorage.getItem(SAVE_PREFIX + slot) || 'null'); } catch (e) {}
      if (!d) { try { d = JSON.parse(localStorage.getItem(SAVE_PREFIX + slot + '_bak') || 'null'); } catch (e) {} }
      if (!d || (d.version || 0) > GD.SAVE_VERSION) return false;
      this.activeSlot = slot;
      this.worldSeed = d.worldSeed || 12345;
      this.difficulty = d.difficulty != null ? d.difficulty : 1;
      this.dayCount = d.dayCount || 1;
      this.timeOfDay = d.timeOfDay != null ? d.timeOfDay : 0.28;
      this.weather = d.weather || 0;
      this.weatherTimer = d.weatherTimer || 60;
      this.playerPos = d.playerPos || { x: 1164, y: 1164 };
      this.spawnPos = d.spawnPos || { x: 1164, y: 1164 };
      this.overworldReturnPos = d.overworldReturnPos || { x: 1164, y: 1164 };
      this.hasDeathMarker = !!d.hasDeathMarker;
      this.deathMarkerPos = d.deathMarkerPos || { x: 0, y: 0 };
      this.deathLoot = d.deathLoot || [];
      this.stats = d.stats || { hp: 100, max_hp: 100, stamina: 100, max_stamina: 100, hunger: 100, thirst: 100, temp: 36.6, fatigue: 0, poison: 0, bleed: 0, level: 1, xp: 0, xp_next: 100 };
      this.inventory = d.inventory || [];
      this.equipment = d.equipment || { weapon: '', tool: '', armor: '' };
      this.hotbar = d.hotbar || ['', '', ''];
      this.bagBonusSlots = d.bagBonusSlots || 0;
      this.bagBonusWeight = d.bagBonusWeight || 0;
      this.skills = d.skills || { survival: 0, gathering: 0, building: 0, melee: 0, ranged: 0, alchemy: 0 };
      this.skillPoints = d.skillPoints || 0;
      this.unlockedPerks = d.unlockedPerks || [];
      this.quests = d.quests || {};
      this.collectedNotes = d.collectedNotes || [];
      this.defeatedBosses = d.defeatedBosses || [];
      this.inDungeonId = d.inDungeonId || '';
      this.playTimeSec = d.playTimeSec || 0;
      this.enemiesKilled = d.enemiesKilled || 0;
      this.itemsCrafted = d.itemsCrafted || 0;
      this.structuresBuilt = d.structuresBuilt || 0;
      this.harvestedNodes = d.harvestedNodes || {};
      this.placedBuildings = (d.placedBuildings || []).map(b => Object.assign({ level: 1 }, b));
      this.groundDrops = d.groundDrops || [];
      this.exploredB64 = d.exploredB64 || '';

      this.coins = Math.max(0, Math.min(GD.MAX_COINS, d.coins != null ? d.coins : 150));
      this.ownedSkins = Array.isArray(d.ownedSkins) ? d.ownedSkins : ['traveler'];
      if (!this.ownedSkins.includes('traveler')) this.ownedSkins.push('traveler');
      this.selectedSkin = d.selectedSkin || 'traveler';
      this.selectedEffect = d.selectedEffect || 'none';
      this.effectEnabled = d.effectEnabled !== false;
      this.specialOffersBought = d.specialOffersBought || [];
      this.villageName = d.villageName || (this.lang === 'ru' ? 'Рассвет' : 'Dawnrest');
      this.villageFood = Math.max(0, d.villageFood != null ? d.villageFood : 25);
      this.villageMaterials = Math.max(0, d.villageMaterials != null ? d.villageMaterials : 18);
      this.villageHappiness = Math.max(10, Math.min(100, d.villageHappiness != null ? d.villageHappiness : 75));
      this.lastIncomeDay = d.lastIncomeDay != null ? d.lastIncomeDay : this.dayCount;
      this.villagers = (d.villagers && d.villagers.length) ? d.villagers : [
        { npc_id: 'merchant', name_ru: 'Борис', name_en: 'Boris', role: 'merchant', skill: 1, happiness: 82, workplace_idx: -1 },
        { npc_id: 'guard', name_ru: 'Сокол', name_en: 'Falcon', role: 'guard', skill: 1, happiness: 80, workplace_idx: -1 }
      ];
      this.npcRelations = d.npcRelations || {};
      this.npcQuests = d.npcQuests || {};
      VC.NPCS.forEach(n => {
        if (this.npcRelations[n.id] == null) this.npcRelations[n.id] = 10;
        if (!this.npcQuests[n.id]) this.npcQuests[n.id] = { state: 'avail', progress: 0 };
      });
      this.activeVillageEvent = d.activeVillageEvent || {};
      this.villageRaidPending = !!d.villageRaidPending;
      this.hasActive = true;
      return true;
    }
  };

  const Economy = {
    addCoins(amt, reason) {
      if (amt <= 0) return State.coins;
      const add = Math.min(amt, GD.MAX_COINS - State.coins);
      State.coins = Math.max(0, Math.min(GD.MAX_COINS, State.coins + add));
      if (reason) State.toast('+' + add + ' 🪙 (' + reason + ')', '#ffd95c');
      emit('coins');
      return State.coins;
    },
    spendCoins(amt) {
      if (amt < 0 || State.coins < amt) return false;
      State.coins = Math.max(0, State.coins - amt);
      emit('coins');
      return true;
    },
    buySkin(id) {
      const s = SC.getSkin(id);
      if (s.vip) return root.BillingService.requestVipPurchase(id);
      if (State.ownedSkins.includes(id)) {
        State.selectedSkin = id;
        return { ok: true, msg_ru: 'Скин надет', msg_en: 'Skin equipped' };
      }
      if (!this.spendCoins(s.price || 0)) return { ok: false, msg_ru: 'Недостаточно монет', msg_en: 'Not enough coins' };
      State.ownedSkins.push(id);
      State.selectedSkin = id;
      root.AudioFX.play('craft');
      return { ok: true, msg_ru: 'Куплено и надето!', msg_en: 'Purchased & equipped!' };
    },
    buyItem(id, qty, price) {
      if (!this.spendCoins(price)) {
        State.toast(State.lang === 'ru' ? 'Недостаточно монет' : 'Not enough coins', '#ff7675');
        return false;
      }
      const left = State.addItem(id, qty);
      if (left > 0) State.groundDrops.push({ id, qty: left, dur: -1, x: State.playerPos.x, y: State.playerPos.y });
      root.AudioFX.play('pickup');
      State.toast('+' + qty + ' ' + GD.itemName(id, State.lang), '#9effb8');
      return true;
    },
    buyOffer(id) {
      if (State.specialOffersBought.includes(id)) return false;
      const o = VC.SPECIAL_OFFERS.find(x => x.id === id);
      if (!o || !this.spendCoins(o.price)) {
        State.toast(State.lang === 'ru' ? 'Недостаточно монет' : 'Not enough coins', '#ff7675');
        return false;
      }
      State.specialOffersBought.push(id);
      for (const k in o.items) {
        const left = State.addItem(k, o.items[k]);
        if (left > 0) State.groundDrops.push({ id: k, qty: left, dur: -1, x: State.playerPos.x, y: State.playerPos.y });
      }
      root.AudioFX.play('quest_done');
      State.toast(o['name_' + State.lang], '#ffe885');
      return true;
    },
    sellItem(id, qty) {
      const unit = VC.SELL_PRICES[id] || 0;
      if (unit <= 0 || !State.removeItem(id, qty || 1)) return 0;
      const earned = unit * (qty || 1);
      this.addCoins(earned, GD.itemName(id, State.lang));
      root.AudioFX.play('pickup');
      return earned;
    },
    workersAt(bldIdx) {
      return State.villagers.filter(v => v.workplace_idx === bldIdx).length;
    },
    villageSummary() {
      let buildings = 0, housingCap = 2, rawInc = 0, upkeep = 0, defense = 0, foodProd = 0, matProd = 0, happyBonus = 0;
      State.placedBuildings.forEach((b, i) => {
        if (!VC.isVillageBuilding(b.id)) return;
        buildings++;
        const lv = Math.max(1, Math.min(3, b.level || 1));
        const lm = VC.levelMult(lv);
        const def = VC.getBuildingDef(b.id);
        const wm = 1 + this.workersAt(i) * 0.45;
        housingCap += Math.round((def.housing || 0) * (1 + (lv - 1) * 0.5));
        rawInc += Math.round((def.income || 0) * lm * wm);
        upkeep += Math.round((def.upkeep || 0) * (1 + (lv - 1) * 0.35));
        defense += Math.round((def.defense || 0) * lm);
        foodProd += Math.round((def.food_prod || 0) * lm * wm);
        matProd += Math.round((def.mat_prod || 0) * lm * wm);
        happyBonus += (def.happiness || 0) * lv;
      });
      const pop = State.villagers.length;
      const foodNeed = pop * 2;
      upkeep += pop * 2;
      State.villagers.forEach(v => { if (v.role === 'guard') defense += 12 + (v.skill || 1) * 4; });
      const happy = Math.max(10, Math.min(100, State.villageHappiness + Math.min(25, Math.floor(happyBonus / 2))));
      const hm = 0.6 + (happy / 100) * 0.65;
      const em = (State.activeVillageEvent && State.activeVillageEvent.income_mult) || 1.0;
      const income = Math.round(rawInc * hm * em);
      return {
        buildings, pop, housingCap, level: Math.max(1, Math.min(10, 1 + Math.floor(buildings / 3) + Math.floor(pop / 3))),
        income, upkeep, netIncome: income - upkeep, foodProd, foodNeed, matProd, defense, happiness: happy
      };
    },
    processNewDay(dayNum) {
      if (dayNum <= State.lastIncomeDay) return { processed: false };
      State.lastIncomeDay = dayNum;
      const s = this.villageSummary();
      State.villageFood = Math.max(0, State.villageFood + s.foodProd - s.foodNeed);
      State.villageMaterials = Math.max(0, State.villageMaterials + s.matProd);
      State.villageHappiness = Math.max(10, Math.min(100, State.villageHappiness + (State.villageFood <= 0 && s.pop > 0 ? -8 : 3)));
      if (s.netIncome > 0) this.addCoins(s.netIncome, State.lang === 'ru' ? 'Деревня' : 'Village');
      else if (s.netIncome < 0) State.coins = Math.max(0, State.coins + s.netIncome);
      if (s.buildings >= 1 && Math.random() < 0.55) {
        const ev = VC.EVENTS[Math.floor(Math.random() * VC.EVENTS.length)];
        State.activeVillageEvent = Object.assign({}, ev);
        State.villageHappiness = Math.max(10, Math.min(100, State.villageHappiness + (ev.happiness || 0)));
        if (ev.id === 'caravan') this.addCoins(80, State.lang === 'ru' ? 'Караван' : 'Caravan');
        else if (ev.id === 'treasure') this.addCoins(120, State.lang === 'ru' ? 'Клад' : 'Treasure');
        else if (ev.id === 'rare_merchant') State.addItem('crystal', 2);
        else if (ev.id === 'food_shortage') State.villageFood = Math.max(0, State.villageFood - 12);
        else if (ev.id === 'new_settler') this.inviteVillager(true);
        else if (ev.id === 'raid') State.villageRaidPending = true;
        State.toast(ev['name_' + State.lang], '#ffcf70');
      } else State.activeVillageEvent = {};
      return { processed: true, summary: s };
    },
    inviteVillager(free) {
      const s = this.villageSummary();
      if (!free && State.villagers.length >= s.housingCap) {
        State.toast(State.lang === 'ru' ? 'Нужен дом для жителя!' : 'Build a house first!', '#ff9977');
        return false;
      }
      if (!free && !this.spendCoins(45)) {
        State.toast(State.lang === 'ru' ? 'Нужно 45 монет' : 'Need 45 coins', '#ff9977');
        return false;
      }
      let pick = VC.NPCS.find(n => !State.villagers.some(v => v.npc_id === n.id)) || VC.NPCS[State.villagers.length % VC.NPCS.length];
      State.villagers.push({ npc_id: pick.id, name_ru: pick.name_ru, name_en: pick.name_en, role: pick.role, skill: 1, happiness: 80, workplace_idx: -1 });
      root.AudioFX.play('quest_done');
      return true;
    },
    upgradeBuilding(idx) {
      const b = State.placedBuildings[idx];
      if (!b || (b.level || 1) >= 3) return false;
      const lv = b.level || 1;
      const cost = VC.getUpgradeCost(b.id, lv);
      const coinCost = cost.coins || 0;
      const mats = Object.assign({}, cost); delete mats.coins;
      if (State.coins < coinCost || !State.hasItems(mats)) {
        State.toast(State.lang === 'ru' ? 'Нужно больше ресурсов/монет' : 'Need more resources/coins', '#ff8866');
        return false;
      }
      this.spendCoins(coinCost);
      State.consumeDict(mats);
      b.level = lv + 1;
      b.max_hp = Math.round((b.max_hp || 150) * 1.45);
      b.hp = b.max_hp;
      State.addXp(35 * lv);
      root.AudioFX.play('level_up');
      State.toast(VC.buildingName(b.id, State.lang) + ' → Ур.' + b.level + '!', '#ffe466');
      return true;
    }
  };

  root.GameState = State;
  root.Economy = Economy;
})(window);
