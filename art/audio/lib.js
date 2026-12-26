const {execFileSync}=require("child_process");const fs=require("fs");
const LIB=require("path").join(__dirname,"../../downloads/firearm-sounds/unpacked/Prepared SFX Library").replace(/\\/g,"/")+"/";
const R=44100;
function load(rel,ch=2,filters){const a=["-v","error","-i",LIB+rel];if(filters)a.push("-af",filters);a.push("-ac",String(ch),"-ar",String(R),"-f","f32le","-");
const b=execFileSync("ffmpeg",a,{maxBuffer:1<<28});const f=new Float32Array(b.buffer,b.byteOffset,b.length/4);
const out=[];for(let c=0;c<ch;c++){const x=new Float32Array(f.length/ch);for(let i=0;i<x.length;i++)x[i]=f[i*ch+c];out.push(x);}return out;}
function onsets(chs,thr=0.25,gap=0.06){let pk=0;for(const c of chs)for(const v of c)pk=Math.max(pk,Math.abs(v));const n=chs[0].length,res=[];let last=-1e9,quiet=0;
let env=0;for(let i=0;i<n;i++){let v=0;for(const c of chs)v=Math.max(v,Math.abs(c[i]));
if(v>pk*thr && i-last>gap*R && v>env*2.5){let p=0;for(let j=i;j<Math.min(n,i+2000);j++)for(const c of chs)p=Math.max(p,Math.abs(c[j]));res.push({i,t:+(i/R).toFixed(4),p:+p.toFixed(3)});last=i;}
env=Math.max(v,env*Math.exp(-1/(0.03*R)));}return {pk,res};}
module.exports={load,onsets,R,LIB,fs,execFileSync};
