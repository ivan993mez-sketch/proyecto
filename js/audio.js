/* Echoes of the Forgotten World — Procedural Web Audio Engine (iOS Safari safe) */
(function (root) {
  'use strict';

  const EXPLORE_SCALE = [220, 261.63, 293.66, 329.63, 392, 440, 329.63, 293.66];
  const NIGHT_SCALE = [196, 220, 261.63, 246.94, 174.61, 196, 220, 164.81];
  const COMBAT_SCALE = [146.83, 174.61, 220, 207.65, 164.81, 146.83, 130.81, 146.83];

  let ctx = null;
  let noiseBuf = null;
  let musicIdx = 0;
  let musicTimer = 0;
  let mood = 'explore';

  function ensureCtx() {
    if (!ctx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      ctx = new AC();
      const len = Math.floor(ctx.sampleRate * 0.4);
      noiseBuf = ctx.createBuffer(1, len, ctx.sampleRate);
      const data = noiseBuf.getChannelData(0);
      for (let i = 0; i < len; i++) data[i] = Math.random() * 2 - 1;
    }
    if (ctx.state === 'suspended') ctx.resume().catch(() => {});
    return ctx;
  }

  function settings() { return root.GameState ? root.GameState.settings : { muted: false, vol_music: 0.4, vol_sfx: 0.7 }; }

  function tone(freq0, freq1, dur, type, vol) {
    if (settings().muted || vol <= 0.005) return;
    const c = ensureCtx();
    if (!c) return;
    const now = c.currentTime;
    const osc = c.createOscillator();
    const gain = c.createGain();
    osc.type = type || 'sine';
    osc.frequency.setValueAtTime(freq0, now);
    if (freq1 !== freq0) osc.frequency.exponentialRampToValueAtTime(Math.max(30, freq1), now + dur);
    gain.gain.setValueAtTime(0.0001, now);
    gain.gain.linearRampToValueAtTime(vol, now + 0.015);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + dur);
    osc.connect(gain);
    gain.connect(c.destination);
    osc.start(now);
    osc.stop(now + dur + 0.02);
  }

  function noise(dur, vol, cutoff) {
    if (settings().muted || vol <= 0.005) return;
    const c = ensureCtx();
    if (!c || !noiseBuf) return;
    const now = c.currentTime;
    const src = c.createBufferSource();
    src.buffer = noiseBuf;
    const filt = c.createBiquadFilter();
    filt.type = 'lowpass';
    filt.frequency.value = cutoff || 1200;
    const gain = c.createGain();
    gain.gain.setValueAtTime(vol, now);
    gain.gain.exponentialRampToValueAtTime(0.0001, now + dur);
    src.connect(filt);
    filt.connect(gain);
    gain.connect(c.destination);
    src.start(now);
    src.stop(now + dur + 0.02);
  }

  function play(name) {
    const sfxVol = (settings().vol_sfx != null ? settings().vol_sfx : 0.7) * 0.22;
    switch (name) {
      case 'step': noise(0.05, sfxVol * 0.28, 700); break;
      case 'chop': tone(135, 58, 0.13, 'triangle', sfxVol); noise(0.08, sfxVol * 0.4, 900); break;
      case 'mine': tone(460, 150, 0.15, 'square', sfxVol * 0.65); noise(0.07, sfxVol * 0.4, 2400); break;
      case 'pickup': tone(540, 920, 0.1, 'sine', sfxVol * 0.75); break;
      case 'hit': tone(190, 52, 0.12, 'sawtooth', sfxVol * 0.85); break;
      case 'hurt': tone(250, 92, 0.18, 'sawtooth', sfxVol * 0.8); break;
      case 'attack': noise(0.09, sfxVol * 0.6, 1800); break;
      case 'bow': tone(410, 190, 0.11, 'triangle', sfxVol * 0.7); break;
      case 'magic': tone(460, 980, 0.22, 'sine', sfxVol * 0.65); break;
      case 'dodge': noise(0.12, sfxVol * 0.45, 950); break;
      case 'build': tone(210, 95, 0.16, 'triangle', sfxVol * 0.9); break;
      case 'craft':
        tone(392, 392, 0.18, 'triangle', sfxVol * 0.6);
        setTimeout(() => tone(523.25, 523.25, 0.2, 'triangle', sfxVol * 0.6), 60);
        setTimeout(() => tone(659.25, 659.25, 0.26, 'triangle', sfxVol * 0.55), 120);
        break;
      case 'level_up':
      case 'quest_done':
        [392, 493.88, 587.33, 783.99].forEach((f, i) =>
          setTimeout(() => tone(f, f, 0.22, 'triangle', sfxVol * 0.65), i * 85)
        );
        break;
      case 'eat': noise(0.12, sfxVol * 0.45, 1100); break;
      case 'drink': tone(340, 620, 0.14, 'sine', sfxVol * 0.6); break;
      case 'splash': noise(0.24, sfxVol * 0.55, 1500); break;
      case 'thunder': noise(0.38, sfxVol * 0.95, 360); break;
      case 'death': tone(260, 58, 0.6, 'sawtooth', sfxVol * 0.85); break;
      case 'ui_click': tone(640, 600, 0.045, 'square', sfxVol * 0.35); break;
      case 'ui_open': tone(400, 560, 0.07, 'sine', sfxVol * 0.4); break;
      case 'ui_error': tone(210, 140, 0.12, 'sawtooth', sfxVol * 0.45); break;
      default: break;
    }
  }

  function tickMusic(dt) {
    if (settings().muted || !ctx || ctx.state !== 'running') return;
    const mv = (settings().vol_music != null ? settings().vol_music : 0.4) * 0.09;
    if (mv <= 0.002) return;
    musicTimer -= dt;
    if (musicTimer > 0) return;
    const sc = mood === 'combat' ? COMBAT_SCALE : (mood === 'night' ? NIGHT_SCALE : EXPLORE_SCALE);
    let f = sc[musicIdx % sc.length];
    musicIdx++;
    if (musicIdx % 4 === 0 && mood !== 'combat') f *= 0.5;
    tone(f, f, mood === 'combat' ? 0.34 : 1.5, 'triangle', mv);
    musicTimer = mood === 'combat' ? 0.55 : (mood === 'night' ? 2.6 : 2.1);
  }

  root.AudioFX = {
    unlock: ensureCtx,
    play,
    tickMusic,
    setMood(m) { mood = m; }
  };
})(window);
