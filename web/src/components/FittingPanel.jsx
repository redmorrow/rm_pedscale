// RM Ped Scale | Author: https://redmorrow.com/
import { useEffect, useMemo, useRef, useState } from 'react';
import TapeMeasure from './TapeMeasure.jsx';
import { clamp, percentOff, phrase, readout, settle, shortLabel, toCm } from '../lib/measure.js';
import { sfx } from '../lib/sfx.js';

// Keys: up/down move, left/right adjust (shift = x4), enter select, backspace revert, esc leave

function Figure({ cm, unit }) {
  const r = readout(cm, unit);
  if (unit === 'metric') {
    return (
      <div className="stature__figure">
        <span className="stature__num">{r.value}</span>
        <span className="stature__unit">cm</span>
      </div>
    );
  }
  return (
    <div className="stature__figure">
      <span className="stature__num">{r.ft}</span>
      <span className="stature__unit">ft</span>
      <span className="stature__num">{r.inch}</span>
      <span className="stature__unit">in</span>
    </div>
  );
}

const BackIcon = () => (
  <svg viewBox="0 0 24 24" aria-hidden="true">
    <path d="M9 7 L4 12 L9 17" />
    <path d="M4 12 H15 a5 5 0 0 1 5 5 V19" />
  </svg>
);

const CloseIcon = () => (
  <svg viewBox="0 0 24 24" aria-hidden="true">
    <path d="M5 5 L19 19" />
    <path d="M19 5 L5 19" />
  </svg>
);

export default function FittingPanel({ fit, value, unit, busy, notice, onValue, onUnit, onSave, onRevert, onLeave }) {
  const t = (key, ...args) => phrase(fit.phrases, key, ...args);

  // presets already clamped and snapped into this player's range
  const presets = useMemo(
    () => fit.presets.map((p) => ({ ...p, scale: settle(clamp(p.scale, fit.lo, fit.hi), fit) })),
    [fit],
  );
  const saveRow = presets.length;
  const rowCount = presets.length + 1;

  // highlighted row (ref copy so fast key presses see the latest value)
  const [cursor, setCursorState] = useState(saveRow);
  const cursorRef = useRef(saveRow);
  const setCursor = (row) => {
    cursorRef.current = row;
    setCursorState(row);
  };
  useEffect(() => setCursor(saveRow), [fit, saveRow]);

  const changed = Math.abs(value - fit.saved) > 0.0005;
  const fee = fit.fee > 0 ? `$${fit.fee.toFixed(2)}` : null;

  const driftOf = (s) => {
    const off = percentOff(s);
    if (off <= 0) return t('ui.natural');
    return s > 1 ? t('ui.taller', off) : t('ui.shorter', off);
  };

  // actions
  const change = (next) => {
    if (busy) return;
    const v = settle(next, fit);
    if (v === value) return;
    sfx('toggle');
    onValue(v);
  };

  const activate = (row) => {
    if (row < presets.length) {
      const s = presets[row].scale;
      if (s !== value && !busy) {
        sfx('toggle');
        onValue(s);
      } else {
        sfx('click');
      }
      return;
    }
    if (busy) return;
    sfx('click');
    onSave();
  };

  const revert = () => {
    if (busy || !changed) return;
    sfx('click');
    onRevert();
  };

  const leave = () => {
    sfx('click');
    onLeave();
  };

  const move = (delta) => {
    sfx('click');
    setCursor((cursorRef.current + delta + rowCount) % rowCount);
  };

  // one window listener, always calling the latest closure
  const keyHandler = useRef(null);
  keyHandler.current = (e) => {
    const big = e.shiftKey ? 4 : 1;
    switch (e.key) {
      case 'ArrowUp': move(-1); break;
      case 'ArrowDown': move(1); break;
      case 'ArrowLeft': change(value - big * fit.step); break;
      case 'ArrowRight': change(value + big * fit.step); break;
      case 'Enter':
        if (!e.repeat) activate(cursorRef.current);
        break;
      case 'Backspace': revert(); break;
      case 'Escape': leave(); break;
      default: return;
    }
    e.preventDefault();
  };
  useEffect(() => {
    const onKey = (e) => keyHandler.current(e);
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, []);

  // keep the highlighted fitting in view when the list scrolls on short screens
  const list = useRef(null);
  useEffect(() => {
    const row = list.current && list.current.querySelector('.selected');
    if (row && row.scrollIntoView) row.scrollIntoView({ block: 'nearest' });
  }, [cursor]);

  // description under the list
  let description;
  if (notice) {
    description = <span className="description__notice">{notice}</span>;
  } else if (cursor < presets.length) {
    const p = presets[cursor];
    description = (
      <>
        <span className="description__title">
          {p.label} · {shortLabel(p.scale * fit.baseCm, unit)} · {driftOf(p.scale)}
        </span>
        {t('ui.presetHint')}
      </>
    );
  } else {
    description = (
      <>
        {t('ui.saveHint')}
        {fee && (
          <>
            {' '}{t('ui.fee')}: <span className="description__lead">{fee}</span>, {t('ui.feeOnSave')}.
          </>
        )}
      </>
    );
  }

  return (
    <aside className="menu" onWheel={(e) => e.stopPropagation()}>
      <div className="panel-bg" aria-hidden="true" />

      <div className="menu-head">
        <div className="title">{t('ui.title')}</div>
        <div className="head-buttons">
          <button type="button" className="icon-btn" title={t('ui.revert')} aria-label={t('ui.revert')} disabled={busy || !changed} onClick={revert}>
            <BackIcon />
          </button>
          <button type="button" className="icon-btn" title={t('ui.leave')} aria-label={t('ui.leave')} onClick={leave}>
            <CloseIcon />
          </button>
        </div>
      </div>

      <div className="tabs" role="tablist">
        {['imperial', 'metric'].map((u) => (
          <button
            key={u}
            type="button"
            role="tab"
            aria-selected={unit === u}
            className={`tab${unit === u ? ' active' : ''}`}
            onClick={() => {
              if (unit === u) return;
              sfx('click');
              onUnit(u);
            }}
          >
            {t(`ui.${u}`)}
          </button>
        ))}
      </div>

      <div className="subtitle">
        <span className={fit.staff ? 'subtitle__staff' : undefined}>{fit.staff ? t('ui.staff') : t('ui.subtitle')}</span>
        <span>{t('ui.range', shortLabel(fit.lo * fit.baseCm, unit), shortLabel(fit.hi * fit.baseCm, unit))}</span>
      </div>

      <section className="stature" aria-live="polite">
        <Figure cm={toCm(value, fit.baseCm)} unit={unit} />
        <div className="stature__meta">
          <span className="stature__mult">{t('ui.multiplier', value.toFixed(3))}</span>
          <span className={`stature__drift${changed ? ' is-changed' : ''}`}>{driftOf(value)}</span>
        </div>
      </section>

      <TapeMeasure
        value={value}
        limits={fit}
        baseCm={fit.baseCm}
        unit={unit}
        disabled={busy}
        label={t('ui.fine')}
        onChange={change}
      />

      <ul className="items" ref={list}>
        <li className="item heading"><span className="label">{t('ui.presets')}</span></li>
        {presets.map((p, i) => {
          const classes = ['item'];
          if (i === cursor) classes.push('selected');
          if (Math.abs(p.scale - value) < 0.0005) classes.push('current');
          return (
            <li
              key={p.key}
              className={classes.join(' ')}
              onMouseEnter={() => setCursor(i)}
              onClick={() => activate(i)}
            >
              <span className="label">{p.label}</span>
              <span className="value">{shortLabel(p.scale * fit.baseCm, unit)}</span>
            </li>
          );
        })}
      </ul>

      <div className={`description${notice ? ' is-notice' : ''}`} role={notice ? 'alert' : undefined}>
        {description}
      </div>

      <button
        type="button"
        className={`commit${cursor === saveRow ? ' selected' : ''}`}
        disabled={busy}
        onMouseEnter={() => setCursor(saveRow)}
        onClick={() => activate(saveRow)}
      >
        <span className="label">{busy ? t('ui.saving') : t('ui.save')}</span>
        <span className="value">{fee || t('ui.free')}</span>
      </button>

      <div className="menu-foot">
        <span><em>▲▼</em>{t('ui.keyChoose')}</span>
        <span><em>◄►</em>{t('ui.keyAdjust')}</span>
        <span><em>enter</em>{t('ui.keySelect')}</span>
        <span><em>esc</em>{t('ui.keyLeave')}</span>
        <span className="menu-foot__stage">{t('ui.hintTurn')} · {t('ui.hintZoom')}</span>
      </div>
    </aside>
  );
}
