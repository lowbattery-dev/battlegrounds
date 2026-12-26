// Shots for the 37 new guns and the Garand's clip ping. Same building blocks as the first 43.
const K_=require("./kit.js");const {D,R,N,rr,take,onset,C,thunk,clink,tick,out}=K_;
const {zeros,gen,noise,lp,hp,bp,pk,hs,map,norm,env,mix,cut,fade,pitch,sat,sweep,modes,reseed}=D;
const DIR=process.argv[2];require("fs").mkdirSync(DIR,{recursive:true});
const ONLY=process.argv[3]?process.argv[3].split(","):null;
const SRC={ar:["AR-15/D_32P.wav",[0.704,5.647]],arm:["AR-15/D_24P.wav",[0.549,3.910]],ak:["AK-47/C_28P.wav",[0.611,3.257,6.021,9.156]],
 colt:["1911/A_42P.wav",[0.941,5.002]],spr:["1917/B_24P.wav",[1.308,6.731]],ari:["Arisaka/E_25P.wav",[0.524,4.030]],bersa:["Bersa/F_47P.wav",[0.334,4.410]],
 gus:["Carl Gustav M45/G_31P.wav",[0.310,3.501,6.728]],cd:["CD/H_21P.wav",[0.464,3.075]],w94:["Model 1894/L_23P.wav",[0.573,4.123]],
 m12:["Model 12/K_22P.wav",[0.842,7.445]],mosin:["Mosin Nagant/M_21P.wav",[1.034,5.020,9.156,14.137]],moss:["Mossberg/N_30P.wav",[1.697,4.961]],
 nova:["Nova/O_21P.wav",[0.431,3.465]],ppsh:["PPSh/P_30P.wav",[0.969,4.387,8.243,11.421,15.090]],ruger:["Ruger Mark III/R_35P.wav",[0.481,4.483]],
 sks:["SKS/U_14P.wav",[3.577,6.755,10.211,13.291]],sav:["Savage 10 .300 Blackout/T_27P.wav",[0.952,4.968]],
 sw:["Smith & Wesson 642/V_27P.wav",[0.805,6.219]],tikka:["Tikka/W_29P.wav",[0.577,5.665]],ppq:["Walther PPQ/X_39P.wav",[1.407,6.444,10.660]]};

// As before, plus two: two [recording, speed, level dB, low-pass Hz] a second gun under the first;
// late [level dB, delay s] the blast again, duller, for a gun that rolls.
const BASE={sp:1,len:0.22,hold:0.012,tau:0.032,lc:130,real:-1.5,crack:-1,crf:2000,snap:-4,snf:2800,blast:-6,bl:[350,6500],bt:0.019,
 punch:-7,f:[215,82],pt:0.03,thud:-5,tf:190,tt:0.038,pks:[[140,1,2.5],[2300,0.8,2.5]],shelf:1,mech:[["k3",-11,0.03,1]],ring:null,buzz:null,drive:1.7,dec:[0.09,0.055],hi:16000,two:null,late:null};
const G={
 // ---- rifles
 scarh:{src:"sav",sp:0.9,len:0.28,hold:0.016,tau:0.044,lc:95,crack:-2,crf:2200,snap:-6,blast:-3,bl:[220,5500],bt:0.027,punch:-3,f:[175,66],pt:0.042,thud:-2,tf:140,tt:0.048,two:["tikka",0.95,-7,2600],pks:[[120,1,4],[950,1.4,4],[2600,0.9,2]],mech:[["k4",-8,0.042,0.95],["k3",-13,0.074,0.86]],drive:2.4,dec:[0.12,0.06]},
 acr:{src:"arm",sp:0.89,len:0.21,hold:0.01,tau:0.028,lc:150,crack:-5,crf:1600,snap:-9,snf:2400,blast:-5,bl:[300,3800],punch:-6,f:[205,92],thud:-4,tf:205,pks:[[240,1.2,3],[760,1.8,6],[1900,1,-2]],shelf:-4,hi:9000,mech:[["k5",-7,0.026,1.3],["k1",-14,0.048,1.05]],drive:1.9,dec:[0.075,0.04]},
 stg44:{src:"ak",sp:0.93,len:0.26,hold:0.014,tau:0.038,lc:115,crack:-6,crf:1500,snap:-9,blast:-5,bl:[250,4000],punch:-5,f:[180,74],thud:-3,tf:170,tt:0.045,pks:[[210,1.2,4],[620,2,6],[1700,1.2,3]],shelf:-4,hi:9500,mech:[["k4",-5,0.05,0.7],["k2",-10,0.085,0.66]],ring:[-19,0.03,[[780,1,0.04],[1240,0.6,0.03]]],drive:2.1,dec:[0.11,0.055]},
 m1garand:{src:"spr",sp:1.08,len:0.36,hold:0.025,tau:0.058,lc:100,crack:1,crf:2400,snap:-2,snf:3600,blast:-2,bl:[220,9000],bt:0.035,punch:-3,f:[180,66],pt:0.045,thud:-3,tf:145,tt:0.05,two:["mosin",1.0,-9,3500],pks:[[125,1,3],[1600,1,3],[3800,1,4]],shelf:2.5,mech:[["k3",-13,0.055,1.2]],drive:2.7,dec:[0.14,0.075]},
 gewehr43:{src:"mosin",sp:1.15,len:0.31,hold:0.027,tau:0.048,lc:105,crack:-2,crf:1900,snap:-6,blast:-3,bl:[200,5000],bt:0.03,punch:-4,f:[165,62],thud:-2,tf:155,tt:0.052,pks:[[160,1,4],[480,1.4,5],[2100,1,3]],shelf:-2,hi:11000,mech:[["k1",-7,0.05,0.82],["k4",-10,0.095,0.9]],drive:2.4,dec:[0.13,0.065]},
 m1carbine:{src:"sks",sp:1.24,len:0.18,hold:0.01,tau:0.025,lc:210,crack:0,crf:2900,snap:-4,snf:3900,blast:-8,bl:[500,8000],bt:0.012,punch:-10,f:[285,130],thud:-9,tf:270,tt:0.025,pks:[[950,1.2,3],[3000,1,4]],shelf:2,mech:[["k2",-8,0.028,1.6]],ring:[-21,0.018,[[2300,1,0.025],[3500,0.6,0.018]]],drive:1.6,dec:[0.055,0.032]},
 fg42:{src:"spr",sp:1.17,len:0.24,hold:0.016,tau:0.034,lc:120,crack:0,crf:2100,snap:-3,blast:-2,bl:[300,6500],bt:0.022,punch:-5,f:[200,78],thud:-4,tf:175,pks:[[185,1,3],[1150,1.5,5],[3300,0.9,3]],mech:[["k5",-5,0.022,1.15],["k2",-10,0.04,1.0]],drive:2.6,dec:[0.09,0.045]},
 // ---- submachine guns
 mp5:{src:"ppq",sp:0.92,len:0.17,hold:0.008,tau:0.019,lc:170,crack:-4,crf:1900,snap:-9,blast:-6,bl:[380,4800],bt:0.015,punch:-8,f:[225,108],thud:-6,tf:230,tt:0.028,pks:[[420,1.3,4],[1700,1.2,3]],shelf:-1,hi:11000,mech:[["k5",-6,0.022,1.3],["k3",-13,0.045,1.45]],drive:1.8,dec:[0.055,0.03]},
 ump45:{src:"colt",sp:1.05,len:0.19,hold:0.01,tau:0.024,lc:140,crack:-6,crf:1500,snap:-11,blast:-5,bl:[250,3400],bt:0.02,punch:-5,f:[185,80],thud:-3,tf:165,tt:0.036,pks:[[175,1.2,4],[900,1,2]],shelf:-5,hi:7500,mech:[["k4",-8,0.03,1.3]],drive:2,dec:[0.065,0.034]},
 p90:{src:"ruger",sp:0.84,len:0.14,hold:0.005,tau:0.015,lc:250,crack:0,crf:3200,snap:-2,snf:4600,blast:-7,bl:[900,9500],bt:0.01,punch:-12,f:[330,170],thud:-11,tf:340,tt:0.018,two:["ar",1.3,-6,9000],pks:[[1700,1.4,4],[5200,1,3]],shelf:3,mech:[["k2",-13,0.016,2.0]],ring:[-20,0.012,[[3300,1,0.016],[5100,0.6,0.012]]],drive:1.8,dec:[0.04,0.022]},
 vector:{src:"colt",sp:1.24,len:0.12,hold:0.006,tau:0.012,lc:200,crack:-4,crf:2200,snap:-7,blast:-5,bl:[450,4600],bt:0.01,punch:-7,f:[260,130],thud:-6,tf:250,tt:0.018,pks:[[330,1.5,5],[2100,2,5]],shelf:-2,hi:10000,mech:[["k1",-9,0.01,2.1]],drive:2.6,dec:[0.035,0.018]},
 mp40:{src:"gus",sp:0.93,len:0.21,hold:0.01,tau:0.028,lc:135,crack:-5,crf:1600,snap:-10,blast:-5,bl:[300,4200],bt:0.022,punch:-6,f:[190,86],thud:-4,tf:185,pks:[[230,1.2,4],[1250,1.4,3]],shelf:-3,hi:9000,mech:[["k4",-4,0.045,0.95],["k5",-12,0.08,0.85]],ring:[-19,0.035,[[1050,1,0.03],[1720,0.6,0.022]]],drive:1.8,dec:[0.085,0.042]},
 thompson:{src:"colt",sp:0.86,len:0.22,hold:0.012,tau:0.032,lc:100,crack:-4,crf:1700,snap:-8,blast:-4,bl:[180,4500],bt:0.026,punch:-3,f:[160,64],pt:0.038,thud:-1,tf:135,tt:0.042,two:["gus",0.85,-9,3000],pks:[[120,1,4],[560,1.4,4],[2400,0.9,2]],shelf:-2,hi:9500,mech:[["k5",-6,0.034,0.9],["k3",-12,0.062,0.82]],drive:2.3,dec:[0.08,0.04]},
 ppsh41:{src:"ppsh",sp:1.03,len:0.13,hold:0.01,tau:0.016,lc:190,crack:1,crf:2500,snap:-4,snf:3400,blast:-4,bl:[500,7500],bt:0.012,punch:-8,f:[245,120],thud:-7,tf:250,tt:0.02,pks:[[640,1.3,3],[2700,1.4,5]],shelf:1,mech:[["k2",-9,0.012,1.55]],drive:2.4,dec:[0.04,0.022]},
 type100:{src:"bersa",sp:0.88,len:0.17,hold:0.006,tau:0.018,lc:230,crack:-3,crf:2100,snap:-8,blast:-8,bl:[550,5000],bt:0.012,punch:-11,f:[280,140],thud:-10,tf:300,pks:[[1150,1.8,6],[3400,1,3]],mech:[["k3",-6,0.03,1.75],["k4",-9,0.055,1.6]],ring:[-16,0.02,[[1580,1,0.022],[2460,0.7,0.016]]],drive:1.6,dec:[0.055,0.028]},
 sten:{src:"gus",sp:1.1,len:0.18,hold:0.006,tau:0.02,lc:180,crack:-4,crf:1800,snap:-10,blast:-7,bl:[400,4200],bt:0.015,punch:-9,f:[235,115],thud:-8,tf:215,pks:[[700,2,6],[1900,1,2]],shelf:-3,hi:9000,mech:[["k4",-1,0.028,1.2],["k1",-7,0.058,1.05]],ring:[-13,0.026,[[690,1,0.035],[1130,0.8,0.028],[1960,0.4,0.018]]],drive:1.7,dec:[0.07,0.032]},
 // ---- machine guns
 rpd:{src:"sks",sp:0.92,len:0.27,hold:0.022,tau:0.042,lc:90,crack:-4,crf:1700,snap:-8,blast:-3,bl:[200,4200],bt:0.03,punch:-3,f:[160,64],pt:0.042,thud:-1,tf:130,tt:0.05,pks:[[105,1,3],[380,1.4,5],[1400,1,3]],shelf:-3,hi:10000,mech:[["k2",-6,0.038,0.85],["k1",-10,0.068,1.2]],ring:[-21,0.05,[[2600,1,0.012],[3300,0.7,0.01]]],drive:2.3,dec:[0.11,0.052]},
 // held flat for as long as the gap between shots, so that they run into one another
 mg42:{src:"arm",sp:1.0,len:0.17,hold:0.052,tau:0.028,lc:110,real:-2,crack:-2,crf:2200,snap:-6,blast:-1,bl:[250,7000],bt:0.05,punch:-7,f:[190,90],thud:-4,tf:170,tt:0.045,two:["spr",1.12,-6,4500],pks:[[150,1,3],[900,1,3],[2600,1,4]],mech:[],buzz:[-7,190,0.06],drive:2.8,dec:[0.075,0.026]},
 bar:{src:"spr",sp:0.86,len:0.34,hold:0.022,tau:0.052,lc:75,crack:-3,crf:1600,snap:-7,blast:-2,bl:[150,4600],bt:0.035,punch:-1,f:[138,52],pt:0.055,thud:0,tf:108,tt:0.062,pks:[[85,1,5],[290,1.2,4],[1900,1,2]],shelf:-2,hi:10000,mech:[["k5",-7,0.055,0.75],["k4",-11,0.1,0.68]],drive:2.5,dec:[0.14,0.068]},
 // ---- bolt-action and sniper rifles
 intervention:{src:"tikka",sp:1.0,len:0.66,hold:0.046,tau:0.12,lc:62,crack:1,crf:2600,snap:-1,snf:3800,blast:0,bl:[130,10000],bt:0.07,punch:-1,f:[150,46],pt:0.085,thud:-1,tf:92,tt:0.1,two:["sav",0.8,-7,3000],late:[-12,0.085],pks:[[75,1,4],[520,1,3],[4200,1,4]],shelf:2.5,mech:[],ring:[-23,0.06,[[1820,1,0.12],[2730,0.6,0.09]]],drive:3,dec:[0.3,0.13]},
 barrett:{src:"tikka",sp:0.74,len:0.82,hold:0.065,tau:0.17,lc:38,crack:0,crf:1900,snap:-3,blast:2,bl:[70,7000],bt:0.11,punch:3,f:[115,31],pt:0.13,thud:3,tf:62,tt:0.15,two:["moss",0.66,-2,2200],late:[-7,0.07],pks:[[52,1,6],[180,1,4],[1800,0.8,3]],shelf:0,mech:[["k4",-13,0.14,0.55]],drive:3.6,dec:[0.4,0.17]},
 kar98k:{src:"tikka",sp:1.09,len:0.46,hold:0.05,tau:0.09,lc:90,crack:2,crf:2300,snap:-2,snf:3100,blast:0,bl:[220,7000],bt:0.045,punch:-1.5,f:[170,60],thud:-1,tf:125,tt:0.07,pks:[[130,1,3],[1100,1.4,5],[2900,1,3]],shelf:1,mech:[],drive:4.2,dec:[0.2,0.095]},
 mosin:{src:"mosin",sp:0.93,len:0.54,hold:0.034,tau:0.1,lc:65,crack:-1,crf:1700,snap:-5,blast:0,bl:[130,6000],bt:0.062,punch:0,f:[132,45],pt:0.08,thud:0,tf:95,tt:0.09,late:[-13,0.11],pks:[[88,1,5],[340,1.3,5],[1500,1,3]],shelf:-2,hi:10500,mech:[["k5",-15,0.12,0.7]],drive:2.8,dec:[0.24,0.11]},
 arisaka:{src:"ari",sp:1.02,len:0.42,hold:0.055,tau:0.09,lc:110,crack:1,crf:3000,snap:-1,snf:4200,blast:-0.5,bl:[300,9500],bt:0.038,punch:-2,f:[195,75],thud:-1.5,tf:165,tt:0.05,pks:[[210,1,3],[2000,1.3,4],[5000,1,4]],shelf:3,mech:[],ring:[-22,0.03,[[1450,1,0.07],[2900,0.5,0.05]]],drive:4.3,dec:[0.17,0.08]},
 // ---- shotguns
 m1014:{src:"nova",sp:1.08,len:0.36,hold:0.033,tau:0.058,lc:85,crack:-1,crf:2000,snap:-5,blast:0,bl:[170,6500],bt:0.045,punch:-2,f:[160,62],thud:-2,tf:125,tt:0.058,pks:[[135,1,4],[850,1.3,4],[2700,1,3]],mech:[["k3",-7,0.06,1.1],["k5",-10,0.11,1.0]],drive:3.3,dec:[0.14,0.068]},
 aa12:{src:"moss",sp:1.1,len:0.29,hold:0.022,tau:0.044,lc:75,crack:-5,crf:1500,snap:-10,blast:0,bl:[130,3800],bt:0.04,punch:0,f:[145,55],pt:0.045,thud:0,tf:110,tt:0.05,pks:[[90,1,4],[300,1.5,5],[1200,1,2]],shelf:-5,hi:6500,mech:[["k4",-6,0.05,0.8],["k2",-11,0.09,0.75]],drive:2.9,dec:[0.11,0.052]},
 doublebarrel:{src:"cd",sp:0.86,len:0.62,hold:0.042,tau:0.11,lc:55,crack:0,snap:-4,blast:1,bl:[100,7500],bt:0.075,punch:0,f:[125,42],pt:0.085,thud:1,tf:88,tt:0.095,two:["m12",0.9,-3,5000],late:[-9,0.021],pks:[[80,1,4],[420,1,3],[2000,1,3]],mech:[],drive:3.2,dec:[0.28,0.13]},
 m1897:{src:"m12",sp:0.9,len:0.48,hold:0.028,tau:0.076,lc:60,crack:-3,crf:1700,snap:-7,blast:0,bl:[110,4800],bt:0.062,punch:-1,f:[135,50],pt:0.07,thud:0,tf:102,tt:0.08,pks:[[100,1,4],[550,1.6,6],[1800,1,3]],shelf:-3,hi:8500,mech:[],ring:[-19,0.014,[[520,1,0.09],[880,0.6,0.06]]],drive:2.8,dec:[0.22,0.1]},
 ks23:{src:"moss",sp:0.69,len:0.7,hold:0.055,tau:0.14,lc:34,crack:-6,crf:1100,snap:-11,blast:2,bl:[60,2800],bt:0.1,punch:3,f:[92,28],pt:0.13,thud:3,tf:58,tt:0.14,two:["cd",0.7,-6,1800],late:[-10,0.05],pks:[[48,1,6],[140,1,4],[900,1,2]],shelf:-6,hi:5200,mech:[],drive:3.2,dec:[0.34,0.15]},
 // ---- pistols
 deagle:{src:"w94",sp:1.14,len:0.33,hold:0.02,tau:0.05,lc:85,crack:0,crf:2100,snap:-3,blast:-1,bl:[180,7500],bt:0.036,punch:-1,f:[165,56],pt:0.05,thud:-1,tf:122,tt:0.056,two:["colt",0.8,-6,3500],pks:[[105,1,4],[750,1.2,4],[2500,1,3]],mech:[["k5",-9,0.055,1.0],["k3",-13,0.085,1.1]],ring:[-22,0.04,[[1680,1,0.05],[2590,0.6,0.035]]],drive:2.7,dec:[0.13,0.065]},
 usp45:{src:"colt",sp:1.07,len:0.22,hold:0.012,tau:0.029,lc:130,crack:-3,crf:1900,snap:-7,blast:-5,bl:[260,5000],bt:0.022,punch:-5,f:[195,84],thud:-5,tf:165,tt:0.04,pks:[[165,1,3],[1300,1.3,4]],shelf:-2,hi:10500,mech:[["k1",-9,0.036,1.35]],drive:1.9,dec:[0.075,0.042]},
 m9:{src:"ppq",sp:1.07,len:0.2,hold:0.008,tau:0.023,lc:180,crack:0,crf:2500,snap:-5,snf:3300,blast:-6,bl:[420,7800],bt:0.016,punch:-8,f:[250,112],thud:-8,tf:230,pks:[[700,1.2,3],[3100,1.2,4]],shelf:2,mech:[["k2",-10,0.03,1.55],["k5",-15,0.05,1.7]],ring:[-22,0.025,[[2750,1,0.03],[4050,0.5,0.02]]],drive:1.8,dec:[0.062,0.034]},
 g18:{src:"ppq",sp:1.2,len:0.14,hold:0.007,tau:0.015,lc:240,crack:-1,crf:2700,snap:-6,blast:-7,bl:[600,6500],bt:0.011,punch:-10,f:[290,150],thud:-9,tf:290,tt:0.02,pks:[[1350,1.6,5],[2900,1,2]],shelf:-1,hi:12000,mech:[["k3",-9,0.012,2.0]],drive:2,dec:[0.042,0.022]},
 tt33:{src:"ppsh",sp:0.87,len:0.24,hold:0.01,tau:0.03,lc:150,crack:2,crf:2600,snap:-2,snf:4000,blast:-6,bl:[350,8500],bt:0.022,punch:-7,f:[220,90],thud:-7,tf:200,pks:[[360,1,3],[2200,1.4,5],[4600,1,3]],shelf:2,mech:[["k4",-11,0.04,1.5]],drive:2.2,dec:[0.085,0.048]},
 p38:{src:"sw",sp:1.1,len:0.21,hold:0.01,tau:0.027,lc:160,crack:-3,crf:2000,snap:-7,blast:-6,bl:[320,5600],bt:0.02,punch:-7,f:[215,96],thud:-6,tf:195,pks:[[480,1.5,5],[1750,1,3]],shelf:-2,hi:9500,mech:[["k4",-6,0.038,1.45],["k1",-12,0.07,1.6]],ring:[-19,0.04,[[1240,1,0.04],[2030,0.6,0.03]]],drive:1.8,dec:[0.07,0.04]},
};

function close(id,n){const g={...BASE,...G[id]};const [file,times]=SRC[g.src];const s=take(file)[0];
 for(let v=0;v<n;v++){reseed(7000+Object.keys(G).indexOf(id)*16+v);
  const t=onset(s,times[v%times.length]);const sp=g.sp*[1,0.978,1.024,0.99][v];const j=()=>rr(0.9,1.1);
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
  if(g.two){const [key,speed,db,cutoff]=g.two;const [f2,t2]=SRC[key];const s2=take(f2)[0];const at=onset(s2,t2[v%t2.length]);const d2=pitch(norm(cut(s2,at-0.0004,L_*speed+0.03)),speed);
   y=mix(g.len,[y,0],[norm(env(lp(hp(d2,g.lc*0.6),cutoff),0.0003,g.tau*1.2,g.hold)),db,0.0015]);}
  if(g.late)y=mix(g.len,[y,0],[lp(y,1400),g.late[0],g.late[1]*rr(0.9,1.1)]);
  y=sat(y,g.drive);
  const parts=[[y,0]];
  g.mech.forEach(([c,db,at,speed])=>parts.push([env(hp(pitch(C(c),speed*rr(0.96,1.05)),900),0.0008,0.035,0.015),db,at*rr(0.9,1.12)]));
  if(g.ring)parts.push([norm(modes(Math.min(g.len,0.24),g.ring[2].map(([f,a,tau])=>[f*rr(0.98,1.02),a*rr(0.7,1),tau]))),g.ring[0],g.ring[1]]);
  if(g.buzz){const [db,hz,tau]=g.buzz;const b=map(bp(noise(g.len),1500,0.6),(a,tt)=>a*Math.pow(0.5+0.5*Math.cos(2*Math.PI*hz*tt),6)*Math.exp(-tt/tau));parts.push([norm(b),db,0.006]);}
  y=mix(g.len,...parts);
  for(const [f,q,db] of g.pks)y=pk(y,f,q,db);
  y=hs(hp(y,Math.min(g.lc,95)*0.6),6000,g.shelf);if(g.hi<16000)y=lp(y,g.hi);
  const [from,tau]=g.dec;y=map(y,(a,tt)=>a*(tt<from?1:Math.exp(-(tt-from)/tau)));
  out(DIR,`shot_${id}_${v+1}`,y,-1.0,Math.min(0.045,g.len*0.2),0.0002);
 }}
for(const id of Object.keys(G))if(!ONLY||ONLY.includes(id))close(id,4);

// ---------- the two launchers, built the way the first five were
const swell=(x,att,hold,tau)=>map(x,(v,t)=>v*(t<att?(t/att)**2:t<att+hold?1:Math.exp(-(t-att-hold)/tau)));
const metal=(len,list)=>norm(modes(len,list));
const glide=(len,f0,f1,q=1.5)=>{const x=noise(len);const a=bp(x,f0,q),b=bp(x,(f0+f1)/2,q),c=bp(x,f1,q);return norm(map(a,(v,t,i)=>{const k=t/len*2;return k<1?v*(1-k)+b[i]*k:b[i]*(2-k)+c[i]*(k-1);}));};
if(!ONLY||ONLY.includes("launchers"))for(let v=1;v<=4;v++){const j=[1,0.97,1.03,0.99][v-1];
 // thumper: the air in one short wide barrel, "thoomp", with a low hollow note that hangs
 reseed(7900+v);out(DIR,`shot_thumper_${v}`,sat(mix(0.7,[norm(env(lp(noise(0.1),1300),0.0005,0.014)),-4],[metal(0.65,[[94*j,1,0.14],[187*j,0.45,0.08],[292*j,0.3,0.05],[610*j,0.08,0.03]]),0],
  [env(sweep(0.4,185*j,68,0.03),0.0015,0.09,0.012),0],[norm(env(bp(noise(0.45),235*j,3.5),0.008,0.11)),-4],[tick(1900,0.003),-12],[norm(env(lp(noise(0.5),600),0.03,0.12)),-14,0.02],[metal(0.3,[[1180,1,0.04],[1870,0.5,0.03]]),-23,0.006]),1.5),-1,0.14);
 // panzerschreck: the electric fuze snapping, the tube roaring, the motor tearing away
 reseed(7950+v);const crackle=map(hp(noise(1.6),1800),(a,t)=>a*Math.pow(Math.abs(Math.sin(2*Math.PI*(61*t+9*Math.sin(t*23)))),8));
 out(DIR,`shot_panzerschreck_${v}`,sat(mix(1.7,[tick(3000,0.004),-8],[tick(2000,0.007),-5,0.028],
  [norm(env(lp(hp(noise(0.5),120),6500),0.001,0.08,0.03)),0,0.05],[env(sweep(0.6,150*j,44,0.05),0.002,0.13,0.03),0,0.05],
  [swell(glide(1.6,700,3000*j,0.7),0.05,0.22,0.32),-2,0.06],[swell(norm(crackle),0.02,0.25,0.3),-9,0.07],[swell(norm(lp(noise(1.6),260)),0.04,0.2,0.4),-5,0.06],
  [metal(0.6,[[212*j,1,0.12],[447*j,0.5,0.08],[980,0.2,0.05]]),-13,0.05]),2.2),-1,0.45);}

// ---------- the Garand's empty clip leaving: a strike, a high ring, and the faint tick of it landing
if(!ONLY||ONLY.includes("ping")){reseed(7999);
 const ring=modes(0.6,[[2140,0.55,0.13],[3560,1,0.15],[3586,0.6,0.14],[5390,0.55,0.085],[7240,0.3,0.05],[9100,0.15,0.03]]);
 const y=mix(0.62,[tick(4500,0.0015),-6,0.045],[norm(ring),0,0.045],[clink(2450,0.012),-10,0.047],[clink(3900,0.03),-20,0.36],[clink(4350,0.02),-25,0.43]);
 out(DIR,"garand_ping_1",y,-3,0.08,0.0002);}
