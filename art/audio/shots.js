// Close shots for every gun that fires, plus the distant and tail layers for each class.
const K_=require("./kit.js");const {D,R,N,rr,take,onset,C,thunk,clink,tick,out}=K_;
const {zeros,gen,noise,lp,hp,bp,pk,hs,map,norm,env,mix,cut,fade,pitch,sat,sweep,modes,grains,reseed,clean,write}=D;
const DIR=process.argv[2];require("fs").mkdirSync(DIR,{recursive:true});

const SRC={ar:["AR-15/D_32P.wav",[0.704,5.647]],arm:["AR-15/D_24P.wav",[0.549,3.910]],
 ak:["AK-47/C_28P.wav",[0.611,3.257,6.021,9.156]],colt:["1911/A_42P.wav",[0.941,5.002]],spr:["1917/B_24P.wav",[1.308,6.731]],
 ari:["Arisaka/E_25P.wav",[0.524,4.030]],bersa:["Bersa/F_47P.wav",[0.334,4.410]],gus:["Carl Gustav M45/G_31P.wav",[0.310,3.501,6.728]],
 cd:["CD/H_21P.wav",[0.464,3.075]],marlin:["Marlin 336/I_22P.wav",[0.740,7.004]],m12:["Model 12/K_22P.wav",[0.842,7.445]],
 mosin:["Mosin Nagant/M_21P.wav",[1.034,5.020,9.156,14.137]],moss:["Mossberg/N_30P.wav",[1.697,4.961]],nova:["Nova/O_21P.wav",[0.431,3.465]],
 ppsh:["PPSh/P_30P.wav",[0.969,4.387,8.243,11.421,15.090]],ruger:["Ruger Mark III/R_35P.wav",[0.481,4.483]],sks:["SKS/U_14P.wav",[3.577,6.755,10.211,13.291]],
 sav:["Savage 10 .300 Blackout/T_27P.wav",[0.952,4.968]],sw:["Smith & Wesson 642/V_27P.wav",[0.805,6.219]],tikka:["Tikka/W_29P.wav",[0.577,5.665]],
 ppq:["Walther PPQ/X_39P.wav",[1.407,6.444,10.660]]};

// Recipe. src recording, sp speed, len s, hold/tau body, lc low cut, real/crack/snap/blast/punch/thud levels in dB,
// f punch glide, tf thud pitch, pk tone, mech [clack,dB,delay,speed], ring [dB,delay,partials], buzz [dB,Hz,tau], drive, tail decay.
const BASE={sp:1,len:0.22,hold:0.012,tau:0.032,lc:130,real:-1.5,crack:-1,crf:2000,snap:-4,snf:2800,blast:-6,bl:[350,6500],bt:0.019,
 punch:-7,f:[215,82],pt:0.03,thud:-5,tf:190,tt:0.038,pks:[[140,1,2.5],[2300,0.8,2.5]],shelf:1,mech:[["k3",-11,0.03,1]],ring:null,buzz:null,drive:1.7,dec:[0.09,0.055],hi:16000};
const G={
 // ---- rifles
 harrier:{src:"ar",sp:0.965,len:0.24,hold:0.01,tau:0.034,crack:0,crf:2600,snap:-2,snf:3800,punch:-8,f:[230,90],pks:[[150,1,2],[3400,0.9,4]],shelf:2,mech:[["k1",-14,0.034,1.15]],ring:[-22,0.012,[[2900,1,0.03],[4350,0.6,0.02]]],drive:1.8},
 merlin:{src:"arm",sp:0.93,len:0.23,tau:0.03,crack:-3,snap:-7,snf:2400,punch:-7,f:[190,78],pks:[[190,1,3],[1200,1.1,4]],shelf:-1,mech:[["k4",-5,0.022,1.05],["k2",-11,0.052,0.9]],ring:[-19,0.02,[[1350,1,0.022],[2050,0.7,0.018]]],drive:1.8},
 lanner:{src:"ar",sp:1.075,len:0.2,hold:0.008,tau:0.024,crack:1,crf:2800,snap:-2,snf:4200,blast:-8,punch:-9,f:[270,105],thud:-8,pks:[[240,1,2],[2900,1,5]],shelf:2.5,mech:[["k2",-10,0.018,1.35]],ring:[-17,0.015,[[3700,1,0.028],[5600,0.6,0.018]]],drive:1.9,dec:[0.07,0.04]},
 saker:{src:"sks",sp:1.11,len:0.23,tau:0.033,crack:-1,snap:-5,punch:-6,f:[205,88],tf:230,pks:[[260,1.6,6],[760,2.2,8],[2500,0.8,2]],hi:12000,shelf:1,mech:[["k5",-9,0.034,1.1],["k1",-16,0.06,0.9]],drive:2},
 osprey:{src:"ar",sp:1.015,len:0.21,hold:0.012,tau:0.028,lc:150,crack:-3,crf:1800,snap:-8,blast:-5,bl:[300,4200],punch:-7,f:[200,95],pks:[[320,1,3],[1800,1,3]],shelf:-3,hi:8500,mech:[["k1",-13,0.026,0.85]],drive:1.6,dec:[0.08,0.045]},
 peregrine:{src:"arm",sp:1.03,len:0.26,hold:0.015,tau:0.042,crack:0,snap:-3,blast:-2,bl:[250,7500],bt:0.032,punch:-6,f:[185,72],thud:-3,tf:160,pks:[[165,1,4],[700,0.8,3],[3000,0.9,3]],mech:[["k3",-13,0.032,1.1]],drive:2.3,dec:[0.11,0.06]},
 gyrfalcon:{src:"ar",sp:1.17,len:0.14,hold:0.006,tau:0.016,lc:180,crack:0,crf:3000,snap:-3,snf:3600,blast:-6,bt:0.012,punch:-9,f:[260,120],thud:-8,tf:240,tt:0.022,pks:[[1400,1.2,4],[3800,1,3]],mech:[["k2",-14,0.012,1.6]],buzz:[-11,170,0.03],drive:2.2,dec:[0.045,0.025]},
 goshawk:{src:"tikka",sp:1.04,len:0.3,hold:0.014,tau:0.048,lc:100,crack:-1,snap:-4,blast:-4,bl:[200,5500],bt:0.03,punch:-4,f:[170,62],pt:0.045,thud:-3,tf:135,tt:0.05,pks:[[110,1,3],[2000,0.8,2]],mech:[["k5",-6,0.042,0.92],["k3",-9,0.075,0.8]],ring:[-18,0.044,[[1750,1,0.04],[2650,0.6,0.03]]],drive:2.2,dec:[0.13,0.065]},
 buzzard:{src:"ari",sp:0.96,len:0.31,hold:0.016,tau:0.052,lc:90,crack:-3,crf:1600,snap:-7,blast:-3,bl:[160,4200],bt:0.035,punch:-3,f:[150,55],pt:0.05,thud:-2,tf:115,tt:0.06,pks:[[95,1,4],[480,1,3],[1500,0.8,2]],shelf:-1,mech:[["k4",-5,0.038,0.78],["k5",-10,0.085,0.75]],ring:[-19,0.04,[[980,1,0.045],[1620,0.7,0.035]]],drive:2.3,dec:[0.14,0.065]},
 vulture:{src:"ak",sp:0.99,len:0.29,hold:0.016,tau:0.046,lc:95,crack:-4,crf:1700,snap:-8,blast:-4,bl:[220,4500],punch:-4,f:[165,68],pt:0.04,thud:-3,tf:150,tt:0.05,pks:[[115,1,3],[430,2.2,7],[1100,1.6,4]],shelf:-3,hi:11000,mech:[["k4",-8,0.036,0.88],["k2",-13,0.066,0.8]],ring:[-17,0.008,[[430,1,0.05],[860,0.5,0.03]]],drive:2.4,dec:[0.13,0.06]},
 // ---- submachine guns: drier, lighter, each with its own bolt
 shrike:{src:"ppq",sp:1.02,len:0.17,hold:0.006,tau:0.018,lc:200,crack:-2,crf:2200,snap:-7,blast:-8,bl:[450,5200],bt:0.013,punch:-10,f:[240,120],thud:-9,tf:260,tt:0.024,pks:[[900,1,3],[2500,1,3]],shelf:0,mech:[["k1",-7,0.016,1.45],["k2",-13,0.038,1.3]],drive:1.6,dec:[0.055,0.03]},
 swift:{src:"bersa",sp:1.14,len:0.15,hold:0.004,tau:0.013,lc:260,crack:-3,crf:2600,snap:-9,blast:-10,bt:0.01,punch:-13,f:[310,160],thud:-13,tf:320,pks:[[1500,1.4,4],[3200,1,3]],mech:[["k2",-6,0.014,1.75],["k1",-11,0.034,1.9]],ring:[-19,0.016,[[2650,1,0.02],[4100,0.7,0.015]]],drive:1.5,dec:[0.045,0.025]},
 martin:{src:"bersa",sp:0.98,len:0.16,hold:0.008,tau:0.018,lc:200,crack:-2,snap:-6,blast:-6,bt:0.014,punch:-9,f:[250,120],thud:-8,tf:250,pks:[[650,1.2,4],[2100,1,3]],mech:[["k5",-9,0.018,1.7]],buzz:[-7,128,0.04],drive:2.1,dec:[0.05,0.028]},
 starling:{src:"ak",sp:1.12,len:0.22,hold:0.012,tau:0.028,lc:170,crack:1,crf:2400,snap:-2,snf:3200,blast:-1,bl:[400,9000],bt:0.022,punch:-9,f:[230,100],thud:-6,tf:210,pks:[[550,1.4,4],[2800,0.9,5]],shelf:2,mech:[["k3",-11,0.022,1.3]],drive:2.5,dec:[0.08,0.045]},
 jay:{src:"gus",sp:1.02,len:0.18,hold:0.007,tau:0.022,lc:170,crack:-4,crf:1800,snap:-9,blast:-7,bl:[350,4800],punch:-8,f:[210,110],thud:-7,tf:220,pks:[[1100,1.5,5],[2400,1,2]],shelf:-1,mech:[["k4",-2,0.02,1.4],["k5",-8,0.044,1.55]],ring:[-16,0.022,[[1900,1,0.016],[2780,0.8,0.012]]],drive:1.6,dec:[0.06,0.03]},
 plover:{src:"ppsh",sp:0.95,len:0.17,hold:0.007,tau:0.019,lc:220,crack:-2,crf:2300,snap:-6,blast:-7,bt:0.013,punch:-10,f:[260,135],thud:-10,tf:290,pks:[[800,1.6,5],[3600,1,4]],mech:[["k2",-10,0.017,1.5]],buzz:[-8,96,0.045],drive:2,dec:[0.055,0.028]},
 nightjar:{src:"gus",sp:0.9,len:0.2,hold:0.01,tau:0.028,lc:140,crack:-3,snap:-7,blast:-5,bl:[280,4600],bt:0.02,punch:-6,f:[180,85],thud:-5,tf:175,pks:[[300,1,4],[1600,0.9,3]],shelf:-2,hi:10000,mech:[["k3",-9,0.028,1.15]],drive:1.8,dec:[0.075,0.038]},
 skylark:{src:"ppsh",sp:1.09,len:0.16,hold:0.008,tau:0.02,lc:180,crack:0,crf:2900,snap:-3,snf:3900,blast:-7,bt:0.012,punch:-9,f:[270,115],thud:-9,tf:240,pks:[[1900,1.2,4],[4200,1,3]],shelf:2,mech:[["k1",-10,0.015,1.65],["k3",-15,0.036,1.5]],drive:1.8,dec:[0.05,0.026]},
 kingfisher:{src:"ppq",sp:1.13,len:0.16,hold:0.005,tau:0.016,lc:230,crack:-3,snap:-8,blast:-8,bl:[500,6000],bt:0.012,punch:-11,f:[290,150],thud:-11,tf:300,pks:[[1250,1.8,6],[2900,1,2]],mech:[["k5",-9,0.015,1.85]],ring:[-17,0.012,[[1250,1,0.02],[3150,0.5,0.012]]],drive:1.7,dec:[0.048,0.025]},
 // ---- machine guns: weight and clatter
 condor:{src:"spr",sp:0.99,len:0.3,hold:0.02,tau:0.048,lc:90,crack:-2,snap:-5,blast:-3,bl:[180,5000],bt:0.03,punch:-3,f:[155,62],pt:0.045,thud:-2,tf:125,tt:0.052,pks:[[100,1,3],[700,1.2,3],[2400,0.8,2]],mech:[["k5",-7,0.03,1],["k4",-9,0.062,1.15]],drive:2.3,dec:[0.13,0.06]},
 albatross:{src:"ak",sp:0.89,len:0.32,hold:0.018,tau:0.055,lc:80,crack:-6,crf:1500,snap:-10,blast:-3,bl:[160,3600],bt:0.034,punch:-2,f:[135,55],pt:0.05,thud:-1,tf:120,tt:0.06,pks:[[90,1,4],[340,2.2,7],[900,1.4,3]],shelf:-4,hi:9000,mech:[["k4",-9,0.044,0.72]],ring:[-16,0.006,[[340,1,0.06],[690,0.4,0.04]]],drive:2.4,dec:[0.14,0.07]},
 cassowary:{src:"mosin",sp:0.83,len:0.36,hold:0.024,tau:0.064,lc:70,crack:-5,crf:1400,snap:-9,blast:-2,bl:[120,3500],bt:0.042,punch:-1,f:[115,45],pt:0.065,thud:0,tf:90,tt:0.075,pks:[[75,1,5],[250,1.2,3],[1300,0.8,2]],shelf:-3,hi:9500,mech:[["k4",-6,0.062,0.65],["k3",-8,0.1,0.72]],ring:[-18,0.075,[[2250,0.8,0.014],[3050,1,0.012],[3900,0.6,0.01]]],drive:2.5,dec:[0.16,0.075]},
 gannet:{src:"arm",sp:0.9,len:0.24,hold:0.012,tau:0.034,lc:110,crack:0,snap:-4,blast:-4,bl:[250,5500],punch:-5,f:[180,72],thud:-4,tf:150,pks:[[130,1,3],[1500,1.2,4],[3300,1,2]],mech:[["k5",-5,0.02,1.25],["k2",-9,0.038,1.1]],ring:[-15,0.024,[[2150,0.9,0.018],[3420,1,0.014],[5100,0.5,0.01]]],drive:2,dec:[0.085,0.045]},
 // ---- snipers: huge crack, long body
 egret:{src:"mosin",sp:1.03,len:0.52,hold:0.03,tau:0.09,lc:75,crack:1,snap:-2,blast:-1,bl:[150,8000],bt:0.06,punch:-2,f:[160,52],pt:0.07,thud:-1,tf:105,tt:0.09,pks:[[90,1,4],[850,1,3],[3000,0.9,4]],mech:[["k5",-13,0.09,0.9]],drive:2.8,dec:[0.22,0.11]},
 ibis:{src:"spr",sp:0.93,len:0.55,hold:0.032,tau:0.1,lc:65,crack:0,crf:1800,snap:-4,blast:0,bl:[120,6500],bt:0.07,punch:-1,f:[135,46],pt:0.08,thud:0,tf:88,tt:0.1,pks:[[70,1,5],[380,1.2,4],[2200,0.9,2]],mech:[["k4",-12,0.11,0.8]],drive:2.9,dec:[0.24,0.11]},
 heron:{src:"tikka",sp:0.9,len:0.62,hold:0.035,tau:0.115,lc:60,crack:2,crf:2200,snap:-1,snf:3400,blast:0,bl:[110,9000],bt:0.075,punch:0,f:[140,42],pt:0.09,thud:0,tf:80,tt:0.11,pks:[[65,1,5],[1400,0.8,3],[3600,1,4]],shelf:2,mech:[],drive:3,dec:[0.28,0.12]},
 crane:{src:"ari",sp:1.08,len:0.48,hold:0.036,tau:0.09,lc:90,crack:1,crf:2600,snap:-1,snf:4000,blast:-2,bl:[200,9500],bt:0.05,punch:-4,f:[180,65],thud:-3,tf:130,tt:0.075,pks:[[150,1,3],[1800,1.2,3],[4200,1,4]],shelf:2.5,mech:[["k1",-9,0.05,1.05],["k3",-12,0.1,0.95]],ring:[-20,0.052,[[2450,1,0.05],[3700,0.6,0.035]]],drive:3.4,dec:[0.2,0.1]},
 // ---- shotguns: wide low blast
 grouse:{src:"moss",sp:0.93,len:0.58,hold:0.045,tau:0.12,lc:55,crack:-4,crf:1500,snap:-9,blast:1,bl:[90,4500],bt:0.075,punch:0,f:[120,42],pt:0.08,thud:1,tf:85,tt:0.095,pks:[[70,0.9,5],[220,0.9,3],[1600,0.8,1]],shelf:-5,hi:7000,mech:[],drive:2.9,dec:[0.28,0.13]},
 bittern:{src:"m12",sp:0.97,len:0.42,hold:0.02,tau:0.06,lc:65,crack:-2,snap:-6,blast:0,bl:[110,5500],bt:0.062,punch:-1,f:[130,50],pt:0.065,thud:0,tf:100,tt:0.08,pks:[[95,1,3],[650,1.3,6],[2400,0.9,4]],mech:[["k3",-15,0.07,0.9]],drive:2.7,dec:[0.2,0.09]},
 ptarmigan:{src:"nova",sp:1.01,len:0.42,hold:0.026,tau:0.068,lc:75,crack:0,snap:-3,blast:0,bl:[140,7500],bt:0.055,punch:-2,f:[150,58],thud:-1,tf:115,tt:0.07,pks:[[110,1,4],[1200,1,3],[3200,1,3]],shelf:1,mech:[["k5",-8,0.075,0.95]],ring:[-19,0.01,[[640,1,0.07],[1010,0.6,0.05]]],drive:3.3,dec:[0.17,0.085]},
 corncrake:{src:"cd",sp:1.07,len:0.38,hold:0.028,tau:0.058,lc:85,crack:-1,crf:1900,snap:-5,blast:-1,bl:[180,6000],bt:0.048,punch:-3,f:[175,65],thud:-2,tf:135,tt:0.06,pks:[[140,1,3],[450,1.6,5],[2600,0.9,2]],mech:[["k4",-6,0.05,1.05],["k1",-10,0.09,1.15]],drive:3.1,dec:[0.15,0.07]},
 // ---- pistols: short pops, small to heavy
 finch:{src:"bersa",sp:1.26,len:0.15,hold:0.005,tau:0.014,lc:280,crack:-2,crf:2800,snap:-6,blast:-9,bl:[600,8000],bt:0.01,punch:-13,f:[340,180],thud:-14,tf:380,pks:[[1900,1,3],[4200,1,2]],mech:[["k2",-15,0.022,1.9]],drive:1.6,dec:[0.045,0.024]},
 wren:{src:"bersa",sp:1.02,len:0.19,hold:0.008,tau:0.022,lc:190,crack:-2,snap:-6,blast:-7,bt:0.015,punch:-9,f:[250,120],thud:-8,tf:240,pks:[[520,1.2,3],[2200,0.9,2]],mech:[["k1",-12,0.028,1.5]],drive:1.7,dec:[0.06,0.032]},
 rook:{src:"ppq",sp:0.97,len:0.21,hold:0.01,tau:0.026,lc:160,crack:0,snap:-4,blast:-6,punch:-7,f:[230,105],thud:-6,tf:200,pks:[[300,1,2],[2600,1,4]],shelf:1.5,mech:[["k3",-11,0.03,1.45]],drive:1.9,dec:[0.07,0.04]},
 robin:{src:"colt",sp:0.94,len:0.25,hold:0.014,tau:0.034,lc:110,crack:-2,crf:1800,snap:-7,blast:-4,bl:[220,5200],bt:0.026,punch:-3,f:[175,70],pt:0.042,thud:-3,tf:140,tt:0.048,pks:[[120,1,4],[800,0.9,2]],shelf:-1,mech:[["k5",-8,0.038,1.2]],ring:[-21,0.036,[[2100,1,0.03],[3150,0.6,0.02]]],drive:2.1,dec:[0.09,0.05]},
 raven:{src:"marlin",sp:1.05,len:0.36,hold:0.022,tau:0.06,lc:80,crack:1,snap:-2,blast:-1,bl:[150,8000],bt:0.042,punch:-1,f:[150,52],pt:0.06,thud:-1,tf:110,tt:0.065,pks:[[100,1,4],[1000,1,3],[3000,1,3]],shelf:1,mech:[],ring:[-19,0.012,[[1320,1,0.09],[2870,0.5,0.06]]],drive:2.8,dec:[0.15,0.075]},
};

const bursts={};
function close(id,n){const g={...BASE,...G[id]};const [file,times]=SRC[g.src];const s=take(file)[0];
 for(let v=0;v<n;v++){reseed(1000+Object.keys(G).indexOf(id)*16+v);
  const t=onset(s,times[v%times.length]);const sp=g.sp*[1,0.978,1.024,0.99,1.012,0.968][v];const j=()=>rr(0.9,1.1);
  const L_=g.len+0.02;
  const direct=pitch(norm(cut(s,t-0.0004,L_*sp+0.03)),sp);
  const crack=env(hp(direct,g.crf),0.0002,0.012,0.003);
  const snap=env(hp(noise(0.06),g.snf),0.0001,0.005*j(),0.0015);
  const real=env(hp(hp(direct,g.lc),g.lc),0.0003,g.tau,g.hold);
  const blast=env(lp(hp(noise(L_),g.bl[0]),g.bl[1]),0.0006,g.bt*j(),0.006);
  const punch=env(sweep(L_,g.f[0]*j(),g.f[1],0.022),0.0012,g.pt,0.008);
  const thud=env(bp(noise(L_),g.tf,1.1),0.001,g.tt,0.01);
  const roll=env(bp(noise(L_),900,0.5),0.008,g.tau*1.4);
  let y=mix(g.len,[norm(crack),g.crack],[norm(snap),g.snap],[norm(real),g.real],[norm(blast),g.blast],[punch,g.punch],[norm(thud),g.thud],[norm(roll),-16]);
  y=sat(y,g.drive);
  const parts=[[y,0]];
  g.mech.forEach(([c,db,at,speed],k)=>parts.push([env(hp(pitch(C(c),speed*rr(0.96,1.05)),900),0.0008,0.035,0.015),db,at*rr(0.9,1.12)]));
  if(g.ring)parts.push([norm(modes(Math.min(g.len,0.2),g.ring[2].map(([f,a,tau])=>[f*rr(0.98,1.02),a*rr(0.7,1),tau]))),g.ring[0],g.ring[1]]);
  // a coarse amplitude flutter: the bolt hammering faster than the ear can separate
  if(g.buzz){const [db,hz,tau]=g.buzz;const b=map(bp(noise(g.len),1500,0.6),(a,tt)=>a*Math.pow(0.5+0.5*Math.cos(2*Math.PI*hz*tt),6)*Math.exp(-tt/tau));parts.push([norm(b),db,0.006]);}
  y=mix(g.len,...parts);
  for(const [f,q,db] of g.pks)y=pk(y,f,q,db);
  y=hs(hp(y,Math.min(g.lc,95)*0.6),6000,g.shelf);if(g.hi<16000)y=lp(y,g.hi);
  const [from,tau]=g.dec;y=map(y,(a,tt)=>a*(tt<from?1:Math.exp(-(tt-from)/tau)));
  out(DIR,`shot_${id}_${v+1}`,y,-1.0,Math.min(0.045,g.len*0.2),0.0002);
 }}
for(const id of Object.keys(G))close(id,4);

// ---------- tails by class: a real echo outdoors, early reflections indoors
function level(chs,db){let e=0;for(const c of chs){const x=clean(c);for(let i=0;i<N(0.3);i++)e+=x[i]*x[i];c.set(x);}const g=Math.pow(10,db/20)/Math.sqrt(e/N(0.3)/2);for(const c of chs)c.set(map(c,a=>0.75*Math.tanh(a*g/0.75)));}
const TAILS={
 smg:{from:["gus","ppq","ppsh"],len:0.9,tau:0.26,lo:160,hi:5000,bed:1800,body:[520,3],indoor:0.62,itau:0.085,ilo:200,ihi:4200,room:[620,230],rms:-19},
 heavy:{from:["mosin","spr","ak"],len:1.75,tau:0.62,lo:65,hi:4200,bed:1200,body:[150,3],indoor:1.15,itau:0.19,ilo:75,ihi:3000,room:[380,125],rms:-16},
 shotgun:{from:["m12","nova","moss"],len:1.7,tau:0.55,lo:55,hi:3600,bed:900,body:[110,4],indoor:1.2,itau:0.21,ilo:60,ihi:2600,room:[320,100],rms:-16},
 sniper:{from:["tikka","mosin","spr"],len:2.6,tau:0.95,lo:60,hi:5200,bed:1100,body:[180,3],indoor:1.5,itau:0.28,ilo:70,ihi:3600,room:[350,110],rms:-16}};
Object.entries(TAILS).forEach(([cls,t],n)=>{t.from.forEach((key,v)=>{const [file,times]=SRC[key];const chs2=take(file);const at=onset(chs2[0],times[v%times.length]);
  const chs=[0,1].map(c=>{reseed(2000+n*40+v*7+c);const echo=norm(cut(chs2[c],at+0.11,t.len));
   const bed=env(lp(hp(noise(t.len),t.lo+30),t.bed),0.004,t.tau*0.5);
   let y=mix(t.len,[lp(hp(echo,t.lo),t.hi),0],[norm(bed),-12]);
   // a couple of distinct slaps off far walls
   y=mix(t.len,[y,0],[lp(y,1500),-9,0.13+v*0.031],[lp(y,900),-13,0.29+v*0.047]);
   y=pk(y,t.body[0],0.8,t.body[1]);y=map(y,(a,tt)=>a*Math.exp(-tt/t.tau));return fade(y,0.012,t.len*0.3);});
  level(chs,t.rms);write(`${DIR}/tail_${cls}_out_${v+1}.wav`,chs);
  const direct=lp(norm(cut(chs2[0],at,0.09)),t.ihi*1.3);
  const ins=[0,1].map(c=>{reseed(2500+n*40+v*11+c);
   const early=[0.009,0.015,0.023,0.031,0.044,0.058].map((d,i)=>[direct,-4-i*1.6,d*rr(0.85,1.15)]);
   const dense=env(lp(hp(noise(t.indoor),t.ilo),t.ihi),0.012,t.itau,0.02);
   const low=env(bp(noise(t.indoor),t.room[1],3),0.01,t.itau*1.4);
   let y=mix(t.indoor,...early,[norm(dense),-5,0.012],[norm(low),-8,0.01]);
   y=pk(y,t.room[0],1.2,3);return fade(sat(y,1.3),0.006,t.indoor*0.3);});
  const g=Math.pow(10,-3/20)/Math.max(D.peak(ins[0]),D.peak(ins[1]));
  write(`${DIR}/tail_${cls}_in_${v+1}.wav`,ins.map(c=>map(clean(c),a=>a*g)));});});

// ---------- the same classes heard from far off
const FAR={smg:{from:[["Carl Gustav M45/G_20P.wav"],["Walther PPQ/X_31P.wav"],["Bersa/F_41P.wav"]],len:0.9,tau:0.34,hp:220,lp:2400,boom:[170,95,-20],drive:1.6},
 heavy:{from:[["Mosin Nagant/M_26P.wav"],["1917/B_16P.wav"],["SKS/U_19P.wav"]],len:1.6,tau:0.65,hp:80,lp:1500,boom:[100,48,-11],drive:2},
 shotgun:{from:[["Model 12/K_17P.wav"],["Nova/O_17P.wav"],["Mossberg/N_26P.wav"]],len:1.6,tau:0.6,hp:65,lp:1100,boom:[90,42,-9],drive:2.1},
 sniper:{from:[["Tikka/W_24P.wav"],["Arisaka/E_18P.wav"],["Mosin Nagant/M_26P.wav"]],len:2.4,tau:0.95,hp:70,lp:2000,boom:[110,45,-10],drive:2.2}};
Object.entries(FAR).forEach(([cls,f],n)=>f.from.forEach(([file],v)=>{reseed(3000+n*10+v);const s=take(file,true)[0];
  let p=D.peak(s),i=0;while(Math.abs(s[i])<p*0.3)i++;
  let y=norm(cut(s,i/R-0.002,f.len));y=lp(lp(hp(hp(y,f.hp),f.hp),f.lp),f.lp*1.6);
  const boom=env(sweep(f.len,f.boom[0],f.boom[1],0.08),0.004,0.11*f.len);
  y=mix(f.len,[norm(y),0],[boom,f.boom[2]]);y=sat(y,f.drive);y=map(y,(a,tt)=>a*Math.exp(-tt/f.tau));
  out(DIR,`far_${cls}_${v+1}`,y,-2,f.len*0.3,0.002);}));
