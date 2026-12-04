// RM Ped Scale | Author: https://redmorrow.com/
// NUI callbacks in game; dev listeners in a desktop browser

export const inGame = typeof window.GetParentResourceName === 'function';
const resource = inGame ? window.GetParentResourceName() : 'rm_pedscale';

const devListeners = new Set();
export function onDevPost(fn) {
  devListeners.add(fn);
  return () => devListeners.delete(fn);
}

export async function post(name, body = {}) {
  if (!inGame) {
    devListeners.forEach((fn) => fn(name, body));
    return { ok: true };
  }
  try {
    const res = await fetch(`https://${resource}/${name}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json; charset=UTF-8' },
      body: JSON.stringify(body),
    });
    return await res.json().catch(() => ({}));
  } catch {
    return {};
  }
}

// At most one call per animation frame (drags)
export function framed(name) {
  let pending = null;
  let scheduled = false;
  return (body) => {
    pending = body;
    if (scheduled) return;
    scheduled = true;
    requestAnimationFrame(() => {
      scheduled = false;
      post(name, pending);
    });
  };
}
