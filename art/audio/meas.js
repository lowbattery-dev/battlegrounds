// Peak, loudness over the loudest 200 ms, length to -40 dB, spectral centre, onset.
const fs=require("fs");const R=44100;
function rd(p){const b=fs.readFileSync(p);const ch=b.readUInt16LE(22),n=(b.length-44)/2/ch;const x=new Float32Array(n);for(let i=0;i<n;i++){let v=0;for(let k=0;k<ch;k++)v+=b.readInt16LE(44+(i*ch+k)*2)/32768;x[i]=v/ch;}return x;}
function fft(re,im){const n=re.length;for(let i=1,j=0;i<n;i++){let bit=n>>1;for(;j&bit;bit>>=1)j^=bit;j^=bit;if(i<j){[re[i],re[j]]=[re[j],re[i]];[im[i],im[j]]=[im[j],im[i]];}}
for(let len=2;len<=n;len<<=1){const a=-2*Math.PI/len;for(let i=0;i<n;i+=len){for(let k=0;k<len/2;k++){const c=Math.cos(a*k),s=Math.sin(a*k),p=i+k,q=p+len/2;const tr=re[q]*c-im[q]*s,ti=re[q]*s+im[q]*c;re[q]=re[p]-tr;im[q]=im[p]-ti;re[p]+=tr;im[p]+=ti;}}}}
function measure(x){let p=0;for(const v of x)p=Math.max(p,Math.abs(v));let on=0;while(on<x.length&&Math.abs(x[on])<p*0.1)on++;
 const W=Math.round(R*0.2);let best=0,s=0;for(let i=0;i<Math.max(x.length,W);i++){s+=(x[i]||0)**2;if(i>=W)s-=(x[i-W]||0)**2;best=Math.max(best,s);}
 let end=x.length-1;while(end>0&&Math.abs(x[end])<p*0.01)end--;
 const N=16384,re=new Float64Array(N),im=new Float64Array(N);for(let i=0;i<N;i++)re[i]=x[i]||0;fft(re,im);let a=0,b=0;for(let k=1;k<N/2;k++){const m=re[k]**2+im[k]**2;a+=m*k*R/N;b+=m;}
 let t=0,low=0;return {peak:20*Math.log10(p+1e-9),loud:10*Math.log10(best/W+1e-12),len:Math.round(end/R*1000),centre:Math.round(a/b),start:on/R*1000,edge:Math.max(Math.abs(x[0]),Math.abs(x[x.length-1]))};}
module.exports={rd,measure};
if(require.main===module){const dir=process.argv[2],re=new RegExp(process.argv[3]||".");
for(const f of fs.readdirSync(dir).filter(f=>f.endsWith(".wav")&&re.test(f))){const m=measure(rd(dir+"/"+f));console.log(f.padEnd(28),m.peak.toFixed(1),m.loud.toFixed(1),m.len,m.centre,m.start.toFixed(1),m.edge.toFixed(4));}}
