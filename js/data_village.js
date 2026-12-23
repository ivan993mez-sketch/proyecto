/* Echoes of the Forgotten World — Village Buildings, NPCs, Shop & Events */
(function (root) {
  'use strict';

  const VILLAGE_BUILDINGS = {
    small_house: { name_ru: 'Малый дом', name_en: 'Small House', req: { wood: 8, stone: 4 }, hp: 180, solid: true, housing: 2, income: 0, upkeep: 4, max_workers: 0, defense: 0, food_prod: 0, mat_prod: 0 },
    big_house: { name_ru: 'Большой дом', name_en: 'Large House', req: { wood: 14, stone: 8, clay: 3 }, hp: 260, solid: true, housing: 4, income: 0, upkeep: 8, max_workers: 0, defense: 0, food_prod: 0, mat_prod: 0 },
    stone_house: { name_ru: 'Каменный дом', name_en: 'Stone House', req: { stone: 16, wood: 6, clay: 4 }, hp: 380, solid: true, housing: 5, income: 0, upkeep: 10, max_workers: 0, defense: 10, food_prod: 0, mat_prod: 0 },
    farm_b: { name_ru: 'Ферма', name_en: 'Farm', req: { wood: 8, fiber: 4, clay: 2 }, hp: 160, solid: true, housing: 0, income: 30, upkeep: 6, max_workers: 2, defense: 0, food_prod: 8, mat_prod: 0, worker_role: 'farmer' },
    smithy: { name_ru: 'Кузница', name_en: 'Smithy', req: { stone: 10, wood: 8, iron_ore: 4 }, hp: 280, solid: true, housing: 0, income: 60, upkeep: 12, max_workers: 2, defense: 5, food_prod: 0, mat_prod: 4, worker_role: 'blacksmith', station: 'anvil', light: true },
    shop_b: { name_ru: 'Магазин', name_en: 'Shop', req: { wood: 12, stone: 4, cloth: 2 }, hp: 200, solid: true, housing: 0, income: 50, upkeep: 8, max_workers: 2, defense: 0, food_prod: 0, mat_prod: 0, worker_role: 'merchant' },
    tavern: { name_ru: 'Таверна', name_en: 'Tavern', req: { wood: 14, stone: 6, cloth: 2 }, hp: 240, solid: true, housing: 1, income: 70, upkeep: 14, max_workers: 2, defense: 0, food_prod: 3, mat_prod: 0, happiness: 12, worker_role: 'cook', light: true },
    warehouse: { name_ru: 'Склад', name_en: 'Warehouse', req: { wood: 10, stone: 6 }, hp: 260, solid: true, housing: 0, income: 15, upkeep: 5, max_workers: 1, defense: 5, food_prod: 0, mat_prod: 5 },
    barracks: { name_ru: 'Казарма', name_en: 'Barracks', req: { stone: 12, wood: 10, iron_ingot: 2 }, hp: 360, solid: true, housing: 2, income: 0, upkeep: 14, max_workers: 2, defense: 30, food_prod: 0, mat_prod: 0, worker_role: 'guard' },
    town_hall: { name_ru: 'Ратуша', name_en: 'Town Hall', req: { stone: 18, wood: 14, iron_ingot: 3 }, hp: 460, solid: true, housing: 2, income: 45, upkeep: 15, max_workers: 2, defense: 20, food_prod: 0, mat_prod: 0, happiness: 10, worker_role: 'elder' },
    sawmill: { name_ru: 'Лесопилка', name_en: 'Sawmill', req: { wood: 10, stone: 4 }, hp: 180, solid: true, housing: 0, income: 40, upkeep: 7, max_workers: 2, defense: 0, food_prod: 0, mat_prod: 8, worker_role: 'builder' },
    mine_b: { name_ru: 'Шахта', name_en: 'Mine', req: { wood: 8, stone: 12, rope: 2 }, hp: 300, solid: true, housing: 0, income: 50, upkeep: 10, max_workers: 2, defense: 0, food_prod: 0, mat_prod: 7, worker_role: 'miner' },
    fisher_hut: { name_ru: 'Хижина рыбака', name_en: 'Fisher Hut', req: { wood: 8, rope: 2, fiber: 3 }, hp: 160, solid: true, housing: 1, income: 25, upkeep: 5, max_workers: 1, defense: 0, food_prod: 6, mat_prod: 0, worker_role: 'fisher' },
    alchemy_lab: { name_ru: 'Лаборатория', name_en: 'Alchemy Lab', req: { wood: 10, stone: 8, crystal: 3 }, hp: 220, solid: true, housing: 0, income: 55, upkeep: 12, max_workers: 1, defense: 0, food_prod: 0, mat_prod: 3, worker_role: 'alchemist', station: 'alchemy', light: true },
    defense_tower: { name_ru: 'Башня охраны', name_en: 'Defense Tower', req: { stone: 12, wood: 6, iron_ingot: 1 }, hp: 380, solid: true, housing: 0, income: 0, upkeep: 6, max_workers: 1, defense: 35, food_prod: 0, mat_prod: 0, worker_role: 'guard', turret: true },
    spike_trap: { name_ru: 'Ловушка', name_en: 'Spike Trap', req: { wood: 3, stone: 3 }, hp: 100, solid: false, housing: 0, income: 0, upkeep: 0, max_workers: 0, defense: 12, food_prod: 0, mat_prod: 0, trap: true },
    village_gate: { name_ru: 'Ворота', name_en: 'Village Gate', req: { wood: 6, stone: 4 }, hp: 280, solid: false, housing: 0, income: 0, upkeep: 0, max_workers: 0, defense: 14, food_prod: 0, mat_prod: 0 }
  };

  const NPCS = [
    { id: 'merchant', role: 'merchant', name_ru: 'Борис', name_en: 'Boris', title_ru: 'Торговец', title_en: 'Merchant', home_off: [-3, -2], c1: '#8f4a2e', c2: '#e8c35f', c3: '#f0c69e', c4: '#3b2c24', head: 'tricorn', trade_buy: 'clean_water', trade_price: 18, quest: { goal: 'gather', target: 'berries', count: 4, reward_coins: 65, desc_ru: 'Принеси 4 ягоды', desc_en: 'Bring 4 berries' } },
    { id: 'blacksmith', role: 'blacksmith', name_ru: 'Гром', name_en: 'Grom', title_ru: 'Кузнец', title_en: 'Blacksmith', home_off: [3, -2], c1: '#543a2b', c2: '#3a3f47', c3: '#e0ae84', c4: '#2b211d', head: 'bandana', trade_buy: 'iron_ingot', trade_price: 45, quest: { goal: 'gather', target: 'iron_ore', count: 3, reward_coins: 90, desc_ru: 'Добудь 3 жел. руды', desc_en: 'Mine 3 iron ore' } },
    { id: 'farmer', role: 'farmer', name_ru: 'Мира', name_en: 'Mira', title_ru: 'Фермер', title_en: 'Farmer', home_off: [-4, 2], c1: '#668c3d', c2: '#a67542', c3: '#f2cba5', c4: '#d9b968', head: 'feathers', trade_buy: 'seeds', trade_price: 10, quest: { goal: 'gather', target: 'fiber', count: 5, reward_coins: 55, desc_ru: 'Собери 5 волокна', desc_en: 'Gather 5 fiber' } },
    { id: 'builder', role: 'builder', name_ru: 'Ден', name_en: 'Den', title_ru: 'Строитель', title_en: 'Builder', home_off: [4, 2], c1: '#8f5f2e', c2: '#4d6175', c3: '#e8b992', c4: '#c99630', head: 'miner', trade_buy: 'wood', trade_price: 8, quest: { goal: 'build', target: '*', count: 1, reward_coins: 80, desc_ru: 'Построй любое здание', desc_en: 'Build any structure' } },
    { id: 'hunter', role: 'hunter', name_ru: 'Каи', name_en: 'Kai', title_ru: 'Охотник', title_en: 'Hunter', home_off: [-2, 4], c1: '#38633b', c2: '#785333', c3: '#e3b38c', c4: '#254528', head: 'hood', trade_buy: 'raw_meat', trade_price: 16, quest: { goal: 'kill', target: '*', count: 3, reward_coins: 85, desc_ru: 'Победи 3 существ', desc_en: 'Defeat 3 creatures' } },
    { id: 'healer', role: 'healer', name_ru: 'Ева', name_en: 'Eva', title_ru: 'Лекарь', title_en: 'Healer', home_off: [2, 4], c1: '#dce6f0', c2: '#47b87a', c3: '#f5d3b5', c4: '#80523d', head: 'none', trade_buy: 'heal_potion', trade_price: 40, quest: { goal: 'gather', target: 'herb', count: 3, reward_coins: 75, desc_ru: 'Собери 3 травы', desc_en: 'Gather 3 herbs' } },
    { id: 'elder', role: 'elder', name_ru: 'Архип', name_en: 'Archip', title_ru: 'Староста', title_en: 'Elder', home_off: [0, -3], c1: '#4b5a70', c2: '#d4a442', c3: '#e8c4a8', c4: '#d9dee3', head: 'crown', trade_buy: 'crystal', trade_price: 65, quest: { goal: 'build', target: 'small_house', count: 1, reward_coins: 120, desc_ru: 'Построй малый дом', desc_en: 'Build a Small House' } },
    { id: 'fisher', role: 'fisher', name_ru: 'Тим', name_en: 'Tim', title_ru: 'Рыбак', title_en: 'Fisher', home_off: [-5, 0], c1: '#356e85', c2: '#9c8056', c3: '#ebbc94', c4: '#4f3a2a', head: 'bandana', trade_buy: 'raw_fish', trade_price: 15, quest: { goal: 'gather', target: 'raw_fish', count: 1, reward_coins: 60, desc_ru: 'Поймай 1 рыбу', desc_en: 'Catch 1 fish' } },
    { id: 'miner', role: 'miner', name_ru: 'Брам', name_en: 'Bram', title_ru: 'Шахтёр', title_en: 'Miner', home_off: [5, 0], c1: '#5c4d42', c2: '#485261', c3: '#e0ae84', c4: '#d49f2f', head: 'miner', trade_buy: 'stone', trade_price: 7, quest: { goal: 'gather', target: 'stone', count: 6, reward_coins: 65, desc_ru: 'Добудь 6 камня', desc_en: 'Mine 6 stone' } },
    { id: 'guard', role: 'guard', name_ru: 'Сокол', name_en: 'Falcon', title_ru: 'Охранник', title_en: 'Guard', home_off: [0, 3], c1: '#3d567a', c2: '#b83e48', c3: '#edc098', c4: '#8d99a6', head: 'helmet', trade_buy: 'wood_spear', trade_price: 38, quest: { goal: 'kill', target: '*', count: 2, reward_coins: 80, desc_ru: 'Защити окрестности (2)', desc_en: 'Defend outskirts (2)' } },
    { id: 'cook', role: 'cook', name_ru: 'Ольга', name_en: 'Olga', title_ru: 'Повар', title_en: 'Cook', home_off: [-3, 2], c1: '#d9d2c5', c2: '#b85c38', c3: '#f2cba5', c4: '#f2f2f2', head: 'turban', trade_buy: 'stew', trade_price: 36, quest: { goal: 'gather', target: 'mushroom', count: 3, reward_coins: 60, desc_ru: 'Принеси 3 гриба', desc_en: 'Bring 3 mushrooms' } },
    { id: 'alchemist', role: 'alchemist', name_ru: 'Зоя', name_en: 'Zoya', title_ru: 'Алхимик', title_en: 'Alchemist', home_off: [3, 2], c1: '#48356b', c2: '#54e39c', c3: '#edd0b8', c4: '#2e2047', head: 'wizard', trade_buy: 'energy_elixir', trade_price: 55, quest: { goal: 'gather', target: 'crystal', count: 2, reward_coins: 110, desc_ru: 'Найди 2 осколка Эха', desc_en: 'Find 2 Echo Shards' } }
  ];

  const SHOP_ITEMS = [
    { id: 'berries', qty: 5, price: 20 },
    { id: 'clean_water', qty: 3, price: 28 },
    { id: 'cooked_meat', qty: 2, price: 38 },
    { id: 'stew', qty: 1, price: 35 },
    { id: 'heal_potion', qty: 2, price: 65 },
    { id: 'antidote', qty: 1, price: 45 },
    { id: 'energy_elixir', qty: 1, price: 55 },
    { id: 'wood', qty: 10, price: 35 },
    { id: 'stone', qty: 10, price: 35 },
    { id: 'iron_ore', qty: 5, price: 55 },
    { id: 'iron_ingot', qty: 3, price: 85 },
    { id: 'crystal', qty: 2, price: 95 },
    { id: 'rope', qty: 4, price: 30 },
    { id: 'cloth', qty: 4, price: 36 },
    { id: 'seeds', qty: 6, price: 22 },
    { id: 'bag_upgrade', qty: 1, price: 180 }
  ];

  const SPECIAL_OFFERS = [
    { id: 'offer_starter', name_ru: 'Набор выжившего', name_en: 'Survivor Pack', price: 95, items: { wood: 15, stone: 15, clean_water: 4, cooked_meat: 4 }, desc_ru: 'Всё для быстрого старта базы!', desc_en: 'Everything for a fast start!' },
    { id: 'offer_builder', name_ru: 'Пак строителя', name_en: 'Builder Bundle', price: 160, items: { wood: 25, stone: 20, clay: 10, iron_ingot: 4 }, desc_ru: 'Ресурсы для 2-3 зданий деревни.', desc_en: 'Resources for 2-3 buildings.' },
    { id: 'offer_alchemist', name_ru: 'Аптечка героя', name_en: 'Hero Medkit', price: 140, items: { heal_potion: 4, antidote: 2, energy_elixir: 2 }, desc_ru: 'Подготовка к битве с боссом.', desc_en: 'Prepare for a boss battle.' },
    { id: 'offer_relic', name_ru: 'Тайник руин', name_en: 'Ruin Stash', price: 240, items: { crystal: 6, iron_ingot: 6, hide: 6 }, desc_ru: 'Редкие материалы со скидкой.', desc_en: 'Rare materials at a discount.' }
  ];

  const SELL_PRICES = {
    stick: 2, wood: 4, stone: 4, fiber: 3, clay: 5, sand: 3,
    berries: 4, mushroom: 5, herb: 7, iron_ore: 11, iron_ingot: 24,
    crystal: 28, hide: 10, bone: 7, spore: 14, raw_meat: 7, raw_fish: 8
  };

  const EVENTS = [
    { id: 'raid', name_ru: 'Нападение монстров!', name_en: 'Monster Raid!', desc_ru: 'Защищайте деревню от захватчиков!', desc_en: 'Defend the village!', income_mult: 0.9, happiness: -6 },
    { id: 'food_shortage', name_ru: 'Нехватка еды', name_en: 'Food Shortage', desc_ru: 'Запасы еды истощены.', desc_en: 'Food reserves dropped.', income_mult: 0.85, happiness: -8 },
    { id: 'caravan', name_ru: 'Торговый караван', name_en: 'Trade Caravan', desc_ru: 'Прибыли купцы (+80 монет).', desc_en: 'Merchants arrived (+80 coins).', income_mult: 1.35, happiness: 6 },
    { id: 'festival', name_ru: 'Праздник деревни', name_en: 'Village Festival', desc_ru: 'Жители рады (+счастье, +доход).', desc_en: 'Celebration (+happiness, +income).', income_mult: 1.25, happiness: 15 },
    { id: 'new_settler', name_ru: 'Прибытие жителя', name_en: 'New Settler', desc_ru: 'К деревне присоединился путник!', desc_en: 'A traveler joined!', income_mult: 1.0, happiness: 8 },
    { id: 'rare_merchant', name_ru: 'Редкий торговец', name_en: 'Rare Merchant', desc_ru: 'Подарок (+2 осколка Эха).', desc_en: 'Gift (+2 Echo Shards).', income_mult: 1.2, happiness: 5 },
    { id: 'bad_harvest', name_ru: 'Неурожай', name_en: 'Bad Harvest', desc_ru: 'Доход ферм временно снижен.', desc_en: 'Farm income lowered.', income_mult: 0.75, happiness: -5 },
    { id: 'treasure', name_ru: 'Находка сокровищ!', name_en: 'Treasure Found!', desc_ru: 'Жители нашли сундук (+120 мон.).', desc_en: 'Chest unearthed (+120 coins).', income_mult: 1.15, happiness: 10 }
  ];

  const READY_HOUSES = {
    ready_cabin: {
      name_ru: 'Готовая хижина', name_en: 'Ready Cabin', icon: 'small_house',
      desc_ru: 'Готовый деревянный дом 3×3. Поставить — и можно жить.', desc_en: 'Ready 3×3 wooden house. Place and move in.',
      req: { wood: 30, stone: 2, rope: 1 },
      w: 3, h: 3,
      cells: [
        ['wood_wall','wood_wall','wood_wall'],
        ['wood_wall','foundation','wood_wall'],
        ['wood_wall','door','wood_wall']
      ]
    },
    ready_wood_house: {
      name_ru: 'Готовый деревянный дом', name_en: 'Ready Wood House', icon: 'big_house',
      desc_ru: 'Просторный дом 4×4 с кроватью и сундуком.', desc_en: 'Spacious 4×4 house with bed and chest.',
      req: { wood: 52, stone: 4, rope: 2, cloth: 2 },
      w: 4, h: 4,
      cells: [
        ['wood_wall','wood_wall','wood_wall','wood_wall'],
        ['wood_wall','bed','chest','wood_wall'],
        ['wood_wall','foundation','foundation','wood_wall'],
        ['wood_wall','door','wood_wall','wood_wall']
      ]
    },
    ready_stone_house: {
      name_ru: 'Готовый каменный дом', name_en: 'Ready Stone House', icon: 'stone_house',
      desc_ru: 'Крепкий каменный дом 4×4.', desc_en: 'Sturdy 4×4 stone house.',
      req: { stone: 46, wood: 10, clay: 8, rope: 1, cloth: 2 },
      w: 4, h: 4,
      cells: [
        ['stone_wall','stone_wall','stone_wall','stone_wall'],
        ['stone_wall','bed','chest','stone_wall'],
        ['stone_wall','foundation','foundation','stone_wall'],
        ['stone_wall','door','stone_wall','stone_wall']
      ]
    },
    ready_big_house: {
      name_ru: 'Большой готовый дом', name_en: 'Ready Big House', icon: 'big_house',
      desc_ru: 'Большой дом 5×4 с мебелью и костром внутри.', desc_en: 'Large 5×4 house with furniture and campfire.',
      req: { wood: 70, stone: 14, clay: 4, rope: 3, cloth: 2 },
      w: 5, h: 4,
      cells: [
        ['wood_wall','wood_wall','wood_wall','wood_wall','wood_wall'],
        ['wood_wall','bed','foundation','chest','wood_wall'],
        ['wood_wall','campfire','foundation','foundation','wood_wall'],
        ['wood_wall','wood_wall','door','wood_wall','wood_wall']
      ]
    },
    ready_workshop: {
      name_ru: 'Готовая мастерская', name_en: 'Ready Workshop', icon: 'smithy',
      desc_ru: 'Дом-мастерская 4×4 с верстаком и печью.', desc_en: '4×4 workshop house with workbench and furnace.',
      req: { wood: 40, stone: 26, clay: 5, rope: 2 },
      w: 4, h: 4,
      cells: [
        ['stone_wall','wood_wall','wood_wall','stone_wall'],
        ['stone_wall','workbench','furnace','stone_wall'],
        ['wood_wall','foundation','foundation','wood_wall'],
        ['wood_wall','door','wood_wall','wood_wall']
      ]
    }
  };

  root.VillageCatalog = {
    VILLAGE_BUILDINGS, NPCS, SHOP_ITEMS, SPECIAL_OFFERS, SELL_PRICES, EVENTS, READY_HOUSES,
    isVillageBuilding(id) { return !!VILLAGE_BUILDINGS[id]; },
    getBuildingDef(id) { return VILLAGE_BUILDINGS[id] || root.GameData.BUILDINGS[id] || {}; },
    buildingName(id, lang) { const d = VILLAGE_BUILDINGS[id] || root.GameData.BUILDINGS[id]; return d ? (d['name_' + lang] || d.name_ru) : id; },
    getUpgradeCost(id, lv) {
      const def = VILLAGE_BUILDINGS[id] || root.GameData.BUILDINGS[id] || {};
      const base = def.req || {};
      const mult = lv === 1 ? 1.0 : 1.7;
      const out = { coins: 65 * lv };
      for (const k in base) out[k] = Math.max(2, Math.round(base[k] * mult));
      return out;
    },
    levelMult(lv) { return lv >= 3 ? 1.85 : (lv === 2 ? 1.4 : 1.0); },
    getNpcDef(id) { return NPCS.find(n => n.id === id) || NPCS[0]; }
  };
})(window);
