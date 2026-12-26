import p from 'puppeteer-core';import fs from 'fs';import http from 'http';
const D=process.env.ART||process.cwd();
const srv=http.createServer((q,r)=>{const f=D+decodeURIComponent(q.url.split('?')[0]);if(!f.startsWith(D)||!fs.existsSync(f)){r.writeHead(404);return r.end()}r.writeHead(200,{'content-type':f.endsWith('.js')?'text/javascript':'text/html'});r.end(fs.readFileSync(f))}).listen(8791+Number((process.env.PART||'0').split('/')[0]),'127.0.0.1');
const b=await p.launch({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:'new',args:['--use-angle=metal','--enable-gpu','--ignore-gpu-blocklist'],protocolTimeout:300000});
const g=await b.newPage();g.on('console',m=>console.log('LOG',m.text().slice(0,300)));g.on('pageerror',e=>console.log('ERR',e.message));
await g.goto(`http://127.0.0.1:${8791+Number((process.env.PART||'0').split('/')[0])}/render.html`);await g.waitForFunction('window.ready',{timeout:20000});
const save=(n,u)=>fs.writeFileSync(`${D}/raw/${n}.png`,Buffer.from(u.split(',')[1],'base64'));
const[kind,...names]=process.argv.slice(2);const src=JSON.parse(fs.readFileSync(`${D}/${kind}s.json`));const opts=fs.existsSync(`${D}/opts.json`)?JSON.parse(fs.readFileSync(`${D}/opts.json`)):{};
const[pi,pn]=(process.env.PART||'0/1').split('/').map(Number);for(const n of (names.length?names:Object.keys(src)).filter((_,i)=>i%pn===pi)){const t=Date.now(),o={...((kind==='icon'||kind==='atk')?{yaw:-16,pitch:12,W:320,N:50,key:3.3,sky:2.7}:{}),...((kind==='icon'||kind==='atk')?{}:{W:480,N:100}),...(kind==='egg'?{yaw:0,pitch:10}:{}),...(kind==='crop'?{yaw:-25,pitch:18}:{}),...(opts[n.split('.')[0]]||{})};
 save(n,await g.evaluate((k,d,o)=>go(k,d,o),kind,src[n],o));if(!(kind==='icon'||kind==='atk'))save(n+'_n',await g.evaluate((k,d,o)=>go(k,d,{...o,neon:true,N:8}),kind,src[n],o));if(process.env.V)console.log(n,Date.now()-t)}
await b.close();srv.close();
