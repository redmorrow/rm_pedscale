// RM Ped Scale | Author: https://redmorrow.com/
import { useCallback, useEffect, useRef, useState } from 'react';
import FittingPanel from './components/FittingPanel.jsx';
import RulerOverlay from './components/RulerOverlay.jsx';
import Toasts from './components/Toasts.jsx';
import { framed, post } from './lib/nui.js';
import { phrase, settle, toCm } from './lib/measure.js';
import { sfx } from './lib/sfx.js';

const sendPreview = framed('preview');
const sendTurn = framed('turn');

export default function App() {
  const [fit, setFit] = useState(null);       // grant from Lua while the fitting is open
  const [value, setValue] = useState(1);
  const [unit, setUnit] = useState('imperial');
  const [busy, setBusy] = useState(false);
  const [notice, setNotice] = useState('');
  const [ruler, setRuler] = useState(null);
  const [toasts, setToasts] = useState([]);
  const fitRef = useRef(null);
  fitRef.current = fit;

  // messages from Lua
  useEffect(() => {
    const onMessage = (event) => {
      const { action, data } = event.data || {};
      switch (action) {
        case 'open': {
          if (!fitRef.current) sfx('open');
          setFit(data);
          setValue(data.value);
          setUnit(data.unit === 'metric' ? 'metric' : 'imperial');
          setBusy(false);
          const t = (k, ...a) => phrase(data.phrases, k, ...a);
          setNotice(data.cooldown > 0 ? t('notify.cooldown', data.cooldown) : '');
          break;
        }
        case 'close':
          setFit(null);
          setRuler(null);
          setBusy(false);
          setNotice('');
          break;
        case 'ruler':
          setRuler(data);
          break;
        case 'refused':
          setBusy(false);
          setNotice(data && data.text ? data.text : '');
          break;
        case 'toast': {
          const id = Date.now() + Math.random();
          setToasts((list) => [...list.slice(-3), { id, ...data }]);
          setTimeout(() => setToasts((list) => list.map((x) => (x.id === id ? { ...x, leaving: true } : x))), 4200);
          setTimeout(() => setToasts((list) => list.filter((x) => x.id !== id)), 4700);
          break;
        }
        default:
      }
    };
    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, []);

  // actions
  const changeValue = useCallback((next) => {
    const f = fitRef.current;
    if (!f) return;
    const v = settle(next, f);
    setValue(v);
    setNotice('');
    sendPreview({ value: v });
  }, []);

  const changeUnit = (u) => {
    setUnit(u);
    post('unit', { unit: u });
  };

  const save = useCallback(() => {
    if (!fitRef.current || busy) return;
    setBusy(true);
    setNotice('');
    post('commit', { value });
  }, [busy, value]);

  const revert = () => changeValue(fitRef.current.saved);
  const leave = useCallback(() => post('leave'), []);


  // stage: drag to turn, wheel to step closer
  const turning = useRef(null);
  const stageDown = (e) => {
    turning.current = e.clientX;
    e.currentTarget.setPointerCapture(e.pointerId);
  };
  const stageMove = (e) => {
    if (turning.current === null) return;
    const dx = e.clientX - turning.current;
    turning.current = e.clientX;
    if (dx !== 0) sendTurn({ delta: dx * 0.45 });
  };
  const stageUp = () => { turning.current = null; };
  const stageWheel = (e) => post('zoom', { delta: e.deltaY > 0 ? 1 : -1 });

  return (
    <>
      <Toasts items={toasts} />
      {fit && (
        <div className="fitting">
          <div
            className="stage"
            onPointerDown={stageDown}
            onPointerMove={stageMove}
            onPointerUp={stageUp}
            onPointerCancel={stageUp}
            onWheel={stageWheel}
          />
          {fit.ruler && <RulerOverlay ruler={ruler} cm={toCm(value, fit.baseCm)} unit={unit} />}
          <FittingPanel
            fit={fit}
            value={value}
            unit={unit}
            busy={busy}
            notice={notice}
            onValue={changeValue}
            onUnit={changeUnit}
            onSave={save}
            onRevert={revert}
            onLeave={leave}
          />
        </div>
      )}
    </>
  );
}
