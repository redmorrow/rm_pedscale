// RM Ped Scale | Author: https://redmorrow.com/
import { shortLabel } from '../lib/measure.js';

// Ruler between the two screen points projected by client/fitting.lua

export default function RulerOverlay({ ruler, cm, unit }) {
  if (!ruler || !ruler.visible) return null;

  const vw = window.innerWidth;
  const vh = window.innerHeight;
  const bx = ruler.bx * vw;
  const by = ruler.by * vh;
  const tx = ruler.tx * vw;
  const ty = ruler.ty * vh;
  const length = Math.hypot(tx - bx, ty - by);
  if (!Number.isFinite(length) || length < 24) return null;

  // tick spacing in real units, then placed proportionally along the rule
  const metric = unit === 'metric';
  const unitCm = metric ? 10 : 2.54 * 6; // 10 cm, or half a foot
  const count = Math.floor(cm / unitCm);
  const ticks = [];
  for (let i = 0; i <= count; i += 1) {
    const f = (i * unitCm) / cm;
    const major = metric ? i % 5 === 0 : i % 2 === 0;
    let text = null;
    if (major && i > 0) text = metric ? `${(i * 10) / 100} m` : `${i / 2}′`;
    ticks.push({ x: bx + (tx - bx) * f, y: by + (ty - by) * f, major, text });
  }

  return (
    <svg className="ruler" width={vw} height={vh} aria-hidden="true">
      <defs>
        <linearGradient id="rmps-spine" x1="0" x2="1" y1="0" y2="0">
          <stop offset="0" stopColor="#8d8a84" />
          <stop offset="0.5" stopColor="#f1ede6" />
          <stop offset="1" stopColor="#8d8a84" />
        </linearGradient>
      </defs>

      <line x1={bx} y1={by} x2={tx} y2={ty} className="ruler__shadow" />
      <line x1={bx} y1={by} x2={tx} y2={ty} className="ruler__spine" />

      {ticks.map((t) => (
        <g key={`${t.x.toFixed(1)}-${t.y.toFixed(1)}`}>
          <line x1={t.x - (t.major ? 14 : 8)} y1={t.y} x2={t.x} y2={t.y} className="ruler__tick" />
          {t.text && <text x={t.x + 10} y={t.y + 4} className="ruler__num">{t.text}</text>}
        </g>
      ))}

      <line x1={bx - 22} y1={by} x2={bx + 22} y2={by} className="ruler__foot" />
      <line x1={tx - 90} y1={ty} x2={tx + 6} y2={ty} className="ruler__crown" />
      <g transform={`translate(${tx + 14}, ${ty - 15})`}>
        <rect width="92" height="30" rx="3" className="ruler__tag" />
        <text x="46" y="20" className="ruler__tagtext">{shortLabel(cm, unit)}</text>
      </g>
    </svg>
  );
}
