// How unlike two guns of one class are: RMS difference in dB over third-octave bands and the shape of the first 160 ms.
const M=require("./meas.js");const fs=require("fs");const dir=process.argv[2];const R=44100,N=16384;
function fft(re,im){const n=re.length;for(let i=1,j=0;i<n;i++){let bit=n>>1;for(;j&bit;bit>>=1)j^=bit;j^=bit;if(i<j){[re[i],re[j]]=[re[j],re[i]];[im[i],im[j]]=[im[j],im[i]];}}
for(let len=2;len<=n;len<<=1){const a=-2*Math.PI/len;for(let i=0;i<n;i+=len){for(let k=0;k<len/2;k++){const c=Math.cos(a*k),s=Math.sin(a*k),p=i+k,q=p+len/2;const tr=re[q]*c-im[q]*s,ti=re[q]*s+im[q]*c;re[q]=re[p]-tr;im[q]=im[p]-ti;re[p]+=tr;im[p]+=ti;}}}}
function feat(x){const re=new Float64Array(N),im=new Float64Array(N);for(let i=0;i<N;i++)re[i]=x[i]||0;fft(re,im);const bands=[];for(let f=63;f<16000;f*=Math.pow(2,1/3)){let e=0;for(let k=Math.round(f/1.122*N/R);k<=f*1.122*N/R;k++)e+=re[k]**2+im[k]**2;bands.push(10*Math.log10(e+1e-9));}
 const m=Math.max(...bands);const sp=bands.map(b=>Math.max(b,m-45)-m);const env=[];for(let t=0;t<16;t++){let e=0;for(let i=t*441;i<(t+1)*441;i++)e+=(x[i]||0)**2;env.push(Math.max(-45,10*Math.log10(e/441+1e-9)));}return {sp,env};}
const d=(a,b)=>{let s=0;for(let i=0;i<a.length;i++)s+=(a[i]-b[i])**2;return Math.sqrt(s/a.length);};
const F={};const get=id=>F[id]||(F[id]=[1,2,3,4].map(v=>feat(M.rd(`${dir}/shot_${id}_${v}.wav`))));
const between=(a,b)=>{let s=0,e=0;for(const x of get(a))for(const y of get(b)){s+=d(x.sp,y.sp);e+=d(x.env,y.env);}return [s/16,e/16];};
const within=a=>{let s=0,e=0,n=0;const g=get(a);for(let i=0;i<4;i++)for(let j=i+1;j<4;j++){s+=d(g[i].sp,g[j].sp);e+=d(g[i].env,g[j].env);n++;}return [s/n,e/n];};
const G={rifle:"kestrel harrier merlin goshawk lanner saker osprey buzzard vulture peregrine gyrfalcon",smg:"shrike swift martin starling jay plover nightjar skylark kingfisher",mg:"condor albatross cassowary gannet",sniper:"egret ibis heron crane",shotgun:"grouse bittern ptarmigan corncrake",pistol:"finch robin wren raven rook"};
for(const [k,v] of Object.entries(G)){const ids=v.split(" ");let worst=[99,""],w=0;for(let i=0;i<ids.length;i++){const wi=within(ids[i]);w+=wi[0]+wi[1];for(let j=i+1;j<ids.length;j++){const b=between(ids[i],ids[j]);if(b[0]+b[1]<worst[0])worst=[b[0]+b[1],ids[i]+"/"+ids[j]+" spectrum "+b[0].toFixed(1)+" dB, envelope "+b[1].toFixed(1)+" dB"];}}
 console.log(k.padEnd(8),"closest pair:",worst[1],"| mean difference between one gun's own takes",(w/ids.length).toFixed(1),"(sum of both)");}
