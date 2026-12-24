// Violet Oath | Bid • R6. Right-handed, Y up, facing -Z. Angles in degrees.
// time, torso offset, torso YXZ, head YXZ, sword arm YXZ, free arm YXZ, stance
const poses=[
[0,0,0,0, 0,0,0, 0,0,0, 0,0,0, 0,0,0,0],
[.45,.04,-.04,0, -12,-3,-2, 10,-8,0, -14,10,8, 4,-5,-9,.12],
[1.05,.14,-.19,.1, -32,-13,-6, 22,-20,3, -38,21,19, 12,34,-9,1],
[1.48,.18,-.21,.14, -39,-16,-7, 28,-16,4, -44,26,25, 22,44,-11,1],
[1.91,.08,-.06,.04, -23,-3,-5, 10,3,2, -20,61,16, 14,16,-35,1],
[2.36,-.04,.01,0, 9,8,1, -15,12,-3, 5,85,-6, -5,-18,-46,1],
[2.94,-.05,.03,0, 14,11,3, -19,10,-5, 9,90,-11, -7,-20,-37,1],
[3.66,-.04,.02,0, 15,9,4, -13,-2,-6, 7,88,-10, -15,-9,-31,1],
[4.14,.08,-.09,.07, -10,14,7, 12,-10,-4, -7,111,2, -14,26,-20,1],
[4.35,.12,-.13,.09, -18,16,9, 15,-16,-6, -12,118,6, -18,43,-14,1],
[4.47,0,-.18,-.12, 8,-6,1, -4,-12,0, 9,66,-9, 0,3,-36,1],
[4.61,-.1,-.42,-.31, 34,-35,-8, -21,-9,10, 4,15,5, -18,-33,-50,1],
[4.78,-.12,-.46,-.34, 38,-39,-9, -22,-11,9, 4,21,7, -14,-40,-45,1],
[5.23,-.1,-.4,-.27, 33,-33,-7, -26,1,8, 3,18,8, -17,-34,-38,1],
[5.95,-.07,-.27,-.15, 23,-22,-6, -20,9,6, 1,18,12, -13,-26,-24,1],
[6.57,0,-.06,0, 7,-4,-3, -5,3,2, -11,6,14, 0,-6,-11,1],
[7.02,.02,-.02,0, -7,1,1, 7,-5,-1, -8,2,6, 0,2,-6,.45],
[7.5,0,0,0, 0,0,0, 0,0,0, 0,0,0, 0,0,0,0]]
const cues={0:'Ready',1.05:'Seal',1.91:'Draw',2.36:'Charge',4.14:'Focus',4.47:'Release',4.61:'Impact',5.23:'Recover',6.57:'Settle',7.5:'End'}
const {PI,sin,cos,sqrt,min,max,abs,pow,exp}=Math,rad=PI/180,TAU=PI*2,
clip=x=>min(1,max(0,x)),smooth=x=>clip(x)**2*(3-2*clip(x)),s=(a,b,t)=>smooth((t-a)/(b-a)),
add=(a,b)=>a.map((v,i)=>v+b[i]),mul=(a,n)=>a.map(v=>v*n),sub=(a,b)=>add(a,mul(b,-1)),
dot=(a,b)=>a.reduce((n,v,i)=>n+v*b[i],0),cross=([a,b,c],[x,y,z])=>[b*z-c*y,c*x-a*z,a*y-b*x],
norm=a=>mul(a,1/Math.hypot(...a)),mv=(m,v)=>m.map(row=>dot(row,v)),tr=m=>m[0].map((_,i)=>m.map(r=>r[i])),
mm=(a,b)=>a.map(r=>mv(tr(b),r)),rx=a=>[[1,0,0],[0,cos(a),-sin(a)],[0,sin(a),cos(a)]],
ry=a=>[[cos(a),0,sin(a)],[0,1,0],[-sin(a),0,cos(a)]],rz=a=>[[cos(a),-sin(a),0],[sin(a),cos(a),0],[0,0,1]],
rot=(y=0,x=0,z=0)=>mm(ry(y*rad),mm(rx(x*rad),rz(z*rad))),I=rot(),O=[0,0,0],
cf=(p=O,r=I)=>({p,r}),pt=(a,b)=>add(a.p,mv(a.r,b)),join=(a,b)=>cf(pt(a,b.p),mm(a.r,b.r)),
inv=a=>cf(mv(tr(a.r),mul(a.p,-1)),tr(a.r)),at=(a,p,r)=>join(a,cf(p,r))
function sample(t){
 let i=1;while(i<poses.length-1&&t>poses[i][0])i++
 const a=poses[i-1],b=poses[i],l=poses[max(0,i-2)],h=poses[min(i+1,poses.length-1)],d=b[0]-a[0],u=clip((t-a[0])/d)
 let row=a.map((v,j)=>{
  const tangent=(x,y,z)=>{let p=(y[j]-x[j])/(y[0]-x[0]),q=(z[j]-y[j])/(z[0]-y[0]); return p*q>0?2*p*q/(p+q):0}
  return v+(b[j]-v)*smooth(u)+u*(1-u)*d*((1-u)*tangent(l,a,b)-u*tangent(a,b,h))
 })
 const A=k=>rot(...row.slice(k,k+3)),stance=row[16],body=cf(row.slice(1,4),A(4))
 const parts={Torso:body,Head:at(at(body,[0,1,0],A(7)),[0,.5,0])}
 for(const sign of [1,-1]){
  const name=sign===1?'Right ':'Left '
  parts[name+'Arm']=at(at(body,[sign*1.5,1,0],A(sign===1?10:13)),[0,-1,0])
  const ankle=[sign*(.5+.32*stance),-3,sign*.53*stance]
  const hip=pt(body,[sign*.5,-1,0]),up=norm(sub(hip,ankle)),right=norm(cross(up,mv(ry(-sign*.2*stance),[0,0,1])))
  const r=tr([right,up,cross(right,up)])
  const lift=max(0,.5*(abs(right[1])+abs(r[1][2]))+up[1]-1)
  parts[name+'Leg']=cf(add(add(ankle,up),[0,lift,0]),r)
 }
 return parts
}
