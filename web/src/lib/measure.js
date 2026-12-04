// RM Ped Scale | Author: https://redmorrow.com/
// Stature maths (stature = SetPedScale multiplier, cm derived from baseCm)

export const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));

export function snap(v, step) {
  return Math.round(v / step) * step;
}

export function settle(v, d) {
  const s = clamp(snap(v, d.step), d.lo, d.hi);
  return Number(s.toFixed(4));
}

export const toCm = (scale, baseCm) => scale * baseCm;

export function splitImperial(cm) {
  const totalIn = Math.round(cm / 2.54);
  return { ft: Math.floor(totalIn / 12), inch: totalIn % 12 };
}

// Big readout parts: { value, unit } for metric, { ft, inch } for imperial
export function readout(cm, unit) {
  if (unit === 'metric') return { value: Math.round(cm), unit: 'cm' };
  return splitImperial(cm);
}

export function shortLabel(cm, unit) {
  if (unit === 'metric') return `${Math.round(cm)} cm`;
  const { ft, inch } = splitImperial(cm);
  return `${ft}′ ${inch}″`;
}

export function percentOff(scale) {
  return Math.round(Math.abs(scale - 1) * 1000) / 10;
}

// Lua-style "%s" placeholders, "%%" = literal percent
export function fill(text, ...args) {
  if (typeof text !== 'string') return '';
  let i = 0;
  return text.replace(/%%|%s/g, (m) => {
    if (m === '%%') return '%';
    return i < args.length ? String(args[i++]) : '';
  });
}

export function phrase(book, key, ...args) {
  const node = key.split('.').reduce((n, k) => (n && typeof n === 'object' ? n[k] : undefined), book);
  return fill(typeof node === 'string' ? node : key, ...args);
}
