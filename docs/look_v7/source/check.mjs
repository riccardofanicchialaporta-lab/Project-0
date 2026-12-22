import p from 'puppeteer-core';const S='SCRATCHPAD';
const b=await p.launch({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:'new',args:['--hide-scrollbars','--autoplay-policy=no-user-gesture-required'],defaultViewport:{width:1440,height:900}});setTimeout(()=>{console.log('watchdog: stopped');b.process().kill('SIGKILL');process.exit(1)},50000);const g=await b.newPage();let err=0;
g.on('pageerror',e=>{err++;console.log('ERR',e.message,(e.stack||'').split('\n')[1])});await g.goto('file://'+S+'/v7/shop_v7.html');const w=t=>new Promise(r=>setTimeout(r,t));await w(500);
const at=(x,y)=>g.evaluate((x,y)=>[OX+x*K,OY+y*K],x,y);const mv=async(x,y)=>g.mouse.move(...await at(x,y));const ck=async()=>{await g.mouse.down();await g.mouse.up()};
const fps=t=>g.evaluate(t=>new Promise(r=>{let n=0,a=performance.now();const f=()=>{n++;performance.now()-a<t?requestAnimationFrame(f):r(Math.round(n*1000/(performance.now()-a)))};f()}),t);
const st=()=>g.evaluate(()=>({coins:G.purse.t,found:G.found,hb:G.HB?[G.HB.done,G.HB.R.name]:0,ov:document.querySelector('#H').style.display,ac:SND.ac&&SND.ac.state}));
const m=process.argv[2];
await mv(960,620);await ck();await w(1700);console.log('opened',JSON.stringify(await st()),'fps idle',await fps(800));
if(m=='3'){await g.evaluate(()=>{G.cards[2].buy()});for(let i=0;i<7;i++)console.log('hatch fps',await fps(600));}
if(m=='1'){for(let r=0;r<4;r++)for(const x of [1420,1100,780,460,780,1100])await mv(x,500),await w(25);await mv(460,500);await w(2800);console.log('on Meadow',await g.evaluate(()=>G.cards.map(c=>c.tl.time().toFixed(1)+'/'+(+getComputedStyle(c.q('.dk')).opacity).toFixed(2)).join(' ')),'fps',await fps(700));
await mv(1420,500);await w(300);await mv(1750,1040);await w(700);console.log('left',await g.evaluate(()=>G.cards.map(c=>c.tl.time().toFixed(1)).join(' ')));
await mv(1100,808);await w(300);await ck();await ck();await ck();await w(300);console.log('3 fast clicks: one egg only',JSON.stringify(await st()),'fps hatch',await fps(1500));
for(let i=0;i<120&&!(await g.evaluate(()=>G.HB.done));i++)await w(100);const a=await st();await mv(790,970);await ck();await w(200);console.log('again',a.coins,'->',(await st()).coins);await mv(960,300);await ck();const t0=Date.now();for(let i=0;i<120&&!(await g.evaluate(()=>G.HB.done));i++)await w(50);console.log('skip finishes in ms',Date.now()-t0);
await mv(1140,970);await ck();await mv(790,970);await ck();await ck();await w(1400);console.log('kept',JSON.stringify(await st()),'badge',await g.evaluate(()=>document.querySelector('#tP b').textContent))}
if(m=='2'){// poor: no money, no egg
await g.evaluate(()=>{G.purse.t=4000;G.cards[3].buy()});await w(400);console.log('too poor',JSON.stringify(await st()));await g.evaluate(()=>{G.purse.t=5e6});
// real chances over many eggs
console.log(await g.evaluate(()=>{const n=40000,c={},v={};for(let i=0;i<n;i++){const r=draw(2,2.1);c[r.name]=(c[r.name]||0)+100/n;const k=(r.v?r.v[0]:'Normal');v[k]=(v[k]||0)+100/n}return JSON.stringify([c,v],(k,x)=>typeof x=='number'?+x.toFixed(2):x)}));
let tot=0;for(let i=0;i<14;i++){await g.evaluate(i=>{G.HB?document.querySelector('#H .again').click():G.cards[i<5?2:i%4].buy()},i);await w(30);await g.evaluate(()=>{G.HB.tl.progress(1)});for(let j=0;j<40&&!(await g.evaluate(()=>G.HB&&G.HB.done));j++)await w(25);if(i>4||i%2){await g.evaluate(()=>{G.keep();document.querySelector('#H .again').click()});for(let j=0;j<60&&await g.evaluate(()=>!!G.HB);j++)await w(50)}tot++;process.stdout.write(i+' ')}
console.log(tot,'eggs',JSON.stringify(await st()),'own',await g.evaluate(()=>JSON.stringify(G.own)));
for(let i=0;i<9;i++)await g.evaluate(i=>G.show('EPS'[i%3]),i);await w(900);console.log('pages shown',await g.evaluate(()=>['E','P','S'].map(k=>document.querySelector('#'+k).style.display||'on').join()));
for(let i=0;i<5;i++){const n=await g.evaluate(i=>{const b=document.querySelectorAll('.bb')[i].getBoundingClientRect();return[b.left+b.width/2,b.top+b.height/2]},i);await g.mouse.move(...n);await w(60);await ck();await w(80)}
await g.evaluate(()=>G.show('P'));await w(900);for(let i=0;i<9;i++){await g.evaluate(i=>{document.querySelectorAll('.pp')[i].click();document.querySelector('#bring').click()},i);await w(120)}
await g.evaluate(()=>document.querySelector('#mute').click());console.log('sound on',await g.evaluate(()=>SND.on));await g.evaluate(()=>document.querySelector('#close').click());await w(700);await mv(960,620);await ck();await w(1500);console.log('reopened',await g.evaluate(()=>document.querySelector('#win').style.display||'on'),'left over',await g.evaluate(()=>document.querySelectorAll('.ring,.fc').length))}
console.log('errors',err);b.process().kill('SIGKILL');process.exit(0);
