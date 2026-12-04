// RM Ped Scale | Author: https://redmorrow.com/
// Built-in notifications (Notify = 'ui', or 'auto' on standalone)

export default function Toasts({ items }) {
  return (
    <div className="toasts" aria-live="polite">
      {items.map((t) => (
        <div key={t.id} className={`toast toast--${t.kind || 'info'}${t.leaving ? ' is-leaving' : ''}`}>
          <span className="toast__seal" aria-hidden="true" />
          <span className="toast__text">{t.text}</span>
        </div>
      ))}
    </div>
  );
}
