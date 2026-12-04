// RM Ped Scale | Author: https://redmorrow.com/
// Stand-in for the game in a desktop browser (npm run dev only)

import '../styles/dev.css';
import { inGame, onDevPost } from './nui.js';

const phrases = {
  ui: {
    title: "The Tailor's Measure", subtitle: 'Stature fitting', stature: 'Stature',
    multiplier: '×%s', natural: 'As born', taller: '%s%% taller', shorter: '%s%% shorter',
    metric: 'cm', imperial: 'ft · in', presets: 'Common fittings', fine: 'Fine adjust',
    save: 'Take the measure', saving: 'Writing it down…', revert: 'Revert', leave: 'Leave',
    fee: "Tailor's fee", free: 'No charge', feeOnSave: 'charged when a new stature is saved',
    staff: 'Staff fitting · wide range', range: 'Range %s – %s', hintTurn: 'Drag to turn',
    hintZoom: 'Scroll to step closer', hintLeave: 'Esc to leave', unchanged: 'This is already your stature.',
    presetHint: 'Try this fitting on. Fine-tune it with ◄ ► before you save.',
    saveHint: 'Writes this stature down for your character.',
    keyChoose: 'choose', keyAdjust: 'adjust', keySelect: 'select', keyLeave: 'leave',
  },
};

const presets = [
  ['slight', 'Slight', 0.92], ['modest', 'Modest', 0.96], ['natural', 'As born', 1.0],
  ['rangy', 'Rangy', 1.04], ['lanky', 'Lanky', 1.08], ['towering', 'Towering', 1.12],
].map(([key, label, scale]) => ({ key, label, scale }));

function send(action, data) {
  window.postMessage({ action, data }, '*');
}

export function startDevHarness() {
  if (inGame) return;
  document.documentElement.classList.add('dev-stage');

  const open = () =>
    send('open', {
      lo: 0.88, hi: 1.12, step: 0.005, saved: 1.0, value: 1.0, staff: false,
      fee: 5, cooldown: 0, baseCm: 180, unit: 'imperial', ruler: true, presets, phrases,
    });

  let scale = 1.0;
  const ruler = () => {
    const bottom = 0.86;
    const tall = 0.62 * scale;
    send('ruler', { visible: true, bx: 0.36, by: bottom, tx: 0.36, ty: bottom - tall });
  };

  onDevPost((name, body) => {
    console.log('[nui]', name, body);
    if (name === 'preview') { scale = body.value; ruler(); }
    if (name === 'commit') {
      setTimeout(() => {
        send('close');
        send('toast', { text: 'The tailor writes it down.', kind: 'success' });
        setTimeout(open, 1500);
      }, 600);
    }
    if (name === 'leave') { send('close'); setTimeout(open, 1200); }
  });

  setTimeout(() => { open(); ruler(); }, 200);
}
