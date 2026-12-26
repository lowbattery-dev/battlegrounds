// gun: [echo class, wanted loudness in the game (file loudness + level), dB over 200 ms]
const M=require("./meas.js");const fs=require("fs");
const want={scarh:["heavy",-16.7],acr:["rifle",-19.4],stg44:["rifle",-18.5],m1garand:["heavy",-15.6],gewehr43:["heavy",-16.3],m1carbine:["rifle",-19.8],fg42:["heavy",-17],
mp5:["smg",-21.6],ump45:["smg",-20.8],p90:["smg",-22.2],vector:["smg",-22],mp40:["smg",-21],thompson:["smg",-20.3],ppsh41:["smg",-21.8],type100:["smg",-21.8],sten:["smg",-21.4],
rpd:["heavy",-16.3],mg42:["heavy",-16.6],bar:["heavy",-15.7],
intervention:["sniper",-13.2],barrett:["sniper",-12],kar98k:["sniper",-14.3],mosin:["sniper",-13.8],arisaka:["sniper",-14.8],
m1014:["shotgun",-15.1],aa12:["shotgun",-15.4],doublebarrel:["shotgun",-13.6],m1897:["shotgun",-14.6],ks23:["shotgun",-13],
deagle:["heavy",-16.8],usp45:["smg",-21],m9:["smg",-22],g18:["smg",-22.8],tt33:["smg",-20.8],p38:["smg",-21.9],
thumper:["smg",-17.5],panzerschreck:["shotgun",-13]};
const rows={};for(const [id,[cls,w]] of Object.entries(want)){const r=[1,2,3,4].map(v=>M.measure(M.rd(`../out/shot_${id}_${v}.wav`)));
 const has=10*Math.log10(r.reduce((a,x)=>a+10**(x.loud/10),0)/4);let g=w-has;const short=g>0?g:0;g=Math.min(0,g);
 rows[id]=[cls,g.toFixed(1)];console.log(id.padEnd(14),cls.padEnd(8),"file",has.toFixed(1),"level",g.toFixed(1),"len",r[0].len,"centre",Math.round(r.reduce((a,x)=>a+x.centre,0)/4),short?"SHORT "+short.toFixed(1):"")}
fs.writeFileSync("rows.json",JSON.stringify(rows));
