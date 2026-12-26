const L=require("./lib.js");const fs=require("fs");const R=L.R;
const N=s=>Math.round(s*R);
let seed=12345;const rnd=()=>{seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/4294967296;};
const rr=(a,b)=>a+(b-a)*rnd();
const reseed=s=>{seed=s>>>0;};
const zeros=s=>new Float32Array(N(s));
const gen=(s,f)=>{const x=zeros(s);for(let i=0;i<x.length;i++)x[i]=f(i/R,i);return x;};
const noise=s=>gen(s,()=>rnd()*2-1);
function biquad(x,type,f,q=0.707,db=0){const w=2*Math.PI*Math.min(f,R*0.45)/R,c=Math.cos(w),s=Math.sin(w),al=s/(2*q),A=Math.pow(10,db/40);let b0,b1,b2,a0,a1,a2;
if(type=="lp"){b0=(1-c)/2;b1=1-c;b2=b0;a0=1+al;a1=-2*c;a2=1-al;}
else if(type=="hp"){b0=(1+c)/2;b1=-(1+c);b2=b0;a0=1+al;a1=-2*c;a2=1-al;}
else if(type=="bp"){b0=al;b1=0;b2=-al;a0=1+al;a1=-2*c;a2=1-al;}
else if(type=="pk"){b0=1+al*A;b1=-2*c;b2=1-al*A;a0=1+al/A;a1=-2*c;a2=1-al/A;}
else if(type=="hs"){const k=2*Math.sqrt(A)*al;b0=A*((A+1)+(A-1)*c+k);b1=-2*A*((A-1)+(A+1)*c);b2=A*((A+1)+(A-1)*c-k);a0=(A+1)-(A-1)*c+k;a1=2*((A-1)-(A+1)*c);a2=(A+1)-(A-1)*c-k;}
const y=new Float32Array(x.length);let x1=0,x2=0,y1=0,y2=0;for(let i=0;i<x.length;i++){const v=(b0*x[i]+b1*x1+b2*x2-a1*y1-a2*y2)/a0;x2=x1;x1=x[i];y2=y1;y1=v;y[i]=v;}return y;}
const lp=(x,f,q)=>biquad(x,"lp",f,q),hp=(x,f,q)=>biquad(x,"hp",f,q),bp=(x,f,q)=>biquad(x,"bp",f,q),pk=(x,f,q,db)=>biquad(x,"pk",f,q,db),hs=(x,f,db)=>biquad(x,"hs",f,0.707,db);
const map=(x,f)=>{const y=new Float32Array(x.length);for(let i=0;i<x.length;i++)y[i]=f(x[i],i/R,i);return y;};
const peak=x=>{let p=0;for(const v of x)p=Math.max(p,Math.abs(v));return p;};
const norm=(x,db=0)=>{const g=Math.pow(10,db/20)/(peak(x)||1);return map(x,v=>v*g);};
const gain=(x,db)=>map(x,v=>v*Math.pow(10,db/20));
// Attack then exponential fall, optionally holding first.
const env=(x,att,tau,hold=0)=>map(x,(v,t)=>v*(t<att?t/att:(t<att+hold?1:Math.exp(-(t-att-hold)/tau))));
// mix([sound, level dB, delay s]...) into a buffer of the given length
function mix(len,...parts){const y=zeros(len);for(const [x,db=0,at=0] of parts){const g=Math.pow(10,db/20),o=N(at);for(let i=0;i<x.length&&i+o<y.length;i++)y[i+o]+=x[i]*g;}return y;}
const cut=(x,from,len)=>{const y=zeros(len),o=N(from);for(let i=0;i<y.length;i++)y[i]=x[o+i]||0;return y;};
function fade(x,fin=0.001,fout=0.02){const y=Float32Array.from(x),a=Math.max(1,N(fin)),b=Math.max(1,N(fout));for(let i=0;i<a&&i<y.length;i++)y[i]*=i/a;for(let i=0;i<b&&i<y.length;i++){const k=i/b;y[y.length-1-i]*=Math.sin(k*Math.PI/2)**2;}return y;}
// speed>1 is higher and shorter
function pitch(x,speed){const y=new Float32Array(Math.floor(x.length/speed));for(let i=0;i<y.length;i++){const p=i*speed,j=Math.floor(p),f=p-j,a=x[j-1]||0,b=x[j]||0,c=x[j+1]||0,d=x[j+2]||0;
y[i]=b+0.5*f*(c-a+f*(2*a-5*b+4*c-d+f*(3*(b-c)+d-a)));}return y;}
// tanh saturation: thickens and tames spikes
const sat=(x,drive)=>{const n=norm(x);return map(n,v=>Math.tanh(v*drive)/Math.tanh(drive));};
// sine with pitch gliding from f0 to f1 (time constant tg)
function sweep(len,f0,f1,tg){let ph=0;return gen(len,t=>{const f=f1+(f0-f1)*Math.exp(-t/tg);ph+=2*Math.PI*f/R;return Math.sin(ph);});}
// decaying partials: [freq, level, decay s]
function modes(len,list){const y=zeros(len);for(const [f,a,tau] of list){let ph=rnd()*0.3;const d=2*Math.PI*f/R;for(let i=0;i<y.length;i++){ph+=d;y[i]+=a*Math.sin(ph)*Math.exp(-i/R/tau);}}return map(y,(v,t)=>v*Math.min(1,t/0.0004));}
// many tiny noise ticks: gravel, splinters, debris
function grains(len,count,from,to,size,fall){const y=zeros(len);for(let k=0;k<count;k++){const at=N(rr(from,to)),n=N(size*rr(0.4,1.6)),a=rr(0.2,1)*Math.exp(-(at/R-from)/fall);for(let i=0;i<n&&at+i<y.length;i++)y[at+i]+=(rnd()*2-1)*a*Math.exp(-4*i/n);}return y;}
// remove offset and subsonics
const clean=x=>hp(x,30);
let total=0;
function write(path,chs){const n=chs[0].length,ch=chs.length,b=Buffer.alloc(44+n*ch*2);b.write("RIFF",0);b.writeUInt32LE(36+n*ch*2,4);b.write("WAVEfmt ",8);b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(ch,22);b.writeUInt32LE(R,24);b.writeUInt32LE(R*ch*2,28);b.writeUInt16LE(ch*2,32);b.writeUInt16LE(16,34);b.write("data",36);b.writeUInt32LE(n*ch*2,40);
let o=44;for(let i=0;i<n;i++)for(let c=0;c<ch;c++){const edge=i<2||i>n-3;const d=edge?0:(rnd()-rnd());let v=Math.round(chs[c][i]*32767+d);v=Math.max(-32768,Math.min(32767,v));b.writeInt16LE(v,o);o+=2;}fs.writeFileSync(path,b);total+=b.length;}
module.exports={L,R,N,rnd,rr,reseed,zeros,gen,noise,lp,hp,bp,pk,hs,map,peak,norm,gain,env,mix,cut,fade,pitch,sat,sweep,modes,grains,clean,write,size:()=>total};
