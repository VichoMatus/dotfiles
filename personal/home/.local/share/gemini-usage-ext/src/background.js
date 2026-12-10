"use strict";
const HOST = "gemini_usage_bar";
const send = m => browser.runtime.sendNativeMessage(HOST, m).catch(e => console.error("gemini-usage:", e.message));
browser.runtime.onMessage.addListener(m => { send({ session: m.session, week: m.week }); });
browser.alarms.create("refresh", { periodInMinutes: 5 });
browser.alarms.onAlarm.addListener(async () => {
  const tabs = await browser.tabs.query({ url: ["https://gemini.google.com/usage*", "https://gemini.google.com/u/*/usage*"] });
  const t = tabs.find(t => !t.active);   // nunca recarga una pestaña visible ni abre una nueva
  if (t) browser.tabs.reload(t.id);
});
send({ ping: true });   // comprueba la conexión al iniciar
