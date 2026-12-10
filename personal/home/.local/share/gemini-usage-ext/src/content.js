"use strict";
// Devuelve el porcentaje de un bloque, o null si no hay exactamente un valor claro.
function pct(name) {
  const el = document.querySelector(`[data-test-id="${name}"], .${name}`);
  if (!el) return null;
  const found = new Set([...el.textContent.matchAll(/(\d{1,3})(?:[.,]\d+)?\s*%/g)].map(m => Number(m[1])));
  if (found.size !== 1) return null;
  const v = [...found][0];
  return v <= 100 ? v : null;
}
let sent = "";
function check() {
  const session = pct("gxu-currently"), week = pct("gxu-weekly");
  if (session === null || week === null) return;
  const key = `${session}/${week}`;
  if (key === sent) return;
  sent = key;
  browser.runtime.sendMessage({ session, week }).catch(() => { sent = ""; });
}
// Cada carga envía al menos una vez; después, solo si los valores cambian.
setInterval(check, 2000);
