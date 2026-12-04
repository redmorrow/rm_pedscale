// RM Ped Scale | Author: https://redmorrow.com/
import { useLayoutEffect, useMemo, useRef, useState } from 'react';
import { clamp, settle } from '../lib/measure.js';

// Tape under a fixed needle: drag, scroll or use the arrows

const PX_PER_CM = 10;
const HEIGHT = 44;

function useWidth(ref, fallback) {
  const [w, setW] = useState(fallback);
  useLayoutEffect(() => {
    if (!ref.current) return undefined;
    const ro = new ResizeObserver(([entry]) => setW(Math.round(entry.contentRect.width)));
    ro.observe(ref.current);
    return () => ro.disconnect();
  }, [ref]);
  return w;
}

function buildTicks(loCm, hiCm, unit, pad) {
  const ticks = [];
  const at = (cm) => pad + (cm - loCm) * PX_PER_CM;
  if (unit === 'metric') {
    for (let c = Math.ceil(loCm); c <= Math.floor(hiCm); c += 1) {
      const major = c % 10 === 0;
      const mid = c % 5 === 0;
      ticks.push({ x: at(c), h: major ? 20 : mid ? 13 : 8, label: major ? String(c) : null, major });
    }
  } else {
    for (let i = Math.ceil(loCm / 2.54); i <= Math.floor(hiCm / 2.54); i += 1) {
      const foot = i % 12 === 0;
      const half = i % 6 === 0;
      const ft = Math.floor(i / 12);
      ticks.push({
        x: at(i * 2.54),
        h: foot ? 20 : half ? 14 : 8,
        label: foot ? `${ft}′` : half ? `${ft}′6″` : null,
        major: foot,
      });
    }
  }
  return ticks;
}

export default function TapeMeasure({ value, limits, baseCm, unit, onChange, disabled, label }) {
  const frame = useRef(null);
  const width = useWidth(frame, 300);
  const pad = width / 2;
  const loCm = limits.lo * baseCm;
  const hiCm = limits.hi * baseCm;
  const tapeWidth = Math.ceil((hiCm - loCm) * PX_PER_CM + width);
  const cm = value * baseCm;

  const ticks = useMemo(() => buildTicks(loCm, hiCm, unit, pad), [loCm, hiCm, unit, pad]);

  const drag = useRef(null);
  const [grabbing, setGrabbing] = useState(false);

  const emit = (nextCm) => {
    const next = settle(clamp(nextCm, loCm, hiCm) / baseCm, limits);
    if (next !== value) onChange(next);
  };

  const onPointerDown = (e) => {
    if (disabled) return;
    e.currentTarget.setPointerCapture(e.pointerId);
    drag.current = { x: e.clientX, cm };
    setGrabbing(true);
  };
  const onPointerMove = (e) => {
    if (!drag.current) return;
    emit(drag.current.cm - (e.clientX - drag.current.x) / PX_PER_CM);
  };
  const endDrag = () => {
    drag.current = null;
    setGrabbing(false);
  };

  const nudge = (steps) => {
    if (disabled) return;
    onChange(settle(value + steps * limits.step, limits));
  };

  const onWheel = (e) => {
    e.stopPropagation();
    nudge(e.deltaY > 0 ? -1 : 1);
  };

  return (
    <div className={`tape${disabled ? ' is-disabled' : ''}`}>
      <button
        type="button"
        className="tape__arrow"
        onClick={(e) => nudge(e.shiftKey ? -4 : -1)}
        disabled={disabled || value <= limits.lo}
        aria-label="-"
        tabIndex={-1}
      >
        ◄
      </button>

      <div
        ref={frame}
        className={`tape__window${grabbing ? ' is-grabbing' : ''}`}
        role="slider"
        aria-label={label}
        aria-valuemin={limits.lo}
        aria-valuemax={limits.hi}
        aria-valuenow={value}
        onPointerDown={onPointerDown}
        onPointerMove={onPointerMove}
        onPointerUp={endDrag}
        onPointerCancel={endDrag}
        onWheel={onWheel}
      >
        <svg
          className="tape__strip"
          width={tapeWidth}
          height={HEIGHT}
          style={{ transform: `translateX(${-(cm - loCm) * PX_PER_CM}px)` }}
          aria-hidden="true"
        >
          {ticks.map((t) => (
            <g key={t.x}>
              <line x1={t.x} x2={t.x} y1="2" y2={2 + t.h} className={t.major ? 'tape__tick is-major' : 'tape__tick'} />
              {t.label && (
                <text x={t.x} y={HEIGHT - 5} className={t.major ? 'tape__num is-major' : 'tape__num'}>{t.label}</text>
              )}
            </g>
          ))}
        </svg>
        <div className="tape__needle" aria-hidden="true" />
      </div>

      <button
        type="button"
        className="tape__arrow"
        onClick={(e) => nudge(e.shiftKey ? 4 : 1)}
        disabled={disabled || value >= limits.hi}
        aria-label="+"
        tabIndex={-1}
      >
        ►
      </button>
    </div>
  );
}
