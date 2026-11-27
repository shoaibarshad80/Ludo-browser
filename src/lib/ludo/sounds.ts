// ============================================================
// Ludo audio engine v2 — WebAudio synth SFX + generative BGM.
// No asset files needed; everything is synthesized on the fly.
//
// Signal chain:
//   voices -> sfxBus / musicBus -> masterGain -> compressor -> out
// The compressor keeps overlapping sounds from clipping (e.g. a
// capture landing while the dice are still rattling).
//
// SFX upgrade over v1:
//   · real attack/decay envelopes (no more clicks on note starts)
//   · optional lowpass filter + stereo pan per voice
//   · filtered noise (bandpass) so the dice sound like dice
//   · new cues: turn (your move), forfeit (3 sixes), doubles
//
// BGM: a tiny generative lo-fi loop — soft 4-chord pad (Am7-Fmaj7
// -Cmaj7-G6), a sine bass and sparse pentatonic plucks seeded per
// bar, so it never loops mechanically. Respects browser autoplay
// rules: the scheduler only starts on the first user gesture.
// ============================================================

let ctx: AudioContext | null = null
let master: GainNode | null = null
let sfxBus: GainNode | null = null
let musicBus: GainNode | null = null
let comp: DynamicsCompressorNode | null = null

let muted = false
/** "Sound effects" setting — game sfx + ui clicks; master mute sits on top. */
let sfxEnabled = true
/** Background music setting; master mute sits on top of this too. */
let musicEnabled = true

export function setMuted(m: boolean) {
  muted = m
  if (m) stopMusic()
  else tryStartMusic()
}

export function isMuted() {
  return muted
}

/**
 * Touch feedback for phones (Android/Chromium): short vibration pulses
 * for dice, captures, locks and wins. Follows the master mute switch;
 * silently ignored where the Vibration API is missing (iOS Safari).
 */
export function haptic(pattern: number | number[]) {
  if (typeof window === 'undefined' || muted) return
  try {
    navigator.vibrate?.(pattern)
  } catch {
    /* not supported */
  }
}

export function setSfxEnabled(b: boolean) {
  sfxEnabled = b
}

export function setMusicEnabled(b: boolean) {
  musicEnabled = b
  if (!b) stopMusic()
  else tryStartMusic()
}

function buildGraph(c: AudioContext) {
  master = c.createGain()
  master.gain.value = 0.9
  comp = c.createDynamicsCompressor()
  comp.threshold.value = -18
  comp.knee.value = 12
  comp.ratio.value = 6
  comp.attack.value = 0.004
  comp.release.value = 0.18
  sfxBus = c.createGain()
  sfxBus.gain.value = 1
  musicBus = c.createGain()
  musicBus.gain.value = 1
  sfxBus.connect(master)
  musicBus.connect(master)
  master.connect(comp)
  comp.connect(c.destination)
}

function getCtx(): AudioContext | null {
  if (typeof window === 'undefined') return null
  if (!ctx) {
    try {
      ctx = new (window.AudioContext || (window as unknown as { webkitAudioContext: typeof AudioContext }).webkitAudioContext)()
      buildGraph(ctx)
    } catch {
      return null
    }
  }
  if (ctx.state === 'suspended') void ctx.resume()
  return ctx
}

// ---------- voice helpers ----------

interface ToneOpts {
  freq: number
  /** seconds */
  dur: number
  type?: OscillatorType
  vol?: number
  /** seconds before the note starts */
  delay?: number
  /** glide target frequency */
  slideTo?: number
  /** attack time in seconds (default 8ms) */
  attack?: number
  /** lowpass cutoff in Hz */
  filter?: number
  /** -1 (left) .. 1 (right) */
  pan?: number
  /** destination bus, defaults to sfx */
  bus?: GainNode | null
}

function tone(o: ToneOpts) {
  const c = getCtx()
  if (!c || muted) return
  const isMusic = o.bus === musicBus
  if (!isMusic && !sfxEnabled) return
  const t0 = c.currentTime + (o.delay ?? 0)
  const osc = c.createOscillator()
  const gain = c.createGain()
  const vol = o.vol ?? 0.12
  const attack = o.attack ?? 0.008
  osc.type = o.type ?? 'sine'
  osc.frequency.setValueAtTime(o.freq, t0)
  if (o.slideTo) osc.frequency.exponentialRampToValueAtTime(Math.max(o.slideTo, 1), t0 + o.dur)
  gain.gain.setValueAtTime(0.0001, t0)
  gain.gain.linearRampToValueAtTime(vol, t0 + attack)
  gain.gain.exponentialRampToValueAtTime(0.0001, t0 + o.dur)
  let node: AudioNode = osc
  if (o.filter) {
    const f = c.createBiquadFilter()
    f.type = 'lowpass'
    f.frequency.value = o.filter
    node.connect(f)
    node = f
  }
  node.connect(gain)
  let tail: AudioNode = gain
  if (o.pan !== undefined && c.createStereoPanner) {
    const p = c.createStereoPanner()
    p.pan.value = o.pan
    gain.connect(p)
    tail = p
  }
  tail.connect(o.bus ?? sfxBus ?? c.destination)
  osc.start(t0)
  osc.stop(t0 + o.dur + 0.06)
}

interface NoiseOpts {
  /** seconds */
  dur: number
  vol?: number
  delay?: number
  /** bandpass center / highpass cutoff in Hz */
  freq?: number
  /** filter Q (bandpass resonance) */
  q?: number
  filter?: BiquadFilterType
  bus?: GainNode | null
}

function noise(o: NoiseOpts) {
  const c = getCtx()
  if (!c || muted) return
  if (o.bus !== musicBus && !sfxEnabled) return
  const t0 = c.currentTime + (o.delay ?? 0)
  const buffer = c.createBuffer(1, Math.ceil(c.sampleRate * o.dur), c.sampleRate)
  const data = buffer.getChannelData(0)
  for (let i = 0; i < data.length; i++) data[i] = (Math.random() * 2 - 1) * (1 - i / data.length)
  const src = c.createBufferSource()
  src.buffer = buffer
  const gain = c.createGain()
  const vol = o.vol ?? 0.08
  gain.gain.setValueAtTime(vol, t0)
  gain.gain.exponentialRampToValueAtTime(0.0001, t0 + o.dur)
  let node: AudioNode = src
  if (o.freq) {
    const f = c.createBiquadFilter()
    f.type = o.filter ?? 'bandpass'
    f.frequency.value = o.freq
    if (o.q) f.Q.value = o.q
    node.connect(f)
    node = f
  }
  node.connect(gain)
  gain.connect(o.bus ?? sfxBus ?? c.destination)
  src.start(t0)
}

// ---------- game SFX ----------

export const sfx = {
  /** cup rattle + landing thock */
  dice() {
    const stamps = [0, 0.07, 0.13, 0.18, 0.22, 0.25]
    stamps.forEach((d, i) => {
      noise({ dur: 0.045, vol: 0.06, delay: d, freq: 900 + i * 190 + Math.random() * 160, q: 2.5 })
    })
    tone({ freq: 175, dur: 0.07, type: 'triangle', vol: 0.1, delay: 0.3 })
    noise({ dur: 0.06, vol: 0.05, delay: 0.3, freq: 420, filter: 'lowpass' })
  },
  /** soft step pluck — pentatonic cycle so long walks sound musical */
  step() {
    const scale = [523.25, 587.33, 659.25, 783.99, 880]
    stepIdx = (stepIdx + 1) % scale.length
    tone({ freq: scale[stepIdx], dur: 0.06, type: 'triangle', vol: 0.036, filter: 2800 })
  },
  /** capture "KILL!": crack + glassy shatter + saw drop + sub boom + triumphant sting */
  capture() {
    // sharp double crack (impact instant)
    noise({ dur: 0.08, vol: 0.13, freq: 1400, q: 1.1 })
    noise({ dur: 0.05, vol: 0.09, delay: 0.006, freq: 3200, q: 2.2 })
    // glassy shatter — bright bandpass cluster scattering upward
    for (let i = 0; i < 5; i++) {
      noise({ dur: 0.05, vol: 0.045, delay: 0.02 + i * 0.028, freq: 4200 + i * 480 + Math.random() * 900, q: 5 })
    }
    // aggressive saw drop — the kill growl
    tone({ freq: 880, dur: 0.22, type: 'sawtooth', vol: 0.1, slideTo: 110, filter: 2400 })
    // deep sub boom (pitch-diving sine for real weight)
    tone({ freq: 120, dur: 0.3, type: 'sine', vol: 0.16, delay: 0.012, slideTo: 38 })
    // triumphant sting — quick fifth pop that answers the hit
    tone({ freq: 523.25, dur: 0.1, type: 'triangle', vol: 0.075, delay: 0.17 })
    tone({ freq: 783.99, dur: 0.18, type: 'triangle', vol: 0.08, delay: 0.23 })
    tone({ freq: 1046.5, dur: 0.22, type: 'sine', vol: 0.055, delay: 0.23 })
  },
  /** airy slide for the captured pawn flying back to its yard */
  whoosh() {
    tone({ freq: 520, dur: 0.28, type: 'sine', vol: 0.05, delay: 0.04, slideTo: 130 })
    noise({ dur: 0.2, vol: 0.04, delay: 0.04, freq: 2400, filter: 'highpass' })
  },
  /** six! — rising gliss into a bright fanfare arpeggio with shimmer */
  six() {
    // pre-fanfare gliss — the dice settling on a six
    tone({ freq: 523.25, dur: 0.07, type: 'sine', vol: 0.07 })
    tone({ freq: 659.25, dur: 0.07, type: 'sine', vol: 0.07, delay: 0.06 })
    // warm bass anchor under the fanfare for punch
    tone({ freq: 261.63, dur: 0.22, type: 'sine', vol: 0.075, delay: 0.13 })
    // rising fanfare arpeggio C6-G6-E6...
    tone({ freq: 783.99, dur: 0.1, type: 'triangle', vol: 0.095, delay: 0.13 })
    tone({ freq: 1046.5, dur: 0.1, type: 'triangle', vol: 0.09, delay: 0.21 })
    tone({ freq: 1318.5, dur: 0.16, type: 'triangle', vol: 0.085, delay: 0.29 })
    // octave sparkle on top + airy shimmer
    tone({ freq: 2093, dur: 0.3, type: 'sine', vol: 0.045, delay: 0.29 })
    noise({ dur: 0.35, vol: 0.03, delay: 0.29, freq: 7000, filter: 'highpass' })
  },
  /** pawn reaches the center: warm chime with a fifth harmony */
  finish() {
    tone({ freq: 523.25, dur: 0.1, type: 'triangle', vol: 0.09 })
    tone({ freq: 783.99, dur: 0.16, type: 'sine', vol: 0.1, delay: 0.09 })
    tone({ freq: 1174.66, dur: 0.2, type: 'sine', vol: 0.06, delay: 0.09 })
  },
  /** turn passes / no move: soft down-glide */
  pass() {
    tone({ freq: 300, dur: 0.12, type: 'sine', vol: 0.05, slideTo: 200 })
  },
  /** metallic clink when two pawns lock into a pair (block) */
  lock() {
    tone({ freq: 1046.5, dur: 0.06, type: 'square', vol: 0.05, filter: 5200 })
    tone({ freq: 1568, dur: 0.09, type: 'triangle', vol: 0.07, delay: 0.05 })
    tone({ freq: 523.25, dur: 0.14, type: 'sine', vol: 0.05, delay: 0.08 })
    noise({ dur: 0.03, vol: 0.035, delay: 0.01, freq: 5200, filter: 'highpass' })
  },
  /** pair broken apart — reverse clang */
  unlock() {
    tone({ freq: 1568, dur: 0.07, type: 'triangle', vol: 0.06, slideTo: 1046 })
    tone({ freq: 660, dur: 0.12, type: 'sine', vol: 0.05, delay: 0.06 })
  },
  /** "your move" nudge — two gentle rising notes */
  turn() {
    tone({ freq: 587.33, dur: 0.09, type: 'sine', vol: 0.065 })
    tone({ freq: 880, dur: 0.13, type: 'sine', vol: 0.065, delay: 0.1 })
  },
  /** three sixes — the turn is gone: sad slide down */
  forfeit() {
    tone({ freq: 330, dur: 0.16, type: 'sawtooth', vol: 0.05, slideTo: 294, filter: 1200 })
    tone({ freq: 294, dur: 0.16, type: 'sawtooth', vol: 0.05, delay: 0.17, slideTo: 262, filter: 1200 })
    tone({ freq: 165, dur: 0.3, type: 'sine', vol: 0.07, delay: 0.34, slideTo: 120 })
  },
  /** master-mode doubles — quick double zap */
  doubles() {
    tone({ freq: 440, dur: 0.08, type: 'square', vol: 0.05, slideTo: 880, filter: 3000 })
    tone({ freq: 880, dur: 0.1, type: 'square', vol: 0.045, delay: 0.09, slideTo: 1760, filter: 4000 })
  },
  emote() {
    tone({ freq: 880, dur: 0.07, type: 'triangle', vol: 0.07 })
    tone({ freq: 1174.66, dur: 0.07, type: 'triangle', vol: 0.07, delay: 0.06 })
  },
  /** victory fanfare — melody + sustained fifth underneath */
  win() {
    const notes = [523.25, 659.25, 783.99, 1046.5, 783.99, 1046.5]
    notes.forEach((n, i) => {
      const d = i * 0.12
      tone({ freq: n, dur: 0.16, type: 'triangle', vol: 0.1, delay: d })
      tone({ freq: n / 1.5, dur: 0.18, type: 'sine', vol: 0.055, delay: d })
    })
    tone({ freq: 1567.98, dur: 0.5, type: 'sine', vol: 0.07, delay: 0.72 })
  },
  lose() {
    tone({ freq: 392, dur: 0.2, type: 'sine', vol: 0.08 })
    tone({ freq: 311.13, dur: 0.25, type: 'sine', vol: 0.08, delay: 0.18 })
    tone({ freq: 233.08, dur: 0.38, type: 'sine', vol: 0.08, delay: 0.38, slideTo: 200 })
  },
  coin() {
    tone({ freq: 1318.5, dur: 0.06, type: 'square', vol: 0.05, filter: 5200 })
    tone({ freq: 1760, dur: 0.09, type: 'square', vol: 0.05, delay: 0.05, filter: 5200 })
  },
  /** soft UI tap for nav / buttons (kept very quiet) */
  click() {
    tone({ freq: 1400, dur: 0.03, type: 'triangle', vol: 0.04, filter: 6000 })
  },
}

let stepIdx = 0

// ---------- generative background music ----------

const CHORDS: number[][] = [
  [220.0, 261.63, 329.63, 392.0], // Am7
  [174.61, 220.0, 261.63, 329.63], // Fmaj7
  [130.81, 164.81, 196.0, 246.94], // Cmaj7
  [196.0, 246.94, 293.66, 329.63], // G6
]
const PENTA = [0, 3, 5, 7, 10] // minor pentatonic, semitones over chord root
const BAR = 3.4

let musicTimer: ReturnType<typeof setInterval> | null = null
let nextBarAt = 0
let barCount = 0

function scheduleBar(t: number, i: number) {
  const chord = CHORDS[i % CHORDS.length]
  const root = chord[0]
  // pad — soft slow-attack sines, slightly staggered
  chord.forEach((f, k) => {
    tone({ freq: f, dur: BAR - 0.3 + k * 0.12, type: 'sine', vol: 0.016, delay: t - (ctx?.currentTime ?? 0) + k * 0.06, attack: 0.9, bus: musicBus })
  })
  // bass — root an octave down
  tone({ freq: root / 2, dur: BAR - 0.5, type: 'sine', vol: 0.05, delay: t - (ctx?.currentTime ?? 0), attack: 0.05, bus: musicBus })
  // plucks — deterministic per-bar seed, so the loop breathes but never repeats exactly
  let seed = (i * 2654435761) >>> 0
  const rnd = () => {
    seed = (seed * 1664525 + 1013904223) >>> 0
    return seed / 4294967296
  }
  const n = 1 + Math.floor(rnd() * 3)
  for (let k = 0; k < n; k++) {
    const semi = PENTA[Math.floor(rnd() * PENTA.length)]
    const f = root * 2 * Math.pow(2, semi / 12) * (rnd() > 0.6 ? 2 : 1)
    tone({ freq: f, dur: 0.5, type: 'triangle', vol: 0.028, delay: t - (ctx?.currentTime ?? 0) + 0.4 + rnd() * (BAR - 1.1), filter: 3200, bus: musicBus })
  }
}

function schedulerTick() {
  const c = ctx
  if (!c || c.state !== 'running') return
  while (nextBarAt < c.currentTime + 1.2) {
    scheduleBar(nextBarAt, barCount)
    barCount += 1
    nextBarAt += BAR
  }
}

function startMusicScheduler() {
  const c = ctx
  if (!c || musicTimer || !musicEnabled || muted) return
  if (c.state !== 'running') return
  if (nextBarAt < c.currentTime) nextBarAt = c.currentTime + 0.15
  musicTimer = setInterval(schedulerTick, 300)
  schedulerTick()
}

function stopMusic() {
  if (musicTimer) {
    clearInterval(musicTimer)
    musicTimer = null
  }
}

function tryStartMusic() {
  const c = getCtx()
  if (!c || !musicEnabled || muted || musicTimer) return
  if (c.state === 'running') {
    startMusicScheduler()
  } else {
    void c.resume().then(() => startMusicScheduler()).catch(() => {
      /* blocked until first gesture — the pointerdown kick handles it */
    })
  }
}

/**
 * Browser autoplay policy: audio may only start after a user gesture.
 * Music therefore arms itself on the first pointerdown / keydown.
 */
let unlockBound = false
function bindUnlock() {
  if (typeof window === 'undefined' || unlockBound) return
  unlockBound = true
  const kick = () => {
    getCtx()
    tryStartMusic()
  }
  window.addEventListener('pointerdown', kick, { passive: true })
  window.addEventListener('keydown', kick, { passive: true })
  // duck out when the tab is hidden, come back when it is visible again
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) {
      stopMusic()
    } else {
      nextBarAt = 0
      tryStartMusic()
    }
  })
}
bindUnlock()
