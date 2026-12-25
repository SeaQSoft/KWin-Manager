const fs=require('fs');const src=fs.readFileSync(process.argv[2],'utf8');
let t=10000;Date.now=()=>t;let nextId=1;const anims=[];const sig=()=>{const f=[];return{connect:x=>f.push(x),emit:(...a)=>f.forEach(x=>x(...a))}};
const cfg={};const effect={readConfig:(k,d)=>(k in cfg?cfg[k]:d),configChanged:sig(),animationEnded:sig()};
const K6=true;let kdeMax=true;const effects={isEffectLoaded:n=>n==='maximize'&&kdeMax,windowAdded:sig(),stackingOrder:[]};
const g={effect,effects,print:m=>console.log('  [print] '+m),animationTime:ms=>ms,Effect:{Translation:1,Size:2,CrossFadePrevious:3,WindowForceBlurRole:9},QEasingCurve:{Linear:0,InOutQuad:3,OutCubic:7,OutQuart:11,OutExpo:19,OutBack:35},console:{warn:m=>{}},
 animate:s=>{const ids=s.animations.map(()=>nextId++);anims.push({ids,s,cancelled:false});return ids},cancel:ids=>anims.forEach(a=>{if(a.ids.some(i=>ids.includes(i)))a.cancelled=true})};
new Function(...Object.keys(g),src)(...Object.values(g));
let ok=0,n=0;const check=(name,c)=>{n++;if(c)ok++;console.log((c?'PASS ':'FAIL ')+name)};
const W=()=>({windowFinishUserMovedResized:sig(),windowFrameGeometryChanged:sig(),windowMaximizedStateChanged:sig(),windowStartUserMovedResized:sig(),normalWindow:true,managed:true,visible:true,onCurrentDesktop:true,windowClass:'konsole org.kde.konsole',data:{},setData(r,v){this.data[r]=v},deleted:false,move:false,resize:false,minimized:false,fullScreen:false,geometry:{x:0,y:0,width:800,height:600}});
const jump=(w,r)=>{const old={...w.geometry};w.geometry=r;(K6?w:effects).windowFrameGeometryChanged.emit(w,old)};
const live=()=>anims.filter(a=>!a.cancelled).length;
let w=W();effects.windowAdded.emit(w);t+=1000;
jump(w,{x:960,y:0,width:960,height:1040});check('snap jump animates with fade',anims.length===2&&!!w.kmGlide.run);
t+=100;const before=anims.length;jump(w,{x:0,y:0,width:960,height:1040});
const last=anims[anims.length-2];check('new target mid-way: old cancelled, new starts from visible spot',anims[0].cancelled&&anims.length===before+2&&last.s.animations[0].from.value1>0);
t+=1000;jump(w,{x:0,y:520,width:960,height:520});t+=10;jump(w,{x:0,y:520,width:958,height:518});check('bug 1: app corrects size 10 ms after the snap: still glides',!!w.kmGlide.run);
t+=10;jump(w,{x:0,y:520,width:956,height:516});check('third quick change in a row is a stream: left alone',!w.kmGlide.run);
t+=1000;w.move=true;jump(w,{x:300,y:0,width:960,height:1040});check('drag by hand: not animated',!w.kmGlide.run);w.move=false;
t+=1000;jump(w,{x:302,y:1,width:960,height:1040});check('tiny change: not animated',!w.kmGlide.run);
t+=1000;jump(w,{x:0,y:0,width:1920,height:1040});(K6?w:effects).windowMaximizedStateChanged.emit(w,true,true);check('maximize: left to KWin',!w.kmGlide.run);
const E=o=>(K6?o:effects);
t+=1000;E(w).windowMaximizedStateChanged.emit(w,true,true);jump(w,{x:0,y:32,width:1920,height:1048});check('bug 2: maximize signal before the size change: left to KWin',!w.kmGlide.run);
t+=1000;const a=W(),b=W();effects.windowAdded.emit(a);effects.windowAdded.emit(b);t+=1000;E(a).windowStartUserMovedResized.emit(a);a.resize=true;
jump(b,{x:700,y:0,width:500,height:600});t+=100;jump(b,{x:760,y:0,width:440,height:600});check('bug 3: neighbour following a resize by hand: not animated',!b.kmGlide.run);
a.resize=false;E(a).windowFinishUserMovedResized.emit(a);t+=1000;jump(b,{x:100,y:0,width:500,height:600});check('after letting go, the neighbour glides again',!!b.kmGlide.run);{const r=b.kmGlide.run;r.ids.concat(r.fadeIds||[]).forEach(id=>effect.animationEnded.emit(b,id))}
t+=1000;const c=W(),d=W();effects.windowAdded.emit(c);effects.windowAdded.emit(d);t+=1000;E(c).windowStartUserMovedResized.emit(c);c.move=true;t+=500;c.move=false;
jump(d,{x:300,y:0,width:900,height:500});check('no finish signal from KWin: other windows still glide after letting go',!!d.kmGlide.run);{const r=d.kmGlide.run;r.ids.concat(r.fadeIds||[]).forEach(id=>effect.animationEnded.emit(d,id))}
t+=1000;kdeMax=false;E(w).windowMaximizedStateChanged.emit(w,true,true);jump(w,{x:0,y:32,width:960,height:1048});check('KDE maximize effect off: Glide animates maximize/restore itself',!!w.kmGlide.run);{const r=w.kmGlide.run;r.ids.concat(r.fadeIds||[]).forEach(id=>effect.animationEnded.emit(w,id))}kdeMax=true;
const w2=W();effects.windowAdded.emit(w2);t+=100;jump(w2,{x:100,y:0,width:800,height:600});check('new window: left alone',!w2.kmGlide.run);
t+=1000;jump(w2,{x:900,y:0,width:800,height:600});check('move only: translation, no size, no fade',w2.kmGlide.run&&w2.kmGlide.run.fadeIds===null&&anims[anims.length-1].s.animations.length===1);
(K6?w2:effects).windowStartUserMovedResized.emit(w2);(K6?w2:effects).windowFinishUserMovedResized.emit(w2);check('grab during glide stops it',!w2.kmGlide.run);
// fade limit
const ws=[];for(let i=0;i<6;i++){const x=W();effects.windowAdded.emit(x);ws.push(x)}t+=1000;ws.forEach((x,i)=>{t+=100;jump(x,{x:i*10+50,y:0,width:500+i,height:400})});
check('at most 4 fades at once',ws.filter(x=>x.kmGlide.run&&x.kmGlide.run.fadeIds).length===4);
ws.forEach(x=>{const r=x.kmGlide.run;r.ids.forEach(id=>effect.animationEnded.emit(x,id));if(r.fadeIds)r.fadeIds.forEach(id=>effect.animationEnded.emit(x,id))});
t+=1000;const y=W();effects.windowAdded.emit(y);t+=1000;jump(y,{x:10,y:10,width:700,height:500});check('fade count freed after the end',!!y.kmGlide.run.fadeIds&&ws.every(x=>!x.kmGlide.run));

// ---- new in 2.5.0: blur, unseen windows, apps left out, dialogs, curves
t+=1000;const z=W();effects.windowAdded.emit(z);t+=1000;jump(z,{x:0,y:0,width:900,height:700});
check('blur is held while gliding',z.data[9]===true);{const r=z.kmGlide.run;r.ids.concat(r.fadeIds||[]).forEach(id=>effect.animationEnded.emit(z,id))}
check('blur is let go at the end',z.data[9]===null&&!z.kmGlide.run);
t+=1000;jump(z,{x:200,y:0,width:900,height:700});t+=50;w.move=false;jump(z,{x:10,y:0,width:900,height:700});check('blur let go when replaced, held again by the new run',z.data[9]===true);
t+=1000;z.onCurrentDesktop=false;jump(z,{x:600,y:0,width:900,height:700});check('other desktop: not animated',!z.kmGlide.run&&z.data[9]===null);z.onCurrentDesktop=true;
t+=1000;z.visible=false;jump(z,{x:100,y:0,width:900,height:700});check('not visible: not animated',!z.kmGlide.run);z.visible=true;
t+=1000;const k=W();k.windowClass='krunner krunner';effects.windowAdded.emit(k);t+=1000;jump(k,{x:500,y:0,width:600,height:300});check('KRunner is left out by default',!k.kmGlide.run);
cfg.Exclude='konsole';effect.configChanged.emit();t+=1000;jump(z,{x:700,y:0,width:900,height:700});check('own list of apps left out',!z.kmGlide.run);
t+=1000;jump(k,{x:100,y:0,width:600,height:300});check('KRunner glides once it is not in the list',!!k.kmGlide.run);{const r=k.kmGlide.run;r.ids.concat(r.fadeIds||[]).forEach(id=>effect.animationEnded.emit(k,id))}
cfg.Exclude='';effect.configChanged.emit();
t+=1000;const dl=W();dl.normalWindow=false;dl.dialog=true;effects.windowAdded.emit(dl);t+=1000;jump(dl,{x:300,y:300,width:400,height:300});check('dialogs glide too',!!dl.kmGlide.run);
cfg.Curve=3;effect.configChanged.emit();t+=1000;jump(z,{x:0,y:0,width:900,height:700});check('curve Dynamic: KWin gets OutExpo',anims[anims.length-1].s.curve===19);
t+=50;jump(z,{x:500,y:0,width:900,height:700});const tr=anims[anims.length-1].s.animations[0].from.value1;check('new target continues from where the Dynamic curve is',tr< -300);
cfg.Curve=99;effect.configChanged.emit();t+=1000;jump(z,{x:0,y:100,width:900,height:700});check('unknown curve: Smooth',anims[anims.length-1].s.curve===7);
g.animationTime=()=>0;
console.log(ok+'/'+n+' checks passed');
