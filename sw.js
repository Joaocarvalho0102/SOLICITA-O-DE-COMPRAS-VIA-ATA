/* Não armazena autenticação, catálogos privados ou pedidos. */
const CACHE='ata-frc-offline-v040';
self.addEventListener('install',event=>event.waitUntil(caches.open(CACHE).then(c=>c.add('./offline.html')).then(()=>self.skipWaiting())));
self.addEventListener('activate',event=>event.waitUntil(caches.keys().then(keys=>Promise.all(keys.filter(k=>k.startsWith('ata-frc-offline-')&&k!==CACHE).map(k=>caches.delete(k)))).then(()=>self.clients.claim())));
self.addEventListener('fetch',event=>{const r=event.request;if(r.method!=='GET'||r.mode!=='navigate'||!r.url.startsWith(self.registration.scope))return;event.respondWith(fetch(r).catch(async()=>await caches.match('./offline.html')||new Response('Sem conexão. Reconecte-se para continuar.',{status:503,headers:{'Content-Type':'text/plain;charset=utf-8'}})))});
