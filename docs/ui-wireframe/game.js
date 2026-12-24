{
const $=id=>document.getElementById(id),calm=matchMedia('(prefers-reduced-motion: reduce)').matches;
const pick=a=>a[Math.floor(Math.random()*a.length)],clamp=(v,a,b)=>Math.max(a,Math.min(b,v)),usd=n=>(n<0?'-$':'$')+Math.abs(Math.round(n)).toLocaleString('en-US');
const face=f=>PIC['f-'+f],bimg=s=>PIC['b-'+s],ico=i=>PIC['i-'+i];
let sd=7;const rnd=()=>(sd=(sd*16807)%2147483647)/2147483647,rp=a=>a[Math.floor(rnd()*a.length)];

/* ---------- world ---------- */
const LOTS=[],BYID={},used=new Set();
function townie(dist,i){
  let f,s;do{f=rp(FIRST[dist]);s=rp(SUR[dist])}while(used.has(f+s)&&used.size<150);used.add(f+s);
  const w=WOMEN.includes(f),dark=dist==='italy';
  return add('t'+i,f+' '+s,rp(FACES[(w?'w':'m')+(dark?'o':'')]),{age:26+Math.floor(rnd()*40),bio:rp(BIOS),at:'wary'})}
let ti=0;
for(let bx=0;bx<5;bx++)for(let by=0;by<5;by++){
  const d=distOf(bx,by),big=BIG[bx+','+by];
  if(big){LOTS.push({id:`${bx}${by}`,x:bx*P,y:by*P,s:2,spr:big[0],n:big[1],st:big[2],kind:big[2]==='church'?'Church':'Park',take:0,res:0,ow:big[3],d,ad:big[2]==='church'?'Mass daily. The roof fund is open.':'Open dawn to dusk. Keep off the grass.'});continue}
  for(let k=0;k<4;k++){
    const key=KEY[`${bx},${by},${k}`],o=key?key[4]:{},home=!key&&rnd()<(d==='down'?0:.3),spr=key?(o.spr||key[0]):home?rp(HOMES):rp(STREET[d]),t=T[spr]||['Flats',90,['Rooms by the week. Ask on the second floor.']];
    let ow=o.ow;
    if(Array.isArray(ow))ow=add('k'+bx+by+k,ow[0],ow[1],{age:ow[2],at:ow[3],bio:ow[4]}).id;
    if(!ow)ow=townie(d,ti++).id;
    const last=PEOPLE[ow].n.split(' ').pop(),kind=o.kind||t[0];
    let st=key?key[2]:'none';
    if(!key&&d==='italy'&&rnd()<.55&&!home)st='rival';
    if(!key&&d==='irish'&&!home){const r=rnd();st=by===2||by===3?(r<.4?'pays':r<.6?'hold':'none'):r<.2?'hold':'none'}
    const p=PEOPLE[ow];if(!p.role)p.role=home?'Landlord':'Owner, '+kind.toLowerCase();
    if(!key&&st==='hold')p.at='cold';
    LOTS.push({id:`${bx}${by}${k}`,x:bx*P+(k&1),y:by*P+(k>>1),s:1,spr,kind,n:key?key[1]:home?`${10+Math.floor(rnd()*80)} ${last} Buildings`:last+pick2(kind),st,res:key?key[3]:20+Math.floor(rnd()*60),take:o.take??Math.round(t[1]*(.85+rnd()*.3)/10)*10,ow,d,ad:o.ad?o.ad[0]:rp(t[2]),racket:o.racket,hq:o.hq,fort:o.fort,lodger:o.lodger,home})
  }}
function pick2(k){return {Bar:'\'s Bar',Cafe:'\'s Cafe',Deli:' Delicatessen',Grocer:' & Sons',Barber:' the Barber',Tailor:' Outfitters',Garage:' Motor Works',Warehouse:' Storage','Corner shop':'\'s Corner','Estate agent':' & Partners',Restaurant:'\'s'}[k]||' '+k}
LOTS.forEach(l=>{BYID[l.id]=l;const p=PEOPLE[l.ow];if(p&&l.ow!=='boss'&&!p.work)p.work=l.id});
PEOPLE.stranger.work='323';
const HQ=LOTS.find(l=>l.hq);

/* ---------- state ---------- */
const G={week:20,cash:2340,heat:34,fear:46,pop:38,crew:null,sel:null,trail:[],tab:'sel',mode:'day',aim:null,paint:[],lay:'turf',orders:[],busy:false,labels:false,donated:false,scouted:{},n:1};
const COST=o=>ACT[o.a].who==='money'?0:o.a==='extort'?Math.ceil(o.t.length/2):1;
const usedBy=c=>G.orders.filter(o=>o.crew===c).reduce((s,o)=>s+COST(o),0);
const left=c=>crewMax(c)-usedBy(c),leftAll=()=>['a','b','c'].reduce((s,c)=>s+left(c),0);
const heatOf=o=>Math.round(ACT[o.a].heat*(o.mode==='night'&&ACT[o.a].heat>0?.55:1)*(o.a==='extort'?COST(o):1));
const planHeat=()=>G.orders.reduce((s,o)=>s+heatOf(o),0),planCash=()=>G.orders.reduce((s,o)=>s+(ACT[o.a].cash||0),0);
const income=()=>Math.round(LOTS.reduce((s,l)=>s+(l.shut?0:l.st==='own'?l.take*(l.up?1.25:1)+(l.racket?260:0):l.st==='pays'?l.take*.1:0),0));
const wages=()=>Object.values(PEOPLE).reduce((s,p)=>s+(p.wage||0),0);
const influence=()=>clamp(Math.round(LOTS.filter(l=>l.st==='own').length*4+LOTS.filter(l=>l.st==='pays').length*2+(G.fear+G.pop)*.22),0,100);
const irish=()=>LOTS.filter(l=>l.d==='irish'&&l.s===1&&!l.home);
const held=()=>irish().filter(l=>l.st==='own'||l.st==='pays').length;
function odds(a,lot,c,man){const A=ACT[a];if(A.base===100)return 100;const m=man||best(a,c);let v=A.base+(m[A.skill]-6)*5-(lot?lot.res*.3:10)+(lot&&G.scouted[lot.id]?12:0)+(a==='assault'||a==='extort'?8:0);return Math.round(clamp(v,8,97))}
const best=(a,c)=>{const busy=new Set(G.orders.map(o=>o.man)),k=ACT[a].skill||'muscle';return crewMen(c).slice().sort((p,q)=>(q[k]-(busy.has(q.id)?4:0))-(p[k]-(busy.has(p.id)?4:0)))[0]};
const word=v=>v>=80?'Very good odds':v>=62?'Good odds':v>=42?'Even odds':v>=25?'Long odds':'Poor odds';
const crewFor=a=>{if(G.crew&&G.crew!=='boss'&&left(G.crew)>0)return G.crew;const k=ACT[a].skill||'muscle';return ['a','b','c'].filter(c=>left(c)>0).sort((p,q)=>(CREWS[q].key===k)-(CREWS[p].key===k)||left(q)-left(p))[0]};
const fits=(a,l)=>ACT[a].on.includes(l.st)&&!l.shut&&!(a==='racket'&&(l.racket||l.hq))&&!(a==='fortify'&&l.fort)&&!(a==='takeover'&&l.tk)&&!(l.home&&['takeover'].includes(a));
function order(a,t,crew,mode){const o={id:G.n++,a,t,crew:ACT[a].who==='money'?null:crew,mode:mode||G.mode};o.man=o.crew?best(a,crew).id:'boss';G.orders.push(o);return o}
{const h=irish().filter(l=>(l.st==='none'||l.st==='hold')&&l.res<60&&fits('extort',l)).slice(0,6).map(l=>l.id);
 order('extort',h,'a','day');order('raid',[LOTS.find(l=>l.d==='docks'&&l.st==='none'&&l.kind==='Bar'||l.d==='docks'&&l.kind==='Warehouse').id],'b','night');order('scout',['010'],'c','night');order('fortify',['222'],'a','day')}

/* ---------- fit the stage: a phone held upright gets the screen on its side ---------- */
let S=1,turn=false,W=0,H=0;const cv=$('cv'),cx=cv.getContext('2d');
function fit(){
  const vw=innerWidth,vh=innerHeight;turn=vw<600&&vh>vw;const a=turn?vh:vw,b=turn?vw:vh;
  S=Math.min(a/980,b/560);if(S>1)S=1+(S-1)*.45;S=Math.max(S,.3);
  W=a/S;H=b/S;const s=$('stage').style;s.width=W+'px';s.height=H+'px';s.setProperty('--side',clamp(W*.25,286,390)+'px');
  s.transform=turn?`matrix(0,${S},${-S},0,${vw},0)`:`scale(${S})`;$('stage').classList.toggle('short',H<760);$('stage').classList.toggle('tiny',H<640);$('stage').classList.toggle('turn',turn);
  const d=Math.min(devicePixelRatio||1,2.5),m=$('map');cv.width=m.clientWidth*S*d;cv.height=m.clientHeight*S*d;cv.k=cv.width/m.clientWidth;if(G.labels)drawLabels()}
const loc=(x,y)=>turn?[y/S,(innerWidth-x)/S]:[x/S,y/S];
function rect(el){const r=el.getBoundingClientRect(),a=loc(r.left,r.top),b=loc(r.right,r.bottom);return{x:Math.min(a[0],b[0]),y:Math.min(a[1],b[1]),w:Math.abs(a[0]-b[0]),h:Math.abs(a[1]-b[1])}}

/* ---------- map ---------- */
const iso=(u,v)=>[(u-v)*75,(u+v)*37.5],N=5*P-.9,cam={x:0,y:0,z:1,to:null};
const IMG={},im=n=>IMG[n]||(PIC[n]||console.error('missing picture',n),IMG[n]=Object.assign(new Image(),{src:PIC[n]}));
LOTS.forEach(l=>im('b-'+l.spr));Object.values(ACT).forEach(a=>im('i-'+a.i));
const SH={},shade=n=>{if(SH[n])return SH[n];const i=im(n),c=document.createElement('canvas');c.width=i.width;c.height=i.height;const g=c.getContext('2d');g.drawImage(i,0,0);g.globalCompositeOperation='source-atop';g.fillStyle='#0c1613c4';g.fillRect(0,0,c.width,c.height);return SH[n]=c};
const GW=2600,GH=1500,GOX=1350,GOY=250,ground=document.createElement('canvas');ground.width=GW;ground.height=GH;
const turf=document.createElement('canvas');turf.width=GW/2;turf.height=GH/2;
let still=true;
function paintGround(){
  const g=ground.getContext('2d'),pat=(n,b)=>{const i=im('g-'+n);const p=i.width?g.createPattern(i,'repeat'):b;return p},R=(u,v,w,h,f)=>{g.fillStyle=f;g.fillRect(u*128,v*128,w*128,h*128)};
  g.setTransform(1,0,0,1,0,0);g.clearRect(0,0,GW,GH);g.setTransform(75/128,37.5/128,-75/128,37.5/128,GOX,GOY);
  R(-1,-1,N+2,N+2,'#1b2421');R(-6,-1,5.1,N+2,pat('water','#17343a'));R(-.98,-1,.12,N+2,'#8a7a5e');
  R(-.86,-.86,N+1.72,N+1.72,pat('cinder','#3a3f3f'));R(-.86,-.86,N+1.72,N+1.72,'#1c222480');
  for(let i=0;i<4;i++){const c=(i+1)*P-.45;for(let q=-.8;q<N+.8;q+=.42){R(c-.012,q,.024,.2,'#d9cfae55');R(q,c-.012,.2,.024,'#d9cfae55')}}
  for(let x=0;x<5;x++)for(let y=0;y<5;y++){R(x*P-.17,y*P-.17,2.34,2.34,'#6d6656');R(x*P-.15,y*P-.15,2.3,2.3,pat('slabs','#a4977f'));
    for(const[a,b]of[[-.15,.5],[2.05,.5],[.5,-.15],[.5,2.05]]){}}
  g.setTransform(1,0,0,1,0,0);still=false}
function blobs(){ // held ground: overlapping rounds with one shared rim
  const c=turf.getContext('2d');c.setTransform(.5,0,0,.5,0,0);c.clearRect(0,0,GW,GH);
  const t=document.createElement('canvas');t.width=turf.width;t.height=turf.height;const q=t.getContext('2d');
  const round=(l,r)=>{const[x,y]=iso(l.x+l.s/2,l.y+l.s/2);q.beginPath();q.ellipse(x+GOX,y+GOY,r*106,r*53,0,0,7);q.fill()};
  for(const[sts,col]of[[['own','pays'],'#58d0e8'],[['rival'],'#ec5a3d']]){
    const ls=LOTS.filter(l=>sts.includes(l.st));q.setTransform(1,0,0,1,0,0);q.globalCompositeOperation='source-over';q.clearRect(0,0,t.width,t.height);q.setTransform(.5,0,0,.5,0,0);
    q.fillStyle=col;ls.forEach(l=>round(l,1));q.globalCompositeOperation='destination-out';ls.forEach(l=>round(l,.94));c.globalAlpha=1;c.drawImage(t,0,0,GW,GH);
    q.globalCompositeOperation='source-over';ls.forEach(l=>round(l,.94));c.globalAlpha=.34;c.drawImage(t,0,0,GW,GH)}
  c.globalAlpha=1}
const dims=l=>{const i=im('b-'+l.spr),w=150*l.s,h=i.width?w*i.height/i.width:w,[x,y]=iso(l.x+l.s,l.y+l.s);return{x,y:y+2,w,h}};
const over=(l,x,y)=>{const d=dims(l),a=Math.abs(x-d.x);return a<d.w*.47&&y<d.y-a*.5&&y>d.y-d.h+a*.4};
/* people and cars */
const KIND=['workman','woman-day','businessman','older-woman','newsboy','woman-evening','workman','woman-day','gangster-b','businessman'];
const towns=LOTS.filter(l=>l.s===1&&l.ow[0]==='t').map(l=>l.ow);
const peds=[];for(let i=0;i<26;i++){const id=i===8?'g1':i===18?'stranger':towns[(i*5)%towns.length],p=PEOPLE[id],w=WOMEN.includes(p.n.split(' ')[0]);
  peds.push({id,b:i===18?[3,2]:[i%5,Math.floor(i/5)%5],t:rnd()*9.2,sp:(.16+rnd()*.1)*(rnd()<.5?-1:1),k:id==='g1'?'gangster-b':id==='stranger'?'businessman':w?(p.age>50?'older-woman':i%3?'woman-day':'woman-evening'):(i%3?'workman':'businessman')})}
[...new Set(peds.map(p=>p.k)),'gangster-a'].forEach(k=>im('w-'+k));
function pedAt(p){const s=((p.t%9.2)+9.2)%9.2,e=Math.floor(s/2.3),q=s-e*2.3,f=p.sp>0;const[u,v,d]=[[q,-.06,'r'],[2.06,q,'d'],[2.3-q-.1,2.06,'l'],[-.06,2.3-q-.1,'u']][e];
  return{u:p.b[0]*P+u-(e<1||e===2?.06:0),v:p.b[1]*P+v,d:f?d:{r:'l',l:'r',d:'u',u:'d'}[d]}}
const CARS=['sedan-black','taxi','sedan-green','pickup','police','sedan-black','taxi','sedan-green','pickup'].map((k,i)=>({k,r:i%4,ax:i%2,t:rnd()*N,sp:(.55+rnd()*.3)*(i%4<2?1:-1)}));
CARS.forEach(c=>(c.ax?(c.sp>0?['sw']:['ne']):(c.sp>0?['se']:['nw'])).forEach(d=>{c.d=d;im(`v-${c.k}-${d}`)}));
const TREES=[];for(let x=0;x<5;x++)for(let y=0;y<5;y++)if(!BIG[x+','+y])for(let i=0;i<3;i++)TREES.push({n:rp(['p-tree-elm','p-tree-oak','p-tree-lime','p-lamp-double']),u:x*P+(i===0?2.1:i===1?.98:2.1),v:y*P+(i===0?.98:2.1)});
['p-tree-elm','p-tree-oak','p-tree-lime','p-lamp-double'].forEach(im);
function sprite(k,u,v,dir,t){const i=im('w-'+k);if(!i.width)return;const[x,y]=iso(u,v),up=dir==='l'||dir==='u',row=up?1:0,n=k.startsWith('gangster')&&!up?3:4,f=Math.floor(t*5)%n,flip=dir==='r'||dir==='u';
  cx.save();cx.translate(x,y);if(flip)cx.scale(-1,1);cx.fillStyle='#0005';cx.beginPath();cx.ellipse(0,0,7,3,0,0,7);cx.fill();cx.drawImage(i,f*56,row*64,56,64,-15,-33,30,34.3);cx.restore()}
/* route from the club door to a target, along the roads */
function route(l){const rd=t=>Math.round((t+.45)/P)*P-.45,a=[HQ.x+.5,HQ.y+.5],t=[l.x+l.s/2,l.y+l.s/2],ry=rd(a[1]),rx=rd(t[0]);return[a,[a[0],ry],[rx,ry],[rx,t[1]],t]}
function along(r,f){const seg=r.slice(1).map((p,i)=>Math.hypot(p[0]-r[i][0],p[1]-r[i][1])),tot=seg.reduce((a,b)=>a+b,0);let d=f*tot;for(let i=0;i<seg.length;i++){if(d<=seg[i]||i===seg.length-1){const q=seg[i]?Math.min(1,d/seg[i]):0,a=r[i],b=r[i+1];return{u:a[0]+(b[0]-a[0])*q,v:a[1]+(b[1]-a[1])*q,d:b[0]>a[0]?'r':b[0]<a[0]?'l':b[1]>a[1]?'d':'u',tot}}d-=seg[i]}}
const walks=[];let fx=null,dark=0,last=0,clock=0;
const LAY={turf:0,heat:1,mood:1,rivals:0};
function frame(now){
  const dt=Math.min(.05,(now-last)/1000||0);last=now;clock+=dt;
  if(still&&['slabs','cinder','water'].every(n=>im('g-'+n).width))paintGround();
  if(cam.to){const k=calm?1:1-Math.pow(.002,dt);cam.x+=(cam.to.x-cam.x)*k;cam.y+=(cam.to.y-cam.y)*k;cam.z+=(cam.to.z-cam.z)*k;if(Math.hypot(cam.to.x-cam.x,cam.to.y-cam.y)<1)cam.to=null}
  if(!calm){peds.forEach(p=>p.t+=p.sp*dt);CARS.forEach(c=>{c.t+=c.sp*dt;if(c.t>N+.6)c.t=-.6;if(c.t<-.6)c.t=N+.6})}
  const k=cv.k,z=cam.z*k,mw=cv.width/k,mh=cv.height/k;
  cx.setTransform(1,0,0,1,0,0);cx.fillStyle='#0b1310';cx.fillRect(0,0,cv.width,cv.height);
  const base=()=>cx.setTransform(z,0,0,z,(mw/2-cam.x*cam.z)*k,(mh/2-cam.y*cam.z)*k);base();
  cx.drawImage(ground,-GOX,-GOY);if(G.lay==='turf'||G.lay==='rivals')cx.drawImage(turf,-GOX,-GOY,GW,GH);
  if(LAY[G.lay])LOTS.forEach(l=>{const[x,y]=iso(l.x+l.s/2,l.y+l.s/2);let c,a;if(G.lay==='heat'){a=l.hot=heatAt(l);c='232,64,36'}else{const m=mood(l);a=Math.abs(m)*.8;c=m>0?'238,140,40':'86,170,215'}
    if(a<.06)return;const g=cx.createRadialGradient(0,0,8,0,0,130);g.addColorStop(0,`rgba(${c},${a})`);g.addColorStop(1,`rgba(${c},0)`);cx.save();cx.translate(x,y);cx.scale(1,.5);cx.fillStyle=g;cx.fillRect(-130,-130,260,260);cx.restore()});
  const sel=G.sel&&G.sel.k==='lot'?BYID[G.sel.id]:null;
  const ring=(l,c,w=3)=>{cx.beginPath();[[0,0],[1,0],[1,1],[0,1]].forEach(([a,b],i)=>cx[i?'lineTo':'moveTo'](...iso(l.x+(a?l.s+.06:-.06),l.y+(b?l.s+.06:-.06))));cx.closePath();cx.strokeStyle=c;cx.lineWidth=w;cx.stroke()};
  if(sel){ring(sel,'#ffd479',5)}G.paint.forEach(id=>ring(BYID[id],'#ffd479',5));
  const Q=[];
  LOTS.forEach(l=>Q.push({d:l.x+l.y+l.s,f(){const i=im('b-'+l.spr),d=dims(l);if(!i.width)return;const dim=G.aim&&!fits(G.aim,l);cx.globalAlpha=l.shut?.55:1;cx.drawImage(dim?shade('b-'+l.spr):i,d.x-d.w/2,d.y-d.h,d.w,d.h);cx.globalAlpha=1;
    if(l.shut){cx.drawImage(im('i-torch'),d.x-14,d.y-70,28,28)}}}));
  TREES.forEach(t=>Q.push({d:t.u+t.v,f(){const i=im(t.n);if(!i.width)return;const h=t.n==='p-lamp-double'?48:58,w=h*i.width/i.height,[x,y]=iso(t.u,t.v);cx.drawImage(G.aim?shade(t.n):i,x-w/2,y-h+4,w,h)}}));
  peds.forEach(p=>{const a=pedAt(p);Q.push({d:a.u+a.v,f(){if(G.sel&&G.sel.k==='man'&&G.sel.id===p.id){const[x,y]=iso(a.u,a.v);cx.strokeStyle='#ffd479';cx.lineWidth=3;cx.beginPath();cx.ellipse(x,y,14,7,0,0,7);cx.stroke()}sprite(p.k,a.u,a.v,a.d,calm?0:clock+p.t)}})});
  CARS.forEach(c=>{const r=(c.r+1)*P-.45+(c.sp>0?1:-1)*(c.ax?-.15:.15),u=c.ax?r:c.t,v=c.ax?c.t:r;Q.push({d:u+v,f(){const i=im(`v-${c.k}-${c.d}`);if(!i.width)return;const[x,y]=iso(u,v),w=48;cx.drawImage(i,x-w/2,y-w*i.height/i.width+10,w,w*i.height/i.width)}})});
  walks.forEach((w,i)=>{w.p+=dt*(w.sp||2.4)/along(w.r,0).tot;if(w.p>=1){walks.splice(i,1);w.end&&w.end();return}const a=along(w.r,w.p);Q.push({d:a.u+a.v+.2,f(){sprite('gangster-a',a.u,a.v,a.d,clock*1.6)}})});
  Q.sort((a,b)=>a.d-b.d).forEach(q=>q.f());
  /* night */
  const wantDark=G.busy?(fx&&fx.night?1:0):(G.aim||G.crew)&&G.mode==='night'?.7:0;dark+=(wantDark-dark)*Math.min(1,dt*4);
  if(dark>.02){cx.setTransform(1,0,0,1,0,0);cx.globalCompositeOperation='multiply';cx.fillStyle=`rgba(48,66,120,${dark*.72})`;cx.fillRect(0,0,cv.width,cv.height);cx.globalCompositeOperation='source-over';base()}
  /* plan: dotted lines and icons */
  const cur=G.sel&&G.sel.k==='order'?G.sel.id:G.busy&&fx?fx.o.id:null;
  G.orders.forEach(o=>{if(G.busy&&(!fx||fx.o!==o))return;o.t.forEach((id,i)=>{const l=BYID[id],on=cur===o.id;
    if((i===0||on)&&l!==HQ){cx.beginPath();route(l).forEach((p,j)=>cx[j?'lineTo':'moveTo'](...iso(p[0],p[1])));cx.setLineDash([2,9]);cx.lineCap='round';cx.lineWidth=on?5:3.4;cx.strokeStyle=on?'#ffe3a0':'#f1e6cdaa';cx.lineDashOffset=on&&!calm?-clock*22:0;cx.stroke();cx.setLineDash([])}})});
  const badge=(l,icn,c,r=17)=>{const d=dims(l),y=d.y-d.h-10;cx.fillStyle=c;cx.beginPath();cx.arc(d.x,y,r,0,7);cx.moveTo(d.x-7,y+r-3);cx.lineTo(d.x,y+r+9);cx.lineTo(d.x+7,y+r-3);cx.fill();cx.strokeStyle='#120d06';cx.lineWidth=2;cx.beginPath();cx.arc(d.x,y,r,0,7);cx.stroke();const i=im(icn);if(i.width){const q=r*1.25/Math.max(i.width,i.height);cx.drawImage(i,d.x-i.width*q/2,y-i.height*q/2,i.width*q,i.height*q)}};
  if(!G.busy)G.orders.forEach(o=>o.t.forEach(id=>badge(BYID[id],'i-'+ACT[o.a].i,cur===o.id?'#ffe3a0':'#20160b')));
  G.paint.forEach(id=>badge(BYID[id],'i-extort','#ffe3a0'));
  if(fx){const l=BYID[fx.o.t[fx.i||0]],d=dims(l);if(!fx.res)badge(l,'i-'+ACT[fx.o.a].i,'#20160b',17+(calm?0:Math.sin(clock*9)*2));else{const a=Math.min(1,(now-fx.at)/160);cx.save();cx.translate(d.x,d.y-d.h*.62);cx.rotate(-.14);cx.scale(2-a,2-a);cx.font='30px Limelight, serif';cx.textAlign='center';const t=fx.res==='yes'?'Done':'Failed',w=cx.measureText(t).width+26;cx.fillStyle=fx.res==='yes'?'#2f6b4a':'#96301c';cx.fillRect(-w/2,-25,w,40);cx.strokeStyle='#f1e6cd';cx.lineWidth=2.5;cx.strokeRect(-w/2+3,-22,w-6,34);cx.fillStyle='#fff';cx.fillText(t,0,6);cx.restore()}}
  /* name of the picked place, and district names */
  const tag=(t,x,y,f,bg,fg)=>{cx.font=f;cx.textAlign='center';const w=cx.measureText(t).width+16;cx.fillStyle=bg;cx.fillRect(x-w/2,y-15,w,22);cx.fillStyle=fg;cx.fillText(t,x,y+1)};
  if(sel&&!G.busy){const d=dims(sel);tag(sel.n,d.x,d.y+20,'700 15px "Alegreya Sans",sans-serif','#ead9b2','#2b2015')}
  if(cam.z<.7||G.lay==='rivals')Object.values(DIST).forEach(q=>{const[x,y]=iso(q.at[0]*P+1,q.at[1]*P+1);cx.font=`${Math.min(44,26/cam.z)}px Limelight, serif`;cx.textAlign='center';cx.lineWidth=6;cx.strokeStyle='#0b1310cc';cx.lineJoin='round';cx.strokeText(q.n,x,y);cx.fillStyle='#fff6df';cx.fillText(q.n,x,y)});
  requestAnimationFrame(frame)}
const heatAt=l=>{let h=l.st==='police'?.15:0;LOTS.forEach(q=>{if(q.racket||q.hurt){const d=Math.hypot(q.x-l.x,q.y-l.y);h+=Math.max(0,.5-d*.13)}});G.orders.forEach(o=>o.t.forEach(id=>{if(id===l.id)h+=heatOf(o)*.035}));return Math.min(.75,h*(.5+G.heat/60))};
const mood=l=>({own:-.5,pays:.45,hold:.75,rival:.2,church:-1,none:.12}[l.st]||0)+(l.st==='pays'&&PEOPLE[l.ow].at==='warm'?-1.05:0);
const go=(l,z)=>{const[x,y]=iso(l.x+l.s/2,l.y+l.s/2);cam.to={x,y:y-30,z:z||Math.max(cam.z,.95)}};
function scr(l){const d=dims(l),m=rect(cv);return[m.x+m.w/2+(d.x-cam.x)*cam.z,m.y+m.h/2+(d.y-d.h/2-cam.y)*cam.z]}

/* pointer: drag to pan, pinch or wheel to zoom, tap to pick, drag to paint while extorting */
const pts=new Map();let moved=0,pinch=0;
const world=e=>{const[x,y]=loc(e.clientX,e.clientY),m=rect(cv);return[(x-m.x-m.w/2)/cam.z+cam.x,(y-m.y-m.h/2)/cam.z+cam.y]};
const lotAt=(x,y)=>LOTS.slice().sort((a,b)=>b.x+b.y+b.s-a.x-a.y-a.s).find(l=>over(l,x,y));
let brush=null;
cv.addEventListener('pointerdown',e=>{cv.setPointerCapture(e.pointerId);pts.set(e.pointerId,loc(e.clientX,e.clientY));moved=0;brush=null;if(G.aim==='extort'&&pts.size===1){const l=lotAt(...world(e));if(l&&fits('extort',l)){brush=G.paint.includes(l.id)?'off':'on';dab(l)}}});
cv.addEventListener('pointermove',e=>{const o=pts.get(e.pointerId);if(!o)return;const n=loc(e.clientX,e.clientY);
  if(pts.size===2){const q=[...pts].find(([i])=>i!==e.pointerId)[1],d=Math.hypot(n[0]-q[0],n[1]-q[1]);if(pinch)cam.z=clamp(cam.z*d/pinch,.42,2);pinch=d;moved=99;pts.set(e.pointerId,n);return}
  if(brush){const l=lotAt(...world(e));if(l)dab(l);moved=99;return}
  moved+=Math.hypot(n[0]-o[0],n[1]-o[1]);if(moved>7&&!G.busy){cam.to=null;cam.x=clamp(cam.x-(n[0]-o[0])/cam.z,-900,900);cam.y=clamp(cam.y-(n[1]-o[1])/cam.z,-60,1080)}pts.set(e.pointerId,n)});
const lift=e=>{const was=pts.delete(e.pointerId);pinch=0;if(e.type==='pointerup'&&was&&moved<=7&&!brush&&!G.busy)tap(...world(e));if(!pts.size)brush=null};
cv.addEventListener('pointerup',lift);cv.addEventListener('pointercancel',lift);
cv.addEventListener('wheel',e=>{e.preventDefault();const a=world(e);cam.to=null;cam.z=clamp(cam.z*Math.exp(-e.deltaY*.0012),.42,2);const b=world(e);cam.x+=a[0]-b[0];cam.y+=a[1]-b[1]},{passive:false});
function dab(l){if(!fits('extort',l)||G.orders.some(o=>o.a==='extort'&&o.t.includes(l.id)))return;const i=G.paint.indexOf(l.id);if(brush==='on'&&i<0){if(Math.ceil((G.paint.length+1)/2)>left(crewFor('extort')))return;G.paint.push(l.id)}else if(brush==='off'&&i>=0)G.paint.splice(i,1);hint()}
function tap(x,y){
  if(!G.aim){const p=peds.find(p=>{const a=pedAt(p),[px,py]=iso(a.u,a.v);return Math.abs(px-x)<13&&y<py+6&&y>py-34});if(p)return show('man',p.id,1)}
  const l=lotAt(x,y);if(!l){if(G.aim){G.aim=null;ui()}else{G.crew=null;G.sel=null;G.trail=[];G.tab='sel';ui()}return}
  if(G.aim){if(G.aim==='extort')return;if(fits(G.aim,l))place(G.aim,[l.id]);else say(speaker(),'That one doesn\'t suit, boss.');return}
  show('lot',l.id,1)}

/* ---------- planning ---------- */
const speaker=()=>PEOPLE[G.crew&&G.crew!=='boss'?CREWS[G.crew].cap:'seanie'];
function place(a,t){
  const A=ACT[a],c=A.who==='money'?null:crewFor(a);
  if(A.who==='men'&&!c)return say(PEOPLE.seanie,'Everyone\'s spoken for this week.');
  if(A.cash&&A.cash+planCash()>G.cash)return say(PEOPLE.seanie,'We haven\'t the money for that, Francie.');
  if(G.orders.some(o=>o.a===a&&o.t[0]===t[0]))return say(PEOPLE.seanie,'That\'s already in the plan.');
  const o=order(a,t,c),l=BYID[t[0]];o.fresh=1;G.aim=null;G.paint=[];
  if(l!==HQ&&!calm)walks.push({r:route(l),p:0,sp:4});
  say(PEOPLE[o.man],pick(A.who==='money'?SAY.bosscash:SAY.ok));ui();
  const el=document.querySelector('.card.fresh');if(el&&!calm){const r=rect(el),p=scr(l);el.animate([{transform:`translate(${p[0]-r.x-40}px,${p[1]-r.y-30}px) scale(.4)`},{transform:'translate(0,-14px) scale(1.12)',offset:.75},{transform:'none'}],{duration:520,easing:'cubic-bezier(.3,.7,.3,1)'})}o.fresh=0}
function choose(a){
  if(G.aim===a){G.aim=null;G.paint=[];return ui()}
  const l=G.sel&&G.sel.k==='lot'&&BYID[G.sel.id];
  if(l&&fits(a,l)&&(!G.crew||l))return place(a,[l.id]);
  G.aim=a;G.paint=[];if(cam.z>.95)cam.to={x:cam.x,y:cam.y,z:.85};ui()}
function show(k,id,fresh){
  if(G.sel&&!fresh&&!(G.sel.k===k&&G.sel.id===id))G.trail.push({...G.sel});if(fresh)G.trail=[];
  G.sel={k,id};G.tab='sel';G.aim=null;G.paint=[];
  if(k==='lot'){const l=BYID[id],p=PEOPLE[l.ow];if(p)say(l.st==='pays'&&p.at==='cold'?{...p,at:'wary'}:p,line(p));if(!fresh)go(l)}
  if(k==='man'){say(PEOPLE[id],line(PEOPLE[id]));const w=PEOPLE[id].work;if(!fresh&&w)go(BYID[w])}
  if(k==='crew'){G.crew=id;say(PEOPLE[CREWS[id].cap],pick(SAY.sel.mine))}
  if(k==='order'){const o=G.orders.find(o=>o.id===id);if(o){go(BYID[o.t[0]])}}
  $('pane').scrollTop=0;ui()}
const line=p=>p.id==='boss'?'Well. Let\'s get on with it.':p.id==='stranger'?'Hulahan. Now is that a Dublin name?':p.id==='salvo'?'You came to my table without an appointment.':p.id==='coyle'?'Lovely evening for minding your own business.':p.id==='obrien'?'The roof holds, thanks be to God. And to others.':pick(SAY.sel[p.at||'wary']);
let hush;function say(p,t,hold){$('talk').innerHTML=`<img src="${face(p.f)}" alt=""><div><small>${p.n}</small><p>${t}</p></div>`;$('talk').hidden=true;void $('talk').offsetWidth;$('talk').hidden=false;clearTimeout(hush);hush=setTimeout(()=>$('talk').hidden=true,hold||4200)}

$('menu').innerHTML=`<img src="${ico('options')}" alt="">`;
/* ---------- drawing the panels ---------- */
const ring=(v,c,plan=0,g='#08100d')=>`background:conic-gradient(${c} ${v}%,${plan?`#f1c9a8 0 ${Math.min(100,v+plan)}%,`:''}${g} 0)`;
const tier=v=>Math.min(4,Math.floor(v/20));
function top(){
  const v=influence(),t=tier(v),ph=G.busy?0:Math.max(0,planHeat()),pc=G.busy?0:planCash();
  $('infl').innerHTML=`<span class="dial" style="${ring((v%20)*5,'var(--brass)')}"><span>${t+1}</span></span><span class="meters">Fear<i><b style="width:${G.fear}%;background:#e08a2e"></b></i>Popularity<i><b style="width:${G.pop}%;background:var(--blue)"></b></i></span>`;
  $('heat').innerHTML=`<span class="dial" style="${ring(G.heat,'var(--red)',ph)}"><span><img src="${ico('heat')}" alt=""></span></span><span class="two"><b>${G.heat}</b><small>${ph?'+'+ph+' planned':'Heat'}</small></span>`;
  $('cash').innerHTML=`<img src="${ico('cash')}" alt="" width="28"><span class="two"><b>${usd(G.cash)}</b><small>${pc?usd(-pc)+' planned':'+'+usd(income()-wages())+' a week'}</small></span>`;
  $('lays').innerHTML=[['turf','territory','Territory'],['heat','heat','Heat'],['mood','resistance','Fear and popularity'],['rivals','rivals','Rivals']].map(([k,i,n])=>`<button data-lay="${k}" aria-pressed="${G.lay===k}" title="${n}" aria-label="${n} overlay"><img src="${ico(i)}" alt=""></button>`).join('');
  const d=new Date(1920,0,5+(G.week-1)*7);$('date').innerHTML=`<b>Week ${G.week}</b><span>${d.getDate()} ${d.toLocaleDateString('en-GB',{month:'short'})} 1920</span>`}
function acts(){
  const el=$('acts'),l=G.sel&&G.sel.k==='lot'&&BYID[G.sel.id],lot=G.aim?null:l,men=G.crew&&G.crew!=='boss';
  if(G.busy||!(l||G.crew)){el.hidden=true;return}
  const ids=Object.keys(ACT).filter(a=>l?fits(a,l):G.crew==='boss'?ACT[a].who==='money':ACT[a].who==='men');
  if(!ids.length){el.hidden=true;return}
  const b=a=>{const A=ACT[a],c=A.who==='men'?crewFor(a):1,h=Math.round(A.heat*(G.mode==='night'&&A.heat>0?.55:1));return`<button class="act${G.aim===a?' on':''}" data-act="${a}" title="${A.tip}"${c?'':' disabled'}><img src="${ico(A.i)}" alt="">${A.n}<small>${A.cash?usd(A.cash):l&&A.base<100&&c?odds(a,l,c)+'%':h>0?'+'+h:''}</small></button>`};
  const g=w=>ids.filter(a=>ACT[a].who===w).map(b).join(''),m=g('men'),c=g('money');
  el.innerHTML=(m?`<div class="dn"><button data-mode="day" aria-pressed="${G.mode==='day'}" title="By day: more fear, more heat"><img src="${ico('day')}" alt="">Day</button><button data-mode="night" aria-pressed="${G.mode==='night'}" title="By night: half the heat, nobody else is scared"><img src="${ico('night')}" alt="">Night</button></div>`:'')+(m?`<h2>${men?CREWS[G.crew].n:l?'Send men':''}</h2><div class="list">${m}</div>`:'')+(c?`<h2>Spend money</h2><div class="list">${c}</div>`:'');el.hidden=false}
function hint(){
  const h=$('hint');$('goal').hidden=!!G.aim||G.busy;if(!G.aim){h.hidden=true;return}
  const A=ACT[G.aim];h.hidden=false;const n=G.paint.length;
  h.innerHTML=G.aim==='extort'?`<span>${n?`${n} ${n>1?'shops':'shop'}, ${Math.ceil(n/2)} of ${left(crewFor('extort'))} actions`:'Tap or drag across the shops to squeeze'}</span><button data-do="paint"${n?'':' disabled'}>Send them</button>`:`<span>${A.n}: pick a target. ${A.tip}</span><button data-do="cancel">Cancel</button>`}
function who(){
  const c=(k,p,n,mx,b)=>{const on=G.crew===k;return`<button class="cap${b?' boss':''}${on?' on':''}" data-crew="${k}" aria-label="${p.n}" title="${p.n}" style="${b?'':seg(n,mx)}"><img src="${face(p.f)}" alt="">${b?'':`<span>${n}</span>`}</button>`};
  $('who').innerHTML=c('boss',PEOPLE.boss,0,1,1)+['a','b','c'].map(k=>c(k,PEOPLE[CREWS[k].cap],left(k),crewMax(k))).join('')}
const seg=(n,m)=>{const s=100/m;let a=[];for(let i=0;i<m;i++)a.push(`${i<n?'var(--brass)':'#33443c'} ${i*s}% ${(i+1)*s-1.6}%,#0b1310 ${(i+1)*s-1.6}% ${(i+1)*s}%`);return`background:conic-gradient(${a.join(',')})`};
function bar(){
  const L=leftAll(),M=crewMax('a')+crewMax('b')+crewMax('c'),arc=i=>{const a=i/M*6.283-1.571,b=(i+1)/M*6.283-1.571,p=(t,r)=>`${31+Math.cos(t)*r} ${31+Math.sin(t)*r}`;return`<path d="M31 31L${p(a,29)}A29 29 0 0 1 ${p(b,29)}Z" fill="${i<M-L?'#08100d':'#d6a552'}" stroke="#14211c" stroke-width="1.4"/>`};
  $('pie').innerHTML=`<svg viewBox="0 0 62 62" aria-hidden="true">${Array.from({length:M},(_,i)=>arc(i)).join('')}</svg><span><b>${L}</b> actions<br><b>${M-3}</b> gangsters</span>`;
  $('stack').innerHTML=G.orders.map(o=>{const l=BYID[o.t[0]];return`<button class="card ${o.mode==='night'?'ngt':''} ${o.res||''} ${o.doing?'doing':''} ${o.fresh?'fresh':''} ${G.sel&&G.sel.k==='order'&&G.sel.id===o.id?'on':''}" data-order="${o.id}" title="${ACT[o.a].n}: ${l.n}" aria-label="${ACT[o.a].n}, ${l.n}"><img class="b" src="${bimg(l.spr)}" alt=""><img class="a" src="${ico(ACT[o.a].i)}" alt=""><img class="f" src="${face(PEOPLE[o.man].f)}" alt=""><span>${ACT[o.a].n}${o.t.length>1?' '+o.t.length:''}</span></button>`}).join('')+(G.busy?'':'<div class="slot"></div>');
  $('go').textContent=G.busy?'Skip week':'Start week'}
/* detail pane */
const R=(k,id,pic,b,s,x='')=>`<button class="row" data-show="${k}:${id}">${pic}<span><b>${b}</b><small>${s}</small></span>${x?`<span>${x}</span>`:''}</button>`;
const fp=p=>`<img src="${face(p.f)}" alt="">`,bp=l=>`<span class="pic"><img src="${bimg(l.spr)}" alt=""></span>`;
const manRow=(p,s)=>{const o=G.orders.find(o=>o.man===p.id);return R('man',p.id,fp(p),p.n,s||p.role,p.crew?`<i class="pip${p.muscle>7?' hi':''}" title="Muscle" style="font-style:normal">${p.muscle}</i><i class="pip${p.talk>7?' hi':''}" title="Talk" style="font-style:normal">${p.talk}</i><i class="pip${p.nerve>7?' hi':''}" title="Nerve" style="font-style:normal">${p.nerve}</i>${o?`<i class="pip"><img src="${ico(ACT[o.a].i)}" alt="Has an order"></i>`:''}`:'')};
const lotRow=(l,s)=>R('lot',l.id,bp(l),l.n,s||l.kind);
const STN={own:'Your front',pays:'Pays you',hold:'Refusing',none:'Nobody\'s yet',rival:'Alto\'s',church:'Parish',park:'Public',police:'Police'};
const bars=a=>`<div class="st">${a.map(([n,v,t,c])=>`<span>${n}</span><i><u style="width:${v}%;${c?'background:'+c:''}"></u></i><b>${t??v}</b>`).join('')}</div>`;
const more=(t,h)=>`<details><summary>${t}</summary>${h}</details>`;
const PANES={
 crew(id){const c=CREWS[id],p=PEOPLE[c.cap],m=crewMen(id);return`<div class="hd">${fp(p)}<div><h1>${p.n}</h1>Captain, ${p.age}<br>${left(id)} of ${crewMax(id)} actions left<br>${c.car}</div></div><p>${c.about}</p>${bars([['Muscle',p.muscle*10,p.muscle],['Talk',p.talk*10,p.talk],['Nerve',p.nerve*10,p.nerve]])}<h2>${m.length-1} gangsters. Muscle, talk, nerve</h2>${m.slice(1).map(q=>manRow(q,q.gear)).join('')}${more('More about '+p.n.split(' ')[0],`<p>${p.bio}</p><ul>${p.past.map(x=>`<li>${x}</li>`).join('')}</ul>`)}`},
 man(id){const p=PEOPLE[id],l=p.work&&BYID[p.work];if(id==='boss')return PANES.boss();
  const at={mine:['Loyal',82,'#7a4d0c'],warm:['Fond of you',74,'#1f5f74'],wary:['Afraid of you',55,'#b4620f'],cold:['Hostile',88,'#96301c']}[p.at||'wary'];
  return`<div class="hd">${fp(p)}<div><h1>${p.n}</h1>${p.role}<br>Age ${p.age}${p.wage?`<br>${usd(p.wage)} a week`:''}</div></div><p>${p.bio}</p>${bars([[at[0],at[1],'',at[2]]].concat(p.crew?[['Muscle',p.muscle*10,p.muscle],['Talk',p.talk*10,p.talk],['Nerve',p.nerve*10,p.nerve]]:[]))}${p.crew?`<h2>Carries</h2><p>${p.gear}</p><h2>Crew</h2>${R('crew',p.crew,fp(PEOPLE[CREWS[p.crew].cap]),CREWS[p.crew].n,left(p.crew)+' actions left')}`:''}${l?`<h2>${id==='stranger'?'Lodges at':'Found at'}</h2>${lotRow(l)}`:''}${p.links&&p.links.length?`<h2>Close to</h2>${p.links.map(([q,r])=>manRow(PEOPLE[q],r)).join('')}`:''}${p.past?more('History',`<ul>${p.past.map(x=>`<li>${x}</li>`).join('')}</ul>`):''}`},
 lot(id){const l=BYID[id],o=PEOPLE[l.ow],here=G.orders.filter(o=>o.t.includes(id));
  return`<div class="hd">${bp(l)}<div><h1>${l.n}</h1>${l.kind}, ${DIST[l.d].n}<br><span class="tag ${l.st}">${l.shut?'Burnt out':STN[l.st]}</span></div></div><p class="ad">${l.ad}</p>${l.take?bars([['Takes in',l.take/9,usd(l.take)+' a week','#2f6b4a']].concat(l.st==='own'?[]:l.st==='pays'?[['Pays you',l.take/90,usd(l.take*.1)+' a week','#1f5f74']]:[['Resistance',l.res,l.res>60?'Stubborn':l.res>35?'Wavering':'Soft','#96301c']])):''}${l.tk?`<p><b>Takeover under way.</b> Week ${l.tk} of 3.</p>`:''}${l.racket?`<h2>In the back room</h2><p>${l.racket}, about $260 a week and a little heat.${l.racket==='Moonshine still'?' Supplies bars and homes within three blocks.':''}</p>`:l.st==='own'&&!l.hq?'<h2>In the back room</h2><p>Empty. Room for a racket.</p>':''}${here.length?`<h2>In the plan</h2>${here.map(o=>R('order',o.id,`<img src="${ico(ACT[o.a].i)}" alt="" style="background:var(--pink);padding:8px;object-fit:contain">`,ACT[o.a].n,PEOPLE[o.man].n)).join('')}`:''}${o?`<h2>${l.st==='church'?'Priest':l.st==='police'?'On the beat':'Owner'}</h2>${manRow(o,o.role)}`:''}${l.lodger?`<h2>Lodger</h2>${manRow(PEOPLE[l.lodger],'Second floor, back')}`:''}${l.fort?'<p>Sandbagged, with a rifle upstairs.</p>':''}${G.scouted[id]?'<p>Scouted. Odds here are 12 points better.</p>':''}`},
 order(id){const o=G.orders.find(o=>o.id===id);if(!o)return PANES.idle();const A=ACT[o.a],l=BYID[o.t[0]],m=PEOPLE[o.man],v=odds(o.a,l,o.crew,m);
  return`<div class="hd"><img src="${ico(A.i)}" alt="" style="background:var(--pink);padding:18px;object-fit:contain"><div><h1>${A.n}</h1>${o.t.length>1?o.t.length+' shops':l.n}<br>${o.mode==='night'?'After dark':'By day'}<br><b>${word(v)}, ${v}%</b></div></div><p>${A.tip}</p>${bars([['Odds',v,v+'%','#2f6b4a'],['Heat',clamp(heatOf(o)*4,0,100),'+'+Math.max(0,heatOf(o)),'#96301c']])}${o.crew?`<button class="big" data-do="mode:${id}">Move to ${o.mode==='night'?'day':'night'}</button>`:''}<button class="big no" data-do="drop:${id}">Cancel order</button>${o.crew?`<h2>Led by</h2>${manRow(m,'Best fit for the job')}${more('Send someone else',crewMen(o.crew).filter(q=>q!==m).map(q=>`<button class="row" data-do="swap:${id}:${q.id}">${fp(q)}<span><b>${q.n}</b><small>${odds(o.a,l,o.crew,q)}%</small></span></button>`).join(''))}`:''}<h2>${o.t.length>1?'Targets':'Target'}</h2>${o.t.map(t=>lotRow(BYID[t])).join('')}`},
 boss(){return`<div class="hd">${fp(PEOPLE.boss)}<div><h1>Francie Hulahan</h1>You, 29<br>Boss of 17 gangsters<br>${held()} shops in the quarter</div></div><p>${PEOPLE.boss.bio}</p>${bars([['Muscle',60,6],['Talk',80,8],['Nerve',90,9]])}<h2>What only you can do</h2><p>Your men use up actions. Your money doesn't. Buy fronts, open rackets, donate and bribe from here.</p><h2>Your people</h2>${['a','b','c'].map(k=>R('crew',k,fp(PEOPLE[CREWS[k].cap]),CREWS[k].n,left(k)+' of '+crewMax(k)+' actions left')).join('')}<h2>Headquarters</h2>${lotRow(HQ)}`},
 infl(){const v=influence(),t=tier(v);return`<h1>Influence ${v}</h1><p>What you hold, plus how much the city fears you and likes you. Either one works.</p>${bars([['Fear',G.fear,G.fear,'#b4620f'],['Popularity',G.pop,G.pop,'#1f5f74']])}<h2>${t<4?`${(t+1)*20-v} more to reach ${TIERS[t+1][0]}`:'Top of the city'}</h2>${TIERS.map((x,i)=>`<div class="tier ${i===t?'now':i>t?'later':''}"><b>${x[0]}</b><span>${x[1]}</span></div>`).join('')}<p>Fear makes shops fold faster and men brittle. Popularity buys loyalty and quiet streets.</p>`},
 heat(){const ph=planHeat();return`<h1>Heat ${G.heat}</h1><p>How badly the police want you. It cools by 3 a week if you leave it alone.</p>${bars([['Now',G.heat,G.heat,'#96301c'],['After plan',clamp(G.heat+ph,0,100),G.heat+ph,'#c8432b']])}<h2>What happens when</h2>${[['30','Your men start getting lifted'],['60','Raids on your rackets'],['90','They come for you']].map(([a,b])=>`<div class="tier ${G.heat>=a&&G.heat<+a+30?'now':'later'}"><b>${a}</b><span>${b}</span></div>`).join('')}<h2>This week's plan adds</h2>${G.orders.filter(o=>heatOf(o)).map(o=>R('order',o.id,`<img src="${ico(ACT[o.a].i)}" alt="" style="background:var(--pink);padding:8px;object-fit:contain">`,ACT[o.a].n,(heatOf(o)>0?'+':'')+heatOf(o))).join('')||'<p>Nothing. A quiet week.</p>'}<h2>Cool it down</h2>${lotRow(LOTS.find(l=>l.st==='police'),'Bribe the precinct')}`},
 cash(){const f=LOTS.filter(l=>l.st==='own'),p=LOTS.filter(l=>l.st==='pays'),r=f.filter(l=>l.racket).length*260,fr=f.reduce((s,l)=>s+l.take*(l.up?1.25:1),0),pr=p.reduce((s,l)=>s+l.take*.1,0);return`<h1>${usd(G.cash)}</h1><p>In the safe at the club.</p><h2>A normal week</h2>${bars([['Fronts',fr/12,usd(fr),'#2f6b4a'],['Protection',pr/12,usd(pr),'#2f6b4a'],['Rackets',r/12,usd(r),'#2f6b4a'],['Wages',wages()/12,usd(-wages()),'#96301c']])}<h2>Best earners</h2>${f.concat(p).sort((a,b)=>val(b)-val(a)).slice(0,6).map(l=>lotRow(l,usd(val(l))+' a week')).join('')}`},
 goals(){const a=held(),b=goalN();return`<h1>Goals</h1><p>One stays pinned to the map. The rest wait here.</p><h2>Run the Irish quarter</h2><p>Get ${b} shops paying or owned. You have ${a}. Reward: Mossy's lads get a second truck.</p>${bars([['Shops',a/b*100,a+' of '+b,'#2f6b4a']])}<h2>The church roof</h2><p>${G.donated?'Done. Father O\'Brien will remember it.':'Father O\'Brien needs $300 before the autumn rain.'}</p>${G.donated?'':lotRow(LOTS.find(l=>l.st==='church'))}<h2>A man asking about Dublin</h2><p>${G.scouted['323']?'He writes to an address in London every Friday.':'Somebody at Mrs. Garvey\'s is asking questions. Have the place watched.'}</p>${lotRow(BYID['323'])}`},
 idle(){return`<h1>Bootleg City</h1><p>Tap a building or anyone on the street to see who they are. Tap a crew leader to give orders.</p><h2>Seanie thinks</h2>${tips().map(l=>lotRow(l[0],l[1])).join('')}<h2>Held this week</h2>${bars([['Irish quarter',held()/goalN()*100,held()+' of '+goalN(),'#2f6b4a']])}`},
 people(){return`<h1>People</h1><p>17 gangsters in three crews. Muscle, talk, nerve.</p>${['a','b','c'].map(k=>`<h2>${CREWS[k].n}, ${left(k)} actions left</h2>${crewMen(k).map(p=>manRow(p,p.role==='Captain'?'Captain':p.gear)).join('')}`).join('')}<h2>Looking for work</h2><div class="row">${fp({f:'gangster-9-olive'})}<span><b>Stan Mroz</b><small>Ex-army driver. $150, then $40 a week</small></span></div><h2>Worth knowing</h2>${['coyle','obrien','salvo','stranger'].map(k=>manRow(PEOPLE[k])).join('')}`},
 biz(){const g=(t,a,s)=>a.length?`<h2>${t}, ${a.length}</h2>${a.map(l=>lotRow(l,s(l))).join('')}`:'';return`<h1>Businesses</h1>${g('Your fronts',LOTS.filter(l=>l.st==='own'),l=>(l.racket||(l.hq?'Headquarters':'No racket yet'))+', '+usd(val(l)))}${g('Paying you',LOTS.filter(l=>l.st==='pays'),l=>l.kind+', '+usd(l.take*.1)+' a week')}${g('Refusing',LOTS.filter(l=>l.st==='hold'),l=>l.kind+(l.res>60?', stubborn':', wavering'))}`},
 menu(){return`<h1>Main menu</h1>${['Resume','Save game','Load game','Settings','Quit to title'].map(t=>`<div><button class="big" style="width:100%" data-do="close">${t}</button></div>`).join('')}<h2>About this wireframe</h2><p>The buttons above are for show. Labels mark what came from your sketch, your notes, and me.</p><button class="big no" data-do="labels">${G.labels?'Hide':'Show'} labels</button><button class="big no" data-do="reset">Start over</button>`}
};
const val=l=>l.st==='pays'?l.take*.1:l.take*(l.up?1.25:1)+(l.racket?260:0),goalN=()=>Math.min(irish().length,Math.max(20,held()));
const tips=()=>{const a=LOTS.filter(l=>l.d==='irish'&&l.st==='hold'&&!l.shut).sort((a,b)=>a.res-b.res)[0],r=LOTS.find(l=>l.st==='own'&&!l.racket&&!l.hq),x=[];if(a)x.push([a,a.res>35?'Softest of the holdouts':'Ready to fold']);if(r)x.push([r,'Room for a racket']);if(!G.scouted['323'])x.push([BYID['323'],'Who is that lodger?']);return x};
function pane(){
  const s=G.sel;$('tabs').innerHTML=[['sel','Details'],['people','People'],['biz','Businesses']].map(([k,n])=>`<button role="tab" data-tab="${k}" aria-selected="${G.tab===k}">${n}</button>`).join('');
  $('pane').innerHTML=(G.tab==='sel'&&G.trail.length?'<button class="back" data-do="back">Back</button>':'')+(G.tab!=='sel'?PANES[G.tab]():s?PANES[s.k](s.id):PANES.idle())}
function goal(){const a=held(),b=goalN();$('goal').innerHTML=`<b>Run the Irish quarter</b>${a} of ${b} shops<i><u style="width:${a/b*100}%"></u></i>`}
function ui(){top();acts();who();bar();pane();goal();hint();cv.classList.toggle('aim',!!G.aim);drawLabels()}
function drawLabels(){const n=$('notes');n.hidden=!G.labels;if(!G.labels)return;
  const POS={infl:r=>[r.x,58],heat:r=>[r.x,58],cash:r=>[r.x,58],lays:r=>[r.x-40,58],date:r=>[r.x,58],menu:r=>[W-88,58],acts:r=>[r.x+6,r.y+r.h-44],who:r=>[r.x+6,r.y-20],pie:r=>[6,r.y+r.h-26],stack:r=>[r.x+6,r.y+r.h-26],go:r=>[r.x+6,r.y+r.h-26],pane:r=>[r.x+8,r.y+r.h-50],tabs:r=>[r.x-66,r.y+r.h+3],talk:r=>[r.x,r.y-27],goal:r=>[r.x,r.y+r.h+26]};
  n.innerHTML=LABELS.map(([q,t,c])=>{const el=document.querySelector(q);if(!el||el.hidden)return'';const r=rect(el);if(!r.w)return'';const[x,y]=POS[q.slice(1)](r);
    return`<div class="box ${c}" style="left:${r.x}px;top:${r.y}px;width:${r.w}px;height:${r.h}px"></div><div class="nt ${c}" style="left:${clamp(x,4,W-40)}px;top:${y}px;max-width:${q==='#infl'?r.w:q==='#heat'||q==='#cash'?r.w-4:200}px">${t}</div>`}).join('')+`<div style="position:absolute;left:47%;top:50%;transform:translate(-50%,-50%);display:grid;gap:5px;pointer-events:auto"><div class="nt" style="position:static">Your sketch</div><div class="nt n" style="position:static">Your earlier notes</div><div class="nt m" style="position:static">My addition</div><button class="big" data-do="labels">Hide labels</button></div>`}

/* ---------- the week ---------- */
let skipAll=false,wake=null;const wait=ms=>new Promise(r=>{if(skipAll)return r();const t=setTimeout(()=>{wake=null;r()},ms);wake=()=>{clearTimeout(t);wake=null;r()}});
function apply(o,l,ok){
  const p=PEOPLE[l.ow],loud=o.mode==='day';
  if(!ok){l.res=clamp(l.res+8,0,100);return}
  const near=n=>loud&&LOTS.forEach(q=>{if(q!==l&&Math.hypot(q.x-l.x,q.y-l.y)<1.6)q.res=clamp(q.res-n,0,100)});
  ({extort(){l.st='pays';if(p.at==='cold')p.at='wary'},intimidate(){l.res=clamp(l.res-15,0,100);near(4)},assault(){l.res=clamp(l.res-30,0,100);G.fear+=2;near(10)},trash(){l.res=clamp(l.res-38,0,100);l.hurt=1;G.fear+=2;near(10)},torch(){l.shut=1;l.hurt=1;l.st='none';G.fear+=4;near(18)},raid(){const n=80+Math.round(l.take*.6);sum.raid+=n;G.pop-=1},kill(){l.res=8;l.st=l.st==='rival'?'none':l.st;G.fear+=6;near(20)},attack(){l.st='own';G.fear+=5},takeover(){l.tk=(l.tk||0)+1;if(l.tk>=3){l.st='own';l.tk=0}},scout(){G.scouted[l.id]=1},fortify(){l.fort=1},patrol(){near(6)},buy(){l.st='own'},racket(){l.racket={Bar:'Speakeasy',Cafe:'Card games',Restaurant:'Speakeasy',Barber:'Numbers racket','Pool hall':'Dice games',Gym:'Prizefight ring',Warehouse:'Moonshine still',Grocer:'Moonshine still'}[l.kind]||'Card games'},upgrade(){l.up=1},donate(){G.pop+=6;G.donated=G.donated||l.st==='church'},bribe(){}}[o.a])()}
let sum;
async function week(){
  if(G.busy){skipAll=true;wake&&wake();return}
  G.busy=true;skipAll=false;G.labels=false;G.aim=null;G.paint=[];G.sel=null;G.trail=[];G.tab='sel';G.crew=null;
  sum={ok:0,no:0,heat:0,raid:0,won:0,inc:income(),wage:wages(),spent:planCash(),big:null};
  const plan=G.orders.slice().sort((a,b)=>(a.mode==='night')-(b.mode==='night'));G.orders=plan;ui();
  for(const o of plan){
    const l=BYID[o.t[0]];o.doing=1;fx={o,night:o.mode==='night'};bar();go(l,1.25);
    if(!skipAll&&l!==HQ&&!calm)walks.push({r:route(l),p:.72,sp:1.6});
    await wait(1250);
    const rolls=o.t.map(id=>{const t=BYID[id],ok=Math.random()*100<odds(o.a,t,o.crew,PEOPLE[o.man]);apply(o,t,ok);return ok}),n=rolls.filter(Boolean).length,ok=n*2>=rolls.length;
    if(o.a==='extort')sum.won+=n;o.res=ok?'yes':'nope';o.doing=0;sum[ok?'ok':'no']++;const h=heatOf(o)+(ok?0:3);sum.heat+=h;G.heat=clamp(G.heat+h,0,100);G.cash-=ACT[o.a].cash||0;
    if(!sum.big||ACT[o.a].heat>=ACT[sum.big.o.a].heat)sum.big={o,l,ok};
    fx.res=o.res;fx.i=Math.max(0,rolls.indexOf(ok));fx.at=performance.now();blobs();bar();goal();pane();
    if(!skipAll){const L=SAY.out[o.a],a=ok?0:2,vic=PEOPLE[BYID[o.t[fx.i]].ow];say(PEOPLE[o.man],pick(L[a]||L[0]),6e3);top();await wait(1500);if(vic&&vic.id!=='boss'&&o.a!=='kill'){say(vic,pick(L[a+1]||L[1]),6e3);await wait(1600)}}
  }
  fx=null;$('talk').hidden=true;walks.length=0;
  G.fear=clamp(G.fear,0,100);G.pop=clamp(G.pop,0,100);G.cash+=sum.inc+sum.raid-sum.wage;G.heat=clamp(G.heat-3,0,100);top();goal();
  ask()}
function ask(){const n=Math.max(40,Math.round(sum.inc*.1/10)*10);
  $('over').innerHTML=`<div class="ask"><img src="${face('police-1-light')}" alt=""><div style="flex:1"><h1>Sergeant Coyle</h1><p>"That's a grand smell of baking from Dolan's, and not a loaf in the window. Ten per cent and I've a head cold."</p><button class="opt" data-ev="pay" data-n="${n}">Pay him<small>${usd(-n)}, 8 less heat</small></button><button class="opt" data-ev="no">Refuse<small>More fear, 8 more heat</small></button><button class="opt" data-ev="skip">Ignore<small>He'll be back</small></button></div></div>`;$('over').hidden=false}
function news(){
  const b=sum.big,a=b&&b.o.a,nm=b?b.l.n:'',ok=b&&b.ok,H=!b?'A quiet week, and nobody believes it':a==='torch'?(ok?`Blaze guts ${nm}`:`Fire put out at ${nm}`):a==='kill'?(ok?`Owner found dead at ${nm}`:`Gunman flees ${nm}`):a==='raid'?(ok?`Armed men empty the till at ${nm}`:`Raiders leave ${nm} with nothing`):a==='attack'?(ok?`${nm} changes hands overnight`:`Shots traded at ${nm}`):a==='assault'||a==='trash'?`Rough business at ${nm}`:a==='donate'?'Mystery donor opens his wallet':sum.won?`${sum.won} more shops fall silent on the quarter`:'Shopkeepers tight-lipped as strangers call';
  const net=sum.inc+sum.raid-sum.wage-sum.spent,row=(x,y)=>`<tr><td>${x}</td><td>${y}</td></tr>`,sc=G.scouted['323'];
  $('over').innerHTML=`<article class="news"><header><b>The City Lantern</b><span>End of week ${G.week}. Two cents</span></header><h1>${H}</h1><div class="cols"><div>${b?`<img src="${bimg(b.l.spr)}" alt="">`:''}<p>${b?(ok?'Neighbours heard plenty and saw nothing.':'Witnesses describe men in good coats and a hurry.'):'Police report no incidents worth the ink.'} Sergeant Coyle says his enquiries are continuing at their usual pace.</p><p><b>Lodger of interest.</b> ${sc?'A Mr. Hale is said to post a letter to London every Friday.':'A quiet Englishman on the quarter has been asking after men off the January boats.'}</p></div><table>${row('Orders that came off',sum.ok+' of '+(sum.ok+sum.no))}${row('New shops paying',sum.won)}${row('Money in',usd(sum.inc+sum.raid))}${row('Wages and costs',usd(-sum.wage-sum.spent))}${row('Week\'s profit',usd(net))}${row('Heat now',G.heat)}</table></div><button class="big" data-do="next" style="font-family:'Alegreya Sans',sans-serif;margin-top:12px">Plan week ${G.week+1}</button></article>`}
function next(){G.week++;G.orders=[];G.busy=false;$('over').hidden=true;cam.to={x:iso(HQ.x,HQ.y)[0],y:iso(HQ.x,HQ.y)[1],z:start()};ui();say(PEOPLE.seanie,pick(['Clean slate, Francie. Who are we bothering?','New week. Same faces, thinner wallets.','Lads are fed and restless. Point them somewhere.']))}

/* on its side the browser won't scroll the panels, so do it by hand */
let grab=null,slid=false;
$('stage').addEventListener('pointerdown',e=>{slid=false;const el=turn&&e.target.closest('#pane,#acts,#over');grab=el?{el,y:loc(e.clientX,e.clientY)[1],v:0,m:0}:null});
addEventListener('pointermove',e=>{if(!grab)return;const y=loc(e.clientX,e.clientY)[1],d=grab.y-y;grab.y=y;grab.m+=Math.abs(d);grab.v=d;if(grab.m>6){slid=true;grab.el.scrollTop+=d}});
addEventListener('pointerup',()=>{if(!grab)return;let{el,v}=grab;grab=null;if(slid){setTimeout(()=>slid=false,60);const f=()=>{v*=.93;el.scrollTop+=v;if(Math.abs(v)>.6)requestAnimationFrame(f)};if(!calm)f()}});
addEventListener('pointercancel',()=>grab=null);

/* ---------- clicks ---------- */
$('stage').addEventListener('click',e=>{
  if(slid){slid=false;return}
  const b=e.target.closest('button');if(!b)return;const d=b.dataset;
  if(b.id==='go')return week();
  if(d.ev){if(d.ev==='pay'){G.cash-=+d.n;G.heat=clamp(G.heat-8,0,100);sum.spent+=+d.n}if(d.ev==='no'){G.heat=clamp(G.heat+8,0,100);G.fear=clamp(G.fear+3,0,100)}top();return news()}
  if(d.lay){G.lay=G.lay===d.lay?null:d.lay;if(G.lay&&G.lay!=='turf'&&!G.busy)cam.to={x:cam.x,y:cam.y,z:Math.min(cam.z,.8)};return top()}
  if(d.do){const[k,a,c]=d.do.split(':'),o=a&&G.orders.find(o=>o.id===+a);
    if(k==='next')return next();if(k==='reset')return location.reload();if(k==='labels'){G.labels=!G.labels;if(G.labels){show('crew','a',1);clearTimeout(hush);setTimeout(drawLabels,260)}return ui()}
    if(k==='paint')return place('extort',G.paint.slice());if(k==='cancel'){G.aim=null;return ui()}
    if(k==='close'){G.sel=null;return ui()}if(k==='back'){const t=G.trail.pop();G.sel=t;if(t.k==='crew')G.crew=t.id;return ui()}
    if(k==='mode')o.mode=o.mode==='night'?'day':'night';if(k==='swap'){o.man=c;say(PEOPLE[c],pick(SAY.ok))}if(k==='drop'){G.orders=G.orders.filter(q=>q!==o);G.sel=null;G.trail=[]}return ui()}
  if(G.busy)return;
  if(d.act)return choose(d.act);if(d.mode){G.mode=d.mode;return ui()}
  if(d.crew){if(d.crew==='boss'){G.sel={k:'boss'};G.trail=[];G.tab='sel';G.aim=null;const on=G.crew==='boss';G.crew=on?null:'boss';if(on)G.sel=null;else say(PEOPLE.boss,line(PEOPLE.boss));return ui()}
    if(G.crew===d.crew){G.crew=null;G.sel=null;G.trail=[];G.aim=null;return ui()}return show('crew',d.crew,1)}
  if(d.order)return show('order',+d.order,1);if(d.show){const[k,id]=d.show.split(':');return show(k,k==='order'?+id:id)}
  if(d.tab){G.tab=d.tab;$('pane').scrollTop=0;return pane()}
  const k={infl:'infl',heat:'heat',cash:'cash',goal:'goals',menu:'menu',pie:'boss'}[b.id];if(k){if(k==='boss'){G.tab='people';return pane()}G.trail=[];G.sel={k};G.tab='sel';G.aim=null;ui()}});
addEventListener('keydown',e=>{if(e.key==='Escape'){G.aim=null;G.paint=[];G.crew=null;G.sel=null;G.trail=[];ui()}const c={1:'boss',2:'a',3:'b',4:'c'}[e.key];if(c)document.querySelector(`[data-crew=${c}]`).click()});
addEventListener('resize',fit);
const start=()=>clamp(rect($('map')).h/560,.72,1.15);
fit();{const[x,y]=iso(HQ.x+.4,HQ.y+.6);cam.x=x;cam.y=y;cam.z=start()}
blobs();G.crew='a';G.sel={k:'crew',id:'a'};ui();say(PEOPLE.seanie,'Four jobs set and fourteen to spare. Who\'s next?',9000);
requestAnimationFrame(frame);
self.WF={G,LOTS,BYID,cam,scr,loc,rect,fits,show};
}
