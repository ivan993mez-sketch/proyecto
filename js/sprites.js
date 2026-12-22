/* Echoes of the Forgotten World — Procedural Crisp Pixel-Art Sprite Builder */
(function (root) {
  'use strict';

  const OUT = '#1a1c23';
  const GD = root.GameData;
  const cache = { tiles: {}, tileAlts: {}, props: {}, buildings: {}, vbld: {}, enemies: {}, items: {}, skins: {}, npcs: {}, dataUrls: {} };

  function mk(w, h) {
    const c = document.createElement('canvas');
    c.width = w;
    c.height = h;
    return c;
  }
  function px(ctx, x, y, col) { ctx.fillStyle = col; ctx.fillRect(Math.floor(x), Math.floor(y), 1, 1); }
  function rect(ctx, x, y, w, h, col) { ctx.fillStyle = col; ctx.fillRect(Math.floor(x), Math.floor(y), Math.floor(w), Math.floor(h)); }
  function ell(ctx, cx, cy, rx, ry, col) {
    ctx.fillStyle = col;
    for (let y = Math.floor(cy - ry); y <= Math.ceil(cy + ry); y++) {
      for (let x = Math.floor(cx - rx); x <= Math.ceil(cx + rx); x++) {
        const dx = (x - cx) / Math.max(rx, 0.01);
        const dy = (y - cy) / Math.max(ry, 0.01);
        if (dx * dx + dy * dy <= 1.0) ctx.fillRect(x, y, 1, 1);
      }
    }
  }
  function outline(c, col) {
    const ctx = c.getContext('2d');
    const w = c.width, h = c.height;
    const img = ctx.getImageData(0, 0, w, h);
    const d = img.data;
    const alpha = (x, y) => (x >= 0 && y >= 0 && x < w && y < h) ? d[(y * w + x) * 4 + 3] : 0;
    ctx.fillStyle = col || OUT;
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        if (alpha(x, y) > 25) continue;
        if (alpha(x - 1, y) > 25 || alpha(x + 1, y) > 25 || alpha(x, y - 1) > 25 || alpha(x, y + 1) > 25) {
          ctx.fillRect(x, y, 1, 1);
        }
      }
    }
  }
  function seeded(seed) {
    let s = seed >>> 0;
    return () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; };
  }
  function lighten(hex, amt) {
    const n = parseInt(hex.slice(1), 16);
    let r = (n >> 16) & 255, g = (n >> 8) & 255, b = n & 255;
    r = Math.min(255, Math.max(0, Math.round(r + (amt >= 0 ? (255 - r) * amt : r * amt))));
    g = Math.min(255, Math.max(0, Math.round(g + (amt >= 0 ? (255 - g) * amt : g * amt))));
    b = Math.min(255, Math.max(0, Math.round(b + (amt >= 0 ? (255 - b) * amt : b * amt))));
    return '#' + ((1 << 24) + (r << 16) + (g << 8) + b).toString(16).slice(1);
  }
  function toUrl(key, canvas) {
    if (!cache.dataUrls[key]) cache.dataUrls[key] = canvas.toDataURL();
    return cache.dataUrls[key];
  }

  // Tiles (24x24)
  function makeTile(base, accent, dark, seed, mode) {
    const c = mk(24, 24);
    const x = c.getContext('2d');
    const r = seeded(seed);
    rect(x, 0, 0, 24, 24, base);
    if (mode === 'ruin') {
      rect(x, 0, 0, 24, 1, dark); rect(x, 0, 12, 24, 1, dark);
      rect(x, 11, 0, 1, 12, dark); rect(x, 5, 12, 1, 12, dark); rect(x, 18, 12, 1, 12, dark);
      for (let i = 0; i < 10; i++) px(x, r() * 24, r() * 24, accent);
    } else if (mode === 'bridge') {
      for (let py = 0; py < 24; py += 4) { rect(x, 0, py, 24, 3, base); rect(x, 0, py + 3, 24, 1, dark); }
      rect(x, 0, 0, 2, 24, accent); rect(x, 22, 0, 2, 24, accent);
    } else {
      for (let i = 0; i < 18; i++) {
        const tx = Math.floor(r() * 24), ty = Math.floor(r() * 24);
        const col = r() > 0.48 ? accent : dark;
        if (mode === 'water') rect(x, tx, ty, 2 + Math.floor(r() * 4), 1, col);
        else if (mode === 'stone') rect(x, tx, ty, 1 + Math.floor(r() * 3), 1 + Math.floor(r() * 2), col);
        else { px(x, tx, ty, col); if (r() > 0.55) px(x, tx, ty - 1, col); }
      }
    }
    return c;
  }

  function initTiles() {
    const T = GD.TILE;
    cache.tileAlts[T.WATER] = [
      makeTile('#2d6f8e', '#56a9c8', '#20546d', 11, 'water'),
      makeTile('#2d6f8e', '#6cc0dc', '#20546d', 12, 'water')
    ];
    cache.tiles[T.WATER] = cache.tileAlts[T.WATER][0];
    cache.tiles[T.DEEP_WATER] = makeTile('#1b4560', '#2f6f8e', '#122e42', 15, 'water');
    cache.tileAlts[T.GRASS] = [
      makeTile('#477542', '#5d9150', '#365b33', 21, 'grass'),
      makeTile('#44703f', '#568949', '#345831', 22, 'grass'),
      makeTile('#4a7944', '#6a9e58', '#395e36', 23, 'grass')
    ];
    cache.tiles[T.GRASS] = cache.tileAlts[T.GRASS][0];
    cache.tileAlts[T.MEADOW_GRASS] = [
      makeTile('#699345', '#84af56', '#507335', 31, 'grass'),
      makeTile('#668f43', '#94bb60', '#4d6e33', 32, 'grass')
    ];
    cache.tiles[T.MEADOW_GRASS] = cache.tileAlts[T.MEADOW_GRASS][0];
    cache.tiles[T.DIRT_ROAD] = makeTile('#8c6d4c', '#a68560', '#6e5439', 41, 'stone');
    cache.tiles[T.SWAMP_MUD] = makeTile('#3f4c36', '#536143', '#2d3826', 51, 'grass');
    cache.tiles[T.MOUNTAIN_ROCK] = makeTile('#6a6e75', '#878c94', '#51555c', 61, 'stone');
    cache.tiles[T.SNOW] = makeTile('#cfdce5', '#eef6fc', '#a5b8c7', 71, 'stone');
    cache.tiles[T.WASTELAND_DIRT] = makeTile('#685449', '#826959', '#4f3e36', 81, 'stone');
    cache.tiles[T.RUIN_FLOOR] = makeTile('#778087', '#99a4ab', '#555d63', 91, 'ruin');
    cache.tiles[T.WOOD_BRIDGE] = makeTile('#855c39', '#a8774b', '#543821', 101, 'bridge');
    cache.tiles[T.DUNGEON_FLOOR] = makeTile('#2e3542', '#424d61', '#202630', 111, 'ruin');
    cache.tiles[T.DUNGEON_WALL] = makeTile('#475161', '#606e82', '#1e232b', 112, 'ruin');
    cache.tiles[T.SAND] = makeTile('#c6b078', '#dfd09e', '#a18c58', 121, 'stone');
  }

  function makeProp(type) {
    const P = GD.PROP;
    let c = mk(24, 24), x = c.getContext('2d');
    if (type === P.OAK_TREE) {
      c = mk(32, 40); x = c.getContext('2d');
      rect(x, 13, 24, 6, 13, '#6b442a'); rect(x, 14, 24, 2, 13, '#855736');
      ell(x, 16, 16, 12, 11, '#2c5a30'); ell(x, 14, 13, 10, 9, '#3e7a3d'); ell(x, 12, 10, 6, 5, '#60a351');
      outline(c);
    } else if (type === P.PINE_TREE || type === P.SNOW_TREE) {
      c = mk(32, 42); x = c.getContext('2d');
      rect(x, 14, 30, 4, 9, '#5c3a24');
      for (let i = 0; i < 3; i++) {
        const y0 = 8 + i * 8, hw = 7 + i * 3;
        for (let yy = 0; yy < 10; yy++) {
          const w = Math.round(2 + (hw - 2) * (yy / 9));
          const col = type === P.SNOW_TREE ? (yy > 3 ? '#345d5d' : '#e6f2fa') : (yy > 6 ? '#245238' : '#347049');
          rect(x, 16 - w, y0 + yy, w * 2, 1, col);
        }
      }
      outline(c);
    } else if (type === P.SWAMP_TREE) {
      c = mk(32, 40); x = c.getContext('2d');
      rect(x, 12, 23, 7, 14, '#4a3a2f'); ell(x, 16, 15, 11, 9, '#3e5232'); ell(x, 15, 12, 8, 6, '#587042');
      rect(x, 9, 20, 2, 8, '#6b8c4f'); rect(x, 21, 19, 2, 9, '#6b8c4f'); outline(c);
    } else if (type === P.DEAD_TREE) {
      c = mk(28, 36); x = c.getContext('2d');
      rect(x, 12, 14, 4, 19, '#57473c'); rect(x, 7, 11, 6, 2, '#57473c'); rect(x, 15, 16, 6, 2, '#57473c'); rect(x, 10, 6, 2, 9, '#6e5b4e'); outline(c);
    } else if (type === P.BERRY_BUSH) {
      ell(x, 12, 13, 8, 7, '#2f6132'); ell(x, 11, 11, 6, 5, '#478742');
      [[8, 11], [14, 9], [16, 14], [10, 15], [12, 12]].forEach(([bx, by]) => { rect(x, bx, by, 2, 2, '#e03c4a'); px(x, bx, by, '#ff8a95'); });
      outline(c);
    } else if (type === P.HERB_PLANT) {
      rect(x, 11, 12, 2, 7, '#3e8a4a'); ell(x, 8, 11, 3, 2, '#59b864'); ell(x, 16, 11, 3, 2, '#59b864'); ell(x, 12, 8, 3, 3, '#7ef0a2'); outline(c);
    } else if (type === P.MUSHROOM_PATCH) {
      rect(x, 8, 13, 3, 5, '#e6d8be'); ell(x, 9, 12, 4, 3, '#c94a38'); px(x, 8, 11, '#fff2e0');
      rect(x, 15, 14, 2, 4, '#e6d8be'); ell(x, 16, 13, 3, 2, '#d45d42'); outline(c);
    } else if (type === P.ROCK_NODE) {
      ell(x, 12, 14, 9, 6, '#5d636e'); ell(x, 11, 12, 7, 4, '#808896'); ell(x, 9, 10, 4, 2, '#a9b3c2'); outline(c);
    } else if (type === P.IRON_ORE) {
      ell(x, 12, 14, 9, 6, '#525761'); ell(x, 11, 12, 7, 4, '#6e7582');
      [[8, 12], [14, 11], [12, 15]].forEach(([ox, oy]) => { rect(x, ox, oy, 3, 2, '#c9885b'); px(x, ox, oy, '#f0ba8d'); });
      outline(c);
    } else if (type === P.CRYSTAL_NODE) {
      c = mk(24, 26); x = c.getContext('2d');
      rect(x, 9, 7, 6, 15, '#24a3bf'); rect(x, 10, 4, 4, 14, '#5ce8ff'); rect(x, 11, 5, 2, 10, '#d1fbff');
      rect(x, 5, 13, 4, 9, '#248ca8'); rect(x, 15, 12, 4, 10, '#35c2de'); outline(c);
    } else if (type === P.CLAY_NODE) {
      ell(x, 12, 14, 8, 5, '#9c6343'); ell(x, 11, 12, 5, 3, '#bd7d57'); outline(c);
    } else if (type === P.SAND_NODE) {
      ell(x, 12, 14, 8, 5, '#b89e64'); ell(x, 11, 12, 5, 3, '#e0cb92'); outline(c);
    } else if (type === P.STICK_PICKUP) {
      for (let i = 0; i < 9; i++) rect(x, 6 + i, 15 - Math.floor(i / 2), 2, 2, '#855734');
      outline(c);
    } else if (type === P.STONE_PICKUP) {
      ell(x, 12, 14, 5, 4, '#7d8694'); ell(x, 11, 13, 3, 2, '#b5bfd0'); outline(c);
    } else if (type === P.FIBER_PLANT) {
      [-4, -1, 2, 5].forEach(dx => { rect(x, 12 + dx, 10, 2, 9, '#9eb85e'); px(x, 12 + dx, 9, '#c9e084'); });
      outline(c);
    } else if (type === P.ANCIENT_PILLAR) {
      c = mk(24, 38); x = c.getContext('2d');
      rect(x, 6, 4, 12, 30, '#68747d'); rect(x, 8, 4, 4, 30, '#8b99a3'); rect(x, 4, 2, 16, 4, '#99a8b2');
      rect(x, 4, 32, 16, 4, '#4c565e'); rect(x, 10, 12, 4, 10, '#42d8ed'); px(x, 11, 14, '#c9fcff'); outline(c);
    } else if (type === P.ANCIENT_ARCH) {
      c = mk(56, 52); x = c.getContext('2d');
      rect(x, 8, 12, 10, 36, '#6a7780'); rect(x, 10, 12, 3, 36, '#92a1ab');
      rect(x, 38, 12, 10, 36, '#6a7780'); rect(x, 40, 12, 3, 36, '#92a1ab');
      rect(x, 4, 6, 48, 9, '#7c8b96'); rect(x, 6, 6, 44, 3, '#a3b3bd');
      [12, 26, 42].forEach(rx => rect(x, rx, 10, 3, 3, '#4fe7ff'));
      x.fillStyle = 'rgba(56, 200, 235, 0.35)'; x.fillRect(23, 19, 10, 18); outline(c);
    } else if (type === P.WATER_SPRING) {
      ell(x, 12, 13, 10, 7, '#707a85'); ell(x, 12, 13, 7, 5, '#3aa3c7'); ell(x, 10, 11, 4, 2, '#94ebff'); outline(c);
    } else if (type === P.LORE_NOTE) {
      rect(x, 7, 7, 10, 11, '#e8d5ab'); rect(x, 9, 10, 6, 1, '#6b5134'); rect(x, 9, 13, 6, 1, '#6b5134'); rect(x, 14, 5, 3, 3, '#4be3ff'); outline(c);
    } else if (type === P.SHRINE_FOREST || type === P.SHRINE_SWAMP || type === P.SHRINE_ECHO) {
      const glow = type === P.SHRINE_FOREST ? '#54f08c' : (type === P.SHRINE_SWAMP ? '#b66bff' : '#4be3ff');
      c = mk(40, 44); x = c.getContext('2d');
      rect(x, 5, 10, 7, 30, '#56616b'); rect(x, 28, 10, 7, 30, '#56616b'); rect(x, 3, 6, 34, 7, '#778591');
      ell(x, 20, 25, 9, 13, lighten(glow, -0.35)); ell(x, 20, 25, 6, 9, glow); ell(x, 20, 25, 3, 5, '#ffffff'); outline(c);
    } else if (type === P.FLOWER_PATCH) {
      [[6, 10, '#ffe066'], [13, 8, '#f28bb2'], [11, 14, '#ffe066']].forEach(([fx, fy, fc]) => {
        px(x, fx, fy + 1, '#44803d'); rect(x, fx - 1, fy - 1, 3, 2, fc);
      });
    } else if (type === P.STUMP) {
      rect(x, 8, 12, 8, 6, '#694127'); ell(x, 12, 12, 4, 2, '#b88a58'); outline(c);
    } else if (type === P.FALLEN_LOG) {
      rect(x, 2, 10, 20, 6, '#6b4528'); rect(x, 2, 10, 20, 2, '#8a5d3a'); ell(x, 21, 13, 2, 3, '#b88a58'); outline(c);
    }
    return c;
  }

  function makeBasicBuilding(bid) {
    const c = mk(24, 26), x = c.getContext('2d');
    switch (bid) {
      case 'foundation': rect(x, 1, 2, 22, 22, '#8c623d'); for (let y = 5; y < 23; y += 5) rect(x, 1, y, 22, 1, '#634124'); break;
      case 'wood_wall': rect(x, 1, 2, 22, 22, '#7d522f'); rect(x, 1, 2, 22, 4, '#a16e42'); [6, 12, 18].forEach(xx => rect(x, xx, 6, 1, 18, '#4d3018')); break;
      case 'stone_wall': rect(x, 1, 2, 22, 22, '#6e7680'); rect(x, 1, 2, 22, 4, '#96a1ad'); rect(x, 1, 12, 22, 1, '#454b52'); break;
      case 'door': rect(x, 4, 3, 16, 21, '#6b4426'); rect(x, 6, 5, 12, 17, '#8f5d36'); rect(x, 15, 13, 2, 2, '#e8c366'); break;
      case 'fence': rect(x, 3, 6, 3, 14, '#805532'); rect(x, 18, 6, 3, 14, '#805532'); rect(x, 2, 9, 20, 3, '#9e6b40'); rect(x, 2, 14, 20, 3, '#8c5e36'); break;
      case 'campfire': ell(x, 12, 18, 8, 5, '#5e646e'); rect(x, 6, 16, 12, 4, '#694127'); ell(x, 12, 14, 5, 6, '#ff6f24'); ell(x, 12, 14, 3, 4, '#ffd447'); break;
      case 'torch': rect(x, 11, 10, 2, 14, '#5c3d24'); rect(x, 9, 5, 6, 6, '#ffd257'); rect(x, 8, 4, 8, 2, '#3e444d'); break;
      case 'chest': rect(x, 3, 7, 18, 13, '#855228'); rect(x, 3, 7, 18, 4, '#a86a34'); rect(x, 3, 11, 18, 2, '#40464f'); rect(x, 11, 11, 2, 3, '#ffd04d'); break;
      case 'bed': rect(x, 4, 4, 16, 20, '#6e4425'); rect(x, 5, 5, 14, 6, '#ebe7df'); rect(x, 5, 11, 14, 12, '#b83e4a'); break;
      case 'workbench': rect(x, 2, 8, 20, 6, '#a67142'); rect(x, 3, 14, 3, 8, '#694122'); rect(x, 18, 14, 3, 8, '#694122'); rect(x, 6, 9, 5, 2, '#b5bec9'); break;
      case 'furnace': rect(x, 4, 5, 16, 18, '#606773'); rect(x, 6, 3, 12, 4, '#484d57'); rect(x, 8, 14, 8, 7, '#1f1d1d'); rect(x, 9, 16, 6, 5, '#ff7c29'); break;
      case 'anvil': rect(x, 4, 8, 16, 5, '#4a515c'); rect(x, 7, 13, 10, 4, '#3a404a'); rect(x, 4, 17, 16, 3, '#5e6775'); break;
      case 'alchemy': rect(x, 2, 11, 20, 5, '#734e3a'); rect(x, 4, 16, 3, 8, '#4d3224'); rect(x, 17, 16, 3, 8, '#4d3224'); rect(x, 6, 6, 4, 5, '#42e39c'); rect(x, 14, 5, 4, 6, '#45d7ff'); break;
      default: rect(x, 2, 3, 20, 20, '#5c3d28'); [6, 11, 16].forEach(y => rect(x, 4, y, 16, 3, '#452d1d')); break;
    }
    outline(c);
    return c;
  }

  function makeVillageBuilding(bid, level) {
    const lv = Math.max(1, Math.min(3, level || 1));
    const c = mk(44, 44), x = c.getContext('2d');
    const palette = {
      small_house: ['#8f623c', '#9e4334', '#ffe066'],
      big_house: ['#855834', '#3d618a', '#ffe066'],
      stone_house: ['#7d8694', '#4a5568', '#ffe066'],
      farm_b: ['#9e7242', '#6b8c42', '#ffe066'],
      smithy: ['#5d626e', '#403b3b', '#ff882e'],
      shop_b: ['#966c44', '#2e7d6c', '#ffd447'],
      tavern: ['#7d4f32', '#8c3642', '#ffbd47'],
      warehouse: ['#705946', '#59493b', '#ffe066'],
      barracks: ['#666e7a', '#7a2e36', '#d9d9d9'],
      town_hall: ['#8f98a6', '#2a558a', '#ffd947'],
      sawmill: ['#8f5d32', '#634224', '#ffe066'],
      mine_b: ['#5a606b', '#383d47', '#f0ba8d'],
      fisher_hut: ['#6b7f8c', '#3b758c', '#80ebff'],
      alchemy_lab: ['#574670', '#36264d', '#54f0b8'],
      defense_tower: ['#6e7682', '#3b4f6e', '#ff6e4a']
    };
    if (bid === 'spike_trap') {
      rect(x, 8, 22, 28, 12, '#61472c');
      [11, 17, 23, 29].forEach(sx => rect(x, sx, 16, 4, 8, '#c2ccd9'));
      outline(c); return c;
    }
    if (bid === 'village_gate') {
      rect(x, 6, 12, 8, 28, '#735133'); rect(x, 30, 12, 8, 28, '#735133'); rect(x, 6, 10, 32, 7, '#966c44');
      if (lv >= 2) rect(x, 4, 8, 36, 4, '#8a95a3');
      if (lv >= 3) rect(x, 18, 5, 8, 6, '#ffd447');
      outline(c); return c;
    }
    const [wall, roof, acc] = palette[bid] || ['#8a5d38', '#a84038', '#ffe066'];
    const bw = bid === 'defense_tower' ? 18 + (lv - 1) * 2 : 26 + (lv - 1) * 4;
    const bh = bid === 'defense_tower' ? 24 + (lv - 1) * 4 : 16 + (lv - 1) * 4;
    const bx = Math.floor(22 - bw / 2), by = 40 - bh;
    rect(x, bx, by, bw, bh, wall);
    if (lv >= 2) rect(x, bx, by + bh - 4, bw, 4, '#636b78');
    if (lv >= 3) { rect(x, bx, by, 2, bh, acc); rect(x, bx + bw - 2, by, 2, bh, acc); }
    const ry = by - 8;
    for (let row = 0; row < 9; row++) {
      const rw = Math.round((bw - 12) + 16 * (row / 8));
      rect(x, 22 - Math.floor(rw / 2), ry + row, rw, 1, row < 3 ? lighten(roof, 0.14) : roof);
    }
    if (lv >= 3) rect(x, 20, ry - 5, 4, 6, acc);
    else if (lv === 2) rect(x, bx + bw - 6, ry - 3, 4, 7, '#6e737a');
    rect(x, 19, 31, 6, 9, '#613d21'); px(x, 24, 35, acc);
    rect(x, bx + 4, by + 5, 4, 4, acc);
    if (bw >= 26) rect(x, bx + bw - 8, by + 5, 4, 4, acc);
    if (lv >= 2 && bh >= 20) rect(x, 20, by + 3, 4, 4, acc);
    if (bid === 'farm_b') { rect(x, 4, 34, 36, 6, '#5c3d24'); for (let fx = 6; fx < 38; fx += 5) rect(x, fx, 32, 3, 4, '#73d665'); }
    if (bid === 'shop_b') { rect(x, bx - 1, by + 1, bw + 2, 3, '#e84c5c'); for (let sx = bx; sx < bx + bw; sx += 4) rect(x, sx, by + 1, 2, 3, '#fff2d9'); }
    outline(c);
    return c;
  }

  // Distinct 60-skin & 12-NPC pixel character generator (6 animations!)
  function buildSkinCanvas(d, anim) {
    const c = mk(32, 34), x = c.getContext('2d');
    const c1 = d.c1 || '#2f6e68', c2 = d.c2 || '#c96b44', c3 = d.c3 || '#f0c69e', c4 = d.c4 || '#423026', c5 = d.c5 || '#ffe066';
    const head = d.head || 'none', back = d.back || 'none', wp = d.weapon_prop || 'none', beard = d.beard || 'none';
    if (anim === 'death') {
      rect(x, 6, 22, 18, 7, c1); rect(x, 8, 21, 10, 4, c2); ell(x, 24, 24, 4, 3.8, c3);
      rect(x, 22, 20, 5, 3, c4); px(x, 23, 24, OUT); px(x, 25, 24, OUT); outline(c); return c;
    }
    let cx = 16, bob = 0, legL = 0, legR = 0, swing = false;
    if (anim === 'walk_1') { bob = -1; legL = -1; legR = 1; }
    else if (anim === 'walk_0') { legL = 1; legR = -1; }
    else if (anim === 'attack') { bob = 1; swing = true; }
    else if (anim === 'hurt') { cx = 15; bob = 1; }

    // Back layer
    if (back === 'wings_angel') { rect(x, 2, 10 + bob, 8, 10, lighten(c2, 0.35)); rect(x, 1, 8 + bob, 6, 7, '#fff'); rect(x, 22, 10 + bob, 8, 10, lighten(c2, 0.35)); rect(x, 25, 8 + bob, 6, 7, '#fff'); }
    else if (back === 'wings_demon' || back === 'wings_dragon') { rect(x, 1, 8 + bob, 9, 13, c2); rect(x, 0, 5 + bob, 5, 6, c4); rect(x, 22, 8 + bob, 9, 13, c2); rect(x, 27, 5 + bob, 5, 6, c4); }
    else if (back === 'wings_phoenix') { rect(x, 1, 9 + bob, 9, 11, c2); rect(x, 3, 7 + bob, 5, 9, c5); rect(x, 22, 9 + bob, 9, 11, c2); rect(x, 24, 7 + bob, 5, 9, c5); }
    else if (back === 'crystal_wings') { rect(x, 2, 8 + bob, 7, 13, c5); rect(x, 4, 11 + bob, 5, 8, c2); rect(x, 23, 8 + bob, 7, 13, c5); rect(x, 23, 11 + bob, 5, 8, c2); }
    else if (back === 'aura_ring') { for (let i = 0; i < 16; i++) { const a = Math.PI * 2 * i / 16; px(x, cx + Math.cos(a) * 10, 15 + bob + Math.sin(a) * 9, c5); } }
    else if (back === 'tentacles') { rect(x, 4, 14 + bob, 3, 12, c2); rect(x, 7, 17 + bob, 3, 10, c4); rect(x, 25, 14 + bob, 3, 12, c2); rect(x, 22, 17 + bob, 3, 10, c4); }
    else if (back === 'cape' || back === 'star_cape') {
      rect(x, cx - 7, 14 + bob, 14, 14, c2);
      if (back === 'star_cape') { px(x, cx - 5, 22 + bob, c5); px(x, cx + 4, 19 + bob, c5); px(x, cx, 25 + bob, c5); }
    } else if (back === 'cloak_fur') { rect(x, cx - 7, 13 + bob, 14, 13, c2); rect(x, cx - 8, 13 + bob, 16, 4, '#e8eff5'); }
    else if (back === 'backpack') rect(x, cx - 8, 15 + bob, 4, 9, '#7a502c');
    else if (back === 'quiver') { rect(x, cx - 8, 10 + bob, 3, 11, '#6e4425'); px(x, cx - 7, 9 + bob, '#f2f2f2'); }
    else if (back === 'katana_back') { for (let i = 0; i < 10; i++) rect(x, cx - 9 + i, 20 - i + bob, 2, 2, '#d4deeb'); }
    else if (back === 'banner') { rect(x, cx - 9, 4 + bob, 2, 20, '#5c3d24'); rect(x, cx - 13, 5 + bob, 5, 8, c2); }
    else if (back === 'shield') { rect(x, cx - 10, 16 + bob, 5, 8, c2); rect(x, cx - 9, 18 + bob, 3, 4, c5); }

    // Body
    rect(x, cx - 4, 25 + legL, 3, 6, lighten(c4, -0.25));
    rect(x, cx + 1, 25 + legR, 3, 6, lighten(c4, -0.25));
    rect(x, cx - 5, 16 + bob, 10, 10, c1);
    rect(x, cx - 4, 16 + bob, 8, 4, lighten(c1, 0.18));
    rect(x, cx - 5, 22 + bob, 10, 2, lighten(c4, -0.15));
    rect(x, cx - 1, 22 + bob, 2, 2, c5);
    rect(x, cx - 6, 15 + bob, 12, 3, c2);

    // Head
    ell(x, cx, 10 + bob, 4.6, 4.2, c3);
    const eyeCol = ['cyber_visor', 'skull', 'demon_horns', 'shadow_crown', 'chrono_ring'].includes(head) ? c5 : OUT;
    px(x, cx - 2, 11 + bob, eyeCol); px(x, cx + 2, 11 + bob, eyeCol);
    if (beard === 'short') rect(x, cx - 3, 13 + bob, 6, 2, c4);
    else if (beard === 'long') rect(x, cx - 3, 13 + bob, 6, 5, c4);

    // Headgear
    if (head === 'none') rect(x, cx - 5, 5 + bob, 10, 4, c4);
    else if (head === 'hood') { rect(x, cx - 6, 4 + bob, 12, 7, c4); rect(x, cx - 4, 8 + bob, 8, 4, c3); px(x, cx - 2, 11 + bob, eyeCol); px(x, cx + 2, 11 + bob, eyeCol); }
    else if (head === 'bandana') { rect(x, cx - 5, 5 + bob, 10, 4, c4); rect(x, cx - 6, 7 + bob, 12, 2, c2); }
    else if (head === 'helmet') { rect(x, cx - 6, 4 + bob, 12, 6, c4); rect(x, cx - 1, 2 + bob, 2, 3, c2); }
    else if (head === 'visor') { rect(x, cx - 6, 4 + bob, 12, 10, c4); rect(x, cx - 4, 9 + bob, 8, 2, OUT); rect(x, cx - 1, 2 + bob, 2, 3, c2); }
    else if (head === 'wizard') { rect(x, cx - 8, 6 + bob, 16, 2, c4); rect(x, cx - 4, 2 + bob, 8, 5, c4); rect(x, cx - 2, bob, 4, 3, c4); rect(x, cx - 4, 5 + bob, 8, 1, c5); }
    else if (head === 'horns' || head === 'demon_horns') { rect(x, cx - 6, 4 + bob, 12, 6, c4); rect(x, cx - 9, 1 + bob, 3, 5, head === 'demon_horns' ? c5 : '#d9d1c2'); rect(x, cx + 6, 1 + bob, 3, 5, head === 'demon_horns' ? c5 : '#d9d1c2'); }
    else if (['crown', 'shadow_crown', 'flame_crown', 'ice_crown'].includes(head)) { rect(x, cx - 5, 6 + bob, 10, 2, c4); rect(x, cx - 5, 3 + bob, 2, 3, c5); rect(x, cx - 1, 2 + bob, 2, 4, c5); rect(x, cx + 3, 3 + bob, 2, 3, c5); }
    else if (head === 'elf_ears') { rect(x, cx - 5, 4 + bob, 10, 4, c4); rect(x, cx - 8, 9 + bob, 3, 2, c3); rect(x, cx + 5, 9 + bob, 3, 2, c3); }
    else if (head === 'tricorn') { rect(x, cx - 8, 5 + bob, 16, 3, c4); rect(x, cx - 5, 2 + bob, 10, 3, c4); px(x, cx, 3 + bob, c5); }
    else if (head === 'miner') { rect(x, cx - 6, 4 + bob, 12, 4, c4); rect(x, cx - 1, 4 + bob, 3, 3, c5); }
    else if (head === 'viking') { rect(x, cx - 6, 4 + bob, 12, 5, c4); rect(x, cx - 8, 3 + bob, 2, 3, '#f2ede2'); rect(x, cx + 6, 3 + bob, 2, 3, '#f2ede2'); }
    else if (head === 'feathers') { rect(x, cx - 5, 5 + bob, 10, 3, c4); rect(x, cx - 2, 1 + bob, 2, 4, c2); rect(x, cx + 2, bob, 2, 5, c5); }
    else if (head === 'angel_halo' || head === 'chrono_ring') { rect(x, cx - 5, 5 + bob, 10, 4, c4); rect(x, cx - 5, 1 + bob, 10, 2, c5); }
    else if (head === 'samurai') { rect(x, cx - 7, 5 + bob, 14, 4, c4); rect(x, cx - 4, 2 + bob, 2, 3, c5); rect(x, cx + 2, 2 + bob, 2, 3, c5); }
    else if (head === 'turban') { ell(x, cx, 6 + bob, 6, 3.8, c4); rect(x, cx - 1, 5 + bob, 2, 2, c5); }
    else if (head === 'plague') { rect(x, cx - 6, 4 + bob, 12, 4, c4); rect(x, cx - 4, 8 + bob, 8, 5, '#e8dfd1'); rect(x, cx + 2, 10 + bob, 4, 2, '#d4c9b8'); }
    else if (head === 'fox') { rect(x, cx - 5, 5 + bob, 10, 4, c4); rect(x, cx - 5, 1 + bob, 3, 4, c4); rect(x, cx + 2, 1 + bob, 3, 4, c4); }
    else if (head === 'antlers') { rect(x, cx - 5, 5 + bob, 10, 4, c4); rect(x, cx - 8, bob, 2, 5, '#85603d'); rect(x, cx + 6, bob, 2, 5, '#85603d'); }
    else if (head === 'skull') { ell(x, cx, 10 + bob, 5, 4.5, '#ede6da'); rect(x, cx - 3, 9 + bob, 2, 2, OUT); rect(x, cx + 1, 9 + bob, 2, 2, OUT); }
    else if (['crystal_helm', 'dragon_helm', 'phoenix_crest'].includes(head)) { rect(x, cx - 6, 4 + bob, 12, 6, c4); rect(x, cx - 2, bob, 4, 5, c5); rect(x, cx - 8, 2 + bob, 2, 4, c5); rect(x, cx + 6, 2 + bob, 2, 4, c5); }
    else if (head === 'pharaoh') { rect(x, cx - 6, 4 + bob, 12, 4, c4); rect(x, cx - 7, 8 + bob, 2, 7, c2); rect(x, cx + 5, 8 + bob, 2, 7, c2); }
    else if (head === 'cyber_visor') { rect(x, cx - 5, 5 + bob, 10, 4, c4); rect(x, cx - 4, 9 + bob, 8, 2, c5); }

    // Held prop
    const wx = cx + (swing ? 8 : 6), wy = 16 + bob + (swing ? -2 : 0);
    if (wp === 'sword' || wp === 'katana') { rect(x, wx, wy - 7, 2, 10, wp === 'sword' ? '#dce6f2' : c5); rect(x, wx - 1, wy + 2, 4, 2, c5); }
    else if (wp === 'greatsword') { rect(x, wx, wy - 11, 3, 14, c5); rect(x, wx - 2, wy + 2, 7, 2, c2); }
    else if (wp === 'axe') { rect(x, wx, wy - 7, 2, 11, '#7d502d'); rect(x, wx + 1, wy - 7, 4, 4, '#c2ccd9'); }
    else if (wp === 'hammer') { rect(x, wx, wy - 6, 2, 10, '#7d502d'); rect(x, wx - 2, wy - 9, 6, 4, '#9aa5b5'); }
    else if (wp === 'pickaxe') { rect(x, wx, wy - 6, 2, 10, '#7d502d'); rect(x, wx - 2, wy - 8, 7, 2, '#b5c2d1'); }
    else if (wp === 'spear' || wp === 'trident') { rect(x, wx, wy - 10, 2, 15, '#7d502d'); rect(x, wp === 'trident' ? wx - 1 : wx, wy - 13, wp === 'trident' ? 4 : 2, 3, c5); }
    else if (wp === 'staff') { rect(x, wx, wy - 9, 2, 14, '#6e4b2e'); ell(x, wx + 1, wy - 10, 2.5, 2.5, c5); }
    else if (wp === 'wand') { rect(x, wx, wy - 5, 2, 8, '#7d502d'); px(x, wx + 1, wy - 6, c5); }
    else if (wp === 'bow') { rect(x, wx + 1, wy - 6, 2, 12, '#9c6739'); rect(x, wx, wy - 5, 1, 10, '#ede6d8'); }
    else if (wp === 'dagger') rect(x, wx, wy - 3, 2, 6, '#c9d4e0');
    else if (wp === 'scythe') { rect(x, wx, wy - 10, 2, 15, '#403747'); rect(x, wx - 4, wy - 11, 6, 3, c5); }
    else if (wp === 'lantern') { rect(x, wx, wy - 2, 4, 6, c5); rect(x, wx, wy - 3, 4, 1, OUT); }

    outline(c);
    if (anim === 'hurt') {
      const img = x.getImageData(0, 0, c.width, c.height), d2 = img.data;
      for (let i = 0; i < d2.length; i += 4) {
        if (d2[i + 3] > 20) { d2[i] = Math.min(255, d2[i] + 95); d2[i + 1] = d2[i + 1] * 0.55; d2[i + 2] = d2[i + 2] * 0.55; }
      }
      x.putImageData(img, 0, 0);
    }
    return c;
  }

  function makeEnemyFrames(id) {
    const map = {
      rabbit: [16, 16, '#e3dcd0', '#b8afa0', '#f2a0a0', 'ears'],
      deer: [24, 24, '#a37044', '#784e2c', '#f5ead6', 'ears'],
      slime: [20, 18, '#56b85a', '#37803c', '#e8ff99', 'slime'],
      beetle: [20, 18, '#3c5e8a', '#243b59', '#ffe066', 'horns'],
      wolf: [24, 20, '#707985', '#4d545e', '#ff5959', 'ears'],
      spore: [22, 22, '#8f56a3', '#5d336e', '#a2ff6b', 'cap'],
      frog: [22, 18, '#498a52', '#2e5c34', '#ffbf36', 'eyes'],
      golem: [28, 30, '#7d838c', '#51565e', '#59e6ff', 'golem'],
      boar: [24, 20, '#8ca3b5', '#5a6c7a', '#ffffff', 'tusks'],
      sentinel: [26, 30, '#606d78', '#39424a', '#4be3ff', 'golem'],
      boss_warden: [40, 44, '#4d754c', '#2e472d', '#7dff9d', 'boss'],
      boss_matriarch: [42, 42, '#6c3d82', '#3f214f', '#d2ff57', 'boss'],
      boss_echo: [44, 48, '#3e5d75', '#213442', '#5cf2ff', 'boss']
    };
    const [w, h, c1, c2, eye, kind] = map[id] || map.slime;
    return [0, 1].map(f => {
      const c = mk(w, h), x = c.getContext('2d');
      const cx = w / 2, cy = h * 0.58 + (f === 1 ? 1 : 0), rx = w * 0.34, ry = h * 0.28;
      ell(x, cx, cy, rx, ry, c2); ell(x, cx - 1, cy - 2, rx * 0.82, ry * 0.78, c1);
      if (kind === 'ears') { rect(x, cx - rx * 0.7, cy - ry - 4, 3, 5, c1); rect(x, cx + rx * 0.4, cy - ry - 4, 3, 5, c1); }
      else if (kind === 'cap') ell(x, cx, cy - ry * 0.6, rx * 1.1, ry * 0.6, lighten(c1, 0.16));
      else if (kind === 'boss') { rect(x, cx - rx * 0.85, cy - ry - 6, 5, 8, eye); rect(x, cx + rx * 0.55, cy - ry - 6, 5, 8, eye); ell(x, cx, cy, 4, 4, eye); }
      else if (kind === 'golem') { rect(x, cx - rx - 2, cy - 3, 4, 9, c2); rect(x, cx + rx - 2, cy - 3, 4, 9, c2); }
      const ey = Math.floor(cy - ry * 0.25);
      rect(x, cx - rx * 0.4, ey, 2, 2, eye); rect(x, cx + rx * 0.2, ey, 2, 2, eye);
      outline(c);
      return c;
    });
  }

  function makeItemCanvas(id) {
    const c = mk(16, 16), x = c.getContext('2d');
    if (id === 'wood') { rect(x, 3, 6, 10, 5, '#85542d'); rect(x, 3, 6, 10, 2, '#ad7342'); }
    else if (id === 'stick') { for (let i = 0; i < 9; i++) rect(x, 3 + i, 11 - i, 2, 2, '#8f5d34'); }
    else if (id === 'stone') { ell(x, 8, 9, 5, 4, '#848d9c'); ell(x, 7, 7, 3, 2, '#b8c2d1'); }
    else if (id === 'fiber') { rect(x, 4, 5, 2, 8, '#99ba59'); rect(x, 7, 4, 2, 9, '#bddb79'); rect(x, 10, 5, 2, 8, '#86a64b'); }
    else if (id === 'herb') { rect(x, 7, 8, 2, 6, '#3e8a4a'); ell(x, 5, 7, 3, 2, '#5ed672'); ell(x, 11, 7, 3, 2, '#5ed672'); ell(x, 8, 4, 2, 2, '#9bffb8'); }
    else if (id === 'iron_ore') { ell(x, 8, 9, 5, 4, '#606773'); rect(x, 6, 7, 3, 2, '#d48d59'); rect(x, 9, 10, 2, 2, '#f2b785'); }
    else if (id === 'iron_ingot') { rect(x, 3, 6, 10, 5, '#9da8b8'); rect(x, 4, 5, 8, 2, '#dce4f0'); }
    else if (id === 'crystal') { rect(x, 6, 2, 4, 12, '#49e2ff'); rect(x, 7, 3, 2, 9, '#d9fcff'); }
    else if (id === 'clay') ell(x, 8, 9, 5, 4, '#b8724b');
    else if (id === 'sand') ell(x, 8, 10, 5, 4, '#e0cb8d');
    else if (id === 'hide') { rect(x, 3, 4, 10, 8, '#9c6d49'); rect(x, 5, 6, 6, 4, '#c29067'); }
    else if (id === 'bone') { rect(x, 4, 7, 8, 2, '#f0ebdf'); ell(x, 4, 7, 2, 2, '#f0ebdf'); ell(x, 12, 9, 2, 2, '#f0ebdf'); }
    else if (id === 'spore') { ell(x, 8, 8, 4, 4, '#a35cd6'); px(x, 6, 6, '#b5ff70'); px(x, 10, 9, '#b5ff70'); }
    else if (id === 'rope') { ell(x, 8, 8, 5, 5, '#c4a062'); x.clearRect(6, 6, 4, 4); }
    else if (id === 'cloth') { rect(x, 3, 4, 10, 8, '#d9cfc1'); rect(x, 3, 7, 10, 2, '#bdb09f'); }
    else if (id === 'seeds') { rect(x, 5, 6, 2, 3, '#8f6236'); rect(x, 9, 8, 2, 3, '#a87845'); rect(x, 7, 10, 2, 2, '#6b8c42'); }
    else if (id === 'ancient_core' || id === 'relic_echo') { ell(x, 8, 8, 5, 5, '#248ca8'); ell(x, 8, 8, 3, 3, '#73f6ff'); px(x, 8, 7, '#fff'); }
    else if (id === 'relic_forest') { ell(x, 8, 8, 5, 5, '#2d8a4e'); ell(x, 8, 8, 3, 3, '#7affaa'); }
    else if (id === 'relic_swamp') { ell(x, 8, 8, 5, 5, '#7d3899'); ell(x, 8, 8, 3, 3, '#de85ff'); }
    else if (id === 'berries' || id === 'cooked_berries') { const bc = id === 'berries' ? '#e3394c' : '#a62639'; ell(x, 6, 9, 3, 3, bc); ell(x, 10, 8, 3, 3, bc); rect(x, 7, 4, 3, 2, '#4c9e47'); }
    else if (id === 'mushroom' || id === 'cooked_mushroom') { rect(x, 7, 9, 2, 5, '#e8dbc3'); ell(x, 8, 7, 5, 3, id === 'mushroom' ? '#d44a38' : '#9e5d38'); }
    else if (id === 'raw_meat' || id === 'cooked_meat') { ell(x, 8, 8, 5, 4, id === 'raw_meat' ? '#cf4a4a' : '#9e5831'); ell(x, 9, 8, 2, 2, '#f5dcd0'); }
    else if (id === 'raw_fish' || id === 'cooked_fish') { ell(x, 7, 8, 5, 3, id === 'raw_fish' ? '#60a9cf' : '#c98842'); rect(x, 11, 6, 3, 4, id === 'raw_fish' ? '#4c88ab' : '#a6672b'); }
    else if (id === 'stew') { rect(x, 3, 8, 10, 5, '#70472d'); ell(x, 8, 8, 5, 2, '#e08b36'); }
    else if (['dirty_water', 'clean_water', 'warm_tea', 'heal_potion', 'antidote', 'energy_elixir'].includes(id)) {
      const col = { dirty_water: '#6d7548', clean_water: '#57a6bd', warm_tea: '#d98b3d', heal_potion: '#e8465e', antidote: '#63e072', energy_elixir: '#ffd947' }[id];
      rect(x, 6, 2, 4, 3, '#b88a58'); ell(x, 8, 9, 4, 5, col); px(x, 6, 7, '#fff');
    } else if (id === 'torch') { rect(x, 7, 6, 2, 8, '#7a4f2d'); ell(x, 8, 4, 3, 3, '#ff8f2e'); px(x, 8, 4, '#ffe969'); }
    else if (id === 'wood_axe' || id === 'iron_axe') { for (let i = 0; i < 9; i++) rect(x, 3 + i, 12 - i, 2, 2, '#8a5832'); rect(x, 8, 2, 5, 5, id === 'wood_axe' ? '#a37549' : '#c2ccd9'); }
    else if (id === 'stone_pickaxe' || id === 'iron_pickaxe') { for (let i = 0; i < 9; i++) rect(x, 3 + i, 12 - i, 2, 2, '#8a5832'); rect(x, 5, 2, 8, 3, id === 'stone_pickaxe' ? '#8d96a6' : '#d2dce8'); }
    else if (id === 'fishing_rod') { for (let i = 0; i < 10; i++) px(x, 3 + i, 13 - i, '#8f5e34'); rect(x, 12, 4, 1, 7, '#dbe8f0'); }
    else if (id === 'bag_upgrade') { rect(x, 3, 5, 10, 8, '#99643a'); rect(x, 5, 3, 6, 2, '#6b4425'); rect(x, 7, 8, 2, 2, '#ffd15c'); }
    else if (id === 'stone_knife') { rect(x, 4, 10, 3, 3, '#7a4e2c'); rect(x, 7, 5, 5, 5, '#a8b2c2'); }
    else if (id === 'wood_spear') { for (let i = 0; i < 11; i++) px(x, 2 + i, 13 - i, '#8a5832'); rect(x, 11, 2, 3, 3, '#b8c2d1'); }
    else if (id === 'iron_sword') { rect(x, 3, 10, 3, 3, '#754d2b'); rect(x, 5, 9, 4, 2, '#e8c35f'); for (let i = 0; i < 7; i++) rect(x, 6 + i, 8 - i, 2, 2, '#d4deeb'); }
    else if (id === 'hunting_bow') { for (let i = 0; i < 9; i++) px(x, 5 + Math.round(Math.sin(i / 8 * Math.PI) * 5), 3 + i, '#9c6739'); rect(x, 5, 3, 1, 10, '#e6dfd3'); }
    else if (id === 'echo_staff') { for (let i = 0; i < 11; i++) rect(x, 3 + i, 12 - i, 2, 2, '#57463a'); ell(x, 12, 4, 3, 3, '#54f1ff'); }
    else if (['cloth_tunic', 'leather_armor', 'fur_cloak'].includes(id)) {
      const ac = id === 'cloth_tunic' ? '#7da889' : (id === 'leather_armor' ? '#9c633b' : '#d9d5cc');
      rect(x, 4, 4, 8, 9, ac); rect(x, 2, 4, 2, 4, ac); rect(x, 12, 4, 2, 4, ac);
    } else ell(x, 8, 8, 4, 4, '#c7d1de');
    outline(c);
    return c;
  }

  initTiles();

  root.Sprites = {
    tile(id, variant) {
      const alts = cache.tileAlts[id];
      if (alts) return alts[(variant >>> 0) % alts.length];
      return cache.tiles[id] || cache.tiles[GD.TILE.GRASS];
    },
    prop(type) {
      if (!cache.props[type]) cache.props[type] = makeProp(type);
      return cache.props[type];
    },
    building(id, level) {
      if (root.VillageCatalog.isVillageBuilding(id)) {
        const key = id + ':' + (level || 1);
        if (!cache.vbld[key]) cache.vbld[key] = makeVillageBuilding(id, level || 1);
        return cache.vbld[key];
      }
      if (!cache.buildings[id]) cache.buildings[id] = makeBasicBuilding(id);
      return cache.buildings[id];
    },
    buildingUrl(id, level) { return toUrl('b:' + id + ':' + (level || 1), this.building(id, level)); },
    enemy(id, frame) {
      if (!cache.enemies[id]) cache.enemies[id] = makeEnemyFrames(id);
      return cache.enemies[id][frame ? 1 : 0];
    },
    item(id) {
      if (!cache.items[id]) cache.items[id] = makeItemCanvas(id);
      return cache.items[id];
    },
    itemUrl(id) { return toUrl('i:' + id, this.item(id)); },
    skin(id, anim) {
      const key = id + ':' + (anim || 'idle');
      if (!cache.skins[key]) cache.skins[key] = buildSkinCanvas(root.SkinCatalog.getSkin(id), anim || 'idle');
      return cache.skins[key];
    },
    skinUrl(id, anim) { return toUrl('s:' + id + ':' + (anim || 'idle'), this.skin(id, anim)); },
    npc(id, frame) {
      const key = id + ':' + (frame ? 1 : 0);
      if (!cache.npcs[key]) {
        const d = root.VillageCatalog.getNpcDef(id);
        cache.npcs[key] = buildSkinCanvas({
          head: d.head,
          back: d.role === 'merchant' ? 'backpack' : (d.role === 'guard' ? 'shield' : 'none'),
          weapon_prop: d.role === 'blacksmith' ? 'hammer' : (d.role === 'guard' ? 'spear' : (d.role === 'alchemist' ? 'staff' : 'none')),
          beard: d.role === 'elder' ? 'long' : (d.role === 'blacksmith' ? 'short' : 'none'),
          c1: d.c1, c2: d.c2, c3: d.c3, c4: d.c4, c5: '#ffe066'
        }, frame ? 'walk_1' : 'walk_0');
      }
      return cache.npcs[key];
    },
    npcUrl(id) { return toUrl('n:' + id, this.npc(id, 0)); }
  };
})(window);
