// Shared pieces: recordings, clacks and small synth voices on top of dsp.js.
const D=require("./dsp.js");const L=D.L;const {R,N,rnd,rr,zeros,gen,noise,lp,hp,bp,pk,hs,map,norm,env,mix,cut,fade,pitch,sat,sweep,modes,grains,clean,write}=D;
const fs=require("fs");const CACHE=__dirname+"/cache/";fs.mkdirSync(CACHE,{recursive:true});
const src={};function take(f,raw){if(src[f])return src[f];const key=CACHE+f.replace(/[\/ ]/g,"_")+".";
 if(fs.existsSync(key+"1")){return src[f]=[0,1].map(c=>{const b=fs.readFileSync(key+c);return new Float32Array(b.buffer,b.byteOffset,b.length/4);});}
 const chs=raw?L.load(f,2):L.load(f,2,"aformat=sample_fmts=dbl,adeclip");chs.forEach((x,c)=>fs.writeFileSync(key+c,Buffer.from(x.buffer)));return src[f]=chs;}
function onset(x,t,share=0.12){let p=0;for(let i=N(t-0.01);i<N(t+0.06);i++)p=Math.max(p,Math.abs(x[i]));for(let i=Math.max(0,N(t-0.01));;i++)if(Math.abs(x[i])>p*share)return i/R;}
function clack(file,t,len){const x=take(file)[0];return fade(norm(hp(cut(x,t,len),280)),0.002,len*0.35);}
const K={k1:()=>clack("Model 12/K_22P.wav",3.345,0.15),k2:()=>clack("Model 12/K_22P.wav",4.265,0.13),k3:()=>clack("Model 12/K_22P.wav",4.79,0.2),k4:()=>clack("Model 12/K_17P.wav",3.14,0.17),k5:()=>clack("Model 12/K_17P.wav",3.975,0.2)};
const clips={};const C=n=>clips[n]||(clips[n]=K[n]());
const cloth=(len,f,att,tau)=>{const flutter=lp(noise(len),28);const n=bp(noise(len),f,0.7);const p=D.peak(flutter);return norm(env(map(n,(a,t,i)=>a*(0.55+0.45*flutter[i]/p)),att,tau));};
const scrape=(len,f0,f1,rough=900)=>{const x=noise(len);const a=bp(x,f0,2.5),b=bp(x,f1,2.5);return norm(map(a,(v,t,i)=>{const k=t/len;return (v*(1-k)+b[i]*k)*Math.sin(Math.PI*Math.min(1,k))**0.6*(0.7+0.3*Math.sin(t*rough));}));};
const thunk=(f,tau)=>norm(mix(0.16,[norm(env(bp(noise(0.16),f*2.4,1.1),0.0006,tau*0.6)),0],[env(sweep(0.16,f*1.5,f,0.01),0.001,tau*0.55),-6],[norm(env(lp(noise(0.08),2600),0.0004,0.007)),-4]));
const clink=(f,tau)=>norm(modes(0.18,[[f,1,tau],[f*1.47,0.6,tau*0.7],[f*2.31,0.4,tau*0.5]]));
const tick=(f,tau)=>norm(env(hp(noise(0.03),f),0.0001,tau));
const press=(x,drive=2.2)=>sat(x,drive);
const out=(dir,name,x,db,fout=0.04,fin=0.0003)=>write(`${dir}/${name}.wav`,[fade(norm(clean(x),db),fin,fout)]);
module.exports={D,L,R,N,rnd,rr,take,onset,C,cloth,scrape,thunk,clink,tick,press,out};
