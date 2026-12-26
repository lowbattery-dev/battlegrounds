// Launchers, weapon handling, the new moves and world sounds. Synthesised, with a few recorded pump clacks.
const K_=require("./kit.js");const {D,R,N,rnd,rr,C,cloth,scrape,thunk,clink,tick,press,out}=K_;
const {zeros,gen,noise,lp,hp,bp,pk,hs,map,norm,env,mix,pitch,sat,sweep,modes,grains,reseed}=D;
const DIR=process.argv[2];require("fs").mkdirSync(DIR,{recursive:true});
const n=(name,x,db=-4,fout=0.05)=>out(DIR,name,x,db,fout);
let seed=4000;const s=()=>reseed(seed++);
const swell=(x,att,hold,tau)=>map(x,(v,t)=>v*(t<att?(t/att)**2:t<att+hold?1:Math.exp(-(t-att-hold)/tau)));
const metal=(len,list)=>norm(modes(len,list));
const pc=(name,speed)=>pitch(C(name),speed);
// a band of noise whose centre slides
const glide=(len,f0,f1,q=1.5)=>{const x=noise(len);const a=bp(x,f0,q),b=bp(x,(f0+f1)/2,q),c=bp(x,f1,q);return norm(map(a,(v,t,i)=>{const k=t/len*2;return k<1?v*(1-k)+b[i]*k:b[i]*(2-k)+c[i]*(k-1);}));};

// ---------- launchers: every variation is the same design with a new noise and a slight detune
for(let v=1;v<=4;v++){const j=[1,0.97,1.03,0.99][v-1];
 // petrel: a flat, hard bang and a short back-blast
 s();n(`shot_petrel_${v}`,sat(mix(1.1,[tick(1800,0.006),-2],[norm(env(lp(hp(noise(0.3),300),9000),0.0004,0.03,0.008)),0],[env(sweep(0.4,190*j,60,0.03),0.001,0.07,0.01),-2],
  [swell(glide(1.0,3400*j,900,0.8),0.015,0.08,0.17),-5,0.012],[norm(env(lp(noise(1.0),420),0.01,0.22,0.05)),-7],[metal(0.12,[[880*j,1,0.03],[1420*j,0.6,0.02]]),-19,0.01]),2.4),-1,0.25);
 // skua: a deeper double boom, then the motor hissing away
 s();n(`shot_skua_${v}`,sat(mix(1.6,[tick(1200,0.008),-4],[norm(env(lp(noise(0.4),2600),0.0006,0.06,0.012)),0],[env(sweep(0.6,130*j,38,0.05),0.002,0.13,0.02),0],
  [norm(env(lp(noise(0.3),700),0.003,0.07)),-3,0.075],[swell(glide(1.5,1500*j,2600,0.7),0.12,0.12,0.4),-6,0.07],[swell(norm(lp(noise(1.5),300)),0.05,0.15,0.35),-5,0.05],[norm(env(hp(noise(1.2),5000),0.1,0.3)),-18,0.1]),2.3),-1,0.4);
 // fulmar: a soft ejection pop, a beat, then the motor lights and screams off
 s();n(`shot_fulmar_${v}`,sat(mix(1.7,[thunk(120*j,0.04),-4],[norm(env(lp(noise(0.2),1400),0.001,0.03)),-5],
  [tick(2500,0.008),-6,0.16],[swell(glide(1.45,900,4200*j,1.1),0.09,0.18,0.45),0,0.16],[env(sweep(0.5,95,55,0.1),0.02,0.14),-6,0.16],[swell(norm(map(sweep(1.45,1100*j,2500*j,0.4),(a,t)=>a*(0.7+0.3*Math.sin(t*2*Math.PI*47)))),0.12,0.1,0.35),-15,0.18],[swell(norm(lp(noise(1.45),380)),0.05,0.2,0.4),-7,0.17]),1.9),-1,0.45);
 // puffin: the hollow thump of a grenade leaving a wide tube
 s();n(`shot_puffin_${v}`,sat(mix(0.55,[norm(env(lp(noise(0.1),1800),0.0005,0.012)),-3],[metal(0.5,[[128*j,1,0.09],[262*j,0.55,0.055],[405*j,0.25,0.035]]),0],[env(sweep(0.3,210*j,85,0.025),0.001,0.06,0.008),-1],
  [norm(env(bp(noise(0.3),330*j,2.5),0.004,0.07)),-6],[tick(2600,0.003),-9],[metal(0.3,[[910,1,0.05],[1490,0.5,0.03]]),-21,0.004]),1.6),-1,0.12);
 // crossbill: a taut string slapping, the limbs ringing, the trigger's snap
 s();{const str=metal(0.4,[[112*j,1,0.075],[224*j,0.7,0.05],[338*j,0.55,0.038],[455*j,0.35,0.028],[690*j,0.2,0.018]]);
  n(`shot_crossbill_${v}`,sat(mix(0.42,[tick(2200,0.004),0],[norm(env(bp(noise(0.1),1700,1.2),0.0003,0.01)),-2],[map(str,(a,t)=>a*(1+0.6*Math.sin(t*2*Math.PI*31))),-3,0.003],
   [metal(0.2,[[1330*j,1,0.035],[2210*j,0.5,0.022]]),-12,0.004],[thunk(170,0.025),-7,0.008],[norm(env(glide(0.18,4200,1500),0.01,0.05)),-14,0.01]),1.5),-1,0.1);}
 // talon: a heavy spring letting go, with its wobble
 s();{const boing=norm(map(sweep(0.35,520*j,300*j,0.06),(a,t)=>Math.sin(Math.asin(Math.max(-1,Math.min(1,a)))*2.2+1.5*Math.sin(t*2*Math.PI*63))*Math.exp(-t/0.06)));
  n(`shot_talon_${v}`,mix(0.36,[tick(2600,0.004),0],[pc("k2",1.5),-4],[thunk(230*j,0.022),-3,0.004],[boing,-6,0.008],[metal(0.3,[[1870*j,1,0.06],[3140*j,0.5,0.035]]),-11,0.006],[norm(env(glide(0.2,2500,5200),0.006,0.05)),-13,0.012]),-1,0.08);}}

// ---------- handling. Each starts with its main knock, so it lands when it is called.
const click=(f,tau)=>norm(mix(0.06,[tick(f*1.4,0.0015),-3],[clink(f,tau),-5],[norm(env(bp(noise(0.05),f*0.6,1),0.0004,0.004)),0]));
s();n("mag_out_light_1",mix(0.4,[click(3300,0.01),-2],[scrape(0.09,2800,1400),-12,0.018],[pc("k2",1.35),-6,0.085],[thunk(240,0.018),-10,0.09],[cloth(0.22,1400,0.04,0.05),-17,0.1]),-6);
s();n("mag_in_light_1",press(mix(0.4,[scrape(0.05,1500,2900),-10],[pc("k1",1.4),-4,0.045],[thunk(210,0.025),-2,0.05],[click(2700,0.018),-7,0.052],[cloth(0.2,1500,0.02,0.04),-20,0.1])),-4);
s();n("slide_back_1",mix(0.3,[pc("k2",1.45),-2],[scrape(0.06,3200,1900,1500),-10,0.01],[click(3600,0.02),-5,0.07],[metal(0.1,[[3900,1,0.02],[5300,0.5,0.012]]),-16,0.072]),-4);
s();n("slide_home_1",press(mix(0.3,[pc("k3",1.4),0],[click(2900,0.025),-4,0.012],[thunk(300,0.014),-6,0.012],[metal(0.15,[[2450,1,0.035],[3700,0.6,0.02]]),-14,0.014])),-3);
s();n("mag_out_heavy_1",press(mix(0.6,[thunk(160,0.03),-4],[pc("k4",0.75),-3],[scrape(0.16,1300,600),-9,0.05],[thunk(105,0.05),-2,0.2],[metal(0.3,[[620,1,0.07],[990,0.6,0.05],[1710,0.3,0.03]]),-13,0.2],[cloth(0.3,700,0.05,0.08),-14,0.22])),-3,0.12);
s();n("mag_in_heavy_1",press(mix(0.55,[scrape(0.07,600,1500),-10],[thunk(92,0.07),0,0.06],[pc("k3",0.7),-1,0.058],[metal(0.3,[[480,1,0.09],[830,0.7,0.06],[1390,0.4,0.04]]),-10,0.062],[pc("k5",0.85),-10,0.19],[thunk(130,0.025),-12,0.19]),2.6),-2,0.12);
s();n("bolt_heavy_1",press(mix(0.6,[pc("k4",0.8),-2],[scrape(0.11,1800,900,700),-9,0.02],[thunk(150,0.035),-7,0.12],[pc("k5",0.72),0,0.2],[thunk(100,0.06),-2,0.205],[metal(0.35,[[540,1,0.11],[1180,0.7,0.08],[1960,0.4,0.05]]),-11,0.208])),-2,0.12);
s();n("handle_pull_1",mix(0.35,[click(2400,0.014),-4],[scrape(0.13,1600,2600,1300),-6,0.012],[pc("k1",1.1),-4,0.13],[metal(0.15,[[1650,1,0.04],[2790,0.5,0.025]]),-15,0.135]),-5);
s();n("handle_home_1",press(mix(0.35,[pc("k3",1.1),0],[thunk(190,0.025),-5,0.006],[metal(0.25,[[1540,1,0.06],[2380,0.7,0.045],[3610,0.4,0.025]]),-12,0.008])),-3);
s();n("catch_slap_1",press(mix(0.4,[norm(env(bp(noise(0.1),1300,0.8),0.0004,0.012)),-1],[thunk(170,0.022),-3],[pc("k3",1.2),-2,0.018],[metal(0.28,[[1420,1,0.07],[2240,0.7,0.05],[3350,0.4,0.03]]),-9,0.02]),2.5),-2);
[1,2,3].forEach(v=>{s();n(`shell_in_${v}`,mix(0.28,[click(1900+v*150,0.012),-4],[scrape(0.06,900+v*80,1900),-7,0.006],[pc("k2",0.95+v*0.04),-5,0.07],[thunk(200+v*15,0.022),-3,0.072],[cloth(0.15,1300,0.02,0.03),-20,0.08]),-5);});
s();n("pump_back_1",press(mix(0.3,[pc("k4",1),0],[scrape(0.09,2200,1100,1100),-9,0.02],[thunk(160,0.03),-6,0.08],[pc("k2",0.9),-6,0.085])),-2);
s();n("pump_home_1",press(mix(0.3,[scrape(0.06,1100,2300,1100),-10],[pc("k5",1),0,0.035],[thunk(135,0.04),-4,0.04],[metal(0.2,[[980,1,0.05],[1760,0.5,0.03]]),-15,0.042])),-2);
s();n("break_open_1",mix(0.55,[click(2200,0.02),-2],[pc("k2",0.85),-4,0.03],[scrape(0.12,900,500),-14,0.07],[thunk(140,0.04),-3,0.17],[metal(0.35,[[720,1,0.09],[1330,0.5,0.06],[2480,0.3,0.03]]),-12,0.172]),-4,0.1);
s();n("break_shut_1",press(mix(0.5,[thunk(115,0.055),0],[pc("k3",0.8),-1],[click(2600,0.02),-6,0.014],[metal(0.4,[[660,1,0.13],[1210,0.7,0.09],[2050,0.4,0.05]]),-11,0.003]),2.5),-2,0.1);
const brass=(f)=>metal(0.16,[[f,1,0.04],[f*1.53,0.7,0.03],[f*2.21,0.35,0.02]]);
s();n("shells_out_1",mix(0.55,[pc("k1",0.95),-5],[thunk(230,0.02),-7],[scrape(0.07,1200,2400),-13,0.01],[norm(env(bp(noise(0.1),900,2),0.001,0.015)),-6,0.07],[norm(modes(0.1,[[760,1,0.018],[1420,0.5,0.012]])),-5,0.19],[norm(modes(0.1,[[690,1,0.02],[1310,0.5,0.012]])),-7,0.25],[brass(2600),-18,0.2],[brass(2300),-20,0.33]),-6,0.1);
s();n("cover_open_1",mix(0.5,[click(2000,0.018),-3],[pc("k4",0.9),-5,0.02],[scrape(0.14,700,1400,500),-14,0.04],[thunk(180,0.035),-6,0.19],[metal(0.3,[[1080,1,0.05],[1730,0.6,0.04],[2900,0.35,0.025]]),-11,0.19]),-4,0.1);
s();n("cover_shut_1",press(mix(0.45,[thunk(125,0.05),0],[pc("k5",0.8),-2],[metal(0.35,[[590,1,0.08],[1020,0.8,0.06],[1870,0.5,0.04],[3150,0.25,0.02]]),-8],[click(2300,0.02),-8,0.03]),2.6),-2,0.1);
s();{const links=[0,1,2,3,4,5,6,7].map(i=>[brass(2100+rnd()*1600),-8-rnd()*7,0.01+i*0.045+rnd()*0.018]);
 n("belt_lay_1",mix(0.55,[thunk(200,0.02),-5],[cloth(0.45,900,0.05,0.15),-13],...links,[pc("k2",1.1),-10,0.38],[thunk(160,0.025),-8,0.385]),-6,0.1);}
s();n("cylinder_open_1",mix(0.35,[click(3100,0.014),-1],[pc("k1",1.6),-6,0.03],[metal(0.2,[[1900,1,0.05],[3020,0.5,0.03]]),-12,0.05],[thunk(260,0.015),-9,0.05]),-6);
s();n("cylinder_shut_1",press(mix(0.3,[click(2700,0.02),0],[thunk(220,0.022),-2],[pc("k2",1.5),-5,0.008],[metal(0.25,[[1500,1,0.07],[2550,0.6,0.045]]),-12,0.004])),-4);
[1,2].forEach(v=>{s();n(`round_in_${v}`,mix(0.2,[click(3400+v*260,0.012),-3],[scrape(0.05,1800,3000+v*200),-10,0.008],[click(2500+v*180,0.016),0,0.058],[thunk(330,0.01),-9,0.06]),-8,0.03);});
[1,2].forEach(v=>{s();const hits=[[0,0],[0.035,-4],[0.075,-2],[0.14,-9],[0.19,-8],[0.27,-14],[0.34,-17]].map(([at,db])=>[brass(2300+rnd()*1500),db,at+rnd()*0.012]);
 n(`casings_drop_${v}`,mix(0.55,...hits,[tick(5000,0.0015),-10]),-7,0.1);});
s();n("bolt_up_1",mix(0.2,[click(2100,0.018),-2],[pc("k2",1.2),-3,0.008],[thunk(250,0.015),-8,0.01]),-5);
s();n("bolt_back_1",mix(0.3,[scrape(0.11,1500,2500,1400),-4],[pc("k4",1.15),-2,0.1],[thunk(190,0.022),-6,0.105],[metal(0.15,[[1850,1,0.035],[2960,0.5,0.02]]),-15,0.106]),-4);
s();n("bolt_home_1",press(mix(0.3,[scrape(0.085,2500,1400,1400),-6],[pc("k5",1.15),0,0.075],[thunk(170,0.025),-6,0.08])),-3);
s();n("bolt_down_1",press(mix(0.22,[pc("k3",1.35),-1],[click(2500,0.022),-3,0.012],[thunk(230,0.018),-6,0.012],[metal(0.15,[[2050,1,0.04],[3300,0.5,0.022]]),-14,0.014])),-4);
s();n("rocket_in_1",press(mix(0.75,[scrape(0.3,500,1100,300),-7],[metal(0.3,[[310,1,0.06],[640,0.4,0.04]]),-12],[thunk(105,0.06),0,0.3],[pc("k4",0.7),-3,0.3],[metal(0.4,[[360,1,0.12],[725,0.6,0.07],[1520,0.3,0.04]]),-9,0.302],[click(2000,0.016),-9,0.47],[cloth(0.3,800,0.05,0.07),-17,0.4])),-3,0.15);
s();n("tube_drop_1",mix(0.85,[thunk(150,0.04),-5],[metal(0.5,[[240,1,0.13],[515,0.7,0.09],[870,0.4,0.06],[1630,0.2,0.03]]),0],[cloth(0.3,800,0.03,0.07),-13],[thunk(110,0.05),-6,0.26],[metal(0.4,[[252,1,0.08],[540,0.6,0.05],[910,0.3,0.03]]),-7,0.26],[metal(0.2,[[264,1,0.05],[570,0.5,0.03]]),-14,0.41],[grains(0.3,25,0,0.12,0.006,0.05),-18,0.27]),-6,0.2);
s();n("tube_shoulder_1",mix(0.55,[cloth(0.4,700,0.05,0.09),-5],[thunk(120,0.045),-3,0.09],[metal(0.35,[[290,1,0.07],[610,0.4,0.04]]),-12,0.09],[pc("k1",0.85),-9,0.2],[click(1900,0.02),-12,0.31]),-6,0.12);
s();{const creak=norm(map(bp(noise(0.55),780,9),(a,t)=>a*Math.pow(0.5+0.5*Math.sin(2*Math.PI*(28*t+40*t*t)),4)*Math.min(1,t/0.05)));
 n("string_draw_1",mix(0.72,[creak,-5],[norm(env(sweep(0.55,90,190,0.3),0.2,0.2,0.2)),-16],[cloth(0.4,1100,0.1,0.1),-17],[click(2300,0.022),-1,0.55],[thunk(200,0.022),-5,0.552],[metal(0.15,[[340,1,0.04],[680,0.5,0.025]]),-11,0.555]),-5,0.1);}
s();n("bolt_lay_1",mix(0.3,[norm(env(bp(noise(0.08),1500,1),0.0005,0.008)),-2],[metal(0.15,[[640,1,0.03],[1390,0.5,0.018]]),-5],[scrape(0.09,1200,2000),-11,0.02],[click(2800,0.012),-8,0.13]),-7);
s();n("blade_in_1",press(mix(0.55,[scrape(0.19,2600,5200,2200),-6],[metal(0.3,[[3420,0.5,0.08],[5230,0.3,0.05]]),-17,0.03],[thunk(180,0.028),-3,0.2],[pc("k3",1.3),-2,0.2],[metal(0.3,[[1180,1,0.08],[2870,0.6,0.05],[4410,0.3,0.03]]),-9,0.202]),2),-4,0.1);
const raise=(name,cl,knock,f,tau,db,len,at)=>{s();n(name,mix(len,[cloth(len*0.75,cl,len*0.15,len*0.16),-7],[pc("k1",f),-10,at*0.35],[pc("k2",f*1.05),knock,at],[thunk(190*f,tau),knock-7,at+0.002],[clink(2000*f,0.025),-19,at]),db,len*0.15);};
raise("raise_light_1",1900,-3,1.35,0.02,-7,0.36,0.17);raise("raise_heavy_1",850,-2,0.72,0.045,-3,0.75,0.45);
s();n("lower_1",mix(0.36,[cloth(0.3,1100,0.05,0.07),-3],[pc("k1",0.8),-15,0.14],[thunk(160,0.02),-17,0.15]),-10,0.08);
[1,2].forEach(v=>{s();n(`scope_in_${v}`,mix(0.26,[cloth(0.2,1500+v*200,0.05,0.04),-4],[norm(env(sweep(0.16,260+v*20,520,0.07),0.05,0.04)),-17],[click(3000,0.01),-9,0.14]),-9,0.05);
 s();n(`scope_out_${v}`,mix(0.22,[cloth(0.18,1100+v*180,0.035,0.035),-3],[norm(env(sweep(0.12,480,240+v*15,0.06),0.02,0.04)),-18],[click(2400,0.008),-14,0.05]),-10,0.05);});
s();n("dry_fire_light_1",mix(0.09,[click(4100,0.008),0],[thunk(420,0.006),-13]),-5,0.02);
s();n("dry_fire_light_2",mix(0.09,[click(4450,0.007),0],[thunk(460,0.006),-13]),-5,0.02);
// the grenade tube's own: a fat cartridge and a long, loose slide
s();n("shell_in_puffin_1",press(mix(0.45,[click(1100,0.02),-4],[scrape(0.11,500,1000),-7,0.01],[thunk(110,0.05),0,0.13],[metal(0.3,[[330,1,0.08],[705,0.5,0.05]]),-9,0.132])),-3,0.1);
s();n("pump_back_puffin_1",press(mix(0.42,[pc("k4",0.72),-2],[scrape(0.17,1100,500,500),-7,0.02],[thunk(100,0.055),-2,0.17],[metal(0.25,[[275,1,0.07],[590,0.5,0.04]]),-9,0.172])),-2,0.1);
s();n("pump_home_puffin_1",press(mix(0.42,[scrape(0.11,500,1200,500),-8],[pc("k5",0.7),0,0.09],[thunk(88,0.065),-1,0.095],[metal(0.25,[[300,1,0.08],[660,0.6,0.05]]),-9,0.097])),-2,0.1);

// ---------- moves
[1,2].forEach(v=>{s();n(`dive_${v}`,mix(0.7,[swell(glide(0.4,500,1300+v*150,0.8),0.14,0.04,0.08),-7],[cloth(0.4,800+v*120,0.12,0.09),-2],[pc("k1",0.7),-13,0.2],[pc("k2",0.8),-17,0.34],[grains(0.2,30,0,0.12,0.006,0.05),-18,0.3]),-6,0.15);});
[1,2,3].forEach(v=>{s();n(`knife_swing_${v}`,mix(0.3,[swell(glide(0.24,900+v*120,4200+v*200,2),0.09,0.015,0.035),0],[cloth(0.2,900,0.05,0.04),-10],[metal(0.2,[[5200+v*300,1,0.05]]),-27,0.05]),-6,0.06);});
[1,2,3].forEach(v=>{s();const wet=norm(map(bp(noise(0.2),800+v*110,1.5),(a,t)=>a*(0.45+0.55*Math.abs(Math.sin(t*2*Math.PI*(47+v*5))))*Math.exp(-t/0.045)));
 n(`knife_hit_${v}`,sat(mix(0.34,[tick(2800,0.003),-6],[norm(env(lp(noise(0.14),800),0.0006,0.025)),0],[thunk(105+v*12,0.035),-1],[wet,-4,0.008],[cloth(0.2,1300,0.01,0.04),-11,0.02]),1.8),-2,0.08);});
s();n("grenade_pin_1",mix(0.5,[click(3600,0.02),-2],[metal(0.3,[[4180,1,0.09],[6020,0.5,0.05],[2760,0.4,0.06]]),-10,0.006],[scrape(0.06,3000,4500),-10,0.02],[click(2400,0.02),0,0.17],[metal(0.3,[[3150,1,0.07],[5480,0.6,0.04]]),-9,0.175],[cloth(0.3,1100,0.05,0.07),-17,0.2]),-5,0.1);
[1,2].forEach(v=>{s();n(`grenade_throw_${v}`,mix(0.4,[cloth(0.3,900+v*200,0.08,0.06),0],[swell(glide(0.25,600,2200+v*250,1.3),0.11,0.01,0.04),-7,0.06],[click(2600,0.012),-13,0.02]),-7,0.08);});
[1,2,3].forEach(v=>{s();const f=520+v*70;const knock=()=>mix(0.2,[tick(2200,0.002),-7],[thunk(150+v*15,0.02),-2],[metal(0.2,[[f,1,0.028],[f*2.13,0.7,0.02],[f*3.7,0.4,0.012]]),0]);
 n(`grenade_bounce_${v}`,mix(0.3,[knock(),0],[knock(),-13,0.075+v*0.008]),-3,0.06);});

// ---------- explosions: crack, a pressure hit that falls away, then debris
[1,2,3].forEach(v=>{s();const L_=2.3;const roll=norm(map(lp(noise(L_),420+v*60),(a,t)=>a*(1+0.5*Math.sin(t*2*Math.PI*(6+v))*Math.exp(-t))));
 const y=mix(L_,[norm(env(hp(noise(0.12),1500),0.0003,0.016,0.006)),-2],[norm(env(lp(hp(noise(0.9),100),5200-v*400),0.001,0.11,0.025)),0],[env(sweep(L_,110+v*9,30,0.11),0.002,0.33,0.03),1],
  [norm(env(roll,0.012,0.5,0.05)),-3],[norm(env(lp(noise(L_),130),0.005,0.6)),-5],[norm(hp(grains(L_,240,0.09,1.5,0.006,0.42),900)),-13],[norm(bp(grains(L_,60,0.25,1.7,0.02,0.5),500,0.8)),-12]);
 n(`explosion_${v}`,hs(sat(y,3),5000,-2),-0.5,0.6);
 s();const far=mix(2.6,[norm(env(lp(lp(noise(0.8),500),700),0.012,0.16,0.04)),0],[env(sweep(2.6,75,32,0.2),0.015,0.45,0.05),-1],[norm(env(lp(noise(2.6),230),0.1,0.75,0.1)),-3],[norm(env(lp(noise(1.5),340),0.05,0.3)),-9,0.35+v*0.07],[norm(env(lp(noise(1.5),250),0.08,0.35)),-12,0.8+v*0.09]);
 n(`explosion_far_${v}`,sat(far,1.8),-2,0.8);});

// ---------- loops: the end is faded into the start so they join without a click
const seamless=(x,over)=>{const o=N(over),len=x.length-o,y=x.slice(0,len);for(let i=0;i<o;i++){const k=i/o;y[i]=x[i]*Math.sin(k*Math.PI/2)+x[len+i]*Math.cos(k*Math.PI/2);}return y;};
const loop=(name,x,db)=>{const c=D.clean(x);const flat=D.hp(c,30);D.write(`${DIR}/${name}.wav`,[norm(seamless(flat,0.25),db)]);};
s();{const L_=1.75;const flame=norm(map(bp(noise(L_),900,0.5),(a,t)=>a*(0.75+0.25*Math.sin(t*2*Math.PI*29))));
 loop("rocket_fly_1",mix(L_,[flame,0],[norm(bp(noise(L_),3200,0.9)),-9],[norm(lp(noise(L_),260)),-4],[grains(L_,260,0,L_,0.004,99),-17]),-4);}
s();{const L_=1.25;const rotor=gen(L_,t=>{let a=0;for(let h=1;h<=9;h++)a+=Math.sin(2*Math.PI*96*h*t+h)/h+Math.sin(2*Math.PI*104*h*t+h*2)/h*0.8;return a;});
 const chop=map(bp(noise(L_),1900,0.8),(a,t)=>a*Math.pow(0.5+0.5*Math.sin(2*Math.PI*48*t),3));
 // whole cycles in one second, so the tones meet themselves at the join
 const c=norm(mix(1,[norm(rotor),0],[norm(gen(1,t=>Math.sin(2*Math.PI*1152*t)*(0.8+0.2*Math.sin(2*Math.PI*8*t)))),-19]));
 const air=seamless(norm(chop),0.25);D.write(`${DIR}/drone_fly_1.wav`,[norm(mix(1,[c,0],[air,-9]),-5)]);}
s();{const dying=norm(map(sweep(1.5,330,70,0.45),(a,t)=>Math.tanh(a*3)*(0.6+0.4*Math.sign(Math.sin(2*Math.PI*(34*t-9*t*t))))*Math.exp(-t/0.6)));
 n("drone_down_1",sat(mix(1.7,[tick(1800,0.006),0],[norm(env(lp(hp(noise(0.3),200),5000),0.0005,0.05)),-1],[dying,-6,0.02],[metal(0.5,[[760,1,0.1],[1870,0.6,0.06],[3100,0.4,0.04]]),-10,0.015],[grains(0.8,60,0,0.45,0.008,0.15),-11,0.1],[thunk(110,0.07),-4,0.95],[metal(0.4,[[430,1,0.08],[1180,0.5,0.05]]),-9,0.955],[grains(0.4,35,0,0.2,0.006,0.08),-13,0.97]),1.8),-2,0.2);}

// ---------- tones and breath
const tone=(f,len,att,rel)=>gen(len,t=>(Math.sin(2*Math.PI*f*t)+0.25*Math.sin(4*Math.PI*f*t))*Math.min(1,t/att,(len-t)/rel));
s();n("beep_1",tone(2900,0.055,0.002,0.008),-5,0.006);
s();n("lock_seek_1",map(tone(1180,0.06,0.004,0.02),(a,t)=>a*Math.exp(-t/0.05)),-7,0.008);
s();n("lock_on_1",tone(1760,0.4,0.004,0.006),-7,0.004);
const breath=(len,f0,f1,att,tau)=>norm(env(mix(len,[glide(len,f0,f1,1.1),0],[bp(noise(len),f0*2.6,2),-13],[lp(noise(len),500),-16]),att,tau));
s();n("breath_in_1",swell(breath(0.75,700,1500,0.001,9),0.45,0.02,0.07),-7,0.12);
s();n("breath_out_1",swell(breath(1.0,1300,500,0.001,9),0.09,0.08,0.22),-7,0.25);
[1,2,3,4].forEach(v=>{s();n(`crawl_${v}`,mix(0.6,[swell(glide(0.45,500+v*90,1100-v*60,0.8),0.14,0.05,0.09),-3],[cloth(0.35,900+v*150,0.1,0.09),-2,0.05],[thunk(100+v*8,0.04),-8,0.02+v*0.01],[grains(0.4,110,0.03,0.33,0.004,0.3),-15],[pc(v%2?"k1":"k2",0.75),-22,0.2+v*0.02]),-6,0.15);});

// ---------- armoury
s();n("armoury_open_1",mix(0.65,[click(1700,0.025),-4],[thunk(130,0.05),-3],[pc("k4",0.7),-7,0.02],[scrape(0.2,500,1500,250),-9,0.06],[thunk(105,0.06),-2,0.28],[metal(0.45,[[410,1,0.1],[870,0.6,0.07],[1530,0.3,0.04]]),-10,0.282]),-4,0.15);
s();n("armoury_pick_1",mix(0.18,[click(2600,0.018),-2],[norm(modes(0.12,[[1150,1,0.025],[2300,0.35,0.015]])),-5,0.004],[thunk(240,0.012),-9]),-6,0.03);
s();n("armoury_take_1",press(mix(0.55,[pc("k3",0.95),-2],[thunk(150,0.035),-3],[cloth(0.3,1100,0.04,0.07),-9,0.03],[pc("k5",1.05),0,0.17],[thunk(125,0.045),-4,0.175],[metal(0.3,[[1320,1,0.07],[2110,0.6,0.05]]),-14,0.178],[norm(modes(0.25,[[880,1,0.06],[1320,0.6,0.05]])),-12,0.18])),-3,0.12);
