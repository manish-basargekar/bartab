import { Easing, interpolate } from "remotion";

// Every beat of the film, in frames at 30 fps. Change a number here and everything that hangs off it moves.
export const FPS = 30;
export const FLY = 26; // frames a browser window takes to fly into the menu bar
export const T = {
  // Act 1: websites in a browser fly into the menu bar, front window first
  flyWiki: 50,
  flyChat: 66,
  flyMusic: 82,
  // Act 2: the close-up click, the same site as a panel (real ChatGPT, signed out)
  clickChat: 192,
  chatOpen: 195,
  key1: 238, // "h"
  key2: 246, // "hi"
  send: 262,
  // Act 3: YouTube Music
  clickMusic: 300, // chat closes, music opens
  musicOpen: 303,
  // Outro
  outro: 380,
  endCard: 398,
  total: 480,
};

// Where things sit on the 1920×1080 Mac screen (the "world").
export const BAR_H = 36;
export const ICON = { music: 1484, chat: 1526, wiki: 1568 };
// Bartab's own template sizes, so the panels are exactly what the app shows
export const MUSIC_PANEL = { w: 340, h: 540, top: 44 };
export const CHAT_PANEL = { w: 420, h: 640, top: 44 };

export const inOut = Easing.bezier(0.65, 0, 0.35, 1);
export const out = Easing.bezier(0.16, 1, 0.3, 1);
export const flyEase = Easing.bezier(0.5, 0, 0.2, 1);

/** Keyframes: interpolate with clamping and one easing per segment. */
export const kf = (f: number, frames: number[], values: number[], easing = inOut) =>
  interpolate(f, frames, values, { extrapolateLeft: "clamp", extrapolateRight: "clamp", easing });

/** 0 → 1 over `len` frames from `start`, eased out. */
export const rise = (f: number, start: number, len = 8) => kf(f, [start, start + len], [0, 1], out);

/** Popover-style presence: opens over 8 frames, closes faster (5) — exit quicker than enter. */
export const presence = (f: number, open: number, close = Infinity) =>
  f < close ? rise(f, open, 8) : 1 - rise(f, close, 5);

/** An icon landing in the menu bar when its window arrives: pops slightly past full size, then settles. */
export const landing = (f: number, flyStart: number) => {
  const end = flyStart + FLY;
  return kf(f, [end - 4, end + 3, end + 10], [0, 1.3, 1], out);
};
