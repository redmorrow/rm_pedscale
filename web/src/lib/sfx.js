// RM Ped Scale | Author: https://redmorrow.com/
// Menu sounds; playback errors are ignored

import clickUrl from '../assets/sfx/click.mp3';
import toggleUrl from '../assets/sfx/toggle.mp3';
import openUrl from '../assets/sfx/turn-on.mp3';

function sound(url, volume) {
  const a = new Audio(url);
  a.volume = volume;
  a.preload = 'auto';
  return a;
}

const bank = {
  click: sound(clickUrl, 0.45),
  toggle: sound(toggleUrl, 0.45),
  open: sound(openUrl, 0.35),
};

// Rate limit so dragging doesn't buzz
const FLOOR_MS = 70;
const lastAt = {};

export function sfx(name) {
  const a = bank[name];
  if (!a) return;
  const now = performance.now();
  if (lastAt[name] && now - lastAt[name] < FLOOR_MS) return;
  lastAt[name] = now;
  try {
    a.currentTime = 0;
    const p = a.play();
    if (p && p.catch) p.catch(() => {});
  } catch {
  }
}
