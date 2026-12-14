/* ==========================================================================
   Marina — Second Chance Casino (High or Low + Autonomous Rig + 8-Sheet QA)
   Zero-dependency HTML5 Canvas2D & Web Audio implementation matching
   cutout_manifest.json and sheets_manifest.json
   ========================================================================== */

(() => {
  'use strict';

  const STAGE_W = 1280;
  const STAGE_H = 720;
  const VISIT_STORAGE_KEY = 'marina_second_chance_last_visit_v1';

  const PRIORITY_SHEETS = [
    { id: 'idle_breathing', label: 'Idle Breathing', category: 'Idle', defaultPath: 'Idle/idle_breathing.png', defaultFps: 8, loop: true },
    { id: 'idle_blink', label: 'Idle Blink', category: 'Idle', defaultPath: 'Idle/idle_blink.png', defaultFps: 10, loop: true },
    { id: 'interaction_talking', label: 'Interaction Talking', category: 'Interaction', defaultPath: 'Interaction/interaction_talking.png', defaultFps: 10, loop: true },
    { id: 'gameplay_grab_cup', label: 'Gameplay Grab Cup', category: 'Gameplay', defaultPath: 'Gameplay/gameplay_grab_cup.png', defaultFps: 10, loop: false },
    { id: 'gameplay_shake_loop', label: 'Gameplay Shake Loop', category: 'Gameplay', defaultPath: 'Gameplay/gameplay_shake_loop.png', defaultFps: 12, loop: true },
    { id: 'gameplay_reveal', label: 'Gameplay Reveal', category: 'Gameplay', defaultPath: 'Gameplay/gameplay_reveal.png', defaultFps: 10, loop: false },
    { id: 'reaction_player_win', label: 'Reaction Player Win', category: 'Reaction', defaultPath: 'Reaction/reaction_player_win.png', defaultFps: 10, loop: false },
    { id: 'reaction_player_lose', label: 'Reaction Player Lose', category: 'Reaction', defaultPath: 'Reaction/reaction_player_lose.png', defaultFps: 10, loop: false },
  ];

  const DEFAULT_ANCHORS = {
    nose: { x: 627, y: 245 },
    brooch: { x: 691, y: 410 },
    cupCenter: { x: 640, y: 632 },
    cupReveal: { x: 870, y: 446 }, // 68%, 62%
    diceZone: { x: 525, y: 583, w: 230, h: 108 }, // 41-59%, 81-96%
  };

  // Explode offsets for inspector mode (spreads parts cleanly within 16:9 viewport)
  const EXPLODE_VECTORS = {
    ponytail: { x: 155, y: -10 },
    torso: { x: 0, y: 65 },
    arm_invite: { x: -165, y: 35 },
    arm_cup_grip: { x: 175, y: 45 },
    arm_cup_rest: { x: 165, y: 45 },
    arm_cup_reveal: { x: 185, y: 10 },
    head_base: { x: 0, y: -32 },
    eye_whites: { x: -135, y: -28 },
    star_pupils: { x: 0, y: -56 },
    eyes_open: { x: 135, y: -28 },
    eyes_half: { x: 135, y: -28 },
    eyes_closed: { x: 135, y: -28 },
    eyes_wink: { x: 135, y: -28 },
    eyes_surprised: { x: 135, y: -28 },
    eyes_angry: { x: 135, y: -28 },
    eyes_smug: { x: 135, y: -28 },
    mouth_smile: { x: 0, y: 12 },
    mouth_closed: { x: 0, y: 12 },
    mouth_talk_e: { x: 0, y: 12 },
    mouth_talk_a: { x: 0, y: 12 },
    mouth_talk_o: { x: 0, y: 12 },
    mouth_happy: { x: 0, y: 12 },
    front_hair: { x: -135, y: -15 },
    cup: { x: 15, y: 115 },
    chip_red: { x: 175, y: 95 },
  };

  // =========================================================================
  // Utility helpers
  // =========================================================================
  const clamp = (v, lo, hi) => Math.max(lo, Math.min(hi, v));
  const lerp = (a, b, t) => a + (b - a) * t;
  const easeOutCubic = (t) => 1 - Math.pow(1 - clamp(t, 0, 1), 3);
  const easeInOutCubic = (t) => {
    const x = clamp(t, 0, 1);
    return x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2;
  };
  const randRange = (lo, hi) => lo + Math.random() * (hi - lo);
  const pick = (arr) => arr[Math.floor(Math.random() * arr.length)];
  const formatMoney = (n) => '$' + Math.max(0, Math.round(n)).toLocaleString('en-US');

  function loadImage(url) {
    return new Promise((resolve) => {
      const img = new Image();
      if (location.protocol !== 'file:') img.crossOrigin = 'anonymous';
      img.onload = () => resolve(img);
      img.onerror = () => resolve(null);
      const key = url.split('?')[0].replace(/^\.\//, '');
      img.src = window.MARINA_PACK?.[key] || (location.protocol === 'file:' ? url.split('?')[0] : url);
    });
  }

  function withCacheBust(url, bustToken) {
    if (!url) return url;
    const sep = url.includes('?') ? '&' : '?';
    return `${url}${sep}t=${bustToken}`;
  }

  // =========================================================================
  // Procedural Web Audio Casino SFX Engine
  // =========================================================================
  class CasinoAudio {
    constructor() {
      this.enabled = true;
      this.ctx = null;
      this.lastBlipAt = 0;
    }

    _ensure() {
      if (!this.enabled) return null;
      if (!this.ctx) {
        const AC = window.AudioContext || window.webkitAudioContext;
        if (!AC) return null;
        try {
          this.ctx = new AC();
        } catch {
          return null;
        }
      }
      if (this.ctx.state === 'suspended') {
        this.ctx.resume().catch(() => {});
      }
      return this.ctx;
    }

    playHover() {
      const ctx = this._ensure();
      if (!ctx) return;
      const t = ctx.currentTime;
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(640, t);
      osc.frequency.exponentialRampToValueAtTime(860, t + 0.045);
      gain.gain.setValueAtTime(0.035, t);
      gain.gain.exponentialRampToValueAtTime(0.001, t + 0.055);
      osc.connect(gain).connect(ctx.destination);
      osc.start(t);
      osc.stop(t + 0.06);
    }

    playChip() {
      const ctx = this._ensure();
      if (!ctx) return;
      const t = ctx.currentTime;
      [1820, 2680].forEach((freq, idx) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(freq, t + idx * 0.015);
        osc.frequency.exponentialRampToValueAtTime(freq * 0.85, t + 0.07 + idx * 0.015);
        gain.gain.setValueAtTime(0.055, t + idx * 0.015);
        gain.gain.exponentialRampToValueAtTime(0.001, t + 0.08 + idx * 0.015);
        osc.connect(gain).connect(ctx.destination);
        osc.start(t + idx * 0.015);
        osc.stop(t + 0.09 + idx * 0.015);
      });
    }

    playThud(pitch = 135) {
      const ctx = this._ensure();
      if (!ctx) return;
      const t = ctx.currentTime;
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(pitch, t);
      osc.frequency.exponentialRampToValueAtTime(42, t + 0.12);
      gain.gain.setValueAtTime(0.16, t);
      gain.gain.exponentialRampToValueAtTime(0.001, t + 0.14);
      osc.connect(gain).connect(ctx.destination);
      osc.start(t);
      osc.stop(t + 0.15);
    }

    playRattle() {
      const ctx = this._ensure();
      if (!ctx) return;
      const t = ctx.currentTime;
      const buf = ctx.createBuffer(1, Math.floor(ctx.sampleRate * 0.045), ctx.sampleRate);
      const data = buf.getChannelData(0);
      for (let i = 0; i < data.length; i++) {
        data[i] = (Math.random() * 2 - 1) * Math.exp(-i / (data.length * 0.35));
      }
      const src = ctx.createBufferSource();
      src.buffer = buf;
      const filter = ctx.createBiquadFilter();
      filter.type = 'bandpass';
      filter.frequency.setValueAtTime(randRange(1400, 2600), t);
      filter.Q.setValueAtTime(2.6, t);
      const gain = ctx.createGain();
      gain.gain.setValueAtTime(0.09, t);
      gain.gain.exponentialRampToValueAtTime(0.001, t + 0.045);
      src.connect(filter).connect(gain).connect(ctx.destination);
      src.start(t);
    }

    playDiceClatter() {
      const ctx = this._ensure();
      if (!ctx) return;
      for (let i = 0; i < 4; i++) {
        setTimeout(() => this.playRattle(), i * 62);
      }
    }

    playFingerTap() {
      const ctx = this._ensure();
      if (!ctx) return;
      const t = ctx.currentTime;
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'triangle';
      osc.frequency.setValueAtTime(520, t);
      osc.frequency.exponentialRampToValueAtTime(190, t + 0.032);
      gain.gain.setValueAtTime(0.045, t);
      gain.gain.exponentialRampToValueAtTime(0.001, t + 0.036);
      osc.connect(gain).connect(ctx.destination);
      osc.start(t);
      osc.stop(t + 0.04);
    }

    playWin(isRelief = false) {
      const ctx = this._ensure();
      if (!ctx) return;
      const t = ctx.currentTime;
      const notes = isRelief ? [523.25, 659.25, 783.99, 1046.5, 1318.5] : [523.25, 659.25, 783.99, 1046.5];
      notes.forEach((f, i) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = 'triangle';
        osc.frequency.setValueAtTime(f, t + i * 0.07);
        gain.gain.setValueAtTime(0.085, t + i * 0.07);
        gain.gain.exponentialRampToValueAtTime(0.001, t + i * 0.07 + 0.28);
        osc.connect(gain).connect(ctx.destination);
        osc.start(t + i * 0.07);
        osc.stop(t + i * 0.07 + 0.3);
      });
    }

    playLose(isTriple = false) {
      const ctx = this._ensure();
      if (!ctx) return;
      const t = ctx.currentTime;
      const notes = isTriple ? [311.13, 277.18, 233.08, 174.61] : [329.63, 261.63];
      notes.forEach((f, i) => {
        const osc = ctx.createOscillator();
        const gain = ctx.createGain();
        osc.type = isTriple ? 'sawtooth' : 'triangle';
        const filter = ctx.createBiquadFilter();
        filter.type = 'lowpass';
        filter.frequency.setValueAtTime(950, t);
        osc.frequency.setValueAtTime(f, t + i * 0.11);
        gain.gain.setValueAtTime(isTriple ? 0.065 : 0.07, t + i * 0.11);
        gain.gain.exponentialRampToValueAtTime(0.001, t + i * 0.11 + 0.26);
        osc.connect(filter).connect(gain).connect(ctx.destination);
        osc.start(t + i * 0.11);
        osc.stop(t + i * 0.11 + 0.28);
      });
    }

    playVoiceBlip() {
      const now = performance.now();
      if (now - this.lastBlipAt < 65) return;
      this.lastBlipAt = now;
      const ctx = this._ensure();
      if (!ctx) return;
      const t = ctx.currentTime;
      const osc = ctx.createOscillator();
      const gain = ctx.createGain();
      osc.type = 'sine';
      osc.frequency.setValueAtTime(randRange(490, 610), t);
      osc.frequency.exponentialRampToValueAtTime(420, t + 0.04);
      gain.gain.setValueAtTime(0.024, t);
      gain.gain.exponentialRampToValueAtTime(0.001, t + 0.045);
      osc.connect(gain).connect(ctx.destination);
      osc.start(t);
      osc.stop(t + 0.05);
    }
  }

  // =========================================================================
  // Shared Application State
  // =========================================================================
  const audio = new CasinoAudio();

  const assets = {
    cutoutManifest: null,
    sheetsManifest: null,
    bgCasino: null,
    tableForeground: null,
    tableRailY: 581,
    cutoutStageScale: 1.0,
    cutoutStageOffset: { x: 0, y: 0 },
    refScene: null,
    parts: {}, // id -> { meta, img, visible }
    diceImgs: {}, // '1'..'6' -> HTMLImageElement
    sheetImgs: {}, // sheetId -> HTMLImageElement
    useLiveCutout: false,
    eyesOpenIsLashesOnly: true,
    pupilMaxOffset: { x: 7, y: 4 },
    anchors: { ...DEFAULT_ANCHORS },
    bustToken: Date.now(),
  };

  const ui = {
    activeTab: 'game',
    renderMode: 'hybrid', // 'hybrid' (default) | 'banana' | 'cutout'
    bananaActionSheets: true, // true in 'hybrid' or 'banana', false in 'cutout'
    explode: 0,
    showPivots: false,
    checkerStage: false,
    refOverlayStage: false,
    eyeTracking: true,
    idleSpeed: 1,
    rigRollMode: 'fair', // 'fair' | 'triple' | 'edge' | 'win'
  };

  // Dialogue & Syllable-Paced Viseme Lip-Sync State
  const dialogue = {
    fullText: '',
    shownChars: 0,
    charTimer: 0,
    typeSpeed: 34,
    speaking: false,
    mood: 'Dealer · Ready',
    activeViseme: 'mouth_smile',
    endMouth: 'mouth_smile',
    holdTimer: 0,
    lipQueue: [],
    lipIndex: 0,
    lipBeatTimer: 0,
    syllableIndex: 0,
  };

  // High or Low Game State
  const game = {
    bankroll: 1000,
    betAmount: 50,
    betMode: '50',
    choice: null, // 'LOW' | 'HIGH'
    hoverChoice: null, // 'LOW' | 'HIGH' | null
    phase: 'IDLE', // IDLE | BET_LOCKED | GRAB_CUP | SHAKE_LOOP | SUSPENSE_GLANCE | REVEAL_LIFT | RESOLVE
    phaseTime: 0,
    winStreak: 0,
    lastResult: null, // { dice, sum, isTriple, isRelief, won, delta, choice }
    history: [],
    dice: [
      { x: 565, y: 635, vx: 0, vy: 0, z: 0, vz: 0, rot: 0, vrot: 0, value: 3, showValue: 3, visible: false },
      { x: 640, y: 646, vx: 0, vy: 0, z: 0, vz: 0, rot: 0, vrot: 0, value: 4, showValue: 4, visible: false },
      { x: 715, y: 635, vx: 0, vy: 0, z: 0, vz: 0, rot: 0, vrot: 0, value: 2, showValue: 2, visible: false },
    ],
    cupPos: { x: 640, y: 632, rot: 0, scale: 1 },
    betChipPos: { x: 960, y: 650, visible: false },
    shakeSoundAccum: 0,
    // Choice-switch curiosity tracker
    lastHoverForSwitch: null,
    switchTimestamps: [],
  };

  // Autonomous Marina Rig & Section 7 Behavior State
  const marina = {
    time: 0,
    idleSeconds: 0,
    mouseNorm: { x: 0, y: 0 }, // -1..1 relative to stage center
    mouseCanvas: { x: 640, y: 360 },
    pupilOffset: { x: 0, y: 0 },
    targetPupil: { x: 0, y: 0 },

    // Ponytail spring physics
    ponytailAngle: 0,
    ponytailVel: 0,
    prevHeadRot: 0,

    // Blink controller (3-6s random + smooth 0..1 blink cycle)
    blinkTimer: randRange(3.0, 5.5),
    blinkStage: 0, // 0=open, 1=blinking, 2=double-blink pause
    blinkPhaseT: 0,
    blinkProgress: 0,
    pendingDoubleBlink: false,
    manualBlinkPriority: false,

    // Autonomous milestone flags for current idle stretch
    triggeredMilestones: new Set(),
    nextLookAroundAt: randRange(8.0, 12.0),

    // Active behavior overlay
    behavior: 'idle', // idle | look_around | fix_hair | finger_tap | chin_rest | bored | yawn | midnight_sleepy | head_tilt | win_3_suspicious | win_5_speechless | forex_blowout | first_visit | same_day_visit | relief
    behaviorTime: 0,
    behaviorDuration: 0,
    midnightAmbient: false,

    // Procedural expression & smoothly damped skeletal overrides
    eyeState: 'eyes_open',
    mouthState: 'mouth_smile',
    armLeftActive: 'arm_invite',
    armRightActive: 'arm_cup_rest',
    phaseAir: 0, quiet: 0,
    headTiltSpring: 0,
    headTiltVel: 0,
    targetHeadTilt: 0,
    headBobOffset: 0,
    torsoSlouch: 0,
    torsoScaleBonus: 0,
    hoverLeanX: 0,
    armInviteRot: 0,
    armCupRestRot: 0,
    armCupGripRot: 0,
    armCupRevealRot: 0,
    armGripShrugX: 0,
    armGripShrugY: 0,
    bananaHoverLean: 0,
    bananaTilt: 0,
    bananaDropY: 0,
    bananaZoom: 1,
    bananaBlend: 0, // 0 = Cutout Rig, 1 = Banana 8-Sheet (~130ms smooth crossfade)
    lastBananaActive: null,
    facepalmAlpha: 0,
    forexFlashAlpha: 0,
    tapCount: 0,
    lastTapBeat: -1,
    lastSleepyJolt: -1,
    lastHairFlip: -1,

    // Particles / comic FX (sparkles, Zzz, sweat drop, ?, ...)
    particles: [],
  };

  // Tab 2: Banana 8-Sheet QA Studio State
  const qa = {
    sheets: PRIORITY_SHEETS.map((s) => ({
      ...s,
      loaded: false,
      cols: 4,
      rows: 2,
      frameCount: 8,
      fps: s.defaultFps,
      file: s.defaultPath,
      sheetWidth: 0,
      sheetHeight: 0,
      cellWidth: 0,
      cellHeight: 0,
      qa: null,
    })),
    selectedId: PRIORITY_SHEETS[0].id,
    playing: true,
    frame: 0,
    dir: 1,
    accum: 0,
    fps: 8,
    loopMode: 'loop', // 'loop' | 'pingpong'
    viewMode: 'anim', // 'anim' | 'grid'
    backdrop: 'checker', // 'checker' | 'dark' | 'casino'
    onionSkin: false,
    refOverlay: false,
    refAlpha: 0.35,
  };

  // Offscreen canvases for QA onion-skin tinting & smooth Cutout<->Banana crossfade
  let onionCanvas = null;
  let onionCtx = null;
  let cutoutBufCanvas = null;
  let cutoutBufCtx = null;
  let bananaBufCanvas = null;
  let bananaBufCtx = null;

  // =========================================================================
  // DOM References
  // =========================================================================
  const dom = {};
  function cacheDom() {
    const ids = [
      'tab-btn-game', 'tab-btn-qa', 'panel-game', 'panel-qa', 'qa-tab-badge',
      'rig-source-pill', 'rig-source-text', 'btn-mode-hybrid', 'btn-mode-banana', 'btn-mode-cutout', 'btn-sfx-toggle', 'btn-reload-manifests',
      'stage-frame', 'marina-canvas', 'hud-bankroll', 'hud-streak', 'hud-behavior-pill',
      'btn-choice-low', 'btn-choice-high', 'result-banner', 'result-kicker', 'result-headline', 'result-detail',
      'dialogue-box', 'dialogue-mood', 'dialogue-viseme', 'dialogue-text',
      'chip-rack', 'bet-amount-label', 'btn-rebuy', 'history-strip',
      'idle-seconds', 'next-blink-cd', 'switch-count', 'btn-reset-idle',
      'timeline-progress', 'timeline-nodes', 'btn-trigger-midnight',
      'layer-count-pill', 'chk-banana-actions', 'chk-explode-layers', 'rng-explode', 'val-explode',
      'chk-show-pivots', 'chk-checker-stage', 'chk-ref-overlay-stage', 'chk-eye-tracking',
      'btn-reset-layers', 'cutout-parts-list',
      // QA Tab
      'qa-overall-badge', 'qa-kpi-loaded', 'qa-kpi-consistency', 'qa-kpi-spill', 'qa-kpi-drift',
      'qa-summary-note', 'qa-sheet-list', 'qa-btn-play', 'qa-btn-prev', 'qa-btn-next',
      'qa-rng-fps', 'qa-val-fps', 'qa-mode-loop', 'qa-mode-pingpong',
      'qa-view-anim', 'qa-view-grid', 'qa-chk-onion', 'qa-chk-ref',
      'qa-canvas', 'qa-active-title', 'qa-frame-readout', 'qa-frame-strip',
      'qa-sheet-status', 'qa-m-sheet-res', 'qa-m-cell-res', 'qa-m-backing', 'qa-m-path',
      'qa-m-spill', 'qa-bar-spill', 'qa-m-drift', 'qa-bar-drift',
      'qa-m-consistency', 'qa-bar-consistency', 'qa-m-ssim', 'qa-m-mae',
      'qa-m-notes', 'qa-rng-ref-alpha', 'qa-val-ref-alpha',
    ];
    ids.forEach((id) => {
      dom[id] = document.getElementById(id);
    });
  }

  // =========================================================================
  // Dialogue & Syllable-Paced Viseme Lip-Sync Scheduler (130-160ms beats)
  // =========================================================================
  function vowelNucleusToViseme(nucleus) {
    const n = (nucleus || '').toLowerCase();
    if (/[aáàäâ]/.test(n)) return 'mouth_talk_a';
    if (/[oóòöôuúùüû]/.test(n)) return 'mouth_talk_o';
    return 'mouth_talk_e';
  }

  function buildLipSyncQueue(text) {
    const queue = [];
    const tokens = (text || '').match(/[A-Za-zÀ-ÿ0-9'’]+|[.,!?;:—…\-]+|\s+/g) || [];
    let lastWasOpen = false;

    for (let ti = 0; ti < tokens.length; ti++) {
      const tok = tokens[ti];
      if (/^\s+$/.test(tok)) {
        // Brief clean consonant/word closure (132ms) so syllables articulate naturally
        if (lastWasOpen) {
          queue.push({ viseme: 'mouth_closed', dur: 0.132, open: false });
          lastWasOpen = false;
        }
        continue;
      }

      if (/^[.,!?;:—…\-]+$/.test(tok)) {
        const isHeavy = /[.!?…—;:]/.test(tok);
        const dur = isHeavy ? 0.22 : 0.15;
        if (queue.length && !queue[queue.length - 1].open) {
          queue[queue.length - 1].dur = Math.max(queue[queue.length - 1].dur, dur);
        } else {
          queue.push({ viseme: 'mouth_closed', dur, open: false });
        }
        lastWasOpen = false;
        continue;
      }

      const clean = tok.replace(/['’]/g, '').toLowerCase();
      if (!clean) continue;

      // Numeric tokens (e.g. 100, 50, 4, 10)
      if (/^\d+$/.test(clean)) {
        const numVisemes = clean.length >= 3 ? ['mouth_talk_a', 'mouth_talk_o'] : ['mouth_talk_o'];
        numVisemes.forEach((v, idx) => {
          if (idx > 0) queue.push({ viseme: 'mouth_closed', dur: 0.132, open: false });
          queue.push({ viseme: v, dur: 0.148, open: true });
        });
        lastWasOpen = true;
        continue;
      }

      // Extract syllable vowel nuclei; trim silent trailing 'e' on multi-syllable words
      const rawParts = clean.split(/([aáàäâeéèëêiíìïîoóòöôuúùüûy]+)/).filter(Boolean);
      const vowelIndices = [];
      for (let i = 0; i < rawParts.length; i++) {
        if (/^[aáàäâeéèëêiíìïîoóòöôuúùüûy]+$/.test(rawParts[i])) {
          vowelIndices.push(i);
        }
      }
      if (
        vowelIndices.length > 1 &&
        rawParts[vowelIndices[vowelIndices.length - 1]] === 'e' &&
        vowelIndices[vowelIndices.length - 1] === rawParts.length - 1 &&
        !clean.endsWith('le')
      ) {
        vowelIndices.pop();
      }

      if (!vowelIndices.length) {
        queue.push({ viseme: 'mouth_closed', dur: 0.135, open: false });
        lastWasOpen = false;
        continue;
      }

      vowelIndices.forEach((vIdx, idx) => {
        const prevConsonant = vIdx > 0 ? rawParts[vIdx - 1] : '';
        if (idx > 0 || (lastWasOpen && /[mbpfv]/.test(prevConsonant))) {
          queue.push({ viseme: 'mouth_closed', dur: 0.132, open: false });
        }
        const viseme = vowelNucleusToViseme(rawParts[vIdx]);
        const dur = viseme === 'mouth_talk_e' ? 0.142 : 0.152;
        queue.push({ viseme, dur, open: true });
        lastWasOpen = true;
      });
    }

    if (queue.length && queue[queue.length - 1].open) {
      queue.push({ viseme: 'mouth_closed', dur: 0.13, open: false });
    }
    return queue;
  }

  function say(text, mood = 'Dealer · Ready', endMouth = 'mouth_smile') {
    const queue = buildLipSyncQueue(text);
    const totalLipDur = queue.reduce((sum, b) => sum + b.dur, 0);

    dialogue.fullText = text;
    dialogue.shownChars = 0;
    dialogue.charTimer = 0;
    dialogue.typeSpeed = clamp(text.length / Math.max(0.55, totalLipDur * 0.9), 24, 52);
    dialogue.speaking = queue.length > 0;
    dialogue.mood = mood;
    dialogue.holdTimer = 3.2;
    dialogue.endMouth = endMouth || 'mouth_smile';
    dialogue.lipQueue = queue;
    dialogue.lipIndex = 0;
    dialogue.lipBeatTimer = 0;
    dialogue.syllableIndex = 0;
    dialogue.activeViseme = queue.length ? queue[0].viseme : dialogue.endMouth;

    if (queue.length && queue[0].open) {
      audio.playVoiceBlip();
    }
    if (dom['dialogue-mood']) dom['dialogue-mood'].textContent = mood;
    if (dom['dialogue-text']) dom['dialogue-text'].textContent = '';
  }

  function updateDialogue(dt) {
    if (dialogue.speaking) {
      // 1. Smooth text typewriter synchronized with syllable pace
      if (dialogue.shownChars < dialogue.fullText.length) {
        dialogue.charTimer += dt;
        const step = 1 / Math.max(12, dialogue.typeSpeed);
        while (dialogue.charTimer >= step && dialogue.shownChars < dialogue.fullText.length) {
          dialogue.charTimer -= step;
          dialogue.shownChars += 1;
        }
        if (dom['dialogue-text']) {
          dom['dialogue-text'].textContent = dialogue.fullText.slice(0, dialogue.shownChars);
        }
      }

      // 2. Syllable-paced lip-sync beat scheduler (130-160ms per beat, ZERO erratic jumping)
      const beat = dialogue.lipQueue[dialogue.lipIndex];
      if (beat) {
        dialogue.activeViseme = beat.viseme;
        dialogue.lipBeatTimer += dt;
        if (dialogue.lipBeatTimer >= beat.dur) {
          dialogue.lipBeatTimer -= beat.dur;
          dialogue.lipIndex += 1;
          dialogue.syllableIndex += 1;
          const nextBeat = dialogue.lipQueue[dialogue.lipIndex];
          if (nextBeat) {
            dialogue.activeViseme = nextBeat.viseme;
            if (nextBeat.open) audio.playVoiceBlip();
          } else {
            // Finished speaking: hold resting mouth immediately!
            dialogue.speaking = false;
            dialogue.shownChars = dialogue.fullText.length;
            if (dom['dialogue-text']) dom['dialogue-text'].textContent = dialogue.fullText;
            dialogue.activeViseme = dialogue.endMouth || 'mouth_smile';
          }
        }
      } else {
        dialogue.speaking = false;
        dialogue.shownChars = dialogue.fullText.length;
        if (dom['dialogue-text']) dom['dialogue-text'].textContent = dialogue.fullText;
        dialogue.activeViseme = dialogue.endMouth || 'mouth_smile';
      }
    } else if (dialogue.holdTimer > 0) {
      dialogue.holdTimer -= dt;
      dialogue.activeViseme = dialogue.endMouth || 'mouth_smile';
    } else {
      dialogue.activeViseme = dialogue.endMouth || 'mouth_smile';
    }

    if (dom['dialogue-viseme']) {
      dom['dialogue-viseme'].textContent = marina.mouthState;
    }
  }

  // =========================================================================
  // Manifest Loading (cutout_manifest.json & sheets_manifest.json)
  // =========================================================================
  async function loadAllManifests() {
    assets.bustToken = Date.now();
    await Promise.all([loadCutoutManifest(), loadSheetsManifest()]);
    updateRigSourceBadge();
    renderPartsInspector();
    renderQAList();
    updateQASummary();
    selectQASheet(qa.selectedId);
  }

  async function loadCutoutManifest() {
    // Always attempt loading reference scene & casino background
    const refPromise = loadImage(withCacheBust('./raw_refs/marina_reference_scene.jpg', assets.bustToken));
    const defaultBgPromise = loadImage(withCacheBust('./Background/casino_second_chance.png', assets.bustToken));

    let manifest = null;
    try {
      if (window.MARINA_DATA && (window.MARINA_PACK || location.protocol === 'file:')) {
        manifest = window.MARINA_DATA['cutout'];
      } else {
        const resp = await fetch(withCacheBust('./cutout_manifest.json', assets.bustToken), { cache: 'no-store' });
      if (resp.ok) {
        manifest = await resp.json();
      }
      }
    } catch {
      manifest = null;
    }

    assets.refScene = await refPromise;
    assets.bgCasino = await defaultBgPromise;
    assets.cutoutManifest = manifest;

    if (!manifest || !manifest.parts) {
      assets.useLiveCutout = false;
      assets.parts = {};
      updateRigSourceBadge();
      return;
    }

    if (manifest.background) {
      const bg = await loadImage(withCacheBust('./' + manifest.background.replace(/^\.\//, ''), assets.bustToken));
      if (bg) assets.bgCasino = bg;
    }
    if (manifest.tableForeground) {
      const tf = await loadImage(withCacheBust('./' + manifest.tableForeground.replace(/^\.\//, ''), assets.bustToken));
      if (tf) assets.tableForeground = tf;
    } else {
      const tf = await loadImage(withCacheBust('./Background/table_foreground.png', assets.bustToken));
      if (tf) assets.tableForeground = tf;
    }
    if (typeof manifest.tableRailY === 'number') {
      assets.tableRailY = manifest.tableRailY;
    }
    if (typeof manifest.cutoutStageScale === 'number' && manifest.cutoutStageScale > 0) {
      assets.cutoutStageScale = manifest.cutoutStageScale;
    } else if (typeof manifest.stageScale === 'number' && manifest.stageScale > 0) {
      assets.cutoutStageScale = manifest.stageScale;
    } else {
      assets.cutoutStageScale = 1.0;
    }
    if (manifest.cutoutStageOffset) {
      assets.cutoutStageOffset = {
        x: Number(manifest.cutoutStageOffset.x ?? manifest.cutoutStageOffset.dx ?? 0),
        y: Number(manifest.cutoutStageOffset.y ?? manifest.cutoutStageOffset.dy ?? 0),
      };
    } else {
      assets.cutoutStageOffset = { x: 0, y: 0 };
    }
    if (manifest.pupilMaxOffset) {
      assets.pupilMaxOffset = {
        x: Number(manifest.pupilMaxOffset.x ?? 7),
        y: Number(manifest.pupilMaxOffset.y ?? 4),
      };
    }
    if (manifest.referenceImage) {
      const ref = await loadImage(withCacheBust('./' + manifest.referenceImage.replace(/^\.\//, ''), assets.bustToken));
      if (ref) assets.refScene = ref;
    }
    if (manifest.anchors) {
      assets.anchors = { ...DEFAULT_ANCHORS, ...manifest.anchors };
    }
    if (typeof manifest.eyesOpenIsLashesOnly === 'boolean') {
      assets.eyesOpenIsLashesOnly = manifest.eyesOpenIsLashesOnly;
    } else if (manifest.parts.eyes_open && typeof manifest.parts.eyes_open.hasTransparentIris === 'boolean') {
      assets.eyesOpenIsLashesOnly = manifest.parts.eyes_open.hasTransparentIris;
    } else {
      assets.eyesOpenIsLashesOnly = true;
    }

    const loadedParts = {};
    const entries = Object.entries(manifest.parts);
    await Promise.all(
      entries.map(async ([id, meta]) => {
        const cleanFile = (meta.file || '').replace(/^\.\//, '');
        const img = cleanFile ? await loadImage(withCacheBust('./' + cleanFile, assets.bustToken)) : null;
        if (img) {
          loadedParts[id] = { meta, img, visible: true };
        }
      })
    );

    // Load dice PNGs if present
    const diceLoaded = {};
    if (manifest.dice) {
      await Promise.all(
        Object.entries(manifest.dice).map(async ([face, path]) => {
          const img = await loadImage(withCacheBust('./' + path.replace(/^\.\//, ''), assets.bustToken));
          if (img) diceLoaded[String(face)] = img;
        })
      );
    } else {
      await Promise.all(
        ['1', '2', '3', '4', '5', '6'].map(async (face) => {
          const img = await loadImage(withCacheBust(`./Props/Dice/dice_${face}.png`, assets.bustToken));
          if (img) diceLoaded[face] = img;
        })
      );
    }

    assets.hands=await Promise.all(['hand_profile','hand_turn','hand_sweep'].map(n=>loadImage(withCacheBust('./Arms/'+n+'.png',assets.bustToken))));
    assets.parts = loadedParts;
    assets.diceImgs = diceLoaded;
    const count = Object.keys(loadedParts).length;
    assets.useLiveCutout = count >= 4 && Boolean(loadedParts.torso || loadedParts.head_base);

    // Sync default cup position with manifest anchors
    if (assets.anchors.cupCenter && game.phase === 'IDLE') {
      game.cupPos.x = assets.anchors.cupCenter.x;
      game.cupPos.y = assets.anchors.cupCenter.y;
    }

    updateRigSourceBadge();
  }

  async function loadSheetsManifest() {
    let manifest = null;
    try {
      if (window.MARINA_DATA && (window.MARINA_PACK || location.protocol === 'file:')) {
        manifest = window.MARINA_DATA['sheets'];
      } else {
        const resp = await fetch(withCacheBust('./sheets_manifest.json', assets.bustToken), { cache: 'no-store' });
      if (resp.ok) {
        manifest = await resp.json();
      }
      }
    } catch {
      manifest = null;
    }

    assets.sheetsManifest = manifest;

    if (manifest && manifest.background && !assets.bgCasino) {
      const bg = await loadImage(withCacheBust('./' + manifest.background.replace(/^\.\//, ''), assets.bustToken));
      if (bg) assets.bgCasino = bg;
    }

    const byId = {};
    if (manifest && Array.isArray(manifest.sheets)) {
      manifest.sheets.forEach((s) => {
        if (s && s.id) byId[s.id] = s;
      });
    }

    // Merge into canonical 8 priority sheets (preserving any extras if manifest adds them)
    const merged = PRIORITY_SHEETS.map((def) => {
      const m = byId[def.id];
      return {
        ...def,
        ...(m || {}),
        file: (m && m.file) || def.defaultPath,
        cols: (m && m.cols) || 4,
        rows: (m && m.rows) || 2,
        frameCount: (m && m.frameCount) || 8,
        fps: (m && m.fps) || def.defaultFps,
        loaded: false,
        qa: (m && m.qa) || null,
      };
    });

    if (!manifest || !Array.isArray(manifest.sheets)) {
      qa.sheets = merged;
      return;
    }

    await Promise.all(
      merged.map(async (sheet) => {
        if (!byId[sheet.id]) return;
        const cleanFile = (sheet.file || '').replace(/^\.\//, '');
        if (!cleanFile) return;
        const img = await loadImage(withCacheBust('./' + cleanFile, assets.bustToken));
        if (img && img.naturalWidth > 0) {
          assets.sheetImgs[sheet.id] = img;
          sheet.loaded = true;
          if (!sheet.sheetWidth) sheet.sheetWidth = img.naturalWidth;
          if (!sheet.sheetHeight) sheet.sheetHeight = img.naturalHeight;
          if (!sheet.cellWidth) sheet.cellWidth = Math.round(img.naturalWidth / sheet.cols);
          if (!sheet.cellHeight) sheet.cellHeight = Math.round(img.naturalHeight / sheet.rows);
        } else {
          delete assets.sheetImgs[sheet.id];
          sheet.loaded = false;
        }
      })
    );

    qa.sheets = merged;
    updateRigSourceBadge();
  }

  function setAnimationMode(mode) {
    let nextMode = 'hybrid';
    if (typeof mode === 'boolean') {
      nextMode = mode ? 'hybrid' : 'cutout';
    } else if (mode === 'hybrid' || mode === 'banana' || mode === 'cutout') {
      nextMode = mode;
    }

    ui.renderMode = nextMode;
    ui.bananaActionSheets = nextMode !== 'cutout';

    if (nextMode !== 'cutout') {
      // Clear cutout-only inspection overlays so Hybrid / Banana mode renders cleanly
      ui.explode = 0;
      ui.showPivots = false;
      if (dom['chk-explode-layers']) dom['chk-explode-layers'].checked = false;
      if (dom['rng-explode']) dom['rng-explode'].value = '0';
      if (dom['val-explode']) dom['val-explode'].textContent = '0%';
      if (dom['chk-show-pivots']) dom['chk-show-pivots'].checked = false;
    }

    if (dom['chk-banana-actions']) dom['chk-banana-actions'].checked = nextMode !== 'cutout';
    if (dom['btn-mode-hybrid']) dom['btn-mode-hybrid'].classList.toggle('active', nextMode === 'hybrid');
    if (dom['btn-mode-banana']) dom['btn-mode-banana'].classList.toggle('active', nextMode === 'banana');
    if (dom['btn-mode-cutout']) dom['btn-mode-cutout'].classList.toggle('active', nextMode === 'cutout');
    updateRigSourceBadge();
    updateBehaviorHUD();
  }

  function updateRigSourceBadge() {
    if (!dom['rig-source-pill'] || !dom['rig-source-text']) return;
    const partCount = Object.keys(assets.parts).length;
    const sheetCount = qa.sheets.filter((s) => s.loaded).length;
    const inspectingCutout = ui.explode > 0.02 || ui.showPivots;

    if (!inspectingCutout && ui.renderMode === 'hybrid' && sheetCount > 0 && assets.useLiveCutout) {
      dom['rig-source-pill'].className = 'status-pill live';
      dom['rig-source-text'].textContent = `✨ Hybrid · ${partCount}p + ${sheetCount}/8`;
    } else if (!inspectingCutout && ui.renderMode === 'banana' && sheetCount > 0) {
      dom['rig-source-pill'].className = 'status-pill live';
      dom['rig-source-text'].textContent = `🍌 Banana · ${sheetCount}/8 sheets`;
    } else if (assets.useLiveCutout) {
      dom['rig-source-pill'].className = 'status-pill live';
      dom['rig-source-text'].textContent = `✂️ Cutout · ${partCount} parts`;
    } else {
      dom['rig-source-pill'].className = 'status-pill fallback';
      dom['rig-source-text'].textContent = 'Vector Fallback Rig';
    }

    if (dom['layer-count-pill']) {
      dom['layer-count-pill'].textContent = assets.useLiveCutout ? `${partCount} RGBA parts` : 'Fallback mode';
    }
  }

  function renderPartsInspector() {
    const list = dom['cutout-parts-list'];
    if (!list) return;
    const entries = Object.entries(assets.parts).sort(
      (a, b) => (a[1].meta.zIndex ?? 0) - (b[1].meta.zIndex ?? 0)
    );
    if (!entries.length) {
      list.innerHTML =
        '<div class="parts-placeholder">Awaiting <code>cutout_manifest.json</code> — Explode &amp; Pivots work on Vector Fallback Rig too!</div>';
      return;
    }
    list.innerHTML = '';
    entries.forEach(([id, entry]) => {
      const row = document.createElement('div');
      row.className = 'part-row';
      const label = document.createElement('label');
      const chk = document.createElement('input');
      chk.type = 'checkbox';
      chk.checked = entry.visible;
      chk.addEventListener('change', () => {
        entry.visible = chk.checked;
      });
      const nameSpan = document.createElement('span');
      nameSpan.className = 'part-name';
      nameSpan.textContent = id;
      label.appendChild(chk);
      label.appendChild(nameSpan);

      const meta = document.createElement('span');
      meta.className = 'part-meta';
      meta.textContent = `z${entry.meta.zIndex ?? 0} · ${entry.meta.parent || 'root'}`;

      row.appendChild(label);
      row.appendChild(meta);
      list.appendChild(row);
    });
  }

  // =========================================================================
  // Section 7 Autonomous Behavior Controller & Event Triggers
  // =========================================================================
  function spawnComicParticle(type, x, y, text = '') {
    marina.particles.push({
      type,
      x,
      y,
      vx: randRange(-16, 16),
      vy: type === 'zzz' ? -24 : randRange(-38, -18),
      life: 0,
      maxLife: type === 'zzz' ? 2.2 : 1.5,
      text,
      scale: randRange(0.85, 1.15),
    });
  }

  function resetIdleTimers() {
    marina.idleSeconds = 0;
    marina.triggeredMilestones.clear();
    marina.nextLookAroundAt = randRange(8.0, 12.0);
    if (
      ['look_around', 'fix_hair', 'finger_tap', 'chin_rest', 'bored', 'yawn'].includes(marina.behavior)
    ) {
      marina.behavior = marina.midnightAmbient ? 'midnight_sleepy' : 'idle';
      marina.behaviorTime = 0;
      marina.behaviorDuration = 0;
    }
  }

  function startBlink(forceDouble = false, isManual = false) {
    if (marina.blinkStage !== 0 && !isManual) return;
    marina.blinkStage = 1;
    marina.blinkPhaseT = 0;
    marina.blinkProgress = 0;
    marina.pendingDoubleBlink = forceDouble || (!isManual && Math.random() < 0.11);
    marina.manualBlinkPriority = Boolean(isManual);
    marina.blinkTimer = randRange(3.0, 6.0);
  }

  function clearResolvedTableToIdle() {
    if (game.phase !== 'RESOLVE') return;
    game.phase = 'IDLE';
    game.phaseTime = 0;
    game.lastResult = null;
    game.betChipPos.visible = false;
    game.dice.forEach((d) => {
      d.visible = false;
    });
    hideResultBanner();
    if (dom['btn-choice-low']) dom['btn-choice-low'].classList.remove('selected', 'locked-winner');
    if (dom['btn-choice-high']) dom['btn-choice-high'].classList.remove('selected', 'locked-winner');
  }

  function triggerBehavior(name, opts = {}) {
    marina.behaviorTime = 0;
    marina.tapCount = 0;
    marina.lastTapBeat = -1;

    const keepResolveTable = ['relief', 'blink', 'double_blink', 'win_3_suspicious', 'win_5_speechless'].includes(name);
    if (!keepResolveTable) {
      clearResolvedTableToIdle();
      hideResultBanner();
    }

    // Highlight button momentarily
    document.querySelectorAll('.trig-btn').forEach((b) => {
      if (b.dataset.trigger === 'midnight_sleepy') return;
      b.classList.toggle('active', b.dataset.trigger === name);
    });

    switch (name) {
      case 'blink':
        startBlink(false, true);
        return;

      case 'double_blink':
        startBlink(true, true);
        return;

      case 'look_around':
        marina.behavior = 'look_around';
        marina.behaviorDuration = 3.4;
        if (!opts.silent) say('Hmm… busy night out on Margin Bay. See the Ferris wheel glowing?', 'Autonomous · Look Around', 'mouth_smile');
        break;

      case 'fix_hair':
        marina.behavior = 'fix_hair';
        marina.behaviorDuration = 3.2;
        marina.ponytailVel += 0.22;
        if (!opts.silent) say('Gotta keep the anchor clip sharp—a dealer always dresses to win~', 'Autonomous · Fix Hair', 'mouth_smile');
        break;

      case 'finger_tap':
        marina.behavior = 'finger_tap';
        marina.behaviorDuration = 4.0;
        if (!opts.silent) say('Tap, tap, tap… waiting on your chips, hotshot!', 'Autonomous · Finger Tap', 'mouth_smile');
        break;

      case 'chin_rest':
        marina.behavior = 'chin_rest';
        marina.behaviorDuration = 4.8;
        if (!opts.silent) say('Take your time~ LOW 4–10 or HIGH 11–17… what does your gut say?', 'Autonomous · Chin Rest', 'mouth_smile');
        break;

      case 'bored':
        marina.behavior = 'bored';
        marina.behaviorDuration = 5.0;
        spawnComicParticle('badge', 765, 165, '…');
        if (!opts.silent) say('Hellooo? The dice are getting cold under this cup…', 'Autonomous · Bored', 'mouth_closed');
        break;

      case 'yawn':
        marina.behavior = 'yawn';
        marina.behaviorDuration = 4.2;
        spawnComicParticle('zzz', 755, 175, 'Z');
        if (!opts.silent) say('*Yaaawn*… wake me up when you put some real action on the felt!', 'Autonomous · Yawn', 'mouth_smile');
        break;

      case 'midnight_sleepy': {
        const toggleOn = opts.forceOn !== undefined ? opts.forceOn : !marina.midnightAmbient;
        marina.midnightAmbient = toggleOn;
        if (dom['btn-trigger-midnight']) {
          dom['btn-trigger-midnight'].classList.toggle('active', toggleOn);
        }
        if (toggleOn) {
          marina.behavior = 'midnight_sleepy';
          marina.behaviorDuration = 0; // persistent until toggled off or active roll
          spawnComicParticle('zzz', 752, 168, 'Zzz');
          say('Midnight shift at Second Chance… still chasing a comeback at 0h?', 'Midnight 0h · Sleepy', 'mouth_closed');
        } else {
          marina.behavior = 'idle';
          marina.behaviorDuration = 0;
          say('Alright, double espresso kicked in! Eyes wide open—let’s roll!', 'Dealer · Awake', 'mouth_smile');
        }
        break;
      }

      case 'head_tilt':
        marina.behavior = 'head_tilt';
        marina.behaviorDuration = 3.2;
        marina.targetHeadTilt = (Math.random() < 0.5 ? -1 : 1) * 0.21;
        spawnComicParticle('badge', 765, 155, '?');
        say('Back and forth, back and forth—indecisive today, darling? Pick a side~', 'Curious · Multi-Switch', 'mouth_smile');
        break;

      case 'win_3_suspicious':
        marina.behavior = 'win_3_suspicious';
        marina.behaviorDuration = 4.8;
        spawnComicParticle('badge', 760, 152, '?!');
        say('Three wins in a row…? Hold on—let me inspect those dice. You counting pips?', '3-Win Streak · Suspicious', 'mouth_closed');
        break;

      case 'win_5_speechless':
        marina.behavior = 'win_5_speechless';
        marina.behaviorDuration = 5.4;
        spawnComicParticle('badge', 765, 150, '…!!');
        say('……Five straight?! Are you seriously rigging MY Second Chance table?!', '5-Win Streak · Speechless', 'mouth_talk_o');
        break;

      case 'forex_blowout':
        marina.behavior = 'forex_blowout';
        marina.behaviorDuration = 5.2;
        marina.forexFlashAlpha = 0.85;
        marina.ponytailVel -= 2.4;
        audio.playLose(true);
        spawnComicParticle('sweat', 748, 178, '💧');
        say('Margin-called on 100× Forex leverage AGAIN?! *sigh* Sit down… Second Chance Casino’s got you.', 'Margin Bay · Blowout Facepalm', 'mouth_closed');
        break;

      case 'first_visit':
        marina.behavior = 'first_visit';
        marina.behaviorDuration = 4.2;
        marina.ponytailVel += 0.29;
        spawnComicParticle('sparkle', 520, 210, '★');
        spawnComicParticle('sparkle', 760, 195, '★');
        say('First time at Second Chance Casino? I’m Marina! Pick LOW 4–10 or HIGH 11–17—watch out for Triples!', 'Memory · First Visit', 'mouth_happy');
        break;

      case 'same_day_visit':
        marina.behavior = 'same_day_visit';
        marina.behaviorDuration = 4.0;
        spawnComicParticle('sparkle', 748, 185, '♪');
        say('Back already today? Couldn’t stay away from my lucky burgundy cup, huh~', 'Memory · Same-Day Return', 'mouth_smile');
        break;

      case 'speak_demo':
        say('A-E-O! Watch every syllable lip-sync cleanly—High, Low, Triple Override, and Second Chance jackpots!', 'Viseme Lip-Sync Demo', 'mouth_happy');
        break;

      case 'relief':
        marina.behavior = 'relief';
        marina.behaviorDuration = 3.8;
        spawnComicParticle('sweat', 742, 178, '💦');
        break;

      default:
        marina.behavior = 'idle';
        marina.behaviorDuration = 0;
    }

    updateBehaviorHUD();
  }

  function handleDailyVisitMemory() {
    const today = new Date().toISOString().slice(0, 10);
    let lastVisit = null;
    try {
      lastVisit = window.localStorage.getItem(VISIT_STORAGE_KEY);
      window.localStorage.setItem(VISIT_STORAGE_KEY, today);
    } catch {
      lastVisit = null;
    }

    const hour = new Date().getHours();
    if (hour >= 0 && hour < 4) {
      triggerBehavior('midnight_sleepy', { forceOn: true });
      return;
    }

    if (!lastVisit) {
      triggerBehavior('first_visit');
    } else if (lastVisit === today) {
      triggerBehavior('same_day_visit');
    } else {
      say('Welcome back to Margin Bay! Fresh day, fresh felt—ready for High or Low?', 'Memory · Returning Guest', 'mouth_smile');
    }
  }

  function updateBehaviorHUD() {
    if (!dom['hud-behavior-pill']) return;
    let text = 'IDLE · BREATHING';
    if (game.phase === 'BET_LOCKED') text = 'BET LOCKED';
    else if (game.phase === 'GRAB_CUP') text = 'GRAB CUP';
    else if (game.phase === 'SHAKE_LOOP') text = 'SHAKING';
    else if (game.phase === 'SUSPENSE_GLANCE') text = 'SUSPENSE';
    else if (game.phase === 'REVEAL_LIFT') text = 'REVEAL LIFT';
    else if (game.phase === 'RESOLVE') {
      text = game.lastResult
        ? game.lastResult.isTriple
          ? 'TRIPLE OVERRIDE'
          : game.lastResult.won
          ? 'PLAYER WIN'
          : 'HOUSE WIN'
        : 'RESOLVE';
    } else if (marina.behavior !== 'idle') {
      text = marina.behavior.toUpperCase().replace(/_/g, ' ');
    }
    dom['hud-behavior-pill'].textContent = text;
  }

  // =========================================================================
  // High or Low Casino Gameplay
  // =========================================================================
  function getEffectiveBet() {
    if (game.betMode === 'all') return Math.max(0, game.bankroll);
    return Math.min(game.betAmount, game.bankroll);
  }

  function updateBankrollUI() {
    if (dom['hud-bankroll']) dom['hud-bankroll'].textContent = formatMoney(game.bankroll);
    if (dom['hud-streak']) dom['hud-streak'].textContent = String(game.winStreak);
    if (dom['bet-amount-label']) dom['bet-amount-label'].textContent = formatMoney(getEffectiveBet());
    if (dom['btn-rebuy']) dom['btn-rebuy'].classList.toggle('hidden', game.bankroll > 0);
  }

  function registerChoiceHover(choice) {
    if (game.phase !== 'IDLE' && game.phase !== 'RESOLVE') return;
    if (game.hoverChoice !== choice) {
      game.hoverChoice = choice; hoverAt=marina.time;
      if (choice) {
        audio.playHover();
        resetIdleTimers();

        // Track repeated choice switching (LOW <-> HIGH) for Curious Head Tilt
        if (game.lastHoverForSwitch && game.lastHoverForSwitch !== choice) {
          const now = performance.now();
          game.switchTimestamps.push(now);
          game.switchTimestamps = game.switchTimestamps.filter((ts) => now - ts <= 4500);
          if (dom['switch-count']) dom['switch-count'].textContent = String(game.switchTimestamps.length);
          if (game.switchTimestamps.length >= 3 && marina.behavior !== 'head_tilt') {
            game.switchTimestamps = [];
            triggerBehavior('head_tilt');
          }
        }
        game.lastHoverForSwitch = choice;
      }
    }
  }

  function rollDiceValues(choice) {
    const mode = ui.rigRollMode;
    if (mode === 'triple') {
      const face = Math.floor(Math.random() * 6) + 1;
      return [face, face, face];
    }
    if (mode === 'edge') {
      // Exact 10 for LOW or exact 11 for HIGH (guaranteed non-triple!)
      return choice === 'LOW' ? [3, 4, 3] : [4, 4, 3];
    }
    if (mode === 'win') {
      if (choice === 'LOW') {
        const sets = [[1, 2, 3], [2, 3, 4], [1, 4, 3], [2, 2, 5]];
        return pick(sets);
      }
      const sets = [[4, 5, 3], [6, 5, 2], [5, 4, 6], [6, 3, 4]];
      return pick(sets);
    }
    return [
      Math.floor(Math.random() * 6) + 1,
      Math.floor(Math.random() * 6) + 1,
      Math.floor(Math.random() * 6) + 1,
    ];
  }

  function startRound(choice) {
    if (game.phase !== 'IDLE' && game.phase !== 'RESOLVE') return;
    const wager = getEffectiveBet();
    if (wager <= 0) {
      say('Out of chips! Hit Rebuy $1,000—every player deserves a Second Chance~', 'Bankrupt · Rebuy', 'mouth_smile');
      return;
    }

    resetIdleTimers();
    hideResultBanner();
    audio.playChip();
    // Clear any lingering sleepy Zzz / ambient particles & pause idle behavior during active round
    marina.particles = [];
    marina.behavior = 'idle';
    marina.behaviorTime = 0;
    marina.behaviorDuration = 0;

    game.choice = choice;
    game.hoverChoice = null;
    game.lockedWager = wager;
    game.bankroll -= wager;
    game.phase = 'BET_LOCKED';
    game.phaseTime = 0;
    game.shakeSoundAccum = 0;
    game.lastResult = null;
    game.dice.forEach((d) => {
      d.visible = false;
    });

    // Slide chip cleanly beside the outer edge of the chosen LOW or HIGH plaque
    game.betChipPos.visible = true;
    game.betChipPos.x = choice === 'LOW' ? 176 : 1104;
    game.betChipPos.y = 648;

    setChoiceButtonsDisabled(true);
    dom['btn-choice-low'].classList.toggle('selected', choice === 'LOW');
    dom['btn-choice-high'].classList.toggle('selected', choice === 'HIGH');
    dom['btn-choice-low'].classList.remove('locked-winner');
    dom['btn-choice-high'].classList.remove('locked-winner');

    updateBankrollUI();
    updateBehaviorHUD();

    say(
      choice === 'LOW'
        ? `Locked ${formatMoney(wager)} on LOW (4–10)! Let’s rattle the cup!`
        : `Locked ${formatMoney(wager)} on HIGH (11–17)! Feeling bold tonight!`,
      `Bet Locked · ${choice}`,
      'mouth_smile'
    );
  }

  function setChoiceButtonsDisabled(disabled) {
    if (dom['btn-choice-low']) dom['btn-choice-low'].disabled = disabled;
    if (dom['btn-choice-high']) dom['btn-choice-high'].disabled = disabled;
  }

  function spawnRevealedDice() {
    const vals = rollDiceValues(game.choice);
    const zone = assets.anchors.diceZone || DEFAULT_ANCHORS.diceZone;
    // Spread 3 independent dice cleanly inside 41-59% X, 81-96% Y with zero overlap
    const slots = [
      { x: zone.x + zone.w * 0.21 + randRange(-8, 6), y: zone.y + zone.h * 0.48 + randRange(-10, 12) },
      { x: zone.x + zone.w * 0.50 + randRange(-7, 7), y: zone.y + zone.h * 0.58 + randRange(-8, 12) },
      { x: zone.x + zone.w * 0.79 + randRange(-6, 8), y: zone.y + zone.h * 0.46 + randRange(-10, 12) },
    ];
    const centerX = zone.x + zone.w * 0.5;
    const centerY = zone.y + zone.h * 0.45;

    game.dice.forEach((d, idx) => {
      d.visible = true;
      d.value = vals[idx];
      d.showValue = Math.floor(Math.random() * 6) + 1;
      d.startX = centerX + (idx - 1) * 18;
      d.startY = centerY - 12;
      d.targetX = slots[idx].x;
      d.targetY = slots[idx].y;
      d.x = d.startX;
      d.y = d.startY;
      d.z = 36 + idx * 10;
      d.rot = randRange(-Math.PI, Math.PI);
      d.targetRot = randRange(-0.28, 0.28);
      d.settleT = 0;
    });

    audio.playDiceClatter();
  }

  // Each performance is time-based. Gameplay chooses a take only AFTER settlement.
  const takes=[
    ['Sunshine','Nice call! That one’s yours.'],
    ['Secret wink','You spotted it before I did.'],
    ['Double nod','Yep. Definitely your round!'],
    ['Happy bounce','Oh! That was a good one.'],
    ['Close call','Phew… right on the line.'],
    ['Star struck','Wait, how many in a row now?'],
    ['Victory bow','Hats off to you, captain.'],
    ['Little giggle','Okay, you got me there!'],
    ['Soft sigh','Ah… the other side this time.'],
    ['Head shake','Nope. The dice had other plans.'],
    ['One off','One point away. Ouch.'],
    ['Pout','Even I picked the wrong side.'],
    ['Triple take','Three alike. Both sides lose.'],
    ['Awkward smile','Well, that was awkward.'],
    ['Quiet sympathy','Rough stretch. Want a break?'],
    ['Time out','Out of chips. Let’s call it a night.'],
    ['Harbor breeze','Hear the boats out there?'],
    ['Lazy blink','It’s been a long shift.'],
    ['Palm wave','Hey, over here!'],
    ['On the beat','I love this song.'],
    ['Behind my back','Just watching the harbor.'],
    ['Hand on heart','Scout’s honor.'],
    ['Hide a smile','Who told you that?'],
    ['On the felt','Right here.'],
    ['Tuck a strand','That sea breeze again!'],
    ['Fist pump','Yes!'],
    ['Thinking','Let me think…'],
    ['After you','All yours.']
  ];
  let lastWin=-1,lastLoss=-1,lossRun=0, lastBonus=-1;
  function selectTake(r){
    lossRun=r.won?0:lossRun+1;
    const last=r.won?lastWin:lastLoss;
    const pool=r.won?[0,1,2,3,6,7]:[8,9,11,13];
    const special=r.won ? (r.isRelief?4:game.winStreak>=3?5:-1)
      : (game.bankroll===0?15:r.isTriple?12:lossRun>=3?14:[10,11].includes(r.sum)?10:-1);
    // Never play a context-specific line for a different dice outcome.
    let id=special>=0 && special!==last ? special : pick(pool.filter(i=>i!==last));
    if(!r.won && (r.isTriple||game.bankroll===0))id=special;
    if(r.won)lastWin=id;else lastLoss=id;
    return id;
  }
  const handTakes=['cheer','heart','tap','cheer','heart','pointUp','heart','giggle',
    'back','rest','point','hip','pointUp','giggle','heart','back',
    'back','chin','wave','tap','back','heart','giggle','point','hair','cheer','chin','invite'];
  const poseFor={first_visit:'wave',same_day_visit:'heart',chin_rest:'chin',bored:'back',
    forex_blowout:'hair',finger_tap:'tap',yawn:'giggle',look_around:'back',fix_hair:'hair',
    win_3_suspicious:'chin',win_5_speechless:'giggle',head_tilt:'hip',relief:'heart'};
  // Rest, half-lift, three-quarter and palm cels. Pivots are measured on the
  // narrow wrist, not at the centroid of the variable finger silhouette.
  // [atlas, x, y, w, h, wristX, wristY, pixels per source pixel, local roll]
  const cels={
    rest:[0,54,65,646,234,122,209,.228,0],
    tap:[0,796,69,630,229,868,209,.228,0],
    loose:[0,54,361,629,319,121,499,.221,-.12],
    flex:[0,805,330,618,311,874,550,.214,.18],
    curled:[0,46,709,573,269,121,868,.222,.04],
    point:[0,792,698,687,290,868,866,.213,-.07],
    arch:[1,103,9,250,406,210,390,.334,1.43],
    chest:[1,476,7,268,408,614,390,.334,1.49],
    cover:[1,917,28,246,387,1045,390,.336,1.46],
    turnIn:[2,293,4,280,694,435,649,.191,1.50],
    edge:[2,984,6,200,694,1085,649,.193,1.59],
    turnOut:[2,1543,6,490,694,1754,649,.195,1.68],
    wave:[1,478,424,315,411,624,807,.35,1.70],
    fan:[1,872,422,365,411,1043,803,.344,1.62],
    fist:[1,85,910,260,340,217,1216,.35,1.57],
    index:[1,501,841,239,408,625,1217,.34,1.54],
    chin:[1,937,893,223,356,1057,1217,.355,1.57]
  };
  // elbow, wrist, wrist deviation, selected hand, depth flag
  const relaxed=[343,539,433,570,-.21,'rest',0];
  const curve=v=>{v=clamp(v,0,1);return v*v*(3-2*v)};
  // Generated by bake_elbows.gd. Each knot is [elbowX, elbowY, wristX, wristY]
  // in tenths of a stage pixel. Interpolate in path space independently of fps.
  const elbowTracks={
    back:[3430,5390,4330,5700,3434,5364,4300,5633,3425,5332,4287,5560,3417,5299,4294,5487,3417,5269,4319,5417,3428,5242,4358,5354,3449,5217,4407,5299,3477,5195,4463,5251,3510,5176,4524,5209,3548,5158,4589,5174,3588,5142,4657,5145,3630,5129,4727,5121,3674,5117,4798,5101,3719,5108,4871,5087,3766,5100,4944,5078,3812,5093,5018,5073,3860,5087,5092,5073,3907,5083,5166,5077,3955,5079,5239,5085,4002,5075,5312,5098,4050,5071,5384,5114,4098,5067,5455,5135,4147,5062,5525,5160,4198,5057,5593,5188,4250,5050,5660,5220],
    cheer:[3430,5390,4330,5700,3432,5378,4361,5615,3432,5364,4386,5527,3430,5348,4405,5438,3428,5333,4418,5348,3426,5320,4424,5258,3424,5309,4423,5167,3425,5304,4415,5076,3429,5304,4400,4987,3438,5311,4379,4898,3454,5326,4351,4812,3477,5347,4317,4727,3510,5371,4278,4645,3549,5396,4234,4566,3595,5417,4185,4489,3643,5432,4132,4416,3691,5439,4075,4345,3736,5436,4015,4277,3778,5425,3951,4212,3817,5405,3885,4150,3852,5380,3816,4090,3885,5353,3745,4034,3917,5326,3672,3980,3951,5306,3597,3929,3990,5300,3520,3880],
    chin:[3430,5390,4330,5700,3445,5385,4320,5607,3440,5376,4317,5513,3428,5372,4322,5419,3423,5376,4334,5326,3430,5390,4353,5234,3452,5411,4378,5144,3490,5437,4409,5055,3540,5463,4445,4969,3598,5486,4486,4884,3662,5504,4532,4802,3728,5516,4581,4723,3795,5524,4635,4646,3861,5528,4692,4571,3928,5529,4753,4500,3995,5528,4817,4431,4063,5526,4884,4366,4133,5525,4955,4304,4203,5523,5028,4245,4275,5523,5104,4191,4348,5524,5184,4140,4422,5526,5266,4095,4496,5531,5351,4056,4569,5539,5439,4024,4640,5550,5530,4000],
    giggle:[3430,5390,4330,5700,3436,5381,4302,5601,3418,5368,4290,5499,3396,5361,4291,5397,3383,5365,4305,5295,3387,5379,4328,5195,3408,5400,4359,5097,3445,5424,4397,5001,3492,5445,4441,4908,3546,5462,4490,4818,3604,5475,4542,4730,3664,5483,4599,4644,3724,5487,4659,4560,3785,5488,4722,4479,3845,5486,4788,4401,3906,5484,4857,4324,3968,5480,4928,4250,4031,5476,5002,4179,4096,5473,5078,4110,4162,5470,5157,4043,4229,5468,5238,3980,4298,5467,5322,3921,4366,5468,5408,3865,4434,5472,5497,3815,4500,5480,5590,3770],
    hair:[3430,5390,4330,5700,3425,5368,4366,5598,3418,5343,4400,5496,3412,5318,4433,5394,3409,5294,4464,5291,3409,5271,4493,5187,3413,5250,4521,5083,3420,5231,4547,4978,3431,5215,4571,4873,3446,5200,4593,4768,3463,5187,4612,4662,3483,5176,4629,4556,3506,5165,4643,4449,3530,5154,4654,4342,3555,5143,4661,4234,3582,5131,4664,4127,3609,5120,4662,4019,3637,5108,4654,3912,3665,5097,4639,3805,3693,5086,4617,3700,3722,5078,4585,3597,3752,5071,4543,3498,3782,5067,4488,3405,3815,5065,4420,3322,3850,5060,4340,3250],
    heart:[3430,5390,4330,5700,3428,5379,4320,5630,3417,5364,4317,5560,3403,5348,4321,5490,3393,5333,4333,5420,3390,5322,4350,5352,3393,5314,4374,5286,3405,5309,4403,5222,3422,5307,4437,5160,3445,5307,4476,5101,3473,5309,4518,5045,3505,5312,4563,4991,3539,5315,4612,4940,3576,5319,4663,4891,3615,5323,4717,4846,3655,5327,4773,4803,3696,5331,4831,4764,3739,5336,4891,4727,3783,5341,4953,4695,3827,5347,5017,4665,3872,5352,5083,4640,3916,5359,5151,4620,3961,5366,5220,4606,4005,5373,5290,4599,4050,5380,5360,4600],
    hip:[3430,5390,4330,5700,3417,5358,4328,5653,3404,5323,4328,5605,3390,5286,4332,5558,3379,5248,4339,5511,3370,5211,4349,5465,3365,5174,4362,5419,3362,5139,4379,5375,3361,5106,4399,5332,3364,5075,4423,5290,3369,5047,4449,5251,3377,5021,4479,5214,3387,4998,4512,5180,3400,4978,4548,5149,3414,4960,4586,5121,3431,4944,4627,5097,3449,4929,4671,5078,3469,4916,4716,5064,3490,4903,4763,5055,3511,4891,4810,5053,3534,4878,4857,5056,3556,4865,4904,5066,3579,4851,4948,5082,3604,4836,4991,5103,3630,4820,5030,5130],
    invite:[3430,5390,4330,5700,3426,5372,4336,5603,3416,5350,4336,5505,3403,5328,4331,5408,3388,5307,4318,5311,3374,5291,4299,5215,3363,5280,4272,5121,3356,5278,4238,5030,3356,5287,4197,4942,3368,5310,4147,4858,3393,5344,4091,4778,3435,5387,4027,4704,3492,5429,3957,4636,3560,5464,3881,4575,3631,5484,3800,4520,3696,5486,3715,4473,3751,5471,3627,4432,3793,5442,3535,4398,3824,5402,3441,4371,3844,5353,3346,4350,3856,5301,3250,4335,3863,5251,3152,4326,3869,5210,3055,4323,3882,5181,2957,4324,3910,5170,2860,4330],
    point:[3430,5390,4330,5700,3447,5378,4336,5677,3463,5367,4342,5653,3480,5355,4349,5630,3497,5343,4356,5607,3513,5332,4365,5585,3530,5320,4373,5562,3547,5308,4383,5540,3563,5297,4393,5519,3580,5285,4404,5497,3597,5273,4416,5476,3613,5262,4429,5456,3630,5250,4443,5436,3647,5238,4458,5418,3663,5227,4475,5400,3680,5215,4493,5385,3697,5203,4513,5372,3713,5192,4535,5362,3730,5180,4559,5359,3747,5168,4583,5361,3763,5157,4605,5370,3780,5145,4625,5384,3797,5133,4642,5401,3813,5122,4657,5420,3830,5110,4670,5440],
    pointUp:[3430,5390,4330,5700,3437,5380,4374,5623,3444,5368,4413,5543,3451,5354,4445,5460,3457,5341,4472,5375,3463,5328,4492,5288,3469,5317,4505,5200,3477,5309,4512,5111,3485,5305,4512,5022,3497,5306,4507,4934,3513,5312,4495,4846,3535,5323,4477,4758,3562,5339,4454,4672,3596,5356,4425,4588,3634,5373,4392,4506,3677,5388,4353,4425,3722,5398,4311,4347,3768,5402,4264,4272,3813,5400,4213,4199,3857,5392,4158,4129,3900,5379,4099,4062,3942,5363,4037,3998,3983,5346,3971,3938,4026,5333,3902,3882,4070,5330,3830,3830],
    tap:[3430,5390,4330,5700,3430,5390,4329,5698,3430,5390,4329,5696,3430,5390,4328,5694,3430,5390,4328,5692,3430,5390,4327,5691,3430,5390,4326,5689,3430,5390,4326,5687,3430,5390,4325,5685,3430,5390,4325,5683,3430,5390,4324,5681,3430,5390,4324,5679,3430,5390,4323,5677,3430,5390,4323,5675,3430,5390,4322,5673,3430,5390,4323,5673,3430,5390,4325,5675,3430,5390,4325,5677,3430,5390,4326,5679,3430,5390,4327,5681,3430,5390,4327,5683,3430,5390,4328,5684,3430,5390,4329,5686,3430,5390,4329,5688,3430,5390,4330,5690],
    wave:[3430,5390,4330,5700,3439,5382,4374,5614,3443,5372,4411,5524,3445,5362,4443,5433,3446,5352,4468,5339,3448,5345,4485,5244,3452,5342,4495,5148,3459,5345,4498,5051,3472,5355,4493,4954,3491,5372,4481,4858,3519,5395,4462,4764,3555,5423,4435,4670,3600,5452,4403,4579,3652,5480,4364,4491,3708,5502,4320,4404,3766,5517,4270,4321,3822,5524,4216,4241,3876,5522,4158,4164,3926,5512,4095,4090,3972,5495,4029,4020,4016,5473,3959,3953,4057,5449,3886,3889,4099,5427,3810,3829,4142,5412,3731,3773,4190,5410,3650,3720],
  };
  function atKnot(track,t,axis){
    const last=track.length/4-1, u=clamp(t,0,1)*last;
    const i=Math.min(last-1,Math.floor(u));
    return lerp(track[4*i+axis],track[4*i+4+axis],u-i)*.1;
  }
  function gesture(name,t,d=2.4){
    const start=.09,up=.64,down=.72;
    const hold=d>3?d-.97:1.48;
    const p=curve((t-start)/up)*(1-curve((t-hold)/down));
    const fingers=curve((t-start-.055)/up)*(1-curve((t-hold-.04)/down));
    const w=Math.sin((t-.6)*9.4)*curve((t-.56)/.28)*(1-curve((t-1.32)/.34));
    const nod=Math.sin((t-.56)*7.5);
    const track=elbowTracks[name];
    if(!track || p<.00001)return relaxed.slice();
    const [dev,cel]={
      back:[-.11,'curled'],hip:[-.11,'curled'],wave:[.30+.19*w,'wave'],
      heart:[-.01,'chest'],giggle:[.12+.027*nod,'cover'],chin:[-.035,'chin'],
      hair:[-.10,'arch'],point:[.035,'point'],pointUp:[.08,'index'],
      cheer:[.125,'fist'],tap:[-.21,'tap'],invite:[.27,'wave']
    }[name];
    const arc=4*p*(1-p);
    const small=name==='tap'||name==='point';
    // Let the elbow lead the reach and follow on the return.
    const lead=small ? p : p+arc*(t<hold ? .057 : -.044);
    const ex=atKnot(track,lead,0)-(name==='wave'?4*w:0);
    const ey=atKnot(track,lead,1)+(name==='cheer'?-3*w:0);
    const wx=atKnot(track,p,2)+(name==='wave'?8*w:name==='hair'?6*nod*p:0);
    const wy=atKnot(track,p,3)-(name==='cheer'?10*w:0);
    let bend=lerp(relaxed[4],dev,fingers);
    let frame=cel,back=0;
    if(name==='back'){
      back=p>.21?1:0;frame=p<.19?'rest':p<.63?'loose':'curled';
    }else if(name==='tap'){
      frame=p>.44&&Math.sin((t-.34)*10)>.04?'tap':'rest';
    }else if(name==='point'||name==='hip'){
      frame=p<.35?'rest':p<.63?'loose':cel;
    }else{
      // Elbow leads on the way up. Maintain a bent arm as it approaches the face.
      const high=['wave','invite','pointUp','cheer'].includes(name);
      bend+=arc*(high?.20:.11);
      if(fingers<.13)frame='rest';
      else if(fingers<.33)frame='loose';
      else if(fingers<.44)frame='flex';
      else if(high && fingers<.625)frame='turnIn';
      else if(high && fingers<.715)frame='edge';
      else if(high && fingers<.837 && name!=='cheer' && name!=='pointUp')frame='turnOut';
      else if(fingers<.78)frame=high?(name==='cheer'?'fist':cel):'arch';
      else if(name==='invite'&&fingers>.92)frame='wave';
    }
    return [ex,ey,wx,wy,clamp(bend,-.48,.5),frame,back];
  }
  let armNow=relaxed.slice(),hoverAt=-10;
  function stepHand(dt){
    const t=marina.behaviorTime,name=poseFor[marina.behavior];
    let target=gesture(handTakes[act.id],act.t);
    if(game.phase==='IDLE'){
      if(name)target=gesture(name,t,marina.behaviorDuration);
      if(game.hoverChoice)target=gesture(game.hoverChoice==='LOW'?'point':'invite',(marina.time-hoverAt-.22)*1.15);
    }
    for(let i=0;i<5;i++)armNow[i]=lerp(armNow[i],target[i],1-Math.exp(-dt*28));
    // Change the drawing in the turn, never teleport a raised hand to a resting silhouette.
    const above=570-armNow[3];
    if(target[5]==='rest'&&above>31){
      if(above<85)armNow[5]='loose';
      else if(above<133)armNow[5]='flex';
    }else armNow[5]=target[5];
    armNow[6]=target[6];
  }

  function drawFreeHand(c,a){
    const [ex,ey,wx,wy,bend,cel]=a;
    const ink='#1a0f1b',skin='#ffcfcb',rose='#ee9eaa',blouse='#f9e4ed',shade='#d4afc5';
    const path=(pts,color,edge=3.35)=>{
      c.beginPath();c.moveTo(...pts[0]);
      for(const v of pts.slice(1))v.length===2?c.lineTo(...v):c.bezierCurveTo(...v);
      if(color){c.closePath();c.fillStyle=color;c.fill()}
      if(edge){c.strokeStyle=ink;c.lineWidth=edge;c.stroke()}
    };
    const link=(x,y,u,v)=>{
      c.translate(x,y);c.rotate(Math.atan2(v-y,u-x));return Math.hypot(v-y,u-x);
    };
    c.save();c.lineJoin='round';c.lineCap='round';
    // Roll the sleeve around the deltoid, with the seam toward the armpit.
    c.save();const m=link(551,389,ex,ey);
    const seam=m-53;
    path([[-28,38],[-67,16,-49,-40,-13,-52],[9,-61,39,-53,62,-57],
          [seam-57,-66,seam-35,-70,seam-16,-58],[seam+10,-58,seam+23,-28,seam+18,16],
          [seam+17,41,seam+4,65,seam-23,61],[seam-34,73,seam-72,58,49,56],
          [26,57,-12,54,-28,38]],blouse);
    path([[-36,-24],[-16,-49,36,-36,81,-28],[62,-42,30,-54,14,-53],[-7,-54,-26,-47,-36,-24]],shade,0);
    path([[seam-90,-38],[seam-67,-29,seam-23,-37,seam+5,-14],[seam+3,-39,seam-23,-51,seam-33,-55],[seam-25,-48,seam-51,-37,seam-90,-38]],shade,0);
    path([[seam-48,57],[seam-8,20,seam-40,-15,seam-44,-23],[seam-28,-4,seam-16,39,seam-48,57]],shade,0);
    path([[seam-16,-58],[seam-3,-43,seam-2,-15,seam-12,13]],null,2.8);
    path([[seam-22,61],[seam-42,61,seam-47,35,seam-55,23]],null,2.3);
    path([[-5,47],[25,50,44,39,64,13],[44,43,20,51,-5,47]],ink,0);
    path([[seam-45,-55],[seam-70,-44,seam-80,-18,seam-81,6]],null,2.25);
    path([[seam-9,55],[seam-2,29,seam+9,-32,seam-19,-52],[seam+8,-73,seam+39,-42,seam+44,-16],
          [seam+54,16,seam+40,56,seam+21,58],[seam+10,61,seam+2,60,seam-9,55]],blouse);
    path([[seam+8,-52],[seam+19,-37,seam+29,-2,seam+11,52],[seam+36,21,seam+39,-34,seam+8,-52]],shade,0);
    path([[m-29,43],[m-3,40,m+5,-4,m-20,-41],[m-40,-35,m-50,21,m-29,43]],'#9d7591',2.6);
    // The exposed inner elbow stays inside the rolled sleeve.
    path([[m-32,-27],[m-5,-33,m+17,-16,m+17,0],[m+18,19,m-8,29,m-31,25],
          [m-37,8,m-36,-11,m-32,-27]],skin,2.5);
    path([[m-33,-25],[m-18,-29,m-3,-23,m+1,-19],[m-19,-18,m-20,9,m-25,24],
          [m-33,24],[m-34,7,m-36,-14,m-33,-25]],rose,0);
    c.restore();
    c.save();const n=link(ex,ey,wx,wy);
    // Use one continuous contour so the outer ink follows the fill exactly.
    const outer=[[-23,-12],[-15,-27,5,-30,n*.34,-26],
      [n*.63,-23,n*.78,-15,n+2,-14],[n+2,14],
      [n*.68,14,n*.39,27,7,29],[-3,30,-11,28,-17,22],
      [-25,14,-29,0,-23,-12]];
    path(outer,skin,3);
    path([[-23,-3],[-17,31,n*.35,18,n*.65,13],[n*.82,11,n-6,11,n,10],
      [n,12],[n*.65,13,n*.39,25,7,27],[-14,29,-25,15,-23,-3]],rose,0);
    path([[-7,-17],[0,-21,12,-20,17,-17],[6,-19,1,-16,-7,-17]],'#da8996',0);
    path([[n*.26,-20],[n*.42,-21,n*.52,-18,n*.57,-16],
      [n*.44,-18,n*.33,-17,n*.26,-20]],'#fff0e7',0);
    c.translate(n,0);c.rotate(bend);
    const [atlas,x,y,w,h,ax,ay,z,rot]=cels[cel];
    c.save();c.rotate(rot);
    c.drawImage(assets.hands[atlas],x,y,w,h,(x-ax)*z,(y-ay)*z,w*z,h*z);
    c.restore();
    // Narrow sailor cuff covers the wrist seam across different foreshortenings.
    c.rotate(-bend*.54);
    path([[-12,-17],[-7,-21,1,-21,5,-18],[10,-9,9,11,5,18],[0,21,-8,20,-12,17],[-7,8,-7,-7,-12,-17]],'#243457',2.2);
    path([[-6,-18],[-2,-9,-2,10,-6,18]],null,1.5);
    c.beginPath();c.arc(-1,0,7.4,0,Math.PI*2);c.fillStyle='#ffcf56';c.fill();c.strokeStyle=ink;c.lineWidth=1.9;c.stroke();
    c.beginPath();c.arc(-3,-2,2.5,0,Math.PI*2);c.fillStyle='#fffae4';c.fill();
    c.restore();c.restore()
  }

  function acting(id,t){
    const e=x=>{x=clamp(x,0,1);return x*x*(3-2*x)};
    const beat=(a,b,c,d)=>e((t-a)/(b-a))*(1-e((t-c)/(d-c)));
    const p=beat(.09,.46,1.14,2.08), q=beat(.22,.37,.6,.86), r=beat(.72,.9,1.02,1.33);
    const wave=p*Math.sin(9*(t-.25)), step=q+r;
    let tilt=0,nod=0,arm=0,cup=0,lift=0,lean=0,smile=0,open=0,round=0,x=0,y=0,l=0,h=0,flush=0,fx='';
    switch(id){
      case 0: l=h=beat(.28,.42,.85,1.12); smile=.36*p;open=15*p;tilt=-.125*p;arm=.23*p;lift=-8*q;fx='spark';break;
      case 1: h=beat(.37,.48,.81,.98);tilt=.15*p;arm=.17*q;cup=.12*r;smile=.35*p;flush=p;break;
      case 2: nod=13*step;tilt=-.045*p;arm=.13*step;smile=.29*p;l=h=.47*step;cup=-.05*step;break;
      case 3: lift=-14*step;lean=6*wave;arm=.28*step;cup=.12*step;open=18*p;smile=.33*p;l=h=.8*r;fx='spark';break;
      case 4: l=h=q;round=q;open=10*q;lift=8*q;nod=10*q;tilt=.115*r;smile=.35*r;arm=.17*r;flush=r;break;
      case 5: x=4*wave;nod=-8*q;tilt=.13*r;arm=.23*p;open=13*q;round=q;cup=-.1*p;smile=.3*r;fx='spark';break;
      case 6: nod=19*p;lift=11*p;arm=-.085*p;cup=.07*p;l=h=beat(.36,.56,.99,1.28);smile=.26*p;break;
      case 7: l=h=beat(.25,.41,1.08,1.36);open=9*p+8*step;tilt=-.105*p;lift=-7*step;arm=.12*p+.04*wave;smile=.36*p;flush=p;break;
      case 8: l=h=beat(.36,.53,.74,.98);nod=11*p;lift=8*r;smile=-.97*p;round=q;open=6*q;arm=-.066*p;break;
      case 9: tilt=.115*wave;lean=8*wave;x=3*wave;l=h=.55*p;arm=.09*p;smile=-.91*p;break;
      case 10: x=-4*q+4*r;y=4*p;tilt=-.14*p;arm=-.104*p;nod=9*step;round=q;open=8*q;smile=-.99*p;break;
      case 11: tilt=.12*p;smile=-1.2*p;round=.36*p;l=h=.36*p;flush=p;x=-4*p;arm=.13*r;break;
      case 12: nod=-9*q+11*r;lean=6*wave;arm=.20*q;cup=-.105*q;round=p;open=15*q+7*r;smile=-.67*p;y=4*r;fx='alert';break;
      case 13: l=h=.90*q;tilt=.155*p;smile=.12*r;lift=-6*q;arm=.10*q;cup=.09*r;x=4*r;flush=p;fx='drop';break;
      case 14: tilt=-.136*p;l=h=.42*p;smile=-.46*p;nod=8*r;arm=.115*r;lean=-6*p;break;
      case 15: l=h=beat(.51,.7,1,1.27);nod=12*p;smile=-.97*p;arm=.20*p;cup=.055*p;lift=6*p;break;
      case 16: x=4.5*p;y=-2*p;tilt=.11*p;lean=8*p;arm=.08*r;break;
      case 17: l=h=beat(.3,.58,.98,1.39);nod=16*p;tilt=-.08*p;open=9*r;round=r;smile=-.5*p;break;
      case 18: arm=.26*p+.088*wave;h=q;tilt=-.087*p;smile=.32*p;break;
      case 19: lift=-6*step;nod=6*step;tilt=.082*wave;arm=.09*p+.045*wave;l=h=.65*r;break;
    }
    if(id>=20){
      tilt=[.067,-.08,-.082,.052,-.078,.068,-.117,.052][id-20]*p;
      if(id===22){l=h=q;smile=.34*p;flush=p}
      if(id===25){lift=-6*step;open=14*p;smile=.29*p}
      if(id===26){x=-4*p;y=-3*p;smile=-.44*p}
      if(id===23)y=4*p;
    }
    return {id,tilt,nod,arm,cup,lift,lean,smile,open,round,x,y,l,h,flush,fx,p,t};
  }
  let act=acting(-1,0);
  function accents(c){
    if(!act.fx||act.p<.02||ui.explode||ui.showPivots)return;
    c.save();c.translate(393,159-20*act.p);c.scale(act.p,act.p);
    if(act.fx==='spark'){
      for(let j=0;j<3;j++){
        c.save();c.translate([0,480,-37][j],[0,15,53][j]);c.rotate(.4*Math.sin(act.t*6+j));
        const size=13+5*Math.sin(8*act.t+j);
        c.beginPath();for(let k=0;k<8;k++){const a=k*Math.PI/4,d=k%2?size*.32:size;c[k?'lineTo':'moveTo'](d*Math.cos(a),1.45*d*Math.sin(a))}
        c.closePath();c.fillStyle='#ffe078';c.fill();c.restore()
      }
    }else if(act.fx==='drop'){
      c.translate(35,43+act.t*13);c.beginPath();c.moveTo(0,-18);c.bezierCurveTo(-19,6,-7,15,0,15);c.bezierCurveTo(10,15,16,7,0,-18);c.fillStyle='#8ce6fa';c.fill()
    }else{
      c.lineCap='round';c.strokeStyle='#ffc39f';c.lineWidth=6;
      for(let j=0;j<3;j++){c.rotate(.5);c.beginPath();c.moveTo(-16,0);c.lineTo(-38,0);c.stroke()}
    }c.restore()
  }
  // Preview a pose on an isolated canvas, restoring live rig fields after each paint.
  function sampleTake(c,id,t){
    const saved=[game,marina,face,ui,dialogue].map(o=>({...o})), keep=act, savedArm=armNow;
    try{
      const idle=id>=16;
      Object.assign(game,{phase:idle?'IDLE':'RESOLVE',phaseTime:t,lastResult:idle?null:{won:id<8},hoverChoice:null});
      Object.assign(ui,{showPivots:false,checkerStage:false,explode:0});
      Object.assign(marina,{behavior:'idle',time:t,phaseAir:t*1.55,armInviteRot:0,armCupRevealRot:0,
        hoverLeanX:0,torsoSlouch:0,torsoScaleBonus:0,headTiltSpring:0,armGripShrugX:0,armGripShrugY:0,
        blinkStage:0,pupilOffset:{x:0,y:0},quiet:0,ponytailAngle:0});
      dialogue.speaking=false;
      act=acting(id,t);armNow=gesture(handTakes[id],t);
      marina.ponytailAngle=-acting(id,Math.max(0,t-.13)).tilt*.49+.012*Math.sin(t*3);
      updateFace(1);
      c.drawImage(assets.bgCasino,0,0,1280,720);
      renderLiveCutoutRig(c);
      if(!idle){
        const dice=id===12?[3,3,3]:id===4?[3,4,3]:id===10?[4,4,3]:id<8?[2,3,4]:[6,5,2];
        dice.forEach((v,j)=>{if(assets.diceImgs[v])c.drawImage(assets.diceImgs[v],534+78*j,608,56,56)});
      }
    }finally{
      [game,marina,face,ui,dialogue].forEach((o,j)=>Object.assign(o,saved[j]));act=keep;armNow=savedArm;
    }
  }
  function installGallery(){
    const el=id=>document.getElementById(id);
    const box=el('theater'), ctx=el('audition').getContext('2d');
    let id=0, start=0,playing=true,frame=0;
    function choose(n){
      id=(n+takes.length)%takes.length;
      start=performance.now();
      el('caption').textContent=takes[id][0]+'  /  “'+takes[id][1]+'”';
      box.querySelectorAll('button[data-take]').forEach(b=>b.setAttribute('aria-pressed',String(+b.dataset.take===id)));
    }
    function show(now){
      if(!box.open)return;
      if(playing && now-start>=2470)choose(id+1);
      sampleTake(ctx,id,Math.max(0,now-start)/1000%2.47);
      frame=requestAnimationFrame(show);
    }
    function auto(v){playing=v;el('auto').textContent=v?'Loop this take':'Play all'}
    takes.forEach(([name],i)=>{
      const b=document.createElement('button');b.type='button';b.textContent=name;b.dataset.take=i;
      b.onclick=()=>{auto(false);choose(i)};
      el(i<8?'won-set':i<16?'lost-set':i<20?'idle-set':'hand-set').append(b);
    });
    el('view-takes').disabled=false;
    el('view-takes').onclick=()=>{box.showModal();auto(true);choose(20);frame=requestAnimationFrame(show)};
    el('auto').onclick=()=>auto(!playing);
    el('exit-takes').onclick=()=>box.close();
    box.onclose=()=>{cancelAnimationFrame(frame);lastFrameTs=performance.now()};
    box.onkeydown=e=>{if(['ArrowLeft','ArrowRight'].includes(e.key)){e.preventDefault();auto(false);choose(id+(e.key==='ArrowLeft'?-1:1))}};
  }

  function resolveRound() {
    const vals = game.dice.map((d) => d.value);
    const sum = vals[0] + vals[1] + vals[2];
    const isTriple = vals[0] === vals[1] && vals[1] === vals[2];
    const isLow = !isTriple && sum >= 4 && sum <= 10;
    const isHigh = !isTriple && sum >= 11 && sum <= 17;
    const won = (game.choice === 'LOW' && isLow) || (game.choice === 'HIGH' && isHigh);
    const isRelief = won && ((game.choice === 'LOW' && sum === 10) || (game.choice === 'HIGH' && sum === 11));

    let payout = 0;
    if (won) {
      payout = game.lockedWager * 2;
      game.bankroll += payout;
      game.winStreak += 1;
    } else {
      game.winStreak = 0;
    }

    game.lastResult = {
      dice: vals,
      sum,
      isTriple,
      isRelief,
      won,
      wager: game.lockedWager,
      choice: game.choice,
    };

    game.lastResult.take=selectTake(game.lastResult);
    game.history.unshift(game.lastResult);
    if (game.history.length > 9) game.history.pop();
    renderHistory();
    updateBankrollUI();

    // Update winner plaque glow
    if (won) {
      const btn = game.choice === 'LOW' ? dom['btn-choice-low'] : dom['btn-choice-high'];
      if (btn) btn.classList.add('locked-winner');
    }

    const [title,words]=takes[game.lastResult.take];
    if(won)audio.playWin(isRelief);else audio.playLose(isTriple);
    marina.ponytailVel+=won ? .35 : .13;
    showResultBanner(isTriple?'triple':won?'win':'lose',isTriple?'TRIPLE':won?'YOU WIN':'HOUSE WINS',
      (won?'+':'−')+formatMoney(game.lockedWager),vals.join(' + ')+' = '+sum);
    say(words,title,'mouth_smile');

    // Unlock buttons shortly so player can admire revealed dice & immediately bet again
    setChoiceButtonsDisabled(false);
    updateBehaviorHUD();
  }

  function showResultBanner(kind, kicker, headline, detail) {
    if (!dom['result-banner']) return;
    dom['result-banner'].className = `result-banner ${kind}`;
    dom['result-kicker'].textContent = kicker;
    dom['result-headline'].textContent = headline;
    dom['result-detail'].textContent = detail;
  }

  function hideResultBanner() {
    if (dom['result-banner']) dom['result-banner'].classList.add('hidden');
  }

  function renderHistory() {
    const strip = dom['history-strip'];
    if (!strip) return;
    if (!game.history.length) {
      strip.innerHTML = '<span class="history-empty">No rolls yet</span>';
      return;
    }
    strip.innerHTML = '';
    game.history.forEach((h) => {
      const pill = document.createElement('span');
      pill.className = 'hist-pill ' + (h.isTriple ? 'triple' : h.won ? 'win' : 'lose');
      pill.title = `Bet ${h.choice} · Dice [${h.dice.join(', ')}] = ${h.sum}`;
      pill.textContent = h.isTriple ? `T${h.dice[0]}×3` : `${h.sum} ${h.won ? 'W' : 'L'}`;
      strip.appendChild(pill);
    });
  }

  function updateGameState(dt) {
    const cupCenter = assets.anchors.cupCenter || DEFAULT_ANCHORS.cupCenter;
    const cupReveal = assets.anchors.cupReveal || DEFAULT_ANCHORS.cupReveal;
    game.phaseTime += dt;

    if (game.phase === 'IDLE') {
      game.cupPos.x = lerp(game.cupPos.x, cupCenter.x, clamp(dt * 8, 0, 1));
      game.cupPos.y = lerp(game.cupPos.y, cupCenter.y, clamp(dt * 8, 0, 1));
      game.cupPos.rot = lerp(game.cupPos.rot, 0, clamp(dt * 8, 0, 1));
      game.betChipPos.visible = false;
      return;
    }

    if (game.phase === 'BET_LOCKED') {
      game.cupPos.x = lerp(game.cupPos.x, cupCenter.x, clamp(dt * 10, 0, 1));
      game.cupPos.y = lerp(game.cupPos.y, cupCenter.y, clamp(dt * 10, 0, 1));
      game.cupPos.rot = lerp(game.cupPos.rot, 0, clamp(dt * 10, 0, 1));
      if (game.phaseTime >= 0.30) {
        game.phase = 'GRAB_CUP';
        game.phaseTime = 0;
        audio.playThud(160);
        updateBehaviorHUD();
      }
      return;
    }

    if (game.phase === 'GRAB_CUP') {
      const dur = 0.48;
      const p = easeInOutCubic(game.phaseTime / dur);
      game.cupPos.x = cupCenter.x;
      game.cupPos.y = cupCenter.y - Math.sin(p * Math.PI) * 10;
      game.cupPos.rot = -0.05 * p;
      if (game.phaseTime >= dur) {
        game.phase = 'SHAKE_LOOP';
        game.phaseTime = 0;
        updateBehaviorHUD();
      }
      return;
    }

    if (game.phase === 'SHAKE_LOOP') {
      const dur = 1.15;
      const t = game.phaseTime;
      const intensity = Math.sin(clamp(t / dur, 0, 1) * Math.PI);
      const freq = 34;
      game.cupPos.x = cupCenter.x + Math.sin(t * freq) * 26 * (0.4 + 0.6 * intensity);
      game.cupPos.y = cupCenter.y - 26 + Math.abs(Math.cos(t * freq * 0.8)) * 22 * intensity;
      game.cupPos.rot = Math.sin(t * freq) * 0.22 * (0.4 + 0.6 * intensity);

      // Drive ponytail spring during cup shake
      marina.ponytailVel += Math.cos(t * freq) * dt * 16;

      game.shakeSoundAccum += dt;
      if (game.shakeSoundAccum >= 0.088) {
        game.shakeSoundAccum = 0;
        audio.playRattle();
        if (Math.random() < 0.45) {
          spawnComicParticle('sparkle', game.cupPos.x + randRange(-45, 45), game.cupPos.y - 35, '✦');
        }
      }

      if (t >= dur) {
        game.phase = 'SUSPENSE_GLANCE';
        game.phaseTime = 0;
        audio.playThud(115);
        say('Ready… for the reveal?', 'Suspense Glance', 'mouth_smile');
        updateBehaviorHUD();
      }
      return;
    }

    if (game.phase === 'SUSPENSE_GLANCE') {
      game.cupPos.x = lerp(game.cupPos.x, cupCenter.x, clamp(dt * 18, 0, 1));
      game.cupPos.y = lerp(game.cupPos.y, cupCenter.y, clamp(dt * 18, 0, 1));
      game.cupPos.rot = lerp(game.cupPos.rot, 0, clamp(dt * 18, 0, 1));
      if (game.phaseTime >= 0.58) {
        game.phase = 'REVEAL_LIFT';
        game.phaseTime = 0;
        spawnRevealedDice();
        updateBehaviorHUD();
      }
      return;
    }

    if (game.phase === 'REVEAL_LIFT') {
      const dur = 0.68;
      const t = clamp(game.phaseTime / dur, 0, 1);
      const e = easeInOutCubic(t);
      // Smooth arc lifting cup from center to (68%, 62%)
      game.cupPos.x = lerp(cupCenter.x, cupReveal.x, e);
      game.cupPos.y = lerp(cupCenter.y, cupReveal.y, e) - Math.sin(t * Math.PI) * 115;
      game.cupPos.rot = Math.sin(t * Math.PI) * 0.24 + 0.06 * e;

      // Animate 3 independent dice tumbling & settling inside 41-59% X, 81-96% Y
      game.dice.forEach((d, idx) => {
        const dtNorm = clamp((t - idx * 0.06) / 0.85, 0, 1);
        const de = easeOutCubic(dtNorm);
        d.x = lerp(d.startX, d.targetX, de);
        d.y = lerp(d.startY, d.targetY, de);
        // Parabolic bounce height
        const bounce = dtNorm < 0.7 ? Math.abs(Math.sin(dtNorm * Math.PI * 2.2)) * (1 - dtNorm) * 58 : 0;
        d.z = bounce;
        d.rot = lerp(d.rot, d.targetRot, clamp(dt * 9, 0, 1));
        if (dtNorm < 0.72) {
          if (Math.random() < 0.35) d.showValue = Math.floor(Math.random() * 6) + 1;
        } else {
          d.showValue = d.value;
        }
      });

      if (game.phaseTime >= dur) {
        game.dice.forEach((d) => {
          d.x = d.targetX;
          d.y = d.targetY;
          d.z = 0;
          d.rot = d.targetRot;
          d.showValue = d.value;
        });
        game.phase = 'RESOLVE';
        game.phaseTime = 0;
        resolveRound();
      }
      return;
    }

    if (game.phase === 'RESOLVE') {
      if (game.phaseTime>3.4 && game.phaseTime-dt<=3.4) hideResultBanner();
      // Keep cup gracefully held/set at (68%, 62%) so player clearly sees dice & reveal layout
      game.cupPos.x = lerp(game.cupPos.x, cupReveal.x, clamp(dt * 8, 0, 1));
      game.cupPos.y = lerp(game.cupPos.y, cupReveal.y, clamp(dt * 8, 0, 1));
      game.cupPos.rot = lerp(game.cupPos.rot, 0.05, clamp(dt * 8, 0, 1));
    }
  }

  // =========================================================================
  // Marina Autonomous Animation & Secondary Physics Update (60fps)
  // =========================================================================
  // Timed expressions, independent of dialogue length and of the time spent on a result.
  const face = {left:1,right:1,x:0,y:0,smile:0.66,open:0,round:0,tilt:0,nod:0};
  function updateFace(dt) {
    const result=game.phase==='RESOLVE' && game.lastResult;
    const t=game.phaseTime, now=marina.time;
    const ease=x=>{x=clamp(x,0,1);return x*x*(3-2*x)};
    const pulse=(x,a,b,c,d)=>ease((x-a)/(b-a))*(1-ease((x-c)/(d-c)));
    const win=result && result.won;
    const inspect=result ? 1-ease((t-.28)/.53) : game.phase==='REVEAL_LIFT' ? 1 : 0;
    const idle=game.phase==='IDLE' || (result && t>1.9);
    const beat=marina.behaviorTime;
    const beh=marina.behavior;
    const soft=(field,v,speed=10)=>face[field]=lerp(face[field],v,1-Math.exp(-speed*dt));
    const aside=idle && !game.hoverChoice ? pulse(now%6.85,2.3,2.47,3.04,3.41) : 0;
    soft('x',inspect ? -0.5 : marina.pupilOffset.x*1.03+aside*3.4,16);
    soft('y',inspect ? 4.4 : marina.pupilOffset.y*.81+aside*1.7+0.48,18);
    soft('tilt',-.036+.036*aside,7);
    soft('nod',inspect*6,12);
    let left=1,right=1;
    if(!result && ['bored','chin_rest','midnight_sleepy','yawn','forex_blowout'].includes(beh)){
      left=right=marina.eyeState==='eyes_closed'?0:.62;
    }
    if(beh==='first_visit') left=right=ease((beat-.19)/.23);
    if(beh==='same_day_visit'||beh==='fix_hair')right=1-pulse(beat,.38,.47,.60,.73);

    if(game.phase==='SUSPENSE_GLANCE')left=right=.79;
    left*=1-act.l;right*=1-act.h;
    soft('left',left,32);soft('right',right,32);
    const p=marina.blinkProgress;
    face.blink=marina.blinkStage===1 ? pulse(p,0,.31,.45,1) : 0;
    const talk=dialogue.speaking;
    const vowel=dialogue.activeViseme;
    const amount=({mouth_talk_o:10,mouth_talk_a:15,mouth_talk_e:6,mouth_happy:13})[vowel]||0;
    soft('open',Math.max(act.open,talk ? amount*.78 : beh==='yawn'?13:0),19);
    soft('round',act.round || (talk && vowel==='mouth_talk_o' || beh==='yawn' ? 1 : 0),19);
    soft('smile',clamp(.66+act.smile+.066*Math.sin(now*1.85),-.56,1),11);
  }

  function paintFace(c) {
    const ink='#26152e';
    function dot(x,y,r,col){c.beginPath();c.arc(x,y,r,0,2*Math.PI);c.fillStyle=col;c.fill()}
    function paint(col){c.fillStyle=col;c.fill()}
    function line(col,w){c.strokeStyle=col;c.lineWidth=w;c.stroke()}
    c.save();c.lineCap='round';c.lineJoin='round';
    for(const side of [-1,1]){
      c.save();c.translate(629+side*49,237);c.scale(side,1);
      const a=clamp((side<0?face.left:face.right)*(1-face.blink),0,1);
      const top=1-20*a, low=9+12*a;
      const inner=10, outer=11-17*a;
      const lid=()=>{c.moveTo(-30,inner);c.bezierCurveTo(-17,top-6,12,top-7,32,outer)};
      if(a>.06){
        c.save();c.beginPath();lid();c.bezierCurveTo(25,low+5,-18,low+6,-30,inner);c.closePath();
        paint('#fff7f8');c.clip();
        c.fillStyle='#dfd5ed';c.fillRect(-36,-32,72,25);
        const x=-2.4+side*clamp(face.x+act.x,-5,5),y=1+clamp(face.y+act.y,-3,5);
        dot(x,y,23,ink);dot(x,y,20.5,'#293a94');dot(x,y+5,15.6,'#3273d7');
        dot(x,y+10,9.5,'#59c7ef');dot(x,y-1,12.8,'#1b225d');
        c.beginPath();
        for(let j=0;j<10;j++){
          let r=j%2?5.9:11.3,ang=j*Math.PI/5-Math.PI/2;
          c[j?'lineTo':'moveTo'](x+Math.cos(ang)*r,y+Math.sin(ang)*r)
        }
        c.closePath();paint('#ffe265');
        dot(x-side*9,y-10,5.1,'#ffffff');dot(x+side*10,y+9,2.6,'#ffffff');
        c.restore();
        c.beginPath();c.moveTo(31,outer);c.bezierCurveTo(30,10,24,low,15,low);line('#542542',1.9);
      }
      c.beginPath();lid();
      c.bezierCurveTo(35,outer,39,outer-2,42,outer-5);
      c.bezierCurveTo(40,outer+2,35,outer+5,29,outer+5);
      c.bezierCurveTo(11,top+2,-10,top+2,-30,inner+2);c.closePath();paint(ink);
      c.beginPath();c.moveTo(23,outer-3);c.lineTo(31,outer-12);c.lineTo(29,outer+1);paint(ink);
      c.beginPath();c.moveTo(-21,top-5);c.bezierCurveTo(-8,top-11,5,top-11,16,top-6);line('#89334e',1.25);
      c.save();c.translate(16,29);c.scale(1,.4);dot(0,0,21+7*act.flush,'#ff91a77a');c.restore();
      c.restore();
    }
    c.translate(628,293-1.5*face.smile);c.scale(1-.48*face.round,1);
    const w=14+face.smile*7, h=face.smile<0?face.smile*13:2+face.smile*7, o=face.open;
    c.beginPath();c.moveTo(-w,0);c.bezierCurveTo(-w*.37,h,w*.31,h,w,-1);
    if(o>1){
      c.bezierCurveTo(w*.57,h+o*1.25,-w*.6,h+o*1.25,-w,0);c.closePath();
      paint('#802441');c.save();c.clip();dot(1,h+o+6,12,'#ff8ca3');c.restore();
      c.beginPath();c.moveTo(-w,0);c.bezierCurveTo(-w*.37,h,w*.31,h,w,-1);
      c.bezierCurveTo(w*.57,h+o*1.25,-w*.6,h+o*1.25,-w,0);c.closePath();
    }
    line('#502036',2.85);c.restore();
  }

  function updateMarinaRig(dt) {
    marina.time += dt;
    // Maintain one continuous breath oscillator across inputs and state changes.
    const now = marina.time;
    const idle = (game.phase === 'IDLE' || game.phase==='RESOLVE' && game.phaseTime>1.8) && marina.behavior === 'idle' && !game.hoverChoice;
    marina.quiet = lerp(marina.quiet || 0, idle ? 1 : 0, 1-Math.exp(-dt*4));
    marina.phaseAir = ((marina.phaseAir || 0) + dt * (1.49 + 0.105*Math.sin(now*0.57))) % (2*Math.PI);
    if (marina.nextGlance === undefined || now >= marina.nextGlance) {
      marina.nextGlance = now + randRange(2.3,5.2);
      marina.glanceStart = now;
      marina.glanceSide = Math.random()<0.5 ? 1 : -1;
    }
    const age = now-marina.glanceStart;
    marina.glance = marina.quiet*marina.glanceSide*clamp(age*8,0,1)*clamp((0.89-age)*4,0,1);


    // 1. Autonomous Idle Timer Progression (only when not actively shaking/revealing)
    if (game.phase === 'IDLE' && !dialogue.speaking && !game.hoverChoice) {
      marina.idleSeconds += dt * ui.idleSpeed;

      // 8-12s Look Around
      if (
        marina.idleSeconds >= marina.nextLookAroundAt &&
        !marina.triggeredMilestones.has('look_around') &&
        marina.behavior === 'idle'
      ) {
        marina.triggeredMilestones.add('look_around');
        triggerBehavior('look_around', { silent: true });
      }

      const milestones = [
        [15, 'fix_hair'],
        [25, 'finger_tap'],
        [35, 'chin_rest'],
        [50, 'bored'],
        [90, 'yawn'],
      ];
      for (const [sec, beh] of milestones) {
        if (marina.behavior === 'idle' && marina.idleSeconds >= sec && !marina.triggeredMilestones.has(beh)) {
          marina.triggeredMilestones.add(beh);
          triggerBehavior(beh, { silent: true });
          break;
        }
      }
    }

    if (marina.idleSeconds>101 && marina.behavior==='idle') resetIdleTimers();
    // Update Behavior Duration
    if (marina.behavior !== 'idle') {
      marina.behaviorTime += dt;
      if (marina.behaviorDuration > 0 && marina.behaviorTime >= marina.behaviorDuration) {
        marina.behavior = marina.midnightAmbient ? 'midnight_sleepy' : 'idle';
        marina.behaviorTime = 0;
        marina.behaviorDuration = 0;
        updateBehaviorHUD();
      }
    }

    // Midnight sleepy periodic Zzz particle (IDLE only — never float Zzz over active cup rolls!)
    if (marina.behavior === 'midnight_sleepy' && game.phase === 'IDLE' && Math.random() < dt * 0.55) {
      spawnComicParticle('zzz', 748 + randRange(-15, 18), 175, pick(['Z', 'z', 'Zzz']));
    }

    // Finger tap rhythmic sound beats
    if (marina.behavior === 'finger_tap') {
      const beat = Math.floor(marina.behaviorTime * 4.2);
      if (beat !== marina.lastTapBeat && beat % 2 === 0) {
        marina.lastTapBeat = beat;
        audio.playFingerTap();
      }
    }

    // 2. Smooth Natural Blink Controller (3-6s random + double-blink, 0..1 progress)
    const closedEyeBehaviors = ['yawn', 'forex_blowout', 'first_visit'];
    const pauseBlink =
      !marina.manualBlinkPriority &&
      (closedEyeBehaviors.includes(marina.behavior) || game.phase === 'SUSPENSE_GLANCE');
    if (!pauseBlink) {
      if (marina.blinkStage === 0) {
        marina.blinkProgress = 0;
        marina.blinkTimer -= dt;
        if (marina.blinkTimer <= 0) {
          startBlink(false, false);
        }
      } else if (marina.blinkStage === 1) {
        const blinkDur = marina.pendingDoubleBlink ? 0.153 : 0.184;
        marina.blinkPhaseT += dt;
        marina.blinkProgress = clamp(marina.blinkPhaseT / blinkDur, 0, 1);
        if (marina.blinkPhaseT >= blinkDur) {
          if (marina.pendingDoubleBlink) {
            marina.pendingDoubleBlink = false;
            marina.blinkStage = 2; // short natural open pause between double-blink beats
            marina.blinkPhaseT = 0;
            marina.blinkProgress = 0;
          } else {
            marina.blinkStage = 0;
            marina.blinkPhaseT = 0;
            marina.blinkProgress = 0;
            marina.manualBlinkPriority = false;
          }
        }
      } else if (marina.blinkStage === 2) {
        marina.blinkPhaseT += dt;
        marina.blinkProgress = 0;
        if (marina.blinkPhaseT >= 0.08) {
          marina.blinkStage = 1;
          marina.blinkPhaseT = 0;
        }
      }
    } else {
      marina.blinkStage = 0;
      marina.blinkProgress = 0;
      marina.manualBlinkPriority = false;
    }

    // 3. Determine Active Eye & Mouth Expression States (smooth, zero mouth strobing)
    let eye = 'eyes_open';
    let mouth = dialogue.speaking ? dialogue.activeViseme : (dialogue.endMouth || 'mouth_smile');

    if (game.phase === 'GRAB_CUP') {
      eye = 'eyes_open';
      mouth = dialogue.speaking ? dialogue.activeViseme : 'mouth_smile';
    } else if (game.phase === 'SHAKE_LOOP') {
      eye = 'eyes_open';
      mouth = dialogue.speaking ? dialogue.activeViseme : 'mouth_happy';
    } else if (game.phase === 'SUSPENSE_GLANCE') {
      eye = 'eyes_smug';
      mouth = dialogue.speaking ? dialogue.activeViseme : 'mouth_smile';
    } else if (game.phase === 'REVEAL_LIFT') {
      eye = game.phaseTime > 0.24 ? 'eyes_surprised' : 'eyes_open';
      mouth = game.phaseTime > 0.24 ? 'mouth_talk_o' : 'mouth_smile';
    } else if (game.phase === 'RESOLVE' && game.lastResult) {
      if (game.lastResult.isTriple) {
        eye = 'eyes_smug';
        mouth = dialogue.speaking ? dialogue.activeViseme : 'mouth_happy';
      } else if (game.lastResult.isRelief) {
        eye = marina.behaviorTime < 1.3 ? 'eyes_surprised' : 'eyes_wink';
        mouth = dialogue.speaking ? dialogue.activeViseme : 'mouth_happy';
      } else if (game.lastResult.won) {
        eye = game.winStreak >= 5 ? 'eyes_surprised' : game.winStreak === 3 ? 'eyes_half' : 'eyes_open';
        mouth = dialogue.speaking ? dialogue.activeViseme : game.winStreak >= 5 ? 'mouth_talk_o' : 'mouth_happy';
      } else {
        eye = 'eyes_wink';
        mouth = dialogue.speaking ? dialogue.activeViseme : 'mouth_smile';
      }
    }

    // Override with active autonomous / event behaviors
    switch (marina.behavior) {
      case 'fix_hair':
        eye = marina.behaviorTime > 1.4 && marina.behaviorTime < 2.5 ? 'eyes_wink' : 'eyes_open';
        break;
      case 'chin_rest':
        eye = 'eyes_half';
        break;
      case 'bored':
        eye = 'eyes_half';
        if (!dialogue.speaking) mouth = 'mouth_closed';
        break;
      case 'yawn':
        eye = 'eyes_closed';
        if (!dialogue.speaking) {
          mouth = marina.behaviorTime > 0.45 && marina.behaviorTime < 2.5 ? 'mouth_talk_o' : 'mouth_closed';
        }
        break;
      case 'midnight_sleepy': {
        // Authentic drowsy nodding with cute startled micro-jolt wake-up every 4.6s!
        const sleepyCycle = marina.time % 4.6;
        const joltWindow = sleepyCycle > 3.95 && sleepyCycle < 4.35;
        const joltIndex = Math.floor(marina.time / 4.6);
        if (joltWindow && joltIndex !== marina.lastSleepyJolt) {
          marina.lastSleepyJolt = joltIndex;
          marina.ponytailVel += 0.38;
        }
        if (joltWindow) {
          eye = 'eyes_open';
        } else if (sleepyCycle > 2.15 && sleepyCycle <= 3.95) {
          eye = 'eyes_closed';
        } else {
          eye = 'eyes_half';
        }
        if (!dialogue.speaking) mouth = 'mouth_closed';
        break;
      }
      case 'head_tilt':
        eye = 'eyes_smug';
        break;
      case 'finger_tap':
        eye = marina.behaviorTime > 0.7 && marina.behaviorTime < 3.2 ? 'eyes_smug' : 'eyes_open';
        break;
      case 'win_3_suspicious':
        eye = 'eyes_half';
        if (!dialogue.speaking) mouth = 'mouth_closed';
        break;
      case 'win_5_speechless':
        eye = 'eyes_surprised';
        if (!dialogue.speaking) mouth = 'mouth_talk_o';
        break;
      case 'forex_blowout':
        // Natural exasperated sigh: eyes_closed -> tired eyes_half (ZERO cartoon vector hand!)
        eye = marina.behaviorTime < 2.5 ? 'eyes_closed' : 'eyes_half';
        if (!dialogue.speaking) mouth = 'mouth_closed';
        break;
      case 'first_visit':
        eye = marina.behaviorTime < 0.7 ? 'eyes_closed' : 'eyes_open';
        if (!dialogue.speaking) mouth = 'mouth_happy';
        break;
      case 'same_day_visit':
        eye = 'eyes_wink';
        if (!dialogue.speaking) mouth = 'mouth_smile';
        break;
      case 'relief':
        eye = marina.behaviorTime < 1.2 ? 'eyes_surprised' : 'eyes_wink';
        if (!dialogue.speaking) mouth = 'mouth_happy';
        break;
      default:
        break;
    }

    // Apply smooth blink curve on top of open eyes
    if (eye === 'eyes_open' && marina.blinkStage === 1) {
      const p = marina.blinkProgress;
      if (p >= 0.285 && p <= 0.49) eye = 'eyes_closed';
      else if (p >= 0.075 && p <= 0.80) eye = 'eyes_half';
    }

    marina.eyeState = eye;
    marina.mouthState = mouth;

    // 4. Cursor / Hover / Look-Around Pupil Tracking (smoothly damped & expressive)
    const maxPx = assets.pupilMaxOffset ? assets.pupilMaxOffset.x : 7.0;
    const maxPy = assets.pupilMaxOffset ? assets.pupilMaxOffset.y : 4.0;
    let tx = 0;
    let ty = 0;
    if (game.hoverChoice === 'LOW') {
      tx = -maxPx;
      ty = maxPy * 0.9;
    } else if (game.hoverChoice === 'HIGH') {
      tx = maxPx;
      ty = maxPy * 0.9;
    } else if (game.phase === 'REVEAL_LIFT' || (game.phase === 'RESOLVE' && game.phaseTime < 2.4)) {
      tx = 0;
      ty = maxPy * 0.9;
    } else if (marina.behavior === 'look_around') {
      // Clear room scan: dining couple left -> glowing Ferris wheel right -> back center
      const p = marina.behaviorTime / Math.max(0.1, marina.behaviorDuration);
      tx = Math.sin(p * Math.PI * 2.0) * maxPx;
      ty = -maxPy * 0.3 + Math.cos(p * Math.PI * 2.0) * (maxPy * 0.35);
    } else if (marina.behavior === 'win_3_suspicious') {
      tx = Math.sin(marina.behaviorTime * 2.4) * (maxPx * 0.85);
      ty = maxPy * 0.45;
    } else if (marina.behavior === 'finger_tap') {
      tx = Math.sin(marina.behaviorTime * 1.8) * (maxPx * 0.45);
      ty = maxPy * 0.75;
    } else if (marina.behavior === 'bored') {
      tx = Math.sin(marina.time * 1.05) * (maxPx * 0.85);
      ty = -maxPy * 0.55;
    } else if (ui.eyeTracking) {
      tx = clamp(marina.mouseNorm.x * maxPx, -maxPx, maxPx);
      ty = clamp(marina.mouseNorm.y * maxPy, -maxPy, maxPy);
    }

    if (ui.eyeTracking) {
      tx = clamp(tx * 0.72 + marina.glance*2.4,-5,5);
      ty = clamp(ty * 0.65 + Math.abs(marina.glance)*1.3,-2.5,2.5);
    }
    const eyeSmooth = 1 - Math.exp(-dt * 17);
    marina.pupilOffset.x = lerp(marina.pupilOffset.x, tx, eyeSmooth);
    marina.pupilOffset.y = lerp(marina.pupilOffset.y, ty, eyeSmooth);

    if(game.phase==='IDLE' && marina.behavior==='idle' && !dialogue.speaking && !game.hoverChoice) {
      if(now>=(marina.bonusAt??5)){
        lastBonus=pick([16,17,18,19,20,21,22,23,24,26].filter(n=>n!==lastBonus));
        marina.bonusStart=now;marina.bonusAt=now+randRange(12,19);
      }
    }else marina.bonusStart=-100;
    act=game.phase==='RESOLVE'?acting(game.lastResult?.take??-1,game.phaseTime):acting(lastBonus,now-(marina.bonusStart??-100));
    stepHand(dt);
    updateFace(dt);
    // 5. Critically Damped Head Tilt, Slouch & Shoulder-Locked Arm Acting (ALL 14+ behaviors!)
    let desiredTilt = 0;
    let desiredSlouch = 0;
    let desiredTorsoScale = 0;
    let desiredBehaviorLean = 0;
    if (game.hoverChoice === 'LOW') {
      desiredTilt = -0.072;
      desiredBehaviorLean = -12;
    } else if (game.hoverChoice === 'HIGH') {
      desiredTilt = 0.072;
      desiredBehaviorLean = 12;
    } else if (marina.behavior === 'look_around') {
      const p = marina.behaviorTime / Math.max(0.1, marina.behaviorDuration);
      desiredTilt = Math.sin(p * Math.PI * 2.0) * 0.11;
      desiredBehaviorLean = Math.sin(p * Math.PI * 2.0) * 8;
    } else if (marina.behavior === 'head_tilt') {
      const pop = 1 + Math.sin(clamp(marina.behaviorTime / 0.5, 0, 1) * Math.PI) * 0.15;
      desiredTilt = (marina.targetHeadTilt || 0.18) * pop;
    } else if (marina.behavior === 'chin_rest') {
      desiredTilt = 0.15;
      desiredSlouch = 12;
      desiredBehaviorLean = 5;
    } else if (marina.behavior === 'fix_hair') {
      const flipBeat = Math.floor(marina.behaviorTime * 2.2);
      if (flipBeat !== marina.lastHairFlip && flipBeat < 4) {
        marina.lastHairFlip = flipBeat;
        marina.ponytailVel += (flipBeat % 2 === 0 ? 1 : -0.7) * 0.29;
      }
      desiredTilt = -0.13 + Math.sin(marina.behaviorTime * 5.0) * 0.045;
      desiredBehaviorLean = -5;
    } else if (marina.behavior === 'finger_tap') {
      desiredTilt = Math.sin(marina.behaviorTime * 3.8) * 0.045;
      desiredSlouch = 5;
    } else if (marina.behavior === 'bored') {
      desiredTilt = -0.11;
      desiredSlouch = 16;
      desiredBehaviorLean = -4;
    } else if (marina.behavior === 'yawn') {
      const yw = Math.sin(clamp(marina.behaviorTime / 3.6, 0, 1) * Math.PI);
      desiredTilt = -0.08 * yw;
      desiredSlouch = -7 * yw;
      desiredTorsoScale = 0.015 * yw;
    } else if (marina.behavior === 'midnight_sleepy') {
      const sleepyCycle = marina.time % 4.6;
      const joltWindow = sleepyCycle > 3.95 && sleepyCycle < 4.35;
      if (joltWindow) {
        desiredTilt = -0.02;
        desiredSlouch = 1;
      } else {
        const droop = clamp(sleepyCycle / 3.8, 0, 1);
        desiredTilt = 0.06 + droop * 0.095;
        desiredSlouch = 5 + droop * 14;
      }
    } else if (marina.behavior === 'forex_blowout') {
      // Exasperated head drop + heavy sigh shoulder sag (ZERO cartoon vector hand!)
      const sighEase = Math.sin(clamp(marina.behaviorTime / 4.8, 0, 1) * Math.PI);
      desiredTilt = -0.13 * (0.42 + 0.58 * sighEase);
      desiredSlouch = 15 * (0.42 + 0.58 * sighEase);
    } else if (marina.behavior === 'win_3_suspicious') {
      desiredTilt = -0.08;
      desiredSlouch = 8;
      desiredTorsoScale = 0.018;
    } else if (marina.behavior === 'win_5_speechless') {
      desiredTilt = 0.05;
      desiredSlouch = -7;
    } else if (marina.behavior === 'same_day_visit') {
      desiredTilt = 0.09 * Math.sin(clamp(marina.behaviorTime / 3.6, 0, 1) * Math.PI);
    } else if (marina.behavior === 'relief') {
      const rEase = Math.sin(clamp(marina.behaviorTime / 3.4, 0, 1) * Math.PI);
      desiredTilt = marina.behaviorTime < 1.1 ? -0.06 : 0.08 * rEase;
      desiredSlouch = marina.behaviorTime < 1.1 ? -6 : 6 * rEase;
    } else if (ui.eyeTracking) {
      desiredTilt = clamp(marina.mouseNorm.x * 0.045, -0.048, 0.048);
    }

    // Critically damped spring (lively & natural ease without robotic snapping or jitter)
    desiredTilt = 0.77*desiredTilt + marina.quiet*(0.016*Math.sin(now*0.84)+0.009*Math.sin(now*1.21)) + marina.glance*0.016;
    const headSpringK = 42;
    const headDamp = 11.4;
    const headAcc = (desiredTilt - marina.headTiltSpring) * headSpringK - marina.headTiltVel * headDamp;
    marina.headTiltVel += headAcc * dt;
    marina.headTiltSpring += marina.headTiltVel * dt;

    const bodySmooth = 1 - Math.exp(-dt * 5.8);
    marina.torsoSlouch = lerp(marina.torsoSlouch, desiredSlouch, bodySmooth);
    marina.torsoScaleBonus = lerp(marina.torsoScaleBonus, desiredTorsoScale, bodySmooth);

    // Smoothly damped hover/behavior lean & shoulder-locked arm rotations (ZERO shoulder detachment!)
    marina.hoverLeanX = lerp(marina.hoverLeanX, desiredBehaviorLean, 1 - Math.exp(-dt * 7.0));

    let targetInviteRot = 0;
    if (game.hoverChoice === 'LOW') targetInviteRot = -0.11;
    else if (game.hoverChoice === 'HIGH') targetInviteRot = 0.065;
    else if (marina.behavior === 'first_visit') targetInviteRot = Math.sin(marina.behaviorTime * 7.2) * 0.14;
    else if (marina.behavior === 'same_day_visit') targetInviteRot = Math.sin(marina.behaviorTime * 4.5) * 0.09;
    else if (marina.behavior === 'fix_hair') targetInviteRot = -0.13 * Math.sin(clamp(marina.behaviorTime / 3.0, 0, 1) * Math.PI);
    else if (marina.behavior === 'chin_rest') targetInviteRot = -0.11;
    else if (marina.behavior === 'bored') targetInviteRot = 0.09;
    else if (marina.behavior === 'yawn') targetInviteRot = -0.10 * Math.sin(clamp(marina.behaviorTime / 3.6, 0, 1) * Math.PI);
    else if (marina.behavior === 'head_tilt') targetInviteRot = -0.08;
    else if (marina.behavior === 'win_5_speechless') targetInviteRot = -0.12;
    else if (marina.behavior === 'forex_blowout') targetInviteRot = 0.095; // exasperated shoulder sag
    else if (game.phase === 'RESOLVE' && game.lastResult && game.lastResult.won && game.phaseTime < 1.3) {
      targetInviteRot = -0.10 * Math.sin(clamp(game.phaseTime / 1.3, 0, 1) * Math.PI);
    }
    marina.armInviteRot = lerp(marina.armInviteRot, targetInviteRot, 1 - Math.exp(-dt * 8.2));

    let targetRestRot = 0;
    if (marina.behavior === 'yawn') targetRestRot = 0.075 * Math.sin(clamp(marina.behaviorTime / 3.6, 0, 1) * Math.PI);
    else if (marina.behavior === 'forex_blowout') targetRestRot = -0.05;
    else if (marina.behavior === 'bored') targetRestRot = -0.04;
    else if (marina.behavior === 'win_5_speechless') targetRestRot = 0.06;
    marina.armCupRestRot = lerp(marina.armCupRestRot, targetRestRot, 1 - Math.exp(-dt * 8.0));

    // Restrained shoulder-pivot kinematics for arm_cup_grip & arm_cup_reveal (pivot locked at 833, 410!)
    let targetGripRot = 0;
    let targetRevealRot = 0;
    let targetShrugX = 0;
    let targetShrugY = 0;
    if (game.phase === 'GRAB_CUP') {
      const p = easeInOutCubic(clamp(game.phaseTime / 0.48, 0, 1));
      targetGripRot = lerp(-0.07, 0.02, p);
      targetShrugX = lerp(0, 2, p);
      targetShrugY = lerp(3, -1, p);
    } else if (game.phase === 'SHAKE_LOOP') {
      const t = game.phaseTime;
      const env = Math.sin(clamp(t / 1.15, 0, 1) * Math.PI);
      targetGripRot = 0.05 + Math.sin(t * 26) * 0.11 * (0.45 + 0.55 * env);
      targetShrugX = clamp(Math.sin(t * 26) * 4 * env, -6, 6);
      targetShrugY = clamp(-2 + Math.abs(Math.cos(t * 26)) * 4 * env, -6, 5);
    } else if (game.phase === 'SUSPENSE_GLANCE') {
      targetGripRot = -0.02;
      targetRevealRot = -0.14;
      targetShrugX = 0;
      targetShrugY = 2;
    } else if (game.phase === 'REVEAL_LIFT') {
      const p = clamp(game.phaseTime / 0.68, 0, 1);
      // Gentle pre-lift on arm_cup_grip (0..35%), then arm_cup_reveal lifts cleanly off to her right side!
      // NEVER swing arm_cup_grip +0.42 rad inward into her chin!
      const preP = easeOutCubic(clamp(p / 0.35, 0, 1));
      targetGripRot = lerp(-0.02, 0.10, preP);
      const revP = clamp((p - 0.35) / 0.65, 0, 1);
      const revE = easeOutCubic(revP);
      targetRevealRot = lerp(-0.14, 0.0, revE) + Math.sin(revP * Math.PI) * 0.03;
      targetShrugX = lerp(0, 3, revE);
      targetShrugY = lerp(3, -2, revE);
    } else if (game.phase === 'RESOLVE') {
      targetGripRot = 0.12;
      targetRevealRot = Math.sin((marina.time / 3.6) * Math.PI * 2) * 0.018;
      targetShrugX = 0;
      targetShrugY = 0;
    }

    const armSmooth = 1 - Math.exp(-dt * 12.0);
    marina.armCupGripRot =
      game.phase === 'SHAKE_LOOP' ? targetGripRot : lerp(marina.armCupGripRot, targetGripRot, armSmooth);
    marina.armCupRevealRot = lerp(marina.armCupRevealRot, targetRevealRot, armSmooth);
    marina.armGripShrugX = clamp(lerp(marina.armGripShrugX, targetShrugX, armSmooth), -8, 8);
    marina.armGripShrugY = clamp(lerp(marina.armGripShrugY, targetShrugY, armSmooth), -8, 8);

    // Smooth Banana-mode subtle stage acting (anchored at tableRailY so waist NEVER detaches!)
    const targetBananaLean =
      game.phase === 'IDLE' || game.phase === 'BET_LOCKED'
        ? (game.hoverChoice === 'LOW' ? -6 : game.hoverChoice === 'HIGH' ? 6 : 0)
        : 0;
    const targetBananaTilt =
      marina.behavior === 'forex_blowout'
        ? -0.032
        : marina.behavior === 'head_tilt'
        ? clamp((marina.targetHeadTilt || 0.12) * 0.25, -0.035, 0.035)
        : game.hoverChoice === 'LOW'
        ? -0.012
        : game.hoverChoice === 'HIGH'
        ? 0.012
        : 0;
    const targetBananaDrop =
      marina.behavior === 'forex_blowout'
        ? 9
        : marina.behavior === 'midnight_sleepy'
        ? 5 + Math.max(0, Math.sin(marina.time * 1.0)) * 5
        : marina.behavior === 'bored' || marina.behavior === 'chin_rest'
        ? 4
        : 0;
    const targetBananaZoom = game.phase === 'SUSPENSE_GLANCE' ? 1.022 : 1.0;

    const bananaSmooth = 1 - Math.exp(-dt * 6.0);
    marina.bananaHoverLean = lerp(marina.bananaHoverLean, targetBananaLean, bananaSmooth);
    marina.bananaTilt = lerp(marina.bananaTilt, targetBananaTilt, bananaSmooth);
    marina.bananaDropY = Math.max(0, lerp(marina.bananaDropY, targetBananaDrop, bananaSmooth));
    marina.bananaZoom = lerp(marina.bananaZoom, targetBananaZoom, bananaSmooth);

    marina.facepalmAlpha = lerp(
      marina.facepalmAlpha,
      marina.behavior === 'forex_blowout' && marina.behaviorTime < 4.2 ? 1 : 0,
      clamp(dt * 7, 0, 1)
    );
    marina.forexFlashAlpha = Math.max(0, marina.forexFlashAlpha - dt * 1.1);

    // 6. Smooth ~130ms Crossfade Blend (Cutout Rig <-> Banana 8-Sheets in Hybrid Mode)
    const desiredSheet = getActiveBananaTableSheet();
    const targetBlend = desiredSheet ? 1 : 0;
    if (desiredSheet) {
      marina.lastBananaActive = desiredSheet;
    }
    const fadeStep = dt / 0.13;
    if (marina.bananaBlend < targetBlend) {
      marina.bananaBlend = Math.min(1, marina.bananaBlend + fadeStep);
    } else if (marina.bananaBlend > targetBlend) {
      marina.bananaBlend = Math.max(0, marina.bananaBlend - fadeStep);
    }

    // 7. Spring-Physics Ocean-Wave Ponytail (smoothly damped)
    const headRotDelta = (marina.headTiltSpring - marina.prevHeadRot) / Math.max(dt, 0.001);
    marina.prevHeadRot = marina.headTiltSpring;
    const ambientWave = Math.sin(marina.phaseAir - 0.58) * 0.015 + Math.cos(now * 0.85) * 0.008;
    const targetTail = ambientWave - marina.headTiltSpring * 0.6;
    const tailStiffness = 28;
    const tailDamp = 7.8;
    const tailAcc = (targetTail - marina.ponytailAngle) * tailStiffness - marina.ponytailVel * tailDamp - headRotDelta * 0.06;
    marina.ponytailVel += tailAcc * dt;
    marina.ponytailAngle = clamp(marina.ponytailAngle + marina.ponytailVel * dt, -0.32, 0.32);

    // 7. Update Comic FX Particles
    for (let i = marina.particles.length - 1; i >= 0; i--) {
      const p = marina.particles[i];
      p.life += dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      if (p.life >= p.maxLife) marina.particles.splice(i, 1);
    }

    // 8. Update Live Behavior Timeline HUD
    updateTimelineHUD();
  }

  function updateTimelineHUD() {
    if (dom['idle-seconds']) dom['idle-seconds'].textContent = `${marina.idleSeconds.toFixed(1)}s`;
    if (dom['next-blink-cd']) dom['next-blink-cd'].textContent = `${Math.max(0, marina.blinkTimer).toFixed(1)}s`;
    if (dom['timeline-progress']) {
      const pct = clamp((marina.idleSeconds / 90) * 100, 0, 100);
      dom['timeline-progress'].style.width = `${pct.toFixed(1)}%`;
    }
    if (dom['timeline-nodes']) {
      dom['timeline-nodes'].querySelectorAll('.tl-node').forEach((node) => {
        const sec = Number(node.dataset.sec || 0);
        const beh = node.dataset.behavior;
        node.classList.toggle('reached', marina.idleSeconds >= sec);
        node.classList.toggle('active', marina.behavior === beh || (beh === 'blink' && marina.blinkStage > 0));
      });
    }
  }

  // =========================================================================
  // Tab 1 Rendering — Second Chance Casino Backdrop + Hierarchical Cutout Rig
  // =========================================================================
  function drawCheckerboard(ctx, w, h, cell = 24) {
    ctx.fillStyle = '#242026';
    ctx.fillRect(0, 0, w, h);
    ctx.fillStyle = '#322c36';
    for (let y = 0; y < h; y += cell) {
      for (let x = ((y / cell) % 2) * cell; x < w; x += cell * 2) {
        ctx.fillRect(x, y, cell, cell);
      }
    }
  }

  function drawSecondChanceBackdrop(ctx, t) {
    if (assets.bgCasino && assets.bgCasino.naturalWidth > 0) {
      ctx.drawImage(assets.bgCasino, 0, 0, STAGE_W, STAGE_H);
      // Subtle atmospheric casino pink glow shimmer (badge is already baked into casino_second_chance.png!)
      const pinkPulse = 0.032 + Math.sin(t * 1.4) * 0.012;
      ctx.fillStyle = `rgba(255, 79, 154, ${pinkPulse})`;
      ctx.fillRect(0, 0, STAGE_W, STAGE_H * 0.62);
      return;
    }

    // Faithful Procedural Second Chance Casino Backdrop matching marina_reference_scene.jpg
    const wallGrad = ctx.createLinearGradient(0, 0, 0, STAGE_H);
    wallGrad.addColorStop(0, '#16090f');
    wallGrad.addColorStop(0.55, '#210d16');
    wallGrad.addColorStop(1, '#12060b');
    ctx.fillStyle = wallGrad;
    ctx.fillRect(0, 0, STAGE_W, STAGE_H);

    // Subtle dark wainscot wall paneling
    ctx.strokeStyle = 'rgba(84, 34, 56, 0.45)';
    ctx.lineWidth = 3;
    [40, 120, 1110, 1190].forEach((x) => {
      ctx.strokeRect(x, 180, 68, 390);
    });

    // Two Glowing Pink Arched Windows (Left skyline + Right Ferris wheel!)
    drawArchedWindow(ctx, 232, 34, 156, 372, false, t);
    drawArchedWindow(ctx, 922, 34, 160, 372, true, t);

    // Silhouetted dining couple + pink table lamp on far left
    ctx.save();
    ctx.fillStyle = '#0e0509';
    ctx.strokeStyle = '#3b1627';
    ctx.lineWidth = 2;
    // Table & lamp
    ctx.fillRect(55, 415, 110, 12);
    ctx.fillRect(102, 427, 16, 130);
    // Warm pink table lamp glow
    const lampGrad = ctx.createRadialGradient(110, 390, 4, 110, 390, 56);
    lampGrad.addColorStop(0, 'rgba(255, 140, 188, 0.72)');
    lampGrad.addColorStop(1, 'rgba(255, 79, 154, 0)');
    ctx.fillStyle = lampGrad;
    ctx.beginPath();
    ctx.arc(110, 390, 56, 0, Math.PI * 2);
    ctx.fill();
    ctx.fillStyle = '#ff98c4';
    ctx.beginPath();
    ctx.moveTo(96, 396);
    ctx.lineTo(124, 396);
    ctx.lineTo(118, 378);
    ctx.lineTo(102, 378);
    ctx.closePath();
    ctx.fill();
    // Couple silhouettes
    ctx.fillStyle = '#0f060a';
    ctx.beginPath();
    ctx.arc(46, 332, 18, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.ellipse(42, 405, 32, 58, 0.1, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.arc(164, 340, 16, 0, Math.PI * 2);
    ctx.fill();
    ctx.beginPath();
    ctx.ellipse(170, 408, 28, 52, -0.1, 0, Math.PI * 2);
    ctx.fill();
    ctx.restore();

    // Foreground Casino Felt Table Surface
    const tableY = 584;
    const feltGrad = ctx.createLinearGradient(0, tableY, 0, STAGE_H);
    feltGrad.addColorStop(0, '#2a0e1a');
    feltGrad.addColorStop(0.18, '#17070e');
    feltGrad.addColorStop(1, '#0d0408');
    ctx.fillStyle = feltGrad;
    ctx.fillRect(0, tableY, STAGE_W, STAGE_H - tableY);

    // Table edge crimson-rose neon trim
    ctx.fillStyle = '#5c1c36';
    ctx.fillRect(0, tableY - 4, STAGE_W, 8);
    ctx.fillStyle = 'rgba(255, 108, 169, 0.45)';
    ctx.fillRect(0, tableY - 4, STAGE_W, 2);

    // Sleek Art-Deco Gold "HIGH OR LOW" Badge top-left
    drawHighOrLowBadge(ctx, 26, 22);
  }

  function drawArchedWindow(ctx, x, y, w, h, withFerrisWheel, t) {
    ctx.save();
    const r = w / 2;
    ctx.beginPath();
    ctx.moveTo(x, y + h);
    ctx.lineTo(x, y + r);
    ctx.arc(x + r, y + r, r, Math.PI, 0, false);
    ctx.lineTo(x + w, y + h);
    ctx.closePath();
    ctx.clip();

    // Glowing pink sunset/neon sky
    const sky = ctx.createLinearGradient(x, y, x, y + h);
    sky.addColorStop(0, '#ff4d9a');
    sky.addColorStop(0.55, '#ff77b7');
    sky.addColorStop(1, '#c92d72');
    ctx.fillStyle = sky;
    ctx.fillRect(x, y, w, h);

    // Soft clouds
    ctx.fillStyle = 'rgba(255, 222, 238, 0.25)';
    ctx.beginPath();
    ctx.ellipse(x + w * 0.3, y + h * 0.56, 48, 16, 0, 0, Math.PI * 2);
    ctx.ellipse(x + w * 0.72, y + h * 0.62, 54, 18, 0, 0, Math.PI * 2);
    ctx.fill();

    // City skyline silhouettes
    ctx.fillStyle = '#731b46';
    const bldgs = [
      [0.02, 0.68, 0.16, 0.34],
      [0.2, 0.6, 0.14, 0.42],
      [0.37, 0.72, 0.18, 0.3],
      [0.58, 0.64, 0.15, 0.38],
      [0.76, 0.7, 0.22, 0.32],
    ];
    bldgs.forEach(([bx, by, bw, bh]) => {
      ctx.fillRect(x + w * bx, y + h * by, w * bw, h * bh);
    });

    // Slowly Rotating Glowing Ferris Wheel in Right Window!
    if (withFerrisWheel) {
      const fx = x + w * 0.64;
      const fy = y + h * 0.80;
      const fr = 62;
      ctx.save();
      ctx.strokeStyle = '#5c1438';
      ctx.lineWidth = 3;
      // Support A-frame
      ctx.beginPath();
      ctx.moveTo(fx - 26, fy + fr + 20);
      ctx.lineTo(fx, fy);
      ctx.lineTo(fx + 26, fy + fr + 20);
      ctx.stroke();

      // Rotating wheel rim + spokes + gondolas
      ctx.translate(fx, fy);
      ctx.rotate(t * 0.16);
      ctx.strokeStyle = '#691840';
      ctx.lineWidth = 3;
      ctx.beginPath();
      ctx.arc(0, 0, fr, 0, Math.PI * 2);
      ctx.stroke();
      ctx.lineWidth = 1.6;
      ctx.beginPath();
      ctx.arc(0, 0, fr * 0.78, 0, Math.PI * 2);
      ctx.stroke();

      const spokes = 12;
      for (let i = 0; i < spokes; i++) {
        const a = (i / spokes) * Math.PI * 2;
        ctx.beginPath();
        ctx.moveTo(0, 0);
        ctx.lineTo(Math.cos(a) * fr, Math.sin(a) * fr);
        ctx.stroke();
        ctx.fillStyle = '#ffe5f2';
        ctx.beginPath();
        ctx.arc(Math.cos(a) * fr, Math.sin(a) * fr, 3.2, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();
    }

    // Dark window muntin grid + radial arch bars
    ctx.strokeStyle = '#180910';
    ctx.lineWidth = 6;
    for (let i = 1; i <= 3; i++) {
      ctx.beginPath();
      ctx.moveTo(x + (w / 4) * i, y + r);
      ctx.lineTo(x + (w / 4) * i, y + h);
      ctx.stroke();
    }
    for (let row = 0; row < 4; row++) {
      const ry = y + r + row * 68;
      ctx.beginPath();
      ctx.moveTo(x, ry);
      ctx.lineTo(x + w, ry);
      ctx.stroke();
    }
    // Arch sunbeam bars
    for (let i = 1; i < 6; i++) {
      const a = Math.PI + (i / 6) * Math.PI;
      ctx.beginPath();
      ctx.moveTo(x + r, y + r);
      ctx.lineTo(x + r + Math.cos(a) * r, y + r + Math.sin(a) * r);
      ctx.stroke();
    }
    ctx.restore();

    // Outer window frame stroke
    ctx.strokeStyle = '#14070d';
    ctx.lineWidth = 8;
    ctx.beginPath();
    ctx.moveTo(x, y + h);
    ctx.lineTo(x, y + r);
    ctx.arc(x + r, y + r, r, Math.PI, 0, false);
    ctx.lineTo(x + w, y + h);
    ctx.stroke();
  }

  function drawHighOrLowBadge(ctx, x, y) {
    ctx.save();
    const w = 224;
    const h = 64;
    // Outer cream-gold plaque
    ctx.fillStyle = '#1a0b12';
    ctx.strokeStyle = '#f2e2ba';
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.roundRect(x, y, w, h, 8);
    ctx.fill();
    ctx.stroke();

    // Inner double hairline
    ctx.strokeStyle = 'rgba(242, 226, 186, 0.5)';
    ctx.lineWidth = 1.2;
    ctx.beginPath();
    ctx.roundRect(x + 6, y + 6, w - 12, h - 12, 4);
    ctx.stroke();

    // Bottom center sunburst fan accent
    const cx = x + w / 2;
    const cy = y + h + 2;
    ctx.fillStyle = '#1a0b12';
    ctx.strokeStyle = '#f2e2ba';
    ctx.lineWidth = 2;
    ctx.beginPath();
    ctx.arc(cx, cy - 2, 22, 0, Math.PI);
    ctx.fill();
    ctx.stroke();
    for (let i = 1; i <= 5; i++) {
      const a = (i / 6) * Math.PI;
      ctx.beginPath();
      ctx.moveTo(cx, cy - 2);
      ctx.lineTo(cx + Math.cos(a) * 18, cy - 2 + Math.sin(a) * 18);
      ctx.stroke();
    }

    // Serif display text
    ctx.fillStyle = '#f7eed3';
    ctx.font = '800 23px Georgia, "Times New Roman", serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText('HIGH OR LOW', cx, y + h / 2 + 1);
    ctx.restore();
  }

  // ── Hierarchical 2D Cutout Rig Transform & Renderer ──────────────────────
  function computeCutoutTransforms() {
    const breathPhase = marina.phaseAir || 0;
    const inhale = Math.sin(breathPhase + 0.16*Math.sin(breathPhase));
    const breathLift = -1.95 * inhale;
    const breathScaleY = 1 + 0.004 * inhale;
    const drift = (marina.quiet || 0)*Math.sin(marina.time * 0.87)*1.65;

    const shakeActive = game.phase === 'SHAKE_LOOP';
    const shakeX = shakeActive ? Math.sin(marina.time * 26) * 4.5 : 0;
    const shakeY = shakeActive ? Math.abs(Math.cos(marina.time * 26)) * 3.5 : 0;

    const tapWave = marina.behavior === 'finger_tap' ? Math.abs(Math.sin(marina.behaviorTime * 13.2)) : 0;
    const tapDy = clamp(-tapWave * 4.5, -5, 0);
    const tapRot = tapWave * 0.072;
    const hairFixBounce =
      marina.behavior === 'fix_hair' ? Math.sin(marina.behaviorTime * 5.0) * 4.2 : 0;
    const visitBounce =
      marina.behavior === 'first_visit' ? Math.abs(Math.sin(marina.behaviorTime * 6.5)) * -5.5 : 0;
    // NEVER let standalone cup float away from Marina's hand!
    // Screen-right arm state machine:
    //   'rest'   (IDLE / BET_LOCKED)            -> arm_cup_rest + standalone cup on center felt
    //   'grip'   (GRAB / SHAKE / SUSPENSE / early REVEAL_LIFT) -> arm_cup_grip (cup hidden)
    //   'reveal' (REVEAL_LIFT >= 35% / RESOLVE) -> arm_cup_reveal holding cup cleanly off to right side!
    let rightArmMode = 'rest';
    if (
      assets.parts.arm_cup_reveal &&
      ((game.phase === 'REVEAL_LIFT' && game.phaseTime >= 0.24) || game.phase === 'RESOLVE')
    ) {
      rightArmMode = 'reveal';
    } else if (
      assets.parts.arm_cup_grip &&
      (game.phase === 'GRAB_CUP' ||
        game.phase === 'SHAKE_LOOP' ||
        game.phase === 'SUSPENSE_GLANCE' ||
        game.phase === 'REVEAL_LIFT' ||
        game.phase === 'RESOLVE')
    ) {
      rightArmMode = 'grip';
    }
    marina.armRightActive =
      rightArmMode === 'reveal'
        ? 'arm_cup_reveal'
        : rightArmMode === 'grip'
        ? 'arm_cup_grip'
        : 'arm_cup_rest';

    return {
      breathLift,
      breathScaleY,
      rightArmMode,
      useGripArm: rightArmMode !== 'rest',
      local: {
        torso: {
          dx: act.lean + drift + marina.hoverLeanX * 0.45 + shakeX * 0.4,
          dy: act.lift + breathLift + marina.torsoSlouch + shakeY * 0.35 + visitBounce,
          rot: marina.hoverLeanX * 0.0017,
          sx: 1 + marina.torsoScaleBonus * 0.65,
          sy: breathScaleY + marina.torsoScaleBonus,
        },
        head_base: {
          dx: marina.hoverLeanX * 0.38 + hairFixBounce * 0.4 + (marina.behavior === 'win_5_speechless' ? Math.sin(marina.time * 36) * 1.6 : 0),
          dy: act.nod + face.nod + 0.9*inhale - 0.46*Math.sin(breathPhase-0.46) + marina.torsoSlouch * 0.2,
          rot: act.tilt + marina.headTiltSpring + face.tilt,
          sx: 1,
          sy: 1,
        },
        ponytail: {
          dx: 0,
          dy: 0,
          rot: marina.ponytailAngle,
          sx: 1,
          sy: 1,
        },
        star_pupils: {
          dx: marina.pupilOffset.x,
          dy: marina.pupilOffset.y,
          rot: 0,
          sx: 1,
          sy: 1,
        },
        // Arms strictly rotate around shoulder pivots + subtle <=8px torso-coupled follow-through!
        arm_invite: {
          dx: clamp(marina.hoverLeanX * 0.3, -5, 5),
          dy: clamp(-breathLift * 0.25, -4, 4),
          rot: act.arm + marina.armInviteRot + Math.sin(breathPhase - 0.5) * 0.004,
          sx: 1,
          sy: 1,
        },
        arm_cup_rest: {
          dx: 0,
          dy: clamp(-breathLift * 0.2 + tapDy, -6, 4),
          rot: marina.armCupRestRot + Math.sin(breathPhase - 0.3) * 0.018 + tapRot,
          sx: 1,
          sy: 1,
        },
        arm_cup_grip: {
          dx: clamp(marina.armGripShrugX, -8, 8),
          dy: clamp(marina.armGripShrugY, -8, 8),
          rot: marina.armCupGripRot,
          sx: 1,
          sy: 1,
        },
        arm_cup_reveal: {
          dx: clamp(marina.armGripShrugX * 0.5, -4, 4),
          dy: clamp(-breathLift * 0.22 + marina.armGripShrugY * 0.5, -5, 4),
          rot: act.cup + marina.armCupRevealRot,
          sx: 1,
          sy: 1,
        },
        // Standalone cup ONLY draws while resting on center felt (IDLE / BET_LOCKED)
        cup: {
          dx: 0,
          dy: 0,
          rot: 0,
          sx: 1,
          sy: 1,
        },
        chip_red: {
          dx: 0,
          dy: Math.sin(marina.time * 2.2) * 2,
          rot: 0,
          sx: 1,
          sy: 1,
        },
      },
    };
  }

  function isPartActiveForRender(id, rightArmMode) {
    const entry = assets.parts[id];
    if (!entry || !entry.visible) return false;

    // Eye state selection
    if (id.startsWith('eyes_')) {
      if (id === marina.eyeState) return true;
      // Fallback if requested eye state PNG doesn't exist in manifest
      if (!assets.parts[marina.eyeState] && id === 'eyes_open') return true;
      return false;
    }

    // Eye whites & star pupils only show when eyes_open is active and lashes-only
    if (id === 'eye_whites' || id === 'star_pupils') {
      const effectiveEye = assets.parts[marina.eyeState] ? marina.eyeState : 'eyes_open';
      return effectiveEye === 'eyes_open' && assets.eyesOpenIsLashesOnly;
    }

    // Mouth state selection
    if (id.startsWith('mouth_')) {
      if (id === marina.mouthState) return true;
      if (!assets.parts[marina.mouthState]) {
        if (marina.mouthState === 'mouth_talk_e' && assets.parts.mouth_talk_a && id === 'mouth_talk_a') return true;
        if (marina.mouthState === 'mouth_happy' && assets.parts.mouth_smile && id === 'mouth_smile') return true;
        if (marina.mouthState === 'mouth_closed' && assets.parts.mouth_smile && id === 'mouth_smile') return true;
        if (id === 'mouth_smile') return true;
      }
      return false;
    }

    // Screen-right arm variants & standalone cup strict mutual exclusion (ZERO duplicate cups!)
    if (id === 'arm_cup_rest') return rightArmMode === 'rest';
    if (id === 'arm_cup_grip') return rightArmMode === 'grip';
    if (id === 'arm_cup_reveal') return rightArmMode === 'reveal';
    if (id === 'cup') return rightArmMode === 'rest';

    // Skip static chip_red in rig if betChipPos draws it interactively (keep visible when exploding!)
    if (id === 'chip_red') return ui.explode > 0.01;

    return true;
  }

  function applyHierarchyTransform(ctx, id, rigState, visited = new Set()) {
    if (!id || id === 'root' || visited.has(id)) return;
    visited.add(id);
    const entry = assets.parts[id];
    if (!entry) return;

    // Pin the palm in table space. Rotate the sleeve about contact, not the wrist about the shoulder.
    if (id === 'arm_cup_rest' && ui.explode < 0.001 && !ui.showPivots) {
      const lift = rigState.breathLift + marina.torsoSlouch;
      const tap = marina.behavior === 'finger_tap' ? Math.sin(marina.behaviorTime*6.6)**4 : 0;
      ctx.translate(640,511-1.4*tap);
      ctx.transform(1,0,0.19,1,0,0);
      ctx.rotate(clamp(lift/190,-0.045,0.073));
      ctx.scale(0.82 + 0.002*marina.hoverLeanX,1);
      ctx.translate(-586,-517);
      return;
    }
    const parentId = entry.meta.parent || 'root';
    if (parentId && parentId !== 'root' && assets.parts[parentId]) {
      applyHierarchyTransform(ctx, parentId, rigState, visited);
    }

    const pivot = entry.meta.pivot || { x: STAGE_W / 2, y: STAGE_H / 2 };
    const loc = rigState.local[id] || { dx: 0, dy: 0, rot: 0, sx: 1, sy: 1 };
    const exp = EXPLODE_VECTORS[id] || { x: 0, y: 0 };

    ctx.translate(pivot.x + loc.dx + exp.x * ui.explode, pivot.y + loc.dy + exp.y * ui.explode);
    const baseRot = ((entry.meta.rotationDeg || 0) * Math.PI) / 180;
    ctx.rotate(baseRot + loc.rot);
    const flipScale = entry.meta.flipX ? -1 : 1;
    ctx.scale((loc.sx || 1) * flipScale, loc.sy || 1);
    ctx.translate(-pivot.x, -pivot.y);
  }

  // The reveal cel contains both the cup and the sleeve. Leave the
  // complete grip above the wrist unchanged and flex only below it.
  function drawRevealElbow(c,img,r){
    const resolving=game.phase==='RESOLVE';
    const t=game.phaseTime;
    const lift=resolving ? 1 : curve((t-.24)/.44);
    const settle=resolving ? curve(t/.47) : 0;
    const response=resolving ? curve(t/.33)*(1-curve((t-.64)/.79)) : 0;
    const offset=lift*(13-10*settle)+response*(game.lastResult?.won ? 9 : -8)
      + 55*act.cup + 2.8*Math.sin(marina.phaseAir || 0);
    // Close the cut edge of the raised sleeve at the shoulder. The cap
    // shares the arm transform but stays above the bending section.
    c.save();
    c.translate(r.x,r.y);
    c.beginPath();
    c.moveTo(17,83);
    c.bezierCurveTo(-7,72,-38,92,-37,122);
    c.bezierCurveTo(-37,149,-10,165,41,218);
    c.bezierCurveTo(42,164,49,105,17,83);
    c.fillStyle='#f9e4ed';c.fill();
    c.lineWidth=3;c.strokeStyle='#1a0f1b';c.stroke();
    c.restore();
    const seam=207, scale=r.h/img.naturalHeight, y=r.y+seam*scale;
    const shear=clamp(offset,-17,17)/(r.y+r.h-y);
    // Overlap one source pixel at the join to avoid a translucent seam.
    c.drawImage(img,0,0,img.naturalWidth,seam+1,r.x,r.y,r.w,(seam+1)*scale);
    c.save();
    c.translate(r.x,r.y);
    c.beginPath();
    c.moveTo(-31,105);
    c.bezierCurveTo(-21,83,10,74,32,84);
    c.bezierCurveTo(53,109,50,134,62,151);
    c.bezierCurveTo(42,144,27,166,38,206);
    c.bezierCurveTo(26,174,-43,155,-31,105);
    c.fillStyle='#f9e4ed';c.fill();
    c.beginPath();c.moveTo(-34,132);
    c.bezierCurveTo(-16,161,18,168,39,207);
    c.bezierCurveTo(22,155,-6,168,-12,124);
    c.bezierCurveTo(-13,142,-14,146,-10,153);
    c.bezierCurveTo(-20,147,-29,139,-34,132);
    c.fillStyle='#d4afc5';c.fill();
    c.beginPath();c.moveTo(-37,122);
    c.bezierCurveTo(-38,94,-18,76,13,78);
    c.lineWidth=3;c.strokeStyle='#1a0f1b';c.stroke();
    c.beginPath();c.moveTo(-5,100);
    c.bezierCurveTo(-7,136,17,156,33,180);
    c.lineWidth=1.8;c.stroke();
    c.restore();
    c.save();
    c.translate(0,y);
    c.transform(1,0,shear,1,0,0);
    c.drawImage(img,0,seam,img.naturalWidth,img.naturalHeight-seam,
      r.x,0,r.w,(img.naturalHeight-seam)*scale);
    c.restore();
  }

  function renderLiveCutoutRig(ctx) {
    const rigState = computeCutoutTransforms();
    const articulated=ui.explode<.001 && !ui.showPivots && assets.hands?.every(Boolean);
    const order = ([id,e]) => id==='cup'?37:id==='arm_invite'&&articulated?(armNow[6]?28:62):e.meta.zIndex??0;
    const sorted = Object.entries(assets.parts).sort(
      (a,b) => order(a)-order(b)
    );

    const worldPivots = {};
    const drawTableRail =
      Boolean(assets.tableForeground && assets.tableForeground.naturalWidth > 0) &&
      !ui.checkerStage &&
      ui.explode < 0.2;
    let tableRailDrawn = false;

    const stageScale = assets.cutoutStageScale || 1.0;
    const railY = assets.tableRailY || 581;
    const stageOffX = (assets.cutoutStageOffset && assets.cutoutStageOffset.x) || 0;
    const stageOffY = (assets.cutoutStageOffset && assets.cutoutStageOffset.y) || 0;

    sorted.forEach(([id, entry]) => {
      const z = order([id,entry]);
      // Draw casino table rail & felt unscaled edge-to-edge at zIndex 34 (above torso z30, below arms z36/38 & cup z70)
      if (drawTableRail && !tableRailDrawn && z > 34) {
        ctx.drawImage(assets.tableForeground, 0, 0, STAGE_W, STAGE_H);
        tableRailDrawn = true;
      }

      const liveFace = ui.explode<.001 && !ui.showPivots && assets.parts.head_base?.visible;
      if(liveFace && (id.startsWith('eyes_') || id.startsWith('mouth_') || id==='eye_whites' || id==='star_pupils')) return;
      if (!isPartActiveForRender(id, rigState.rightArmMode)) return;
      const rect = entry.meta.rect;
      const pivot = entry.meta.pivot || { x: rect.x + rect.w / 2, y: rect.y + rect.h / 2 };

      ctx.save();
      // Unified Cutout stage scale anchored at (640, tableRailY) to match Banana 8-sheet framing within <=3%!
      if (stageScale !== 1 || stageOffX !== 0 || stageOffY !== 0) {
        ctx.translate(STAGE_W / 2 + stageOffX, railY + stageOffY);
        ctx.scale(stageScale, stageScale);
        ctx.translate(-STAGE_W / 2, -railY);
      }
      if(id==='arm_invite'&&articulated){
        applyHierarchyTransform(ctx,'torso',rigState);
        drawFreeHand(ctx,armNow);
        ctx.restore();
        return;
      }
      applyHierarchyTransform(ctx, id, rigState);

      // Record transformed pivot for optional bone overlay
      const mat = ctx.getTransform();
      worldPivots[id] = {
        x: mat.a * pivot.x + mat.c * pivot.y + mat.e,
        y: mat.b * pivot.x + mat.d * pivot.y + mat.f,
        parent: entry.meta.parent || 'root',
        zIndex: z,
      };

      if(articulated && id==='arm_cup_reveal'){
        drawRevealElbow(ctx,entry.img,rect);
      }else{
        ctx.drawImage(entry.img, rect.x, rect.y, rect.w, rect.h);
      }
      if(liveFace && id==="head_base")paintFace(ctx);

      // Explode bounding guide & label
      if (ui.explode > 0.05) {
        ctx.strokeStyle = 'rgba(92, 230, 255, 0.55)';
        ctx.lineWidth = 1.5;
        ctx.setLineDash([5, 4]);
        ctx.strokeRect(rect.x, rect.y, rect.w, rect.h);
        ctx.setLineDash([]);
        ctx.fillStyle = 'rgba(16, 6, 11, 0.85)';
        ctx.fillRect(rect.x, rect.y - 18, Math.max(82, id.length * 7.2 + 28), 16);
        ctx.fillStyle = '#5ce6ff';
        ctx.font = '700 11px Consolas, monospace';
        ctx.fillText(`${id} (z${z})`, rect.x + 4, rect.y - 6);
      }

      ctx.restore();
    });

    if (drawTableRail && !tableRailDrawn) {
      ctx.drawImage(assets.tableForeground, 0, 0, STAGE_W, STAGE_H);
    }

    accents(ctx);
    // Optional Pivots & Hierarchy Bones Inspector Overlay
    if (ui.showPivots) {
      drawHierarchyBonesOverlay(ctx, worldPivots);
    }
  }

  // ── Seamless Cross-Sheet Banana Anime Driver (Default Smooth Mode) ───────
  function resolveBananaRenderRect(meta, cw, ch) {
    const manifest = assets.sheetsManifest || {};
    const rr = (meta && meta.renderRect) || manifest.renderRect || null;
    let dx, dy, dw, dh;
    if (rr && typeof rr.x === 'number' && typeof rr.y === 'number' && (rr.w || rr.width) && (rr.h || rr.height)) {
      dx = rr.x;
      dy = rr.y;
      dw = rr.w || rr.width;
      dh = rr.h || rr.height;
    } else {
      const targetH = 716;
      const scale = targetH / ch;
      dw = cw * scale;
      dh = ch * scale;
      dx = (STAGE_W - dw) / 2;
      dy = (assets.tableRailY || 581) - dh * 0.822;
    }

    const ao = (meta && meta.anchorOffset) || manifest.anchorOffset || null;
    if (ao) {
      const s = typeof ao.scale === 'number' && ao.scale > 0 ? ao.scale : 1;
      if (s !== 1) {
        const cx = dx + dw / 2;
        const railY = assets.tableRailY || 581;
        dw *= s;
        dh *= s;
        dx = cx - dw / 2;
        dy = railY - (railY - dy) * s;
      }
      dx += Number(ao.dx ?? ao.x ?? 0);
      dy += Number(ao.dy ?? ao.y ?? 0);
    }

    return { dx, dy, dw, dh };
  }

  function mapVisemeToTalkingFrame(viseme, meta) {
    const vf = (meta && meta.visemeFrames) || {
      closed: 0,
      talk_e: 1,
      talk_a: 2,
      happy: 3,
      smile: 4,
      talk_o: 5,
      talk_u: 6,
      smirk: 7,
    };
    switch (viseme) {
      case 'mouth_closed':
        return vf.closed ?? 0;
      case 'mouth_talk_e':
        return dialogue.syllableIndex % 3 === 1 && vf.smile != null ? vf.smile : (vf.talk_e ?? 1);
      case 'mouth_talk_a':
        return vf.talk_a ?? 2;
      case 'mouth_happy':
        return vf.happy ?? 3;
      case 'mouth_talk_o':
        return dialogue.syllableIndex % 2 === 0 ? (vf.talk_o ?? 5) : (vf.talk_u ?? 6);
      case 'mouth_smile':
      default:
        return vf.smirk ?? 7;
    }
  }

  function getActiveBananaTableSheet() {
    if (ui.renderMode === 'cutout' || ui.explode > 0.02 || ui.showPivots) return null;
    const hasImg = (id) => Boolean(assets.sheetImgs[id] && assets.sheetImgs[id].naturalWidth > 0);
    const getMeta = (id) => qa.sheets.find((s) => s.id === id) || { id, cols: 4, rows: 2, frameCount: 8, fps: 10 };

    let sheetId = null;
    let frameIdx = 0;
    let holdBreathing = false;

    if (game.phase === 'GRAB_CUP' && hasImg('gameplay_grab_cup')) {
      sheetId = 'gameplay_grab_cup';
      const p = clamp(game.phaseTime / 0.48, 0, 0.999);
      frameIdx = Math.min(7, Math.floor(p * 8));
    } else if (game.phase === 'SHAKE_LOOP' && hasImg('gameplay_shake_loop')) {
      sheetId = 'gameplay_shake_loop';
      const meta = getMeta(sheetId);
      frameIdx = Math.floor(game.phaseTime * (meta.fps || 12)) % (meta.frameCount || 8);
    } else if (game.phase === 'SUSPENSE_GLANCE') {
      // Hold Frame 1 of gameplay_reveal (or Frame 8 of gameplay_grab_cup) — ZERO flicker back to cutout!
      if (hasImg('gameplay_reveal')) {
        sheetId = 'gameplay_reveal';
        frameIdx = 0;
      } else if (hasImg('gameplay_grab_cup')) {
        sheetId = 'gameplay_grab_cup';
        frameIdx = 7;
      }
    } else if (game.phase === 'REVEAL_LIFT' && hasImg('gameplay_reveal')) {
      sheetId = 'gameplay_reveal';
      const p = clamp(game.phaseTime / 0.68, 0, 0.999);
      frameIdx = Math.min(7, Math.floor(p * 8));
    } else if (game.phase === 'RESOLVE' && game.lastResult) {
      // In Hybrid Smooth mode: play full Banana win/lose reaction then smoothly crossfade back
      // into the lively 60fps Cutout Rig (holding lifted cup) so eye-tracking, blinking & streak acting resume!
      const hasSpecialStreak = ['win_3_suspicious', 'win_5_speechless', 'relief'].includes(marina.behavior);
      const hybridHoldDur = hasSpecialStreak ? 1.35 : 2.35;
      if (ui.renderMode === 'hybrid' && assets.useLiveCutout) {
        return null;
      }

      const targetId = game.lastResult.won ? 'reaction_player_win' : 'reaction_player_lose';
      if (hasImg(targetId)) {
        sheetId = targetId;
        const reactDur = 1.05;
        if (game.phaseTime < reactDur) {
          frameIdx = Math.min(7, Math.floor(clamp(game.phaseTime / reactDur, 0, 0.999) * 8));
        } else {
          // Hold final frame smoothly while celebrating (cup stays lifted above the 3 visible dice!)
          frameIdx = 7;
          holdBreathing = true;
        }
      } else if (hasImg('gameplay_reveal')) {
        sheetId = 'gameplay_reveal';
        frameIdx = 7;
        holdBreathing = true;
      }
    } else if (ui.renderMode === 'banana') {
      // Pure Banana 8-Sheet mode: drive IDLE / BET_LOCKED via Banana sheets too!
      if (marina.behavior === 'forex_blowout' && hasImg('idle_blink')) {
        sheetId = 'idle_blink';
        frameIdx = marina.behaviorTime < 2.6 ? 3 : 2;
      } else if (
        marina.blinkStage === 1 &&
        (marina.manualBlinkPriority || !dialogue.speaking) &&
        hasImg('idle_blink')
      ) {
        sheetId = 'idle_blink';
        frameIdx = Math.min(7, Math.floor(clamp(marina.blinkProgress, 0, 0.999) * 8));
      } else if (dialogue.speaking && hasImg('interaction_talking')) {
        sheetId = 'interaction_talking';
        const meta = getMeta(sheetId);
        frameIdx = mapVisemeToTalkingFrame(dialogue.activeViseme, meta);
      } else if (marina.behavior === 'midnight_sleepy' && hasImg('idle_blink')) {
        sheetId = 'idle_blink';
        frameIdx = Math.sin(marina.time * 1.05) > 0.45 ? 3 : 2;
      } else if ((marina.behavior === 'bored' || marina.behavior === 'chin_rest') && hasImg('idle_blink')) {
        sheetId = 'idle_blink';
        frameIdx = 2;
      } else if (marina.behavior === 'yawn' && hasImg('idle_blink')) {
        sheetId = 'idle_blink';
        frameIdx = 3;
      } else if (hasImg('idle_breathing')) {
        sheetId = 'idle_breathing';
        const wave = 0.5 - 0.5 * Math.cos((marina.time / 3.2) * Math.PI * 2);
        frameIdx = clamp(Math.floor(wave * 7.999), 0, 7);
      }
    } else {
      // Hybrid Smooth mode in IDLE / BET_LOCKED: use the live 60fps Modular Cutout Rig!
      return null;
    }

    if (!sheetId || !hasImg(sheetId)) return null;
    const img = assets.sheetImgs[sheetId];
    const meta = getMeta(sheetId);
    return {
      sheetId,
      img,
      meta,
      cols: meta.cols || 4,
      rows: meta.rows || 2,
      frameIdx: clamp(frameIdx, 0, (meta.frameCount || 8) - 1),
      total: meta.frameCount || 8,
      holdBreathing,
    };
  }

  function renderBananaSheetOnTable(ctx, active) {
    const cw = active.img.naturalWidth / active.cols;
    const ch = active.img.naturalHeight / active.rows;
    const col = active.frameIdx % active.cols;
    const row = Math.floor(active.frameIdx / active.cols);
    const sx = col * cw;
    const sy = row * ch;

    const { dx, dy, dw, dh } = resolveBananaRenderRect(active.meta, cw, ch);
    const railY = assets.tableRailY || 581;
    const anchorX = dx + dw / 2;
    const holdScaleY = active.holdBreathing ? 1 + Math.sin((marina.time / 3.4) * Math.PI * 2) * 0.0045 : 1;

    // Pivot subtle lean/tilt/zoom/drop around waist-rail anchor so her waist NEVER floats above the table rail!
    ctx.save();
    ctx.translate(anchorX + marina.bananaHoverLean, railY + marina.bananaDropY);
    ctx.rotate(marina.bananaTilt);
    ctx.scale(marina.bananaZoom, marina.bananaZoom * holdScaleY);
    ctx.translate(-anchorX, -railY);
    ctx.drawImage(active.img, sx, sy, cw, ch, dx, dy, dw, dh);
    ctx.restore();
  }

  function drawHierarchyBonesOverlay(ctx, pivots) {
    ctx.save();
    Object.entries(pivots).forEach(([id, pt]) => {
      if (pt.parent && pivots[pt.parent]) {
        const par = pivots[pt.parent];
        ctx.strokeStyle = 'rgba(255, 211, 78, 0.85)';
        ctx.lineWidth = 2.2;
        ctx.beginPath();
        ctx.moveTo(par.x, par.y);
        ctx.lineTo(pt.x, pt.y);
        ctx.stroke();
      }
    });
    Object.entries(pivots).forEach(([id, pt]) => {
      ctx.fillStyle = '#ff4f9a';
      ctx.strokeStyle = '#fff5d6';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.arc(pt.x, pt.y, 5.5, 0, Math.PI * 2);
      ctx.fill();
      ctx.stroke();

      ctx.fillStyle = 'rgba(15, 6, 11, 0.86)';
      ctx.fillRect(pt.x + 8, pt.y - 10, id.length * 6.8 + 10, 16);
      ctx.fillStyle = '#ffd34e';
      ctx.font = '700 11px Consolas, monospace';
      ctx.fillText(id, pt.x + 12, pt.y + 2);
    });
    ctx.restore();
  }

  // ── Full-Fidelity Bold-Ink Vector Fallback Marina Rig ───────────────────
  // Looks crisp & faithful to marina_reference_scene.jpg even before cutouts land!
  function renderVectorFallbackMarina(ctx) {
    const rigState = computeCutoutTransforms();
    const locT = rigState.local.torso;
    const locH = rigState.local.head_base;
    const exp = ui.explode;

    const torsoPx = 640 + locT.dx;
    const torsoPy = 485 + locT.dy;
    const headPx = torsoPx + locH.dx + (EXPLODE_VECTORS.head_base.x * exp * 0.4);
    const headPy = torsoPy - 205 + locH.dy + (EXPLODE_VECTORS.head_base.y * exp * 0.65);

    const boneMap = {
      torso: { x: torsoPx, y: torsoPy, parent: 'root' },
      head_base: { x: headPx, y: headPy, parent: 'torso' },
      ponytail: { x: headPx + 115 + exp * 135, y: headPy - 110 - exp * 65, parent: 'head_base' },
      arm_invite: { x: torsoPx - 165 - exp * 140, y: torsoPy - 90 + exp * 25, parent: 'torso' },
      arm_cup_rest: { x: torsoPx + 150 + exp * 140, y: torsoPy - 70 + exp * 35, parent: 'torso' },
      star_pupils: { x: headPx + marina.pupilOffset.x, y: headPy - 25 + marina.pupilOffset.y - exp * 85, parent: 'head_base' },
    };

    // 1. Ocean-wave Ponytail (z10, spring-driven behind head)
    ctx.save();
    ctx.translate(headPx + 108 + exp * 135, headPy - 115 - exp * 65);
    ctx.rotate(marina.headTiltSpring + marina.ponytailAngle);
    ctx.fillStyle = '#0d8cff';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 6;
    ctx.beginPath();
    ctx.moveTo(0, 0);
    ctx.bezierCurveTo(60, -90, 185, -75, 165, 20);
    ctx.bezierCurveTo(225, -15, 290, 20, 265, 95);
    ctx.bezierCurveTo(235, 155, 165, 195, 110, 170);
    ctx.bezierCurveTo(145, 220, 65, 240, 25, 190);
    ctx.bezierCurveTo(-15, 140, -18, 60, 0, 0);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    // Inner wave highlight curls
    ctx.strokeStyle = '#0655b5';
    ctx.lineWidth = 4;
    ctx.beginPath();
    ctx.moveTo(45, 20);
    ctx.bezierCurveTo(105, 55, 145, 130, 82, 168);
    ctx.moveTo(118, 12);
    ctx.bezierCurveTo(175, 45, 215, 88, 182, 135);
    ctx.stroke();
    ctx.restore();

    // 2. Torso: Sailor Collar + Teal Scarf + Gold Anchor Brooch + Dark Plum Vest (z30)
    ctx.save();
    ctx.translate(torsoPx, torsoPy + exp * 65);
    ctx.rotate(locT.rot);
    ctx.scale(1, locT.sy);

    // Puffed cream sleeves
    ctx.fillStyle = '#ffe9f0';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 5.5;
    ctx.beginPath();
    ctx.ellipse(-152, -78, 68, 86, 0.28, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();
    ctx.beginPath();
    ctx.ellipse(148, -74, 62, 78, -0.22, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();

    // Dark plum-burgundy corset vest with neon pink piping
    ctx.fillStyle = '#381d2d';
    ctx.beginPath();
    ctx.moveTo(-125, -135);
    ctx.bezierCurveTo(-150, -30, -140, 85, -110, 135);
    ctx.lineTo(115, 135);
    ctx.bezierCurveTo(145, 80, 152, -30, 125, -135);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    // Center cream blouse placket
    ctx.fillStyle = '#fff0f5';
    ctx.beginPath();
    ctx.moveTo(-48, -125);
    ctx.lineTo(52, -125);
    ctx.lineTo(64, 132);
    ctx.lineTo(-56, 132);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    // Pink vest trim
    ctx.strokeStyle = '#d63f7a';
    ctx.lineWidth = 3.5;
    ctx.beginPath();
    ctx.moveTo(-98, -115);
    ctx.lineTo(-58, -12);
    ctx.lineTo(-68, 128);
    ctx.moveTo(98, -115);
    ctx.lineTo(62, -12);
    ctx.lineTo(72, 128);
    ctx.stroke();

    // Navy sailor collar with white stripes
    ctx.fillStyle = '#232852';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 5;
    ctx.beginPath();
    ctx.moveTo(-118, -155);
    ctx.lineTo(118, -155);
    ctx.lineTo(0, -45);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    ctx.strokeStyle = '#ffffff';
    ctx.lineWidth = 3.5;
    ctx.beginPath();
    ctx.moveTo(-96, -146);
    ctx.lineTo(0, -60);
    ctx.lineTo(96, -146);
    ctx.stroke();

    // Teal scarf bow + gold anchor brooch
    ctx.fillStyle = '#0ea1b8';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 4.5;
    ctx.beginPath();
    ctx.moveTo(0, -56);
    ctx.lineTo(-68, -22);
    ctx.lineTo(-42, 42);
    ctx.lineTo(-8, -16);
    ctx.lineTo(10, -16);
    ctx.lineTo(44, 42);
    ctx.lineTo(72, -22);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    ctx.fillStyle = '#ffd34e';
    ctx.beginPath();
    ctx.arc(0, -52, 16, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();
    ctx.fillStyle = '#1a0a10';
    ctx.font = '900 15px sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText('⚓', 0, -51);
    ctx.restore();

    // 3. Screen-Left Open-Palm Invite Arm (z36)
    ctx.save();
    const locInv = rigState.local.arm_invite;
    ctx.translate(torsoPx - 155 + locInv.dx - exp * 135, torsoPy - 58 + locInv.dy + exp * 25);
    ctx.rotate(locInv.rot);
    ctx.fillStyle = '#ffd6dc';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 5;
    // Forearm & outstretched welcoming palm
    ctx.beginPath();
    ctx.moveTo(10, 0);
    ctx.lineTo(-105, 58);
    ctx.lineTo(-225, 118);
    ctx.bezierCurveTo(-265, 138, -280, 108, -238, 80);
    ctx.lineTo(-290, 58);
    ctx.bezierCurveTo(-308, 42, -285, 25, -242, 34);
    ctx.lineTo(-215, 6);
    ctx.bezierCurveTo(-195, -14, -162, 0, -140, 18);
    ctx.lineTo(-25, -42);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();
    // Cuff
    ctx.fillStyle = '#ffe9f0';
    ctx.beginPath();
    ctx.ellipse(-62, 12, 36, 52, 0.55, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();
    ctx.restore();

    // 4. Screen-Right Arm (resting/gripping cup, z38)
    ctx.save();
    const locArmR = rigState.useGripArm ? rigState.local.arm_cup_grip : rigState.local.arm_cup_rest;
    ctx.translate(torsoPx + 145 + locArmR.dx + exp * 135, torsoPy - 45 + locArmR.dy + exp * 35);
    ctx.rotate(locArmR.rot);
    ctx.fillStyle = '#ffd6dc';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 5;
    ctx.beginPath();
    ctx.roundRect(-165, 58, 175, 48, 22);
    ctx.fill();
    ctx.stroke();
    // Cuff
    ctx.fillStyle = '#ffe9f0';
    ctx.beginPath();
    ctx.ellipse(2, 62, 42, 54, -0.35, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();
    ctx.restore();

    // 5. Head, Face, Golden Star Eyes, Mouth Visemes & Bangs (z40-60)
    ctx.save();
    ctx.translate(headPx, headPy);
    ctx.rotate(marina.headTiltSpring);

    // Back hair framing
    ctx.fillStyle = '#0d8cff';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 5.5;
    ctx.beginPath();
    ctx.ellipse(0, -18, 168, 144, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();

    // Face shape
    ctx.fillStyle = '#ffd8de';
    ctx.beginPath();
    ctx.moveTo(-112, -48);
    ctx.bezierCurveTo(-118, 42, -55, 92, 0, 98);
    ctx.bezierCurveTo(55, 92, 118, 42, 112, -48);
    ctx.bezierCurveTo(105, -118, -105, -118, -112, -48);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    // Rosy diagonal-hatch cheek blush
    ctx.strokeStyle = '#ff6b94';
    ctx.lineWidth = 2.6;
    [-68, 56].forEach((bx) => {
      for (let i = 0; i < 4; i++) {
        ctx.beginPath();
        ctx.moveTo(bx + i * 7, 26);
        ctx.lineTo(bx + i * 7 - 5, 39);
        ctx.stroke();
      }
    });

    // Eyes with Golden 5-Point Star Pupils (cursor-tracked!)
    drawVectorMarinaEyes(ctx, marina.eyeState, marina.pupilOffset.x, marina.pupilOffset.y, exp);

    // Viseme Mouth
    drawVectorMarinaMouth(ctx, marina.mouthState);

    // Front Bangs + Cyan Streak + Gold Anchor Hairpin (z60)
    ctx.save();
    ctx.translate(-exp * 55, -exp * 45);
    ctx.fillStyle = '#0d8cff';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 5;
    ctx.beginPath();
    ctx.moveTo(-145, -25);
    ctx.bezierCurveTo(-155, -145, -45, -185, 18, -178);
    ctx.bezierCurveTo(95, -172, 162, -115, 152, -18);
    ctx.lineTo(118, -58);
    ctx.lineTo(84, -18);
    ctx.lineTo(44, -68);
    ctx.lineTo(8, -12);
    ctx.lineTo(-28, -68);
    ctx.lineTo(-68, -22);
    ctx.lineTo(-108, -62);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    // Electric cyan highlight streak
    ctx.fillStyle = '#6ef2ff';
    ctx.beginPath();
    ctx.moveTo(-36, -168);
    ctx.quadraticCurveTo(-52, -110, -24, -46);
    ctx.quadraticCurveTo(-10, -108, -18, -168);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    // Golden anchor clip + 2 gold bars
    ctx.save();
    ctx.translate(92, -118);
    ctx.rotate(0.28);
    ctx.fillStyle = '#ffd34e';
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 3.5;
    ctx.beginPath();
    ctx.roundRect(-24, 24, 48, 10, 4);
    ctx.roundRect(-22, 40, 44, 10, 4);
    ctx.fill();
    ctx.stroke();
    ctx.font = '900 44px sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.strokeText('⚓', 0, 0);
    ctx.fillText('⚓', 0, 0);
    ctx.restore();

    ctx.restore();
    ctx.restore();

    // Standalone Burgundy Dice Cup (when vector fallback active)
    drawVectorDiceCup(ctx, game.cupPos.x, game.cupPos.y, game.cupPos.rot);

    if (ui.showPivots) {
      drawHierarchyBonesOverlay(ctx, boneMap);
    }
  }

  function drawStar(ctx, cx, cy, outerR, innerR, points = 5) {
    ctx.beginPath();
    for (let i = 0; i < points * 2; i++) {
      const r = i % 2 === 0 ? outerR : innerR;
      const a = (i * Math.PI) / points - Math.PI / 2;
      const x = cx + Math.cos(a) * r;
      const y = cy + Math.sin(a) * r;
      if (i === 0) ctx.moveTo(x, y);
      else ctx.lineTo(x, y);
    }
    ctx.closePath();
  }

  function drawVectorMarinaEyes(ctx, eyeState, px, py, exp) {
    const eyes = [
      { cx: -54, cy: -8, side: -1 },
      { cx: 54, cy: -8, side: 1 },
    ];
    eyes.forEach(({ cx, cy, side }) => {
      ctx.save();
      ctx.translate(cx, cy - exp * 25);

      if (eyeState === 'eyes_closed' || (eyeState === 'eyes_wink' && side === 1)) {
        ctx.strokeStyle = '#11070d';
        ctx.lineWidth = 6.5;
        ctx.lineCap = 'round';
        ctx.beginPath();
        ctx.arc(0, 12, 30, Math.PI * 1.15, Math.PI * 1.85);
        ctx.stroke();
        ctx.restore();
        return;
      }

      const half = eyeState === 'eyes_half' || eyeState === 'eyes_smug' || eyeState === 'eyes_angry';
      const tall = eyeState === 'eyes_surprised' ? 1.15 : 1.0;

      // Sclera
      ctx.fillStyle = '#ffffff';
      ctx.strokeStyle = '#11070d';
      ctx.lineWidth = 4.5;
      ctx.beginPath();
      ctx.ellipse(0, 0, 35, 29 * tall, side * -0.08, 0, Math.PI * 2);
      ctx.fill();
      ctx.stroke();

      // Clip interior for cursor-tracked iris + golden 5-point star pupil
      ctx.save();
      ctx.beginPath();
      ctx.ellipse(0, 0, 33, 27 * tall, side * -0.08, 0, Math.PI * 2);
      ctx.clip();

      // Deep royal-blue iris
      ctx.fillStyle = '#0e42d9';
      ctx.beginPath();
      ctx.arc(px, py, 24, 0, Math.PI * 2);
      ctx.fill();
      ctx.strokeStyle = '#11070d';
      ctx.lineWidth = 3;
      ctx.stroke();

      // Glowing golden 5-point star pupil
      ctx.fillStyle = '#ffe12b';
      ctx.strokeStyle = '#11070d';
      ctx.lineWidth = 2.4;
      drawStar(ctx, px, py, eyeState === 'eyes_surprised' ? 13 : 17, eyeState === 'eyes_surprised' ? 6 : 8);
      ctx.fill();
      ctx.stroke();

      // Half-lidded / smug / angry upper eyelid
      if (half) {
        ctx.fillStyle = '#ffd8de';
        ctx.beginPath();
        ctx.rect(-45, -42, 90, eyeState === 'eyes_angry' ? 35 : 32);
        ctx.fill();
        ctx.strokeStyle = '#11070d';
        ctx.lineWidth = 5;
        ctx.beginPath();
        if (eyeState === 'eyes_angry') {
          ctx.moveTo(-38, -8 - side * 7);
          ctx.lineTo(38, -8 + side * 7);
        } else {
          ctx.moveTo(-38, -8);
          ctx.lineTo(38, -8);
        }
        ctx.stroke();
      }
      ctx.restore();

      // Bold winged upper eyelashes
      ctx.strokeStyle = '#11070d';
      ctx.lineWidth = 7;
      ctx.lineCap = 'round';
      ctx.beginPath();
      ctx.moveTo(-38, -4);
      ctx.quadraticCurveTo(0, -34 * tall, 38, -4);
      ctx.stroke();

      ctx.restore();
    });
  }

  function drawVectorMarinaMouth(ctx, mouthState) {
    ctx.save();
    ctx.translate(0, 56);
    ctx.strokeStyle = '#11070d';
    ctx.lineWidth = 4;
    ctx.lineJoin = 'round';
    ctx.lineCap = 'round';

    if (mouthState === 'mouth_closed') {
      ctx.beginPath();
      ctx.moveTo(-16, 2);
      ctx.quadraticCurveTo(0, 8, 16, 0);
      ctx.stroke();
    } else if (mouthState === 'mouth_talk_o') {
      ctx.fillStyle = '#f27c9c';
      ctx.beginPath();
      ctx.ellipse(0, 4, 14, 12, -0.15, 0, Math.PI * 2);
      ctx.fill();
      ctx.stroke();
    } else if (mouthState === 'mouth_talk_a' || mouthState === 'mouth_happy') {
      ctx.fillStyle = '#7c213e';
      ctx.beginPath();
      ctx.moveTo(-22, -4);
      ctx.quadraticCurveTo(0, 2, 22, -4);
      ctx.quadraticCurveTo(18, 24, 0, 24);
      ctx.quadraticCurveTo(-18, 24, -22, -4);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
      ctx.fillStyle = '#ff88ab';
      ctx.beginPath();
      ctx.ellipse(0, 14, 12, 7, 0, 0, Math.PI * 2);
      ctx.fill();
    } else if (mouthState === 'mouth_talk_e') {
      ctx.fillStyle = '#ffffff';
      ctx.beginPath();
      ctx.moveTo(-22, -2);
      ctx.quadraticCurveTo(0, 4, 22, -2);
      ctx.quadraticCurveTo(16, 13, 0, 13);
      ctx.quadraticCurveTo(-16, 13, -22, -2);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
    } else {
      // Cheeky white smirk (matching marina_reference_scene.jpg!)
      ctx.fillStyle = '#ffffff';
      ctx.beginPath();
      ctx.moveTo(-22, -2);
      ctx.quadraticCurveTo(2, 5, 25, -8);
      ctx.quadraticCurveTo(14, 14, -4, 12);
      ctx.quadraticCurveTo(-16, 11, -22, -2);
      ctx.closePath();
      ctx.fill();
      ctx.stroke();
    }
    ctx.restore();
  }

  function drawVectorDiceCup(ctx, cx, cy, rot) {
    ctx.save();
    ctx.translate(cx, cy);
    ctx.rotate(rot);

    // Table contact shadow
    ctx.fillStyle = 'rgba(0, 0, 0, 0.45)';
    ctx.beginPath();
    ctx.ellipse(0, 52, 74, 14, 0, 0, Math.PI * 2);
    ctx.fill();

    // Inverted burgundy-crimson leather dice cup
    const grad = ctx.createLinearGradient(-65, 0, 65, 0);
    grad.addColorStop(0, '#781b37');
    grad.addColorStop(0.35, '#a82950');
    grad.addColorStop(0.85, '#861f3f');
    grad.addColorStop(1, '#5d1228');
    ctx.fillStyle = grad;
    ctx.strokeStyle = '#10060a';
    ctx.lineWidth = 5;

    ctx.beginPath();
    ctx.moveTo(-48, -62);
    ctx.lineTo(48, -62);
    ctx.lineTo(66, 46);
    ctx.quadraticCurveTo(0, 62, -66, 46);
    ctx.closePath();
    ctx.fill();
    ctx.stroke();

    // Top rim ellipse
    ctx.fillStyle = '#8b2141';
    ctx.beginPath();
    ctx.ellipse(0, -62, 48, 10, 0, 0, Math.PI * 2);
    ctx.fill();
    ctx.stroke();

    // Bottom lip seam
    ctx.strokeStyle = '#10060a';
    ctx.lineWidth = 3;
    ctx.beginPath();
    ctx.moveTo(-62, 36);
    ctx.quadraticCurveTo(0, 50, 62, 36);
    ctx.stroke();
    ctx.restore();
  }

  function drawForexTickerOverlay(ctx, alpha) {
    // Sleek Margin Bay Forex Margin-Call Ticker Card ONLY (docked far-right below HUD; ZERO crude vector hand!)
    ctx.save();
    ctx.globalAlpha = clamp(alpha, 0, 1);
    ctx.translate(972, 126);
    ctx.fillStyle = 'rgba(42, 7, 17, 0.94)';
    ctx.strokeStyle = '#ff406c';
    ctx.lineWidth = 2.5;
    ctx.beginPath();
    ctx.roundRect(0, 0, 286, 74, 10);
    ctx.fill();
    ctx.stroke();
    ctx.fillStyle = '#ff6b8d';
    ctx.font = '900 11.5px Consolas, monospace';
    ctx.fillText('⚠ MARGIN BAY FOREX · 100× LONG', 14, 24);
    ctx.fillStyle = '#ffd9e2';
    ctx.font = '900 21px Consolas, monospace';
    ctx.fillText('LIQUIDATED -99.8%', 14, 53);
    ctx.restore();
  }

  // ── 3 Independent Animated Dice Renderer (41-59% X, 81-96% Y) ────────────
  function drawDice(ctx) {
    const visibleDice = game.dice.filter((d) => d.visible);
    if (!visibleDice.length) return;
    // Wait until the cup clears the felt during REVEAL_LIFT so dice emerge cleanly from underneath
    if (game.phase === 'REVEAL_LIFT' && game.phaseTime < 0.14) return;
    const emergeScale =
      game.phase === 'REVEAL_LIFT' ? lerp(0.72, 1.0, easeOutCubic(clamp((game.phaseTime - 0.14) / 0.22, 0, 1))) : 1.0;

    visibleDice.forEach((d) => {
      const size = 56 * emergeScale;
      const drawY = d.y - d.z;
      const shadowScale = clamp(1 - d.z / 120, 0.45, 1);

      ctx.save();
      // Felt contact shadow
      ctx.fillStyle = 'rgba(0, 0, 0, 0.52)';
      ctx.beginPath();
      ctx.ellipse(d.x, d.y + size * 0.42, size * 0.48 * shadowScale, size * 0.16 * shadowScale, 0, 0, Math.PI * 2);
      ctx.fill();

      ctx.translate(d.x, drawY);
      ctx.rotate(d.rot);

      const faceKey = String(d.showValue || d.value);
      const img = assets.diceImgs[faceKey];
      if (img && img.naturalWidth > 0) {
        ctx.drawImage(img, -size / 2, -size / 2, size, size);
      } else {
        drawVectorDie(ctx, size, d.showValue || d.value);
      }
      ctx.restore();
    });

    // Floating Dice Sum Pill once settled
    if (game.phase === 'RESOLVE' && game.lastResult) {
      const zone = assets.anchors.diceZone || DEFAULT_ANCHORS.diceZone;
      const cx = zone.x + zone.w * 0.5;
      const cy = zone.y - 10;
      const label = game.lastResult.isTriple
        ? `TRIPLE ${game.lastResult.dice[0]}s · ${game.lastResult.sum}`
        : `${game.lastResult.dice.join(' + ')} = ${game.lastResult.sum}`;
      ctx.save();
      ctx.font = '900 16px "Segoe UI", sans-serif';
      const tw = ctx.measureText(label).width + 26;
      ctx.fillStyle = game.lastResult.isTriple ? 'rgba(130, 16, 44, 0.94)' : 'rgba(18, 7, 13, 0.92)';
      ctx.strokeStyle = game.lastResult.isTriple ? '#ff547e' : game.lastResult.won ? '#b2f2b8' : '#ff66a3';
      ctx.lineWidth = 2.5;
      ctx.beginPath();
      ctx.roundRect(cx - tw / 2, cy - 15, tw, 30, 99);
      ctx.fill();
      ctx.stroke();
      ctx.fillStyle = '#fff5e0';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(label, cx, cy);
      ctx.restore();
    }
  }

  function drawVectorDie(ctx, size, value) {
    const r = 10;
    const h = size / 2;
    ctx.fillStyle = '#fff9ee';
    ctx.strokeStyle = '#12060b';
    ctx.lineWidth = 4;
    ctx.beginPath();
    ctx.roundRect(-h, -h, size, size, r);
    ctx.fill();
    ctx.stroke();

    // Subtle bottom cel-shade edge
    ctx.fillStyle = '#e7dac2';
    ctx.beginPath();
    ctx.roundRect(-h + 3, h - 10, size - 6, 7, 3);
    ctx.fill();

    const off = size * 0.24;
    const pips = {
      1: [[0, 0]],
      2: [[-off, -off], [off, off]],
      3: [[-off, -off], [0, 0], [off, off]],
      4: [[-off, -off], [off, -off], [-off, off], [off, off]],
      5: [[-off, -off], [off, -off], [0, 0], [-off, off], [off, off]],
      6: [[-off, -off], [off, -off], [-off, 0], [off, 0], [-off, off], [off, off]],
    };
    const pts = pips[value] || pips[1];
    ctx.fillStyle = value === 1 ? '#d9264e' : '#14080e';
    pts.forEach(([px, py]) => {
      ctx.beginPath();
      ctx.arc(px, py, value === 1 ? 6.5 : 4.8, 0, Math.PI * 2);
      ctx.fill();
    });
  }

  function drawBetChip(ctx) {
    if (!game.betChipPos.visible) return;
    const chipImg = assets.parts.chip_red && assets.parts.chip_red.img;
    const { x, y } = game.betChipPos;
    ctx.save();
    ctx.translate(x, y);
    if (chipImg) {
      ctx.drawImage(chipImg, -30, -30, 60, 60);
    } else {
      ctx.fillStyle = '#9c2548';
      ctx.strokeStyle = '#12060a';
      ctx.lineWidth = 4;
      ctx.beginPath();
      ctx.arc(0, 0, 26, 0, Math.PI * 2);
      ctx.fill();
      ctx.stroke();
      ctx.strokeStyle = '#f7eed3';
      ctx.lineWidth = 5;
      ctx.setLineDash([7, 7]);
      ctx.beginPath();
      ctx.arc(0, 0, 20, 0, Math.PI * 2);
      ctx.stroke();
      ctx.setLineDash([]);
    }
    ctx.restore();
  }

  function drawComicParticles(ctx) {
    marina.particles.forEach((p) => {
      const a = 1 - p.life / p.maxLife;
      ctx.save();
      ctx.globalAlpha = clamp(a * 1.4, 0, 1);
      ctx.translate(p.x, p.y);
      ctx.scale(p.scale, p.scale);
      ctx.font = p.type === 'zzz' ? '900 28px "Segoe UI", sans-serif' : '900 26px "Segoe UI", sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.lineWidth = 5;
      ctx.strokeStyle = '#12060b';
      ctx.fillStyle =
        p.type === 'zzz' ? '#8fd8ff' : p.type === 'sweat' ? '#63d8ff' : '#ffd34e';
      ctx.strokeText(p.text, 0, 0);
      ctx.fillText(p.text, 0, 0);
      ctx.restore();
    });
  }

  function renderStageCanvas() {
    const canvas = dom['marina-canvas'];
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    ctx.clearRect(0, 0, STAGE_W, STAGE_H);

    // 1. Backdrop (Checkerboard or Second Chance Casino)
    if (ui.checkerStage) {
      drawCheckerboard(ctx, STAGE_W, STAGE_H, 24);
    } else {
      drawSecondChanceBackdrop(ctx, marina.time);
    }

    // 2. Optional Reference Scene Ghost Overlay for alignment verification
    if (ui.refOverlayStage && assets.refScene) {
      ctx.save();
      ctx.globalAlpha = 0.35;
      ctx.drawImage(assets.refScene, 0, 0, STAGE_W, STAGE_H);
      ctx.restore();
    }

    // 3. Midnight 0h Sleepy Cool Indigo Ambient Wash
    if (marina.midnightAmbient && !ui.checkerStage) {
      ctx.save();
      ctx.fillStyle = 'rgba(20, 26, 68, 0.26)';
      ctx.fillRect(0, 0, STAGE_W, STAGE_H);
      ctx.restore();
    }

    // 4. Marina Renderer (Hybrid Smooth ~130ms Crossfade OR Pure Banana 8-Sheets OR Pure Cutout Rig)
    const activeSheet = getActiveBananaTableSheet();
    const blend = ui.explode > 0.02 || ui.showPivots ? 0 : marina.bananaBlend;
    const sheetForRender = activeSheet || marina.lastBananaActive;

    const drawCutoutLayer = (targetCtx) => {
      targetCtx.save();
      if (ui.explode > 0.02) {
        // Gently zoom camera out during Explode inspection so all 24 layers fit comfortably inside 16:9
        const zScale = lerp(1.0, 0.78, ui.explode);
        targetCtx.translate(STAGE_W / 2, STAGE_H * 0.54);
        targetCtx.scale(zScale, zScale);
        targetCtx.translate(-STAGE_W / 2, -STAGE_H * 0.54);
      }
      if (assets.useLiveCutout) {
        renderLiveCutoutRig(targetCtx);
      } else {
        renderVectorFallbackMarina(targetCtx);
      }
      targetCtx.restore();
    };

    if (blend >= 0.99 && sheetForRender) {
      renderBananaSheetOnTable(ctx, sheetForRender);
    } else if (blend <= 0.01 || !sheetForRender) {
      drawCutoutLayer(ctx);
    } else {
      // Smooth ~130ms crossfade blend between live 60fps Cutout Rig & Banana 8-Sheet!
      if (!cutoutBufCanvas) {
        cutoutBufCanvas = document.createElement('canvas');
        cutoutBufCanvas.width = STAGE_W;
        cutoutBufCanvas.height = STAGE_H;
        cutoutBufCtx = cutoutBufCanvas.getContext('2d');
      }
      if (!bananaBufCanvas) {
        bananaBufCanvas = document.createElement('canvas');
        bananaBufCanvas.width = STAGE_W;
        bananaBufCanvas.height = STAGE_H;
        bananaBufCtx = bananaBufCanvas.getContext('2d');
      }
      cutoutBufCtx.clearRect(0, 0, STAGE_W, STAGE_H);
      bananaBufCtx.clearRect(0, 0, STAGE_W, STAGE_H);
      drawCutoutLayer(cutoutBufCtx);
      renderBananaSheetOnTable(bananaBufCtx, sheetForRender);

      const alphaB = easeInOutCubic(blend);
      ctx.save();
      ctx.globalAlpha = 1 - alphaB;
      ctx.drawImage(cutoutBufCanvas, 0, 0);
      ctx.globalAlpha = alphaB;
      ctx.drawImage(bananaBufCanvas, 0, 0);
      ctx.restore();
    }

    // 5. Bet Chip + 3 Independent Animated Dice (draw above felt & revealed cup zone)
    drawBetChip(ctx);
    drawDice(ctx);

    // 6. Suspense Spotlight Vignette during SUSPENSE_GLANCE
    if (game.phase === 'SUSPENSE_GLANCE') {
      const grad = ctx.createRadialGradient(640, 420, 160, 640, 360, 740);
      grad.addColorStop(0, 'rgba(0,0,0,0)');
      grad.addColorStop(1, 'rgba(10,0,8,0.45)');
      ctx.fillStyle = grad;
      ctx.fillRect(0, 0, STAGE_W, STAGE_H);
    }

    // 7. Forex Blowout Margin-Call Red Flash + Sleek Ticker Card (both modes, ZERO cartoon hand)
    if (marina.forexFlashAlpha > 0.01) {
      ctx.fillStyle = `rgba(224, 34, 72, ${marina.forexFlashAlpha * 0.34})`;
      ctx.fillRect(0, 0, STAGE_W, STAGE_H);
    }
    if (marina.facepalmAlpha > 0.02) {
      drawForexTickerOverlay(ctx, marina.facepalmAlpha);
    }

    // 8. Comic FX particles (stars, Zzz, sweat drop, ?!)
    drawComicParticles(ctx);
  }

  // =========================================================================
  // Tab 2: Banana 8-Sheet QA Studio
  // =========================================================================
  function getActiveQASheet() {
    return qa.sheets.find((s) => s.id === qa.selectedId) || qa.sheets[0];
  }

  function renderQAList() {
    const container = dom['qa-sheet-list'];
    if (!container) return;
    container.innerHTML = '';

    qa.sheets.forEach((s) => {
      const status = computeSheetStatus(s);
      const btn = document.createElement('button');
      btn.className = 'qa-sheet-item' + (s.id === qa.selectedId ? ' active' : '');
      btn.dataset.sheetId = s.id;

      const meta = document.createElement('div');
      meta.className = 'qa-item-meta';
      const title = document.createElement('span');
      title.className = 'qa-item-name';
      title.textContent = s.label;
      const sub = document.createElement('span');
      sub.className = 'qa-item-sub';
      sub.textContent = s.loaded && s.qa
        ? `${s.id} · ${Number(s.qa.consistencyScore ?? 0).toFixed(0)}%`
        : `${s.id} · ${s.category}`;
      meta.appendChild(title);
      meta.appendChild(sub);

      const badge = document.createElement('span');
      badge.className = `qa-badge ${status}`;
      badge.textContent = status.toUpperCase();

      btn.appendChild(meta);
      btn.appendChild(badge);
      btn.addEventListener('click', () => selectQASheet(s.id));
      container.appendChild(btn);
    });
  }

  function computeSheetStatus(sheet) {
    if (!sheet.loaded) return 'pending';
    if (sheet.qa && sheet.qa.status) {
      const st = String(sheet.qa.status).toLowerCase();
      if (['pass', 'warn', 'fail'].includes(st)) return st;
    }
    if (!sheet.qa) return 'pass';
    const spill = Number(sheet.qa.spillPct ?? 0);
    const drift = Number(sheet.qa.anchorDriftPx ?? 0);
    const score = Number(sheet.qa.consistencyScore ?? 100);
    if (spill > 2.0 || drift > 18 || score < 70) return 'fail';
    if (spill > 0.5 || drift > 9 || score < 85) return 'warn';
    return 'pass';
  }

  function updateQASummary() {
    const loadedSheets = qa.sheets.filter((s) => s.loaded);
    const loadedCount = loadedSheets.length;
    if (dom['qa-tab-badge']) dom['qa-tab-badge'].textContent = `${loadedCount}/8`;
    if (dom['qa-kpi-loaded']) dom['qa-kpi-loaded'].textContent = `${loadedCount} / 8`;

    const withQa = loadedSheets.filter((s) => s.qa);
    if (!withQa.length) {
      if (dom['qa-kpi-consistency']) dom['qa-kpi-consistency'].textContent = '—';
      if (dom['qa-kpi-spill']) dom['qa-kpi-spill'].textContent = '—';
      if (dom['qa-kpi-drift']) dom['qa-kpi-drift'].textContent = '—';
      if (dom['qa-overall-badge']) {
        dom['qa-overall-badge'].className = 'qa-badge ' + (loadedCount > 0 ? 'pass' : 'pending');
        dom['qa-overall-badge'].textContent = loadedCount > 0 ? `${loadedCount}/8 LOADED` : 'PENDING';
      }
      return;
    }

    const avgCons = withQa.reduce((a, s) => a + Number(s.qa.consistencyScore ?? 0), 0) / withQa.length;
    const avgSpill = withQa.reduce((a, s) => a + Number(s.qa.spillPct ?? 0), 0) / withQa.length;
    const maxDrift = Math.max(...withQa.map((s) => Number(s.qa.anchorDriftPx ?? 0)));

    if (dom['qa-kpi-consistency']) dom['qa-kpi-consistency'].textContent = `${avgCons.toFixed(1)}%`;
    if (dom['qa-kpi-spill']) dom['qa-kpi-spill'].textContent = `${avgSpill.toFixed(2)}%`;
    if (dom['qa-kpi-drift']) dom['qa-kpi-drift'].textContent = `${maxDrift.toFixed(1)} px`;

    const statuses = loadedSheets.map(computeSheetStatus);
    const overall = loadedCount < 8
      ? 'warn'
      : statuses.includes('fail')
      ? 'fail'
      : statuses.includes('warn')
      ? 'warn'
      : 'pass';

    if (dom['qa-overall-badge']) {
      dom['qa-overall-badge'].className = `qa-badge ${overall}`;
      dom['qa-overall-badge'].textContent =
        overall === 'pass' ? 'GO · 52 READY' : overall === 'fail' ? 'HOLD · REVIEW' : loadedCount < 8 ? `${loadedCount}/8 IN PROGRESS` : 'WARN · CHECK';
    }

    if (dom['qa-summary-note']) {
      dom['qa-summary-note'].textContent =
        loadedCount === 8
          ? `All 8 priority 4×2 Nano Banana sheets verified (avg consistency ${avgCons.toFixed(1)}%, avg spill ${avgSpill.toFixed(2)}%).`
          : `${loadedCount}/8 sheets loaded so far. Click Reload as remaining Nano Banana sheets complete.`;
    }
  }

  function selectQASheet(sheetId) {
    qa.selectedId = sheetId;
    qa.frame = 0;
    qa.dir = 1;
    qa.accum = 0;

    const sheet = getActiveQASheet();
    if (sheet && sheet.fps) {
      qa.fps = clamp(Math.round(sheet.fps), 4, 16);
      if (dom['qa-rng-fps']) dom['qa-rng-fps'].value = String(qa.fps);
      if (dom['qa-val-fps']) dom['qa-val-fps'].textContent = String(qa.fps);
    }

    document.querySelectorAll('.qa-sheet-item').forEach((el) => {
      el.classList.toggle('active', el.dataset.sheetId === sheetId);
    });

    renderQAFrameStrip();
    highlightQAFrameButton();
    updateQAMetricsPanel(sheet);
  }

  function renderQAFrameStrip() {
    const strip = dom['qa-frame-strip'];
    if (!strip) return;
    const sheet = getActiveQASheet();
    const total = (sheet && sheet.frameCount) || 8;
    strip.innerHTML = '';
    for (let i = 0; i < total; i++) {
      const btn = document.createElement('button');
      btn.className = 'qa-frame-btn' + (i === qa.frame ? ' active' : '');
      const driftInfo =
        sheet && sheet.qa && Array.isArray(sheet.qa.perFrameCentroid) && sheet.qa.perFrameCentroid[i]
          ? `${Math.round(sheet.qa.perFrameCentroid[i].x)},${Math.round(sheet.qa.perFrameCentroid[i].y)}`
          : `R${Math.floor(i / 4) + 1}C${(i % 4) + 1}`;
      btn.innerHTML = `F${i + 1}<span>${driftInfo}</span>`;
      btn.addEventListener('click', () => {
        qa.playing = false;
        qa.frame = i;
        updateQAPlayButton();
        highlightQAFrameButton();
      });
      strip.appendChild(btn);
    }
  }

  function highlightQAFrameButton() {
    if (!dom['qa-frame-strip']) return;
    const btns = dom['qa-frame-strip'].querySelectorAll('.qa-frame-btn');
    btns.forEach((b, idx) => b.classList.toggle('active', idx === qa.frame));
    const sheet = getActiveQASheet();
    if (dom['qa-frame-readout'] && sheet) {
      dom['qa-frame-readout'].textContent = `Frame ${qa.frame + 1} / ${sheet.frameCount || 8}`;
    }
  }

  function updateQAPlayButton() {
    if (dom['qa-btn-play']) {
      dom['qa-btn-play'].textContent = qa.playing ? '⏸ Pause' : '▶ Play';
    }
  }

  function updateQAMetricsPanel(sheet) {
    if (!sheet) return;
    const status = computeSheetStatus(sheet);
    if (dom['qa-active-title']) dom['qa-active-title'].textContent = `${sheet.id} · ${sheet.label}`;
    if (dom['qa-sheet-status']) {
      dom['qa-sheet-status'].className = `qa-badge ${status}`;
      dom['qa-sheet-status'].textContent = status.toUpperCase();
    }
    if (dom['qa-m-sheet-res']) {
      dom['qa-m-sheet-res'].textContent = sheet.sheetWidth ? `${sheet.sheetWidth} × ${sheet.sheetHeight}` : 'Pending';
    }
    if (dom['qa-m-cell-res']) {
      dom['qa-m-cell-res'].textContent = sheet.cellWidth ? `${sheet.cellWidth} × ${sheet.cellHeight}` : 'Pending';
    }
    if (dom['qa-m-path']) dom['qa-m-path'].textContent = sheet.file || sheet.defaultPath;

    const m = sheet.qa;
    if (!m) {
      dom['qa-m-backing'].textContent = '—';
      dom['qa-m-spill'].textContent = '—';
      dom['qa-m-drift'].textContent = '—';
      dom['qa-m-consistency'].textContent = '—';
      dom['qa-m-ssim'].textContent = '—';
      dom['qa-m-mae'].textContent = '—';
      dom['qa-bar-spill'].style.width = '0%';
      dom['qa-bar-drift'].style.width = '0%';
      dom['qa-bar-consistency'].style.width = '0%';
      dom['qa-m-notes'].textContent = sheet.loaded
        ? 'Sheet image loaded; awaiting automated QA metrics in sheets_manifest.json.'
        : 'Awaiting Nano Banana sprite sheet generation & chroma cleaning.';
      return;
    }

    const spill = Number(m.spillPct ?? 0);
    const drift = Number(m.anchorDriftPx ?? 0);
    const maxDrift = m.maxAnchorDriftPx != null ? Number(m.maxAnchorDriftPx) : null;
    const cons = Number(m.consistencyScore ?? 0);
    const ssim = m.meanSsimVsFrame1 != null ? Number(m.meanSsimVsFrame1).toFixed(3) : '—';
    const mae = m.meanMaeVsFrame1 != null ? Number(m.meanMaeVsFrame1).toFixed(2) : '—';

    dom['qa-m-backing'].textContent = m.backingColor || '#00FF00';
    dom['qa-m-spill'].textContent = `${spill.toFixed(3)}%`;
    dom['qa-m-drift'].textContent =
      maxDrift != null ? `${drift.toFixed(2)} px (max ${maxDrift.toFixed(1)})` : `${drift.toFixed(2)} px`;
    dom['qa-m-consistency'].textContent = `${cons.toFixed(1)} / 100`;
    dom['qa-m-ssim'].textContent = ssim;
    dom['qa-m-mae'].textContent = mae;
    dom['qa-m-notes'].textContent = m.notes || 'Automated 4×2 grid & alpha chroma check completed.';

    setGauge(dom['qa-bar-spill'], clamp((spill / 3.0) * 100, 3, 100), spill > 2.0 ? 'fail' : spill > 0.5 ? 'warn' : '');
    setGauge(dom['qa-bar-drift'], clamp((drift / 24.0) * 100, 4, 100), drift > 18 ? 'fail' : drift > 9 ? 'warn' : '');
    setGauge(dom['qa-bar-consistency'], clamp(cons, 0, 100), cons < 70 ? 'fail' : cons < 85 ? 'warn' : '');
  }

  function setGauge(el, pct, cls) {
    if (!el) return;
    el.style.width = `${pct.toFixed(1)}%`;
    el.className = 'gauge-fill' + (cls ? ' ' + cls : '');
  }

  function updateQAPlayer(dt) {
    const sheet = getActiveQASheet();
    if (!sheet || !qa.playing) return;
    const total = sheet.frameCount || 8;
    qa.accum += dt;
    const step = 1 / Math.max(1, qa.fps);
    if (qa.accum >= step) {
      qa.accum -= step;
      if (qa.loopMode === 'pingpong') {
        qa.frame += qa.dir;
        if (qa.frame >= total - 1) {
          qa.frame = total - 1;
          qa.dir = -1;
        } else if (qa.frame <= 0) {
          qa.frame = 0;
          qa.dir = 1;
        }
      } else {
        qa.frame = (qa.frame + 1) % total;
      }
      highlightQAFrameButton();
    }
  }

  function drawSheetCellFitted(ctx, img, cols, rows, frameIdx, destW, destH, alignCasinoRail = false, sheetMeta = null) {
    const cw = img.naturalWidth / cols;
    const ch = img.naturalHeight / rows;
    const col = frameIdx % cols;
    const row = Math.floor(frameIdx / cols);
    const sx = col * cw;
    const sy = row * ch;

    if (alignCasinoRail) {
      const { dx, dy, dw, dh } = resolveBananaRenderRect(sheetMeta, cw, ch);
      ctx.drawImage(img, sx, sy, cw, ch, dx, dy, dw, dh);
      return { dx, dy, dw, dh };
    }

    const scale = Math.min(destW / cw, destH / ch);
    const dw = cw * scale;
    const dh = ch * scale;
    const dx = (destW - dw) / 2;
    const dy = (destH - dh) / 2;
    ctx.drawImage(img, sx, sy, cw, ch, dx, dy, dw, dh);
    return { dx, dy, dw, dh };
  }

  function renderQACanvas() {
    const canvas = dom['qa-canvas'];
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    ctx.clearRect(0, 0, STAGE_W, STAGE_H);

    // 1. QA Backdrop
    if (qa.backdrop === 'checker') {
      drawCheckerboard(ctx, STAGE_W, STAGE_H, 24);
    } else if (qa.backdrop === 'casino') {
      drawSecondChanceBackdrop(ctx, marina.time);
    } else {
      ctx.fillStyle = '#12090e';
      ctx.fillRect(0, 0, STAGE_W, STAGE_H);
    }

    const sheet = getActiveQASheet();
    const img = sheet && assets.sheetImgs[sheet.id];

    // 2. Reference Overlay (underneath or blended)
    if (qa.refOverlay && assets.refScene && qa.viewMode === 'anim') {
      ctx.save();
      ctx.globalAlpha = qa.refAlpha;
      ctx.drawImage(assets.refScene, 0, 0, STAGE_W, STAGE_H);
      ctx.restore();
    }

    if (!img) {
      // Clean placeholder card while awaiting Nano Banana sheets
      ctx.save();
      ctx.fillStyle = 'rgba(20, 8, 14, 0.78)';
      ctx.strokeStyle = 'rgba(255, 79, 154, 0.5)';
      ctx.lineWidth = 2;
      ctx.beginPath();
      ctx.roundRect(STAGE_W * 0.22, STAGE_H * 0.28, STAGE_W * 0.56, STAGE_H * 0.44, 18);
      ctx.fill();
      ctx.stroke();

      ctx.fillStyle = '#f4e5be';
      ctx.font = '800 26px "Segoe UI", sans-serif';
      ctx.textAlign = 'center';
      ctx.fillText(`Awaiting 4×2 Sheet: ${sheet ? sheet.id : '—'}`, STAGE_W / 2, STAGE_H * 0.44);

      ctx.fillStyle = '#bda0ae';
      ctx.font = '500 16px "Segoe UI", sans-serif';
      ctx.fillText(
        `Target: ./${sheet ? sheet.file : ''} · Click Reload once Nano Banana finishes`,
        STAGE_W / 2,
        STAGE_H * 0.53
      );

      // Animated 8-frame pulse indicator
      for (let i = 0; i < 8; i++) {
        const px = STAGE_W / 2 - 140 + i * 40;
        ctx.fillStyle = i === qa.frame ? '#ff4f9a' : 'rgba(244, 229, 190, 0.22)';
        ctx.beginPath();
        ctx.arc(px, STAGE_H * 0.62, i === qa.frame ? 8 : 5, 0, Math.PI * 2);
        ctx.fill();
      }
      ctx.restore();
      return;
    }

    const cols = sheet.cols || 4;
    const rows = sheet.rows || 2;
    const total = sheet.frameCount || cols * rows;

    if (qa.viewMode === 'grid') {
      // 4x2 Full Sheet Inspector View
      const pad = 28;
      const availW = STAGE_W - pad * 2;
      const availH = STAGE_H - pad * 2;
      const scale = Math.min(availW / img.naturalWidth, availH / img.naturalHeight);
      const dw = img.naturalWidth * scale;
      const dh = img.naturalHeight * scale;
      const ox = (STAGE_W - dw) / 2;
      const oy = (STAGE_H - dh) / 2;

      ctx.drawImage(img, ox, oy, dw, dh);

      const cellW = dw / cols;
      const cellH = dh / rows;
      for (let idx = 0; idx < total; idx++) {
        const c = idx % cols;
        const r = Math.floor(idx / cols);
        const cx = ox + c * cellW;
        const cy = oy + r * cellH;
        const isCurrent = idx === qa.frame;

        ctx.strokeStyle = isCurrent ? '#ffd34e' : 'rgba(92, 230, 255, 0.55)';
        ctx.lineWidth = isCurrent ? 3.5 : 1.5;
        ctx.setLineDash(isCurrent ? [] : [6, 4]);
        ctx.strokeRect(cx, cy, cellW, cellH);
        ctx.setLineDash([]);

        ctx.fillStyle = isCurrent ? '#ffd34e' : 'rgba(15, 6, 11, 0.85)';
        ctx.fillRect(cx + 6, cy + 6, 32, 20);
        ctx.fillStyle = isCurrent ? '#17070e' : '#f4e5be';
        ctx.font = '800 12px Consolas, monospace';
        ctx.fillText(`F${idx + 1}`, cx + 13, cy + 20);

        // Per-frame centroid marker if supplied by sheets_manifest.json
        if (sheet.qa && Array.isArray(sheet.qa.perFrameCentroid) && sheet.qa.perFrameCentroid[idx]) {
          const cent = sheet.qa.perFrameCentroid[idx];
          const cwOrig = sheet.cellWidth || img.naturalWidth / cols;
          const chOrig = sheet.cellHeight || img.naturalHeight / rows;
          const mx = cx + (cent.x / cwOrig) * cellW;
          const my = cy + (cent.y / chOrig) * cellH;
          ctx.strokeStyle = '#ff4f9a';
          ctx.lineWidth = 2;
          ctx.beginPath();
          ctx.moveTo(mx - 8, my);
          ctx.lineTo(mx + 8, my);
          ctx.moveTo(mx, my - 8);
          ctx.lineTo(mx, my + 8);
          ctx.stroke();
        }
      }
      return;
    }

    // Animated Single-Frame Player Mode
    const alignCasino = qa.backdrop === 'casino' || qa.refOverlay;
    // Onion-Skin previous frame (cyan-tinted 36% opacity)
    if (qa.onionSkin) {
      const prevIdx = (qa.frame - 1 + total) % total;
      if (!onionCanvas) {
        onionCanvas = document.createElement('canvas');
        onionCanvas.width = STAGE_W;
        onionCanvas.height = STAGE_H;
        onionCtx = onionCanvas.getContext('2d');
      }
      onionCtx.clearRect(0, 0, STAGE_W, STAGE_H);
      onionCtx.globalCompositeOperation = 'source-over';
      drawSheetCellFitted(onionCtx, img, cols, rows, prevIdx, STAGE_W, STAGE_H, alignCasino, sheet);
      onionCtx.globalCompositeOperation = 'source-atop';
      onionCtx.fillStyle = 'rgba(56, 224, 255, 0.55)';
      onionCtx.fillRect(0, 0, STAGE_W, STAGE_H);

      ctx.save();
      ctx.globalAlpha = 0.36;
      ctx.drawImage(onionCanvas, 0, 0);
      ctx.restore();
    }

    // Current Active Frame
    drawSheetCellFitted(ctx, img, cols, rows, qa.frame, STAGE_W, STAGE_H, alignCasino, sheet);

    // Reference Anchor Crosshairs when Ref Overlay is active
    if (qa.refOverlay) {
      const nose = assets.anchors.nose || DEFAULT_ANCHORS.nose;
      const brooch = assets.anchors.brooch || DEFAULT_ANCHORS.brooch;
      ctx.save();
      ctx.strokeStyle = 'rgba(255, 211, 78, 0.85)';
      ctx.lineWidth = 1.6;
      [
        ['NOSE', nose],
        ['BROOCH', brooch],
      ].forEach(([lbl, pt]) => {
        ctx.beginPath();
        ctx.moveTo(pt.x - 16, pt.y);
        ctx.lineTo(pt.x + 16, pt.y);
        ctx.moveTo(pt.x, pt.y - 16);
        ctx.lineTo(pt.x, pt.y + 16);
        ctx.stroke();
        ctx.fillStyle = '#ffd34e';
        ctx.font = '700 11px Consolas, monospace';
        ctx.fillText(lbl, pt.x + 10, pt.y - 6);
      });
      ctx.restore();
    }
  }

  // =========================================================================
  // UI Event Wiring
  // =========================================================================
  function bindEvents() {
    // Primary Tabs
    [dom['tab-btn-game'], dom['tab-btn-qa']].forEach((btn) => {
      if (!btn) return;
      btn.addEventListener('click', () => {
        const target = btn.dataset.tab;
        ui.activeTab = target;
        dom['tab-btn-game'].classList.toggle('active', target === 'game');
        dom['tab-btn-qa'].classList.toggle('active', target === 'qa');
        dom['tab-btn-game'].setAttribute('aria-selected', String(target === 'game'));
        dom['tab-btn-qa'].setAttribute('aria-selected', String(target === 'qa'));
        dom['panel-game'].classList.toggle('active', target === 'game');
        dom['panel-qa'].classList.toggle('active', target === 'qa');
      });
    });

    // Header 3-Mode Switcher: Hybrid Smooth (default) / Banana 8-Sheets / Cutout Rig
    if (dom['btn-mode-hybrid']) {
      dom['btn-mode-hybrid'].addEventListener('click', () => setAnimationMode('hybrid'));
    }
    if (dom['btn-mode-banana']) {
      dom['btn-mode-banana'].addEventListener('click', () => setAnimationMode('banana'));
    }
    if (dom['btn-mode-cutout']) {
      dom['btn-mode-cutout'].addEventListener('click', () => setAnimationMode('cutout'));
    }
    if (dom['chk-banana-actions']) {
      dom['chk-banana-actions'].addEventListener('change', () =>
        setAnimationMode(dom['chk-banana-actions'].checked ? 'hybrid' : 'cutout')
      );
    }

    // SFX & Reload
    dom['btn-sfx-toggle'].addEventListener('click', () => {
      audio.enabled = !audio.enabled;
      dom['btn-sfx-toggle'].classList.toggle('active', audio.enabled);
      dom['btn-sfx-toggle'].textContent = audio.enabled ? '🔊 SFX' : '🔇 Muted';
    });

    dom['btn-reload-manifests'].addEventListener('click', async () => {
      dom['btn-reload-manifests'].textContent = '↻ Loading…';
      await loadAllManifests();
      dom['btn-reload-manifests'].textContent = '↻ Reload';
    });

    // Stage Mouse Tracking for Marina Star Pupils
    dom['stage-frame'].addEventListener('mousemove', (e) => {
      const rect = dom['stage-frame'].getBoundingClientRect();
      const nx = ((e.clientX - rect.left) / rect.width) * 2 - 1;
      const ny = ((e.clientY - rect.top) / rect.height) * 2 - 1;
      marina.mouseNorm.x = clamp(nx, -1, 1);
      marina.mouseNorm.y = clamp(ny, -1, 1);
      marina.mouseCanvas.x = ((e.clientX - rect.left) / rect.width) * STAGE_W;
      marina.mouseCanvas.y = ((e.clientY - rect.top) / rect.height) * STAGE_H;
    });

    dom['stage-frame'].addEventListener('mouseleave', () => {
      marina.mouseNorm.x = 0;
      marina.mouseNorm.y = 0;
    });

    // Tabletop LOW / HIGH Choice Plaques
    const wireChoice = (btn, side) => {
      btn.addEventListener('mouseenter', () => registerChoiceHover(side));
      btn.addEventListener('mouseleave', () => {
        if (game.hoverChoice === side) game.hoverChoice = null;
      });
      btn.addEventListener('click', () => startRound(side));
    };
    wireChoice(dom['btn-choice-low'], 'LOW');
    wireChoice(dom['btn-choice-high'], 'HIGH');

    // Wager Chip Buttons
    dom['chip-rack'].querySelectorAll('.chip-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        audio.playChip();
        resetIdleTimers();
        dom['chip-rack'].querySelectorAll('.chip-btn').forEach((b) => b.classList.remove('active'));
        btn.classList.add('active');
        const val = btn.dataset.bet;
        game.betMode = val;
        if (val !== 'all') game.betAmount = Number(val);
        updateBankrollUI();
      });
    });

    // Rebuy Button
    dom['btn-rebuy'].addEventListener('click', () => {
      audio.playChip();
      game.bankroll = 1000;
      updateBankrollUI();
      say('Fresh $1,000 stack on the house tab! Make this Second Chance count~', 'Rebuy · Fresh Chips', 'mouth_happy');
    });

    // Idle Speed & Reset
    document.querySelectorAll('.speed-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        ui.idleSpeed = Number(btn.dataset.speed || 1);
        document.querySelectorAll('.speed-btn').forEach((b) => b.classList.toggle('active', b === btn));
      });
    });
    dom['btn-reset-idle'].addEventListener('click', () => {
      clearResolvedTableToIdle();
      resetIdleTimers();
      updateBehaviorHUD();
    });

    // Timeline Node Click -> Jump & Trigger
    dom['timeline-nodes'].querySelectorAll('.tl-node').forEach((node) => {
      node.addEventListener('click', () => {
        const beh = node.dataset.behavior;
        const sec = Number(node.dataset.sec || 0);
        if (beh !== 'blink') marina.idleSeconds = Math.max(marina.idleSeconds, sec);
        triggerBehavior(beh);
      });
    });

    // Section 7 Debug Trigger Buttons
    document.querySelectorAll('.trig-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        triggerBehavior(btn.dataset.trigger);
      });
    });

    // Dice Outcome Override Toggles
    document.querySelectorAll('[data-rig-roll]').forEach((btn) => {
      btn.addEventListener('click', () => {
        ui.rigRollMode = btn.dataset.rigRoll;
        document.querySelectorAll('[data-rig-roll]').forEach((b) => b.classList.toggle('active', b === btn));
      });
    });

    // Cutout Layer / Explode Inspector Controls (auto-displays Cutout Rig when exploding or showing bones)
    dom['chk-explode-layers'].addEventListener('change', () => {
      const checked = dom['chk-explode-layers'].checked;
      ui.explode = checked ? Math.max(0.75, ui.explode) : 0;
      if (checked) hideResultBanner();
      dom['rng-explode'].value = String(Math.round(ui.explode * 100));
      dom['val-explode'].textContent = `${Math.round(ui.explode * 100)}%`;
      updateRigSourceBadge();
    });

    dom['rng-explode'].addEventListener('input', () => {
      const v = Number(dom['rng-explode'].value);
      ui.explode = v / 100;
      dom['val-explode'].textContent = `${v}%`;
      dom['chk-explode-layers'].checked = v > 0;
      updateRigSourceBadge();
    });

    dom['chk-show-pivots'].addEventListener('change', () => {
      ui.showPivots = dom['chk-show-pivots'].checked;
      updateRigSourceBadge();
    });
    dom['chk-checker-stage'].addEventListener('change', () => {
      ui.checkerStage = dom['chk-checker-stage'].checked;
    });
    dom['chk-ref-overlay-stage'].addEventListener('change', () => {
      ui.refOverlayStage = dom['chk-ref-overlay-stage'].checked;
    });
    dom['chk-eye-tracking'].addEventListener('change', () => {
      ui.eyeTracking = dom['chk-eye-tracking'].checked;
    });
    dom['btn-reset-layers'].addEventListener('click', () => {
      Object.values(assets.parts).forEach((p) => {
        p.visible = true;
      });
      renderPartsInspector();
    });

    // Tab 2 QA Controls
    dom['qa-btn-play'].addEventListener('click', () => {
      qa.playing = !qa.playing;
      updateQAPlayButton();
    });
    dom['qa-btn-prev'].addEventListener('click', () => {
      const total = (getActiveQASheet() && getActiveQASheet().frameCount) || 8;
      qa.playing = false;
      qa.frame = (qa.frame - 1 + total) % total;
      updateQAPlayButton();
      highlightQAFrameButton();
    });
    dom['qa-btn-next'].addEventListener('click', () => {
      const total = (getActiveQASheet() && getActiveQASheet().frameCount) || 8;
      qa.playing = false;
      qa.frame = (qa.frame + 1) % total;
      updateQAPlayButton();
      highlightQAFrameButton();
    });
    dom['qa-rng-fps'].addEventListener('input', () => {
      qa.fps = Number(dom['qa-rng-fps'].value);
      dom['qa-val-fps'].textContent = String(qa.fps);
    });

    document.querySelectorAll('[data-loop-mode]').forEach((btn) => {
      btn.addEventListener('click', () => {
        qa.loopMode = btn.dataset.loopMode;
        document.querySelectorAll('[data-loop-mode]').forEach((b) => b.classList.toggle('active', b === btn));
      });
    });

    document.querySelectorAll('[data-view-mode]').forEach((btn) => {
      btn.addEventListener('click', () => {
        qa.viewMode = btn.dataset.viewMode;
        document.querySelectorAll('[data-view-mode]').forEach((b) => b.classList.toggle('active', b === btn));
      });
    });

    document.querySelectorAll('[data-qa-bg]').forEach((btn) => {
      btn.addEventListener('click', () => {
        qa.backdrop = btn.dataset.qaBg;
        document.querySelectorAll('[data-qa-bg]').forEach((b) => b.classList.toggle('active', b === btn));
      });
    });

    dom['qa-chk-onion'].addEventListener('change', () => {
      qa.onionSkin = dom['qa-chk-onion'].checked;
    });
    dom['qa-chk-ref'].addEventListener('change', () => {
      qa.refOverlay = dom['qa-chk-ref'].checked;
    });
    dom['qa-rng-ref-alpha'].addEventListener('input', () => {
      const v = Number(dom['qa-rng-ref-alpha'].value);
      qa.refAlpha = v / 100;
      dom['qa-val-ref-alpha'].textContent = `${v}%`;
    });

    // Keyboard shortcuts (Space to toggle QA play when on QA tab)
    window.addEventListener('keydown', (e) => {
      if (ui.activeTab === 'qa' && e.code === 'Space' && e.target.tagName !== 'BUTTON') {
        e.preventDefault();
        qa.playing = !qa.playing;
        updateQAPlayButton();
      }
    });
  }

  // =========================================================================
  // Main 60fps Animation Loop & Boot
  // =========================================================================
  let lastFrameTs = performance.now();
  function tick(now) {
    const dt = clamp((now - lastFrameTs) / 1000, 0.001, 0.05);
    lastFrameTs = now;

    if(document.getElementById('theater').open){ requestAnimationFrame(tick);return; }
    updateDialogue(dt);
    updateGameState(dt);
    updateMarinaRig(dt);

    if (ui.activeTab === 'game') {
      renderStageCanvas();
    } else {
      updateQAPlayer(dt);
      renderQACanvas();
    }

    requestAnimationFrame(tick);
  }

  async function boot() {
    cacheDom();
    bindEvents();
    setAnimationMode('hybrid');
    updateBankrollUI();
    renderPartsInspector();
    renderQAList();
    selectQASheet(qa.selectedId);
    handleDailyVisitMemory();

    await loadAllManifests();

    if(assets.useLiveCutout)installGallery();
    // Expose tiny inspection handle for automated Playwright QA
    window.__MARINA_DEBUG__ = {
      assets,
      game,
      marina,
      qa,
      ui,
      dialogue,
      setAnimationMode,
      triggerBehavior,
      startRound,
      loadAllManifests,
      selectQASheet,
    };

    requestAnimationFrame(tick);
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', boot);
  } else {
    boot();
  }
})();
