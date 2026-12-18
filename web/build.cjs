// Build with Node.js 20+ and no external packages.
const fs=require('node:fs');
const path=require('node:path');
const {createHash}=require('node:crypto');
const read=n=>fs.readFileSync(path.join(__dirname,'src',n),'utf8').replace(/\r\n?/g,'\n').trim();
const data=(n,type)=>'data:'+type+';base64,'+fs.readFileSync(path.join(__dirname,'src',n)).toString('base64');
const put=(n,s)=>fs.writeFileSync(path.join(__dirname,n),s);
const icon=data('icon-80.png','image/png');
const js=read('model.js')+'\n'+read('icons.js')+'\n'+read('app.js').replace('  /*SHEETS*/',()=>read('sheets.js'));
const parts={
  CSS:read('styles.css'), JS:js, ART:read('art.svg'), ICON:icon, MOVIE:'', DEMO:'',
  QR:read('qr.html'),FONT:data('golostext.woff2','font/woff2'),
  META:'<link rel="icon" href="'+icon+'"><link rel="manifest" href="./manifest.webmanifest"><link rel="apple-touch-icon" href="./apple-touch-icon.png">',
  REGISTER:"<script>if('serviceWorker' in navigator && /^https?:$/.test(location.protocol)) addEventListener('load',()=>navigator.serviceWorker.register('./sw.js').catch(()=>{}));</script>"
};
let html=read('index.template.html');
for(const [key,value] of Object.entries(parts))html=html.split('{{'+key+'}}').join(value);
if(html.includes('{{'))throw new Error('Заменены не все элементы шаблона.');
put('index.html',html);
const sw=read('sw.js');
const hash=createHash('sha256').update(html+sw).digest('hex').slice(0,12);
put('sw.js',sw.replace('{{BUILD}}',hash));
console.log('Готовы index.html и sw.js');

