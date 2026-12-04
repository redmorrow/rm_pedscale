// RM Ped Scale | Author: https://redmorrow.com/
import React from 'react';
import { createRoot } from 'react-dom/client';
import './styles/theme.css';
import App from './App.jsx';

createRoot(document.getElementById('rmps-root')).render(
  <React.StrictMode>
    <App />
  </React.StrictMode>,
);

// Browser preview only; removed from the production build
if (import.meta.env.DEV) {
  import('./lib/devHarness.js').then((m) => m.startDevHarness());
}
