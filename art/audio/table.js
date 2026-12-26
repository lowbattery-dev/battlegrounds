// The measured table of the recordings made in the game (after the limiter).
const fs=require("fs"),cp=require("child_process");const dir=process.argv[2];
function load(p){const b=cp.execFileSync("ffmpeg",["-v","error","-i",p,"-ac","2","-f","f32le","-ar","44100","-"],{maxBuffer:1<<26});const f=new Float32Array(b.buffer,b.byteOffset,b.length/4);return f;}
const R=44100;const M=require("./meas.js");
function stats(p){const f=load(p);const n=f.length/2;const x=new Float32Array(n);let pk=0,clip=0;for(let i=0;i<n;i++){x[i]=(f[2*i]+f[2*i+1])/2;for(const v of [f[2*i],f[2*i+1]]){pk=Math.max(pk,Math.abs(v));if(Math.abs(v)>0.999)clip++;}}
 let pm=0;for(const v of x)pm=Math.max(pm,Math.abs(v));let on=0;while(on<n&&Math.abs(x[on])<pm*0.05)on++;const s=x.slice(Math.max(0,on-88));const m=M.measure(s);
 // EBU R128 momentary maximum
 const r=cp.spawnSync("ffmpeg",["-hide_banner","-i",p,"-af","apad=pad_dur=0.5,ebur128=peak=true","-f","null","-"],{encoding:"utf8"}).stderr;let mom=-99;for(const l of r.matchAll(/ M:\s*(-?[\d.]+)/g))mom=Math.max(mom,+l[1]);
 return {peak:20*Math.log10(pk+1e-9),clip,mom,loud:m.loud,len:m.len,centre:m.centre};}
const IDS="kestrel harrier merlin goshawk lanner saker osprey buzzard vulture peregrine gyrfalcon shrike swift martin starling jay plover nightjar skylark kingfisher condor albatross cassowary gannet egret ibis heron crane grouse bittern ptarmigan corncrake finch robin wren raven rook petrel skua fulmar puffin talon crossbill".split(" ");
console.log("gun          peak_dB  momentary_LUFS  rms200_dB  length_ms  centre_Hz  burst_peak  burst_LUFS  clipped");
const rows=[];for(const id of IDS){const a=stats(`${dir}/${id}_single.wav`),b=stats(`${dir}/${id}_burst.wav`);rows.push({id,...a,bp:b.peak,bm:b.mom,c:a.clip+b.clip});
 console.log(id.padEnd(12),a.peak.toFixed(1).padStart(6),a.mom.toFixed(1).padStart(10),a.loud.toFixed(1).padStart(13),String(a.len).padStart(10),String(a.centre).padStart(10),b.peak.toFixed(1).padStart(10),b.mom.toFixed(1).padStart(11),String(a.clip+b.clip).padStart(8));}
const G={rifle:IDS.slice(0,11),smg:IDS.slice(11,20),mg:IDS.slice(20,24),sniper:IDS.slice(24,28),shotgun:IDS.slice(28,32),pistol:IDS.slice(32,37),launcher:IDS.slice(37,41),special:IDS.slice(41)};
for(const [k,v] of Object.entries(G)){const r=rows.filter(r=>v.includes(r.id));const av=key=>(r.reduce((a,b)=>a+b[key],0)/r.length);console.log("class",k.padEnd(9),"LUFS",av("mom").toFixed(1),"rms",av("loud").toFixed(1),"centre",av("centre").toFixed(0));}
