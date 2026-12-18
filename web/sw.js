const VERSION='moi-zadachi-ddafb79f8def';
const CORE=['./','./index.html','./icon-192.png','./icon-512.png','./apple-touch-icon.png','./manifest.webmanifest'];
self.addEventListener('install',e=>e.waitUntil((async()=>{
  const cache=await caches.open(VERSION);
  await cache.addAll(CORE);
  await self.skipWaiting();
})()));
self.addEventListener('activate',e=>e.waitUntil((async()=>{
  const names=await caches.keys();
  await Promise.all(names.filter(n=>n.startsWith('moi-zadachi-')&&n!==VERSION).map(n=>caches.delete(n)));
  await self.clients.claim();
})()));
self.addEventListener('fetch',event=>{
  const req=event.request;
  if(req.method!=='GET'||new URL(req.url).origin!==self.location.origin||req.headers.has('range'))return;
  const path=new URL(req.url).pathname;
  if(!CORE.some(p=>new URL(p,self.location.href).pathname===path))return;
  event.respondWith((async()=>{
    const cache=await caches.open(VERSION);
    const hit=await cache.match(req,{ignoreSearch:true});
    if(req.mode==='navigate'){
      try{
        const live=await fetch(req,{cache:'no-cache'});
        if(live.ok){await cache.put('./',live.clone());return live;}
      }catch{}
    }
    return hit||fetch(req);
  })());
});