import p from 'puppeteer-core';import fs from 'fs';
const [,,mode,...a]=process.argv,S='/private/tmp/claude-501/s/919302710468/scratchpad';
const b=await p.launch({executablePath:'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:'new',args:['--allow-file-access-from-files','--hide-scrollbars'],defaultViewport:{width:1920,height:1080}});
const g=await b.newPage();g.on('pageerror',e=>console.log('ERR',e.message));g.on('requestfailed',r=>console.log('MISS',r.url()));
await g.goto(`file://${S}/ui.html?t=0`);await g.waitForFunction('window.READY',{timeout:15000});
if(mode==='stills'){for(const t of a){await g.evaluate(t=>seek(t),+t);await g.screenshot({path:`${S}/f/u_${t}.jpg`,type:'jpeg',quality:85})}console.log('END',await g.evaluate('END'))}
else{const [k,n,fps,dir]=[+a[0],+a[1],+a[2],a[3]],end=await g.evaluate('END'),N=Math.floor(end*fps);fs.mkdirSync(dir,{recursive:true});for(let i=k;i<N;i+=n){await g.evaluate(t=>seek(t),i/fps);await g.screenshot({path:`${dir}/${String(i).padStart(5,'0')}.jpg`,type:'jpeg',quality:90})}}
await b.close();
