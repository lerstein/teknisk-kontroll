// Minimal service worker: makes the app installable and shows a friendly page when offline.
// It only handles page loads on this site; API calls go straight to the network.
// Push: «new message» from the mail server (BMC, Hetzner) – a tap opens the app on Meldinger.
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(self.clients.claim()));
self.addEventListener('fetch', e => {
  if (e.request.mode !== 'navigate') return;
  e.respondWith(fetch(e.request).catch(() => new Response(
    '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">' +
    '<body style="background:#111316;color:#eceef1;font:17px system-ui;display:grid;place-items:center;min-height:90vh;text-align:center;padding:20px">' +
    '<div><h2>Ingen nettforbindelse</h2><p>Appen trenger nett. Prøv igjen når du har dekning.</p>' +
    '<p style="color:#98a1ac">No connection – please try again when you are online.</p></div>',
    { headers: { 'Content-Type': 'text/html; charset=utf-8' } })));
});
self.addEventListener('push', e => {
  let d = {};
  try { d = e.data ? e.data.json() : {}; } catch (x) { d = { tekst: e.data ? e.data.text() : '' }; }
  e.waitUntil(self.registration.showNotification(d.tittel || 'BMC Portal', {
    body: d.tekst || '', icon: 'icon-bmc-192.png', badge: 'icon-bmc-192.png', tag: 'melding', renotify: true,
    data: { url: self.registration.scope + '?post' } }));
});
self.addEventListener('notificationclick', e => {
  e.notification.close();
  e.waitUntil(self.clients.matchAll({ type: 'window', includeUncontrolled: true }).then(liste => {
    const c = liste.find(x => x.url.indexOf(self.registration.scope) === 0);
    if (c) { c.postMessage('post'); return c.focus(); }
    return self.clients.openWindow(e.notification.data.url);
  }));
});
