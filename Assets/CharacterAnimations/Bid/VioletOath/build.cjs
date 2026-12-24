// Run with Node.js in this folder. Rebuild both XML clips and the portable viewer.
const fs=require('node:fs'),assert=require('node:assert/strict')
process.chdir(__dirname)
const src=fs.readFileSync('motion.js','utf8')
const {poses,cues,sample,cf,pt,at,inv,join,rot,I,O}=Function(src+';return {poses,cues,sample,cf,pt,at,inv,join,rot,I,O}')()
const root='HumanoidRootPart',neck=[[-1,0,0],[0,0,1],[0,1,0]]
const times=Array.from(new Set([...Array.from({length:151},(_,i)=>i/20),...poses.map(p=>p[0]),4.41,4.44,4.5,4.53,4.56,4.59])).sort((x,y)=>x-y)
const f=n=>Number(n.toFixed(7)),xml=(k,n,x)=>'<'+k+' name="'+n+'">'+x+'</'+k+'>'
const frame=a=>xml('CoordinateFrame','CFrame',[...a.p,...a.r.flat()].map((v,i)=>{let key=i<3?'XYZ'[i]:'R'+Math.floor((i-3)/3)+i%3;return '<'+key+'>'+f(v)+'</'+key+'>'}).join(''))
for(const custom of [false,true]){
 let id=0
 const name='VioletOath_'+(custom?'ShadowDummy':'R6')
 const item=(type,n,p='',children='')=>'<Item class="'+type+'" referent="RBX'+(++id)+'"><Properties>'+xml('string','Name',n)+p+'</Properties>'+children+'</Item>\n'
 const pose=(n,c,kids='')=>item('Pose',n,frame(c)+xml('float','Weight',1)+xml('token','EasingStyle',0)+xml('token','EasingDirection',0),kids)
 const bind={Torso:[cf(O,custom?I:neck),cf(O,custom?I:neck)],Head:[cf([0,1,0],neck),cf([0,-.5,0],neck)]}
 for(const side of [1,-1]){
  const pre=side>0?'Right ':'Left ',r=rot(side*90)
  bind[pre+'Arm']=custom?[cf([1.5*side,1,0]),cf([0,1,0])]:[cf([side,.5,0],r),cf([-.5*side,.5,0],r)]
  bind[pre+'Leg']=custom?[cf([.5*side,-1,0]),cf([0,1,0])]:[cf([side,-1,0],r),cf([.5*side,1,0],r)]
 }
 const keys=times.map(t=>{
  const parts=sample(t)
  function delta(n){
   const base=n==='Torso'?cf():parts.Torso,[c0,c1]=bind[n]
   const a=join(inv(join(base,c0)),join(parts[n],c1))
   const back=join(join(join(base,c0),a),inv(c1))
   const values=m=>[...m.p,...m.r.flat()]
   assert(values(back).every((v,i)=>Math.abs(v-values(parts[n])[i])<1e-6))
   if(t===0||t===7.5)assert(values(a).every((v,i)=>Math.abs(v-values(cf())[i])<1e-6))
   return a
  }
  const children=Object.keys(parts).filter(n=>n!=='Torso').map(n=>pose(n,delta(n))).join('')
  const mark=cues[t]?item('KeyframeMarker',cues[t],xml('string','Value','')):''
  return item('Keyframe',cues[t]||'Keyframe',xml('float','Time',t),pose(root,cf(),pose('Torso',delta('Torso'),children))+mark)
 }).join('')
 fs.writeFileSync(name+'.rbxmx','<roblox version="4">\n'+item('KeyframeSequence',name,xml('bool','Loop','false')+xml('token','Priority',2),keys)+'</roblox>\n')
 console.log(name,times.length,'keys | both rest endpoints and all joint transforms checked')
}
if(fs.existsSync('stage.html'))fs.writeFileSync('Watch.html',fs.readFileSync('stage.html','utf8').replace('/* MOTION */',()=>src))
