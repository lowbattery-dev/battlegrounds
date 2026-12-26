// Pick each gun's level so that loudness ranks by size, then write the GUNS list into sfx.gd.
const M=require("./meas.js");const fs=require("fs");const [dir,sfx]=process.argv.slice(2);
// gun: class of echo, wanted loudness in dB over 200 ms
const want={kestrel:["rifle",-15],harrier:["rifle",-14.8],merlin:["rifle",-15.2],goshawk:["heavy",-12.8],lanner:["rifle",-15.4],saker:["rifle",-15],osprey:["rifle",-15.6],buzzard:["heavy",-12.5],vulture:["rifle",-14.2],peregrine:["rifle",-14],gyrfalcon:["rifle",-16],
shrike:["smg",-17.4],swift:["smg",-18.6],martin:["smg",-17],starling:["smg",-15.8],jay:["smg",-17.2],plover:["smg",-17.6],nightjar:["smg",-16.6],skylark:["smg",-17.4],kingfisher:["smg",-18],
condor:["heavy",-13.2],albatross:["heavy",-13],cassowary:["heavy",-12],gannet:["heavy",-14.2],
egret:["sniper",-11],ibis:["sniper",-10.3],heron:["sniper",-9.8],crane:["sniper",-11.3],
grouse:["shotgun",-10.2],bittern:["shotgun",-10.8],ptarmigan:["shotgun",-11.2],corncrake:["shotgun",-11.8],
finch:["smg",-20],wren:["smg",-18.6],rook:["smg",-17.8],robin:["smg",-16.2],raven:["sniper",-12.4],
petrel:["shotgun",-10],skua:["shotgun",-9.4],fulmar:["shotgun",-10.4],puffin:["smg",-13.5],crossbill:["",-20],talon:["",-21]};
let t=fs.readFileSync(sfx,"utf8");let list="",capped=[];
for(const [id,[cls,w]] of Object.entries(want)){let e=0,n=0;for(let v=1;;v++){const f=`${dir}/shot_${id}_${v}.wav`;if(!fs.existsSync(f))break;e+=Math.pow(10,M.measure(M.rd(f)).loud/10);n++;}
 const has=10*Math.log10(e/n);let g=w-3.5-(cls=="rifle"||cls=="smg"?1:0)-has;if(g>0){capped.push(id+" +"+g.toFixed(1));g=0;}list+=`\t&"${id}": [&"${cls}", ${g.toFixed(1)}],\n`;console.log(id.padEnd(12),n,has.toFixed(1),g.toFixed(1));}
t=t.replace(/(const GUNS := \{\n)[\s\S]*?(\n\}\n)/,(m,a,b)=>a+list.trimEnd()+b);fs.writeFileSync(sfx,t);console.log("could not reach:",capped.join(", "));
