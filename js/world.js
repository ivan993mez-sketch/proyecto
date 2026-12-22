/* Echoes of the Forgotten World — Seeded Multi-Biome World & Dungeon Generator */
(function (root) {
  'use strict';

  const GD = root.GameData;
  const T = GD.TILE, B = GD.BIOME, P = GD.PROP;

  function hash2(x, y, seed) {
    let n = Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(seed, 1442695041);
    n = (n ^ (n >>> 13)) >>> 0;
    n = Math.imul(n, 1274126177) >>> 0;
    return ((n ^ (n >>> 16)) >>> 0) / 4294967296;
  }

  function valueNoise(x, y, seed, scale) {
    const sx = x * scale, sy = y * scale;
    const x0 = Math.floor(sx), y0 = Math.floor(sy);
    const fx = sx - x0, fy = sy - y0;
    const ux = fx * fx * (3 - 2 * fx), uy = fy * fy * (3 - 2 * fy);
    const a = hash2(x0, y0, seed), b = hash2(x0 + 1, y0, seed);
    const c = hash2(x0, y0 + 1, seed), d = hash2(x0 + 1, y0 + 1, seed);
    return (a + (b - a) * ux) + ((c + (d - c) * ux) - (a + (b - a) * ux)) * uy;
  }

  function fbm(x, y, seed) {
    return (valueNoise(x, y, seed, 0.06) * 0.65 + valueNoise(x, y, seed + 31, 0.12) * 0.35) * 2 - 1;
  }

  function makeRng(seed) {
    let s = (seed >>> 0) || 1;
    return () => { s = (Math.imul(s, 1664525) + 1013904223) >>> 0; return s / 4294967296; };
  }

  class WorldGen {
    constructor() {
      this.w = GD.WORLD_W;
      this.h = GD.WORLD_H;
      this.tiles = new Uint8Array(this.w * this.h);
      this.biomes = new Uint8Array(this.w * this.h);
      this.props = new Uint8Array(this.w * this.h);
      this.propMeta = {};
      this.explored = new Uint8Array(Math.ceil((this.w * this.h) / 8));
      this.npcPos = { x: 0, y: 0 };
      this.landmarks = [];
    }

    generateOverworld(seed, state) {
      this.w = GD.WORLD_W; this.h = GD.WORLD_H;
      this.tiles = new Uint8Array(this.w * this.h);
      this.biomes = new Uint8Array(this.w * this.h);
      this.props = new Uint8Array(this.w * this.h);
      this.propMeta = {};
      this.explored = new Uint8Array(Math.ceil((this.w * this.h) / 8));

      if (state.exploredB64) {
        try {
          const bin = atob(state.exploredB64);
          if (bin.length === this.explored.length) {
            for (let i = 0; i < bin.length; i++) this.explored[i] = bin.charCodeAt(i);
          }
        } catch (e) {}
      }

      const rng = makeRng(seed + 42);
      const cx = Math.floor(this.w / 2), cy = Math.floor(this.h / 2);

      for (let y = 0; y < this.h; y++) {
        for (let x = 0; x < this.w; x++) {
          const idx = y * this.w + x;
          const dx = x - cx, dy = y - cy;
          const dist = Math.hypot(dx, dy);
          const elev = fbm(x, y, seed);
          const moist = fbm(x, y, seed + 777);

          if (x < 3 || y < 3 || x >= this.w - 3 || y >= this.h - 3) {
            this.biomes[idx] = B.FOREST; this.tiles[idx] = T.DEEP_WATER; continue;
          }
          if (x < 5 || y < 5 || x >= this.w - 5 || y >= this.h - 5) {
            this.biomes[idx] = B.FOREST; this.tiles[idx] = T.WATER; continue;
          }
          let b = B.FOREST;
          if (dist < 16) b = B.FOREST;
          else if (dx < -20 + elev * 8 && Math.abs(dy) < 22) b = B.WASTELAND;
          else if (dy > 16 + moist * 6 && dx > -24) b = B.SWAMP;
          else if (dy < -14 + elev * 6 && dx < 4) b = B.MOUNTAIN;
          else if (dy < -12 + elev * 6 && dx >= 4) b = B.SNOW;
          else if (dx > 12 + moist * 6) b = B.MEADOW;
          this.biomes[idx] = b;

          if (dist > 11 && elev < -0.44) this.tiles[idx] = T.WATER;
          else if (dist > 11 && elev < -0.37 && b === B.FOREST) this.tiles[idx] = T.SAND;
          else {
            this.tiles[idx] = [T.GRASS, T.MEADOW_GRASS, T.SWAMP_MUD, T.MOUNTAIN_ROCK, T.SNOW, T.WASTELAND_DIRT][b] || T.GRASS;
          }
        }
      }

      const camp = [cx + 15, cy + 1];
      const shF = [cx, cy - 25], shS = [cx + 2, cy + 28], shE = [cx - 28, cy + 2];
      const mnt = [cx - 20, cy - 20], snw = [cx + 22, cy - 22];
      this.carveRoad([cx, cy], camp);
      this.carveRoad([cx, cy], shF);
      this.carveRoad([cx, cy], shS);
      this.carveRoad([cx, cy], shE);
      this.carveRoad(shF, mnt);
      this.carveRoad(camp, snw);

      // Hand-balanced starting clearing
      this.clearArea(cx, cy, 5, T.GRASS);
      this.clearArea(cx, cy - 3, 2, T.RUIN_FLOOR);
      this.setProp(cx, cy - 4, P.ANCIENT_ARCH, 9999);
      this.setProp(cx - 4, cy - 1, P.WATER_SPRING, 9999);
      this.setProp(cx + 2, cy - 2, P.LORE_NOTE, 1, { note_id: 'note_1' });
      this.setProp(cx - 2, cy + 2, P.STICK_PICKUP, 1);
      this.setProp(cx + 2, cy + 2, P.STICK_PICKUP, 1);
      this.setProp(cx + 3, cy + 1, P.STICK_PICKUP, 1);
      this.setProp(cx - 3, cy + 3, P.STONE_PICKUP, 1);
      this.setProp(cx + 1, cy + 4, P.STONE_PICKUP, 1);
      this.setProp(cx + 4, cy - 2, P.BERRY_BUSH, 2);
      this.setProp(cx - 4, cy + 2, P.BERRY_BUSH, 2);
      this.setProp(cx + 3, cy + 3, P.FIBER_PLANT, 1);
      this.setProp(cx - 2, cy + 4, P.FIBER_PLANT, 1);
      this.setProp(cx + 5, cy, P.OAK_TREE, 4);
      this.setProp(cx - 5, cy - 2, P.OAK_TREE, 4);
      this.setProp(cx - 5, cy + 4, P.PINE_TREE, 4);

      // Village square / camp
      this.clearArea(camp[0], camp[1], 4, T.DIRT_ROAD);
      this.npcPos = { x: camp[0] * GD.TILE_SIZE + 12, y: camp[1] * GD.TILE_SIZE + 12 };
      this.setProp(camp[0] + 2, camp[1] - 2, P.ANCIENT_PILLAR, 9999);
      this.setProp(camp[0] - 2, camp[1] + 2, P.BERRY_BUSH, 2);
      this.setProp(camp[0] + 3, camp[1] + 2, P.WATER_SPRING, 9999);

      // 3 Shrines & Lore Notes
      this.placeShrine(shF, P.SHRINE_FOREST, 'shrine_forest');
      this.placeShrine(shS, P.SHRINE_SWAMP, 'shrine_swamp');
      this.placeShrine(shE, P.SHRINE_ECHO, 'shrine_echo');
      this.setProp(mnt[0] + 2, mnt[1] + 2, P.LORE_NOTE, 1, { note_id: 'note_2' });
      this.setProp(shS[0] - 3, shS[1] - 2, P.LORE_NOTE, 1, { note_id: 'note_3' });
      this.setProp(shE[0] + 3, shE[1] + 3, P.LORE_NOTE, 1, { note_id: 'note_4' });

      // Biome props
      for (let y = 6; y < this.h - 6; y++) {
        for (let x = 6; x < this.w - 6; x++) {
          const idx = y * this.w + x;
          if (this.props[idx] !== P.NONE) continue;
          const t = this.tiles[idx];
          if (t === T.WATER || t === T.DEEP_WATER || t === T.DIRT_ROAD || t === T.WOOD_BRIDGE || t === T.RUIN_FLOOR) continue;
          if (Math.hypot(x - cx, y - cy) < 6.5 || Math.hypot(x - camp[0], y - camp[1]) < 4.5) continue;
          if (Math.hypot(x - shF[0], y - shF[1]) < 4.5 || Math.hypot(x - shS[0], y - shS[1]) < 4.5 || Math.hypot(x - shE[0], y - shE[1]) < 4.5) continue;
          const b = this.biomes[idx], r = rng();
          if (b === B.FOREST) {
            if (r < 0.095) this.setProp(x, y, P.OAK_TREE, 4);
            else if (r < 0.145) this.setProp(x, y, P.PINE_TREE, 4);
            else if (r < 0.175) this.setProp(x, y, P.BERRY_BUSH, 2);
            else if (r < 0.195) this.setProp(x, y, P.STICK_PICKUP, 1);
            else if (r < 0.212) this.setProp(x, y, P.STONE_PICKUP, 1);
            else if (r < 0.23) this.setProp(x, y, P.FIBER_PLANT, 1);
            else if (r < 0.245) this.setProp(x, y, P.MUSHROOM_PATCH, 1);
            else if (r < 0.258) this.setProp(x, y, P.ROCK_NODE, 4);
            else if (r < 0.268) this.setProp(x, y, P.HERB_PLANT, 1);
            else if (r < 0.278) this.setProp(x, y, P.FLOWER_PATCH, 0);
            else if (r < 0.286) this.setProp(x, y, P.STUMP, 2);
            else if (r < 0.292) this.setProp(x, y, P.FALLEN_LOG, 2);
          } else if (b === B.MEADOW) {
            if (r < 0.03) this.setProp(x, y, P.OAK_TREE, 4);
            else if (r < 0.075) this.setProp(x, y, P.BERRY_BUSH, 2);
            else if (r < 0.115) this.setProp(x, y, P.FIBER_PLANT, 1);
            else if (r < 0.15) this.setProp(x, y, P.HERB_PLANT, 1);
            else if (r < 0.195) this.setProp(x, y, P.FLOWER_PATCH, 0);
            else if (r < 0.215) this.setProp(x, y, P.STICK_PICKUP, 1);
            else if (r < 0.228) this.setProp(x, y, P.CLAY_NODE, 3);
            else if (r < 0.238) this.setProp(x, y, P.SAND_NODE, 3);
          } else if (b === B.SWAMP) {
            if (r < 0.08) this.setProp(x, y, P.SWAMP_TREE, 4);
            else if (r < 0.125) this.setProp(x, y, P.MUSHROOM_PATCH, 1);
            else if (r < 0.16) this.setProp(x, y, P.HERB_PLANT, 1);
            else if (r < 0.185) this.setProp(x, y, P.CLAY_NODE, 3);
            else if (r < 0.205) this.setProp(x, y, P.FIBER_PLANT, 1);
            else if (r < 0.216) this.setProp(x, y, P.CRYSTAL_NODE, 5);
            else if (r < 0.224) this.setProp(x, y, P.DEAD_TREE, 3);
          } else if (b === B.MOUNTAIN) {
            if (r < 0.085) this.setProp(x, y, P.ROCK_NODE, 4);
            else if (r < 0.135) this.setProp(x, y, P.IRON_ORE, 5);
            else if (r < 0.155) this.setProp(x, y, P.CLAY_NODE, 3);
            else if (r < 0.175) this.setProp(x, y, P.STONE_PICKUP, 1);
            else if (r < 0.192) this.setProp(x, y, P.PINE_TREE, 4);
            else if (r < 0.204) this.setProp(x, y, P.CRYSTAL_NODE, 5);
          } else if (b === B.SNOW) {
            if (r < 0.095) this.setProp(x, y, P.SNOW_TREE, 4);
            else if (r < 0.125) this.setProp(x, y, P.ROCK_NODE, 4);
            else if (r < 0.145) this.setProp(x, y, P.IRON_ORE, 5);
            else if (r < 0.162) this.setProp(x, y, P.CRYSTAL_NODE, 5);
            else if (r < 0.175) this.setProp(x, y, P.BERRY_BUSH, 2);
          } else if (b === B.WASTELAND) {
            if (r < 0.045) this.setProp(x, y, P.DEAD_TREE, 3);
            else if (r < 0.075) this.setProp(x, y, P.ROCK_NODE, 4);
            else if (r < 0.10) this.setProp(x, y, P.CRYSTAL_NODE, 5);
            else if (r < 0.115) this.setProp(x, y, P.IRON_ORE, 5);
            else if (r < 0.128) this.setProp(x, y, P.ANCIENT_PILLAR, 9999);
            else if (r < 0.14) this.setProp(x, y, P.SAND_NODE, 3);
          }
        }
      }

      this.landmarks = [
        { id: 'origin', name_ru: 'Древняя арка', name_en: 'Ancient Arch', tx: cx, ty: cy, color: '#5ce8ff' },
        { id: 'camp', name_ru: 'Деревня «Рассвет»', name_en: 'Dawnrest Village', tx: camp[0], ty: camp[1], color: '#ffbd47' },
        { id: 'shrine_forest', name_ru: 'Святилище Рощи', name_en: 'Grove Shrine', tx: shF[0], ty: shF[1], color: '#54f08c' },
        { id: 'shrine_swamp', name_ru: 'Затопленный Алтарь', name_en: 'Sunken Altar', tx: shS[0], ty: shS[1], color: '#c270ff' },
        { id: 'shrine_echo', name_ru: 'Ядро Эха', name_en: 'Echo Core', tx: shE[0], ty: shE[1], color: '#4be3ff' }
      ];

      for (const k in state.harvestedNodes) {
        const [hx, hy] = k.split(',').map(Number);
        if (hx >= 0 && hy >= 0 && hx < this.w && hy < this.h) this.props[hy * this.w + hx] = P.NONE;
      }
    }

    generateDungeon() {
      this.w = 24; this.h = 24;
      this.tiles = new Uint8Array(this.w * this.h);
      this.biomes = new Uint8Array(this.w * this.h).fill(B.DUNGEON);
      this.props = new Uint8Array(this.w * this.h);
      this.propMeta = {};
      this.landmarks = [];
      for (let y = 0; y < this.h; y++) {
        for (let x = 0; x < this.w; x++) {
          this.tiles[y * this.w + x] = (x <= 1 || y <= 1 || x >= this.w - 2 || y >= this.h - 2) ? T.DUNGEON_WALL : T.DUNGEON_FLOOR;
        }
      }
      [[6, 7], [17, 7], [6, 16], [17, 16]].forEach(([px, py]) => this.setProp(px, py, P.ANCIENT_PILLAR, 9999));
      this.setProp(4, 12, P.CRYSTAL_NODE, 4);
      this.setProp(19, 12, P.CRYSTAL_NODE, 4);
      this.setProp(12, 20, P.SHRINE_ECHO, 9999, { shrine_id: 'exit' });
    }

    placeShrine(pt, ptype, sid) {
      this.clearArea(pt[0], pt[1], 4, T.RUIN_FLOOR);
      this.setProp(pt[0], pt[1], ptype, 9999, { shrine_id: sid });
      this.setProp(pt[0] - 3, pt[1] - 2, P.ANCIENT_PILLAR, 9999);
      this.setProp(pt[0] + 3, pt[1] - 2, P.ANCIENT_PILLAR, 9999);
    }

    clearArea(cx, cy, r, fill) {
      for (let y = Math.max(2, cy - r); y <= Math.min(this.h - 2, cy + r); y++) {
        for (let x = Math.max(2, cx - r); x <= Math.min(this.w - 2, cx + r); x++) {
          if (Math.hypot(x - cx, y - cy) <= r + 0.35) {
            const idx = y * this.w + x;
            this.tiles[idx] = fill; this.props[idx] = P.NONE;
          }
        }
      }
    }

    carveRoad(a, b) {
      const steps = Math.ceil(Math.hypot(b[0] - a[0], b[1] - a[1]) * 1.4) + 1;
      for (let i = 0; i <= steps; i++) {
        const t = i / steps;
        const px = Math.round(a[0] + (b[0] - a[0]) * t);
        const py = Math.round(a[1] + (b[1] - a[1]) * t);
        for (let dy = -1; dy <= 1; dy++) {
          for (let dx = -1; dx <= 1; dx++) {
            const tx = Math.max(4, Math.min(this.w - 5, px + dx));
            const ty = Math.max(4, Math.min(this.h - 5, py + dy));
            const idx = ty * this.w + tx;
            if (this.tiles[idx] === T.WATER || this.tiles[idx] === T.DEEP_WATER) this.tiles[idx] = T.WOOD_BRIDGE;
            else if (Math.abs(dx) + Math.abs(dy) <= 1) this.tiles[idx] = T.DIRT_ROAD;
            this.props[idx] = P.NONE;
          }
        }
      }
    }

    setProp(tx, ty, ptype, hp, extra) {
      if (tx < 0 || ty < 0 || tx >= this.w || ty >= this.h) return;
      this.props[ty * this.w + tx] = ptype;
      this.propMeta[tx + ',' + ty] = Object.assign({ hp, max_hp: hp }, extra || {});
    }

    getTile(tx, ty) { return (tx < 0 || ty < 0 || tx >= this.w || ty >= this.h) ? T.DEEP_WATER : this.tiles[ty * this.w + tx]; }
    getBiome(tx, ty) { return (tx < 0 || ty < 0 || tx >= this.w || ty >= this.h) ? B.FOREST : this.biomes[ty * this.w + tx]; }
    getProp(tx, ty) { return (tx < 0 || ty < 0 || tx >= this.w || ty >= this.h) ? P.NONE : this.props[ty * this.w + tx]; }
    isWater(tx, ty) { const t = this.getTile(tx, ty); return t === T.WATER || t === T.DEEP_WATER; }
    isTileSolid(tx, ty) {
      const t = this.getTile(tx, ty);
      if (t === T.WATER || t === T.DEEP_WATER || t === T.DUNGEON_WALL) return true;
      const p = this.getProp(tx, ty);
      return p === P.OAK_TREE || p === P.PINE_TREE || p === P.SNOW_TREE || p === P.SWAMP_TREE ||
        p === P.DEAD_TREE || p === P.ROCK_NODE || p === P.IRON_ORE || p === P.CRYSTAL_NODE ||
        p === P.ANCIENT_PILLAR || p === P.ANCIENT_ARCH || p === P.WATER_SPRING;
    }

    revealAround(tx, ty, r) {
      if (root.GameState.inDungeonId) return false;
      let changed = false;
      const r2 = r * r;
      for (let y = Math.max(0, ty - r); y <= Math.min(this.h - 1, ty + r); y++) {
        for (let x = Math.max(0, tx - r); x <= Math.min(this.w - 1, tx + r); x++) {
          if ((x - tx) * (x - tx) + (y - ty) * (y - ty) <= r2) {
            const idx = y * this.w + x, bi = idx >> 3, bit = 1 << (idx & 7);
            if ((this.explored[bi] & bit) === 0) { this.explored[bi] |= bit; changed = true; }
          }
        }
      }
      return changed;
    }
    isExplored(tx, ty) {
      if (root.GameState.inDungeonId) return true;
      const idx = ty * this.w + tx;
      return (this.explored[idx >> 3] & (1 << (idx & 7))) !== 0;
    }
    saveExplored(state) {
      if (state.inDungeonId) return;
      let bin = '';
      for (let i = 0; i < this.explored.length; i++) bin += String.fromCharCode(this.explored[i]);
      try { state.exploredB64 = btoa(bin); } catch (e) {}
    }
  }

  root.WorldGen = WorldGen;
})(window);
