const scale=22/130, X=x=>(x-500)*scale,Z=z=>(z-420)*scale,rad=Math.PI/180
let groups=[[],[],[]],walls=[],seed=4567,g=0
function rnd(){seed=seed*16807%2147483647;return seed/2147483647}
function tri(a,b,c,col,k=1){
 let u=b.map((v,i)=>v-a[i]),v=c.map((v,i)=>v-a[i]),n=[u[1]*v[2]-u[2]*v[1],u[2]*v[0]-u[0]*v[2],u[0]*v[1]-u[1]*v[0]],l=Math.hypot(...n)||1
 let shade=k*(.72+.28*Math.abs(n[1]/l)+.16*(n[0]*.65+n[2]*.76)/l)
 let rgb=[16,8,0].map(i=>Math.min(1,((col>>i)&255)/255*shade))
 for(let p of [a,b,c])groups[g].push(...p,...rgb)
}
function quad(a,b,c,d,col,k){tri(a,b,c,col,k);tri(a,c,d,col,k)}
function local(x,z,t){let c=Math.cos(t),s=Math.sin(t);return (a,y,b)=>[x+a*c-b*s,y,z+a*s+b*c]}
function box(P,x,y,z,w,h,d,c,solid=false){
 let a=x-w/2,b=x+w/2,f=z+d/2,r=z-d/2,j=y+h
 let A=P(a,y,f),B=P(b,y,f),C=P(b,y,r),D=P(a,y,r),E=P(a,j,f),F=P(b,j,f),G=P(b,j,r),H=P(a,j,r)
 quad(A,B,F,E,c);quad(B,C,G,F,c);quad(C,D,H,G,c);quad(D,A,E,H,c);quad(E,F,G,H,c);quad(D,C,B,A,c)
 if(solid){let [x0,,z0]=P(x,0,z);walls.push([x0,z0,Math.atan2(B[2]-A[2],B[0]-A[0]),w,d,g])}
}
let O=local(0,0,0)
// Kartverket, hand-sampled grey terrain traces. Local x east, z south.
const ns=[[0,222.3],[43,222.9],[62,222.7],[106,221],[142,220.6],[170,221.2],[191,222],[211,223.1],[230,223.5],[244,222.6],[257,220.3],[270,219.9],[275,219],[299,218.6],[322,217.4],[350,216],[384,216.2],[408,215.2],[437,216.7],[461,218.1],[486,218],[505,216.5],[530,214.9],[554,214.6],[586,213.3],[612,214.4],[625,214.3]]
const ew=[[0,209.4],[12,209],[25,209.8],[42,208.9],[65,210.5],[104,213.1],[150,214.4],[204,215.2],[233,216.1],[266,214.6],[300,214.4],[335,215.6],[377,217.6],[409,217.9],[446,218.6],[481,217.9],[511,217.4],[544,220.1],[567,221.3],[610,222],[632,224.4],[653,223.1],[685,222.9],[728,222.4],[790,222.5],[840,222.1]]
function interp(a,t){
 if(t<=0)return a[0][1]
 for(let i=1;i<a.length;i++){let [x,y]=a[i], [u,v]=a[i-1];if(t<=x)return v+(y-v)*(t-u)/(x-u)}
 return a[a.length-1][1]
}
const clamp=q=>Math.min(1,Math.max(0,q)),smooth=q=>clamp(q)**2*(3-2*clamp(q))
function raw(x,z){
 let n=(z-84+.0424*(x-25))*.9991,e=(x-25+.0421*(z-84))*.9991
 let a=interp(ns,n+303),b=interp(ew,e+459),da=interp(ns,303),db=interp(ew,459)
 return a+(b-db)*Math.exp(-Math.abs(n)/230)+(db-da)*.5*Math.exp(-Math.abs(n)/32-Math.abs(e)/60)-222
}
const pads=[[297,342,-73,18.4,11.7],[367,513,19,22,8.5],[629,290,15,37,16],[674,566,112,34.5,13.1]].map(([u,v,t,w,d])=>[X(u),Z(v),Math.cos(t*rad),Math.sin(t*rad),w/2,d/2,u===629?1:raw(X(u),Z(v))])
function estimate(x,z){
 // DTM hillshade, qualitative adjustments, never treat brightness as height.
 let n=z-84+.0424*(x-25),e=x-25+.0421*(z-84)
 let weight=smooth(Math.abs(e)/23)*smooth(Math.abs(n)/30)
 let edge=57-.18*(z+7)-.004*(z+7)**2
 let bank=-1.25*smooth((x-edge+3)/7)*Math.exp(-((z/51)**4)-((x-65)/39)**2)
 let knoll=2.1*Math.exp(-(((x+15)/10)**2+((z-206)/26)**2))
 let folds=.85*Math.sin((z+.39*x)/17)*Math.exp(-(((x+143)/143)**2+((z-240)/112)**2))
 let woods=.37*Math.sin(x*.23)*Math.cos(z*.16)*smooth((-x-230)/45)*smooth((z+160)/40)*smooth((100-z)/45)
 let verge=-.28*Math.exp(-(((x+3)/5)**2+((z-207)/47)**2))
 let lip=.43*Math.exp(-(((x-edge+3)/5)**2+(z/44)**4))
 let rim=.38*Math.exp(-(((z-38-.25*x)/4)**2+((x+24)/22)**2))
 let y=raw(x,z)+weight*(bank+knoll+folds+woods+verge+lip+rim)
 for(let [a,b,c,s,w,d,h] of pads){
 if(a>28)continue
 let r=Math.max(Math.abs((x-a)*c+(z-b)*s)-w,Math.abs((z-b)*c-(x-a)*s)-d)
 y+=(h-y)*(1-smooth((r-3)/9))
 }
 return y
}
const gridAxis=[]
for(let a=-620;a<=650;a+=a>=-60&&a<60?2:10)gridAxis.push(a)
let heights=gridAxis.map(z=>gridAxis.map(x=>estimate(x,z)))
function idx(a){return Math.min(gridAxis.length-2,Math.max(0,Math.floor(a< -60?(a+620)/10:a<60?56+(a+60)/2:116+(a-60)/10)))}
function ground(x,z){
 let i=idx(x),j=idx(z),u=clamp((x-gridAxis[i])/(gridAxis[i+1]-gridAxis[i])),v=clamp((z-gridAxis[j])/(gridAxis[j+1]-gridAxis[j]))
 let a=heights[j][i],b=heights[j][i+1],c=heights[j+1][i],d=heights[j+1][i+1]
 return u+v<=1?a+(b-a)*u+(c-a)*v:d+(c-d)*(1-u)+(b-d)*(1-v)
}
function placed(x,z,t){let P=local(x,z,t),h=ground(x,z);return(a,y,b)=>P(a,y+h,b)}
function patch(x,z,w,d,t,y,c){
 let P=local(x,z,t),m=Math.ceil(w/2),n=Math.ceil(d/2)
 function pt(i,j){let [a,,b]=P(w*(i/m-.5),0,d*(j/n-.5));return [a,ground(a,b)+y+.045,b]}
 for(let i=0;i<m;i++)for(let j=0;j<n;j++)quad(pt(i,j+1),pt(i+1,j+1),pt(i+1,j),pt(i,j),c)
}
function road(points,w,y=.03,c=0xc1b9a6){
 for(let i=1;i<points.length;i++){let [a,b]=points[i-1],[x,z]=points[i];patch(X((a+x)/2),Z((b+z)/2),Math.hypot(x-a,z-b)*scale+w*.32,w,Math.atan2(z-b,x-a),y,c)}
}
for(let j=0;j<gridAxis.length-1;j++)for(let i=0;i<gridAxis.length-1;i++){
 let p=(u,v)=>[gridAxis[u],heights[v][u],gridAxis[v]]
 let col=Math.floor(gridAxis[i]/10)%2?0x9e994e:0xaaa456
 quad(p(i,j+1),p(i+1,j+1),p(i+1,j),p(i,j),col)
}
road([[484,2820],[492,1950],[488,1500],[510,1080],[519,930]],3.6)
patch(-3,0,111,93,.28,0,0x75894b)
patch(-18,-6,59,82,.31,.01,0x81994f)
road([[519,940],[542,762],[561,726],[612,695],[674,708],[700,674],[818,370],[831,254],[805,203],[604,158],[515,165],[481,328],[525,358],[619,392],[608,515]],6.6)
road([[503,186],[469,296],[477,349]],5)
road([[286,376],[380,377],[427,372],[488,350]],2)
road([[424,522],[559,563]],1.7)
road([[495,171],[516,-15],[535,-280],[576,-940]],3.1)
patch(X(612),Z(482),14,33,.32,.05,0xbeb8a8)
patch(X(686),Z(212),42,15,.25,.05,0xbeb8a8)
patch(X(620),Z(701),23,10,.2,.05,0xbeb8a8)
// Hand-traced from user map. Pixel scale 150 px = 200 m.
const outlines=[
[[50,483],[91,467],[133,448],[198,429],[226,427],[312,429],[319,395],[299,336],[301,296],[324,234],[373,242],[415,205],[443,207],[506,218],[530,219],[521,290],[555,295],[507,631],[503,657],[422,677],[383,674],[347,742],[259,795],[285,840],[280,842],[254,796],[229,761],[215,760],[199,729],[208,722],[198,647],[192,635],[196,601],[202,581],[193,571],[144,548],[114,509],[82,482]],
[[393,193],[396,149],[411,119],[459,83],[517,85],[520,151],[529,210],[414,193]]]
const mapPoint=([a,b])=>[(a-421)*4/3,(b-372)*4/3]
const parcels=outlines.map(o=>o.map(mapPoint))
function zone(a,b){
 return parcels.findIndex(poly=>{
 let inside=false
 for(let i=0,j=poly.length-1;i<poly.length;j=i++){
 let [x1,z1]=poly[j],[x2,z2]=poly[i]
 if((z1>b)!==(z2>b)&&a<x1+(x2-x1)*(b-z1)/(z2-z1))inside=!inside
 }
 return inside})
}
const highway=[[230,117],[321,177],[377,195],[418,199],[463,205],[514,214],[585,208],[683,221]]
road(highway.map(p=>{let [a,b]=mapPoint(p);return [a/scale+500,b/scale+420]}),6,.075,0x656561)
const groundEnd=groups[0].length/6;let door,white=0xf7f1df,red=0xad3f33,dark=0x333b43
function building(x,z,angle,w,d,h,r,type){
 let t=angle*rad,P=placed(X(x),Z(z),t),home=type<2,c=home?0xf4edd9:red,L=w/2,D=d/2
 function block(...args){box(P,...args)}
 if(type===2){
 block(-L,0,0,.25,h,d,c,true);block(L,0,0,.25,h,d,c,true);block(0,0,-D,w,h,.25,c,true)
 for(let s of [-1,1])block(s*(L+2)/2,0,D,L-2,h,.24,c,true)
 block(0,4,D,4,h-4,.24,c);block(0,.061,0,w,.05,d,0x80786a)
 door=P(0,0,D+.18);g=1;block(0,0,D+.18,4,4,.15,0xe6ded0,true)
 for(let i=0;i<9;i++)block(0,i*.44,D+.27,4,.034,.04,0x938f83)
 g=0
 for(let i=-3;i<=3;i++){block(i*4,h-.35,0,.23,.32,d,0x835636);if(i)block(i*4,0,-D+.45,.26,h,.25,0x835636)}
 }else block(0,0,0,w,h,d,c,true)
 for(let s of [-1,1]){
 let l=s*L;tri(P(l,h,-D),P(l,h,D),P(l,h+r,0),c)
 block(l,0,0,.32,.55,d,0x99958b)
 for(let e of [-1,1])block(l,0,e*D,.24,h,.24,white)
 let a=L+.5,b=s*(D+.55),y=h-.55*r/D
 quad(P(-a,y,b),P(a,y,b),P(a,h+r,0),P(-a,h+r,0),dark,s>0?1.14:.8)
 block(0,y-.19,b,w+1,.2,.16,white)
 for(let j of [-a,a])quad(P(j,y,b),P(j,h+r,0),P(j,h+r-.25,0),P(j,y-.25,b),white)
 for(let i=-a;i<a-.2;i+=.65)quad(P(i,y+.025,b),P(i+.025,y+.025,b),P(i+.025,h+r+.025,0),P(i,h+r+.025,0),0x626a70)
 if(type===2&&s===1)for(let i=0;i<12;i++)for(let j=0;j<3;j++){
 let m=-L+.65+i*1.82,u=.28+j*.232,v=u+.221,Y=q=>h+r*(1-q)+.08
 quad(P(m,Y(v),v*D),P(m+1.77,Y(v),v*D),P(m+1.77,Y(u),u*D),P(m,Y(u),u*D),0x26374c)}
 if(home){
 for(let j=0;j<2;j++)for(let i=0;i<6;i++){
 let u=(i-2.5)*w/6,y=1+j*2.8
 block(u,y,s*(D+.08),1.32,1.73,.12,white);block(u,y+.12,s*(D+.16),1.1,1.49,.06,0x48616a);block(u,y+.12,s*(D+.2),.065,1.49,.05,white);block(u,y+.95,s*(D+.2),1.1,.07,.05,white)}
 for(let j=0;j<2;j++)for(let i of [-2.5,0,2.5]){block(l+s*.1,1+j*2.8,i,.13,1.65,1.25,white);block(l+s*.2,1.12+j*2.8,i,.06,1.4,1,0x50646a)}
 }else{
 for(let i=-L+.4;i<L;i+=.44)if(type!==2||Math.abs(i)>2)block(i,.2,s*(D+.137),.048,h-.3,.05,0x802c24)
 for(let i of [-1,1])block(l+s*.2,1,i*2.5,.12,1.45,1.55,white)
 }
 }
 if(home){block(-3,h,0,.82,r+1,.9,0x714e41);block(0,0,D+.75,5,.49,1.6,0xaaa499);block(0,.48,D+.27,1.6,2.5,.28,0x4a524b);if(type===0)block(0,3,D+1,5.1,.25,2.2,dark);for(let i of [-2.25,2.25])block(i,.4,D+1.68,.15,2.65,.15,white)}
 if(type===0){
 // Garden side, raised glazed veranda and steps
 block(0,0,-D-1.22,10.7,.99,2.45,0x918e81)
 block(0,1,-D-1.21,10.5,.12,2.45,white)
 block(0,1,-D-1.24,8.6,2.4,2.3,white)
 for(let i=-4;i<=4;i++)block(i*.9,1.48,-D-2.42,.76,1.66,.09,0x4f656a)
 quad(P(-4.8,3.42,-D-2.85),P(4.8,3.42,-D-2.85),P(4.8,4.3,-D),P(-4.8,4.3,-D),dark)
 block(0,3.29,-D-2.85,9.7,.14,.15,white)
 for(let i=0;i<7;i++)block(0,0,-D-2.65-i*.36,2.25,1.05-i*.15,.37,0xada797)
 for(let s of [-1,1]){
 for(let i=0;i<8;i++)block(s*1.14,.93-i*.13,-D-2.52-i*.36,.085,.88,.09,white)
 beam3(s*1.14,1.87,-D-2.5,s*1.14,.89,-D-5.06)
 for(let j=0;j<=10;j++)block(s*(1.15+j*.41),1,-D-2.48,.09,.88,.09,white)
 block(s*3.25,1.86,-D-2.48,4.31,.09,.12,white)
 }
 let [xx,,zz]=P(0,0,-D-7.25)
 for(let j=0;j<24;j++){
 let a=j*Math.PI/12,b=a+Math.PI/12
 let at=q=>[xx+Math.cos(q)*2.65,ground(xx+Math.cos(q)*2.65,zz+Math.sin(q)*2.65)+.105,zz+Math.sin(q)*2.65]
 tri([xx,ground(xx,zz)+.105,zz],at(a),at(b),0xbeb59d)
 }
 }
 function beam3(a,b,c,d,e,f){
 for(let s of [-.05,.05])quad(P(a+s,b,c),P(d+s,e,f),P(d+s,e-.1,f),P(a+s,b-.1,c),white)
 quad(P(a-.05,b,c),P(d-.05,e,f),P(d+.05,e,f),P(a+.05,b,c),white)
 }
 if(type===1){
 block(0,0,D+1.59,9.6,.45,3.15,0xb8af99)
 for(let j of [-4.4,0,4.4])block(j,.45,D+2.95,.18,2.38,.18,white)
 for(let s of [-1,1]){
 quad(P(0,3.9,D-.03),P(0,3.9,D+3.4),P(4.95*s,2.85,D+3.4),P(4.95*s,2.85,D-.03),dark)
 tri(P(0,3.88,D+3.39),P(4.92*s,2.83,D+3.39),P(0,2.83,D+3.39),white)
 }
 }
 if(type===2){
 block(-7.45,.12,D+.21,3.75,3.68,.16,0xe4dfce)
 for(let j=0;j<8;j++)block(-7.45,.37+j*.44,D+.31,3.72,.038,.03,0x95958d)
 for(let j of [-16,-12,5,9]){block(j,3.44,D+.2,.92,.8,.15,white);block(j,3.53,D+.29,.73,.6,.04,0x46505b)}
 for(let j of [-5,0,5])block(-L-.13,.2,j,.14,3.4,3.6,0x686762)
 block(-10,h+r-.85,0,.44,1.8,.55,0x333538)
 }
 if(type===3){
 for(let i=0;i<8;i++){
 let u=-11+i*3.53
 block(u,3.65,-D-.2,1.66,1.22,.12,white)
 block(u,3.77,-D-.28,1.43,.96,.06,0x4b6064)
 block(u,3.75,-D-.33,.065,1,.04,white)
 }
 for(let i=0;i<3;i++){
 let u=-9+i*4.18
 block(u,.12,D+.2,4.1,3.97,.17,0xd3d0c5)
 for(let j=0;j<8;j++)block(u,.42+j*.46,D+.3,4.1,.028,.05,0x8f938f)
 }
 block(0,3.48,-D-.2,w,.12,.12,white)
 block(L+.33,-1.96,0,.14,2.22,4.14,0x4c5150)
 for(let i of [-1,1])block(L+.41,-1.93,i*.99,.06,2,1.79,0xc4c0b0)
 }

 if(type===3){block(0,-4,0,w+.05,4.1,d+.05,0x827e72);block(L+.2,.1,0,.2,3.2,4.2,0x513b32);block(L+.2,4,0,.2,1.5,1.6,white)}
}
building(297,342,-73,18.4,11.7,6.6,4.2,0)
building(367,513,19,22,8.5,6,2.6,1)
building(629,290,15,37,16,5.6,3.6,2)
building(674,566,112,34.5,13.1,5.9,3.8,3)
// Small red outbuilding beside north storage
{
let Q=placed(X(555),Z(198),.26)
box(Q,0,-.35,0,4.2,3,3.7,red,true)
box(Q,0,2.65,0,4.6,.18,4.1,white)
box(Q,0,2.83,0,4.5,.08,4,0x3e4345)
box(Q,-2.12,0,0,.08,2.17,1.3,white)
}
function tree(x,z,h){
 let a=X(x),b=Z(z),P=placed(a,b,0)
 box(P,0,0,0,.42,h*.65,.42,0x66523a)
 let color=[0x526a38,0x718143,0x425e36,0x83914e][Math.floor(rnd()*4)]
 for(let i=0;i<3;i++){
 let u=(rnd()-.5)*h*.35,v=(rnd()-.5)*h*.35,H=h*(.56+i*.1),R=h*(.24+rnd()*.12)
 let ring=Array.from({length:7},(_,j)=>P(u+R*Math.cos(j*.898),H+rnd()*.8,v+R*Math.sin(j*.898)))
 for(let j=0;j<7;j++){let p=ring[j],q=ring[(j+1)%7];tri(p,q,P(u,H+R,v),color,.98+rnd()*.27);tri(q,p,P(u,H-R,v),color,.67+rnd()*.18)}
 }
}
for(let [x,z] of [[190,240],[206,430],[166,375],[260,135],[318,152],[393,189],[398,260],[430,110],[375,411],[546,449],[532,498],[496,571],[472,643],[437,680],[760,365],[714,391],[777,288],[200,510],[135,537],[292,601],[371,656],[535,606]])tree(x,z,8+rnd()*7)
for(let i=0;i<22;i++)for(let s of [-1,1])tree(503+i*4+s*21,100-i*45,10+rnd()*4)
for(let i=0;i<160;i++)tree(-630+rnd()*320,rnd()*2110-640,12+rnd()*9)
for(let [x,z,w,t] of [[364,603,23,19],[317,565,5,109],[453,461,25,109],[193,348,16,107]])box(placed(X(x),Z(z),t*rad),0,0,0,w,1.13,.88,0x425e30)
let crate=[X(562),ground(X(562),Z(388))+.11,Z(388)]
g=2;box(O,0,0,0,.86,.66,.63,0xb77b42);for(let s of [-1,1])box(O,s*.32,0,0,.08,.69,.66,0xe4ba7b)
g=0
groups.push([]);g=3
for(let poly of parcels)poly.forEach(([a,b],i)=>{
 let [u,v]=poly[(i+1)%poly.length],n=Math.ceil(Math.hypot(a-u,b-v)/2)
 function point(j,h){let x=a+(u-a)*j/n,z=b+(v-b)*j/n;return [x,ground(x,z)+h,z]}
 for(let j=0;j<n;j++)quad(point(j,.15),point(j+1,.15),point(j+1,.66),point(j,.66),0xffae43)
 box(local(a,b,0),0,ground(a,b),0,.22,1.75,.22,0xffdf8b)
})
g=0
const plans=[
 ['Våningshuset · 1',0,18.4,11.7,['Peisestue','Spisestue','Kjøkken'],['Kontor','Garderobe','WC','Dagligstue']],
 ['Våningshuset · 2',0,18.4,11.7,['Salen','Soverom'],['Bad','Vaskerom','Garderobe','Soverom']],
 ['Våningshuset · 3',0,18.4,11.7,['Soverom','Soverom'],['Loftstue','Bad']],
 ['Kårhuset · 1',1,22,8.5,['Felleskjøkken','Spisestue','Salong'],['Familierom','Bad','Bad','Familierom']],
 ['Kårhuset · 2',1,22,8.5,['Dobbeltrom','Dobbeltrom','Dobbeltrom','Dobbeltrom'],['Familierom','Bad','Bad','Familierom']],
 ['Minilager øst',3,34.5,13.1,Array.from({length:10},(_,i)=>'A'+(i+1)),Array.from({length:10},(_,i)=>'B'+(i+1))]
]
const rooms=[],entry=[]
for(let i=0;i<12;i++)groups.push([])
for(let [index,[name,type,w,d,north,south]] of plans.entries()){
 let store=type===3,W=w/2,D=d/2,H=store?3.5:2.76,C=store?1.65:1.06
 let [xx,zz,ca,sa]=pads[type],at=local(xx,zz,Math.atan2(sa,ca))
 entry.push(at(store?-4.8:0,0,D+(store?1.8:type===1?3.65:2.15)))
 const wood=0x8e5739,trim=0xf5ebd8,iron=0x334642,green=0x476758,brass=0xd7ac61
 g=4+index
 const B=(...a)=>box(O,...a)
 B(0,-.16,0,w,.16,d,store?0x909694:0xbe9265)
 if(!store)for(let k=-D;k<D;k+=.24)B(0,0,k,w,.004,.009,0x956e4a)
 for(let s of [-1,1]){
 B(s*W,0,0,.14,H,d,store?0xb8bebb:0xc8c1a7,true)
 B(0,0,s*D,w,H,.14,store?0x9fa7a5:0xddd5bc,true)
 B(0,.01,s*(D-.09),w,.14,.05,trim)
 }
 for(let j=0;j<2;j++){
 let row=j?south:north,sign=j?1:-1,rw=w/row.length,depth=D-C
 for(let i=0;i<row.length;i++){
 let u=-W+rw*(i+.5),v=sign*(C+depth/2),label=row[i],gap=store?2.15:1.34
 rooms.push([index,label,u,v,rw,depth])
 let col=store?0x9eaba9:[0xb1bba8,0xddd0b8,0xb2c1bd,0xc7ac91][(i+j+index)%4]
 if(i)B(u-rw/2,0,v,.12,H,depth,col,true)
 for(let s of [-1,1]){
 B(u+s*(rw+gap)/4,0,sign*C,(rw-gap)/2,H,.14,col,true)
 B(u+s*gap/2,0,sign*C,.1,2.23,.22,store?iron:trim)
 }
 B(u,2.22,sign*C,gap,H-2.22,.14,col)
 if(store){
 for(let k=0;k<6;k++)B(u,2.27+k*.18,sign*(C-.05),gap,.15,.13,j?0x406579:0xb15837)
 B(u,2.1,sign*(C-.17),.76,.24,.08,trim)
 for(let k=0;k<=i;k++)B(u-.29+.062*k,2.14,sign*(C-.22),.03,.15,.02,iron)
 if((i+j)%3)for(let k=0;k<2+i%3;k++){
 let a=u-.86+k%2*.91,b=sign*(D-.76),y=Math.floor(k/2)*.77
 B(a,y,b,.85,.76,.92,0xb88757,true);B(a,y+.73,b,.14,.05,.94,0xffdb97)
 }
 continue
 }
 B(u,.8,sign*(D-.09),1.66,1.67,.06,trim)
 for(let a of [-1,1])for(let b of [-1,1])B(u+a*.377,1.29+b*.375,sign*(D-.14),.69,.68,.06,b>0?0xc3dbdf:0x91a991)
 B(u,.76,sign*(D-.18),1.82,.07,.26,trim)
 B(u,.008,v,rw*.71,.015,depth*.7,[0x9d5c48,0x73877c,0xb39569][(i+j)%3])
 let edge=u-rw/2+.62,back=sign*(D-.68)
 function bed(x){
 B(x,.04,back-sign*.44,1.58,.4,2.04,wood,true)
 B(x,.44,back-sign*.44,1.6,.22,2.06,trim)
 B(x,.66,back-sign*.81,1.62,.08,1.31,green)
 for(let s of [-1,1])B(x+s*.4,.66,back+sign*.19,.69,.12,.43,0xffffff)
 B(x,.16,sign*(D-.15),1.71,.95,.11,wood)
 }
 function table(x,z,len){
 B(x,.75,z,len,.1,.89,wood,true)
 for(let s of [-1,1])for(let t of [-1,1])B(x+s*(len/2-.12),0,z+t*.34,.09,.75,.09,iron)
 for(let k=0;k<Math.floor(len/.8);k++)for(let t of [-1,1]){
 let px=x-len/2+.45+k*.8
 B(px,.02,z+t*.72,.43,.44,.45,green);B(px,.44,z+t*.93,.44,.47,.07,green)
 }
 B(x,.86,z,.2,.29,.2,brass)
 }
 if(/rom$/.test(label)&&label!=='Vaskerom'){
 bed(u-rw*.23);if(label==='Familierom')bed(u+rw*.23)
 else B(u+rw*.34,0,back,.83,2.04,.72,wood,true)
 }else if(/kjøkken/i.test(label)){
 for(let k=0;k<6;k++){
 let a=u+(k-2.5)*.76
 B(a,0,sign*(D-.5),.74,.88,.74,green,true);B(a,.89,sign*(D-.5),.76,.08,.82,trim)
 B(a,.75,sign*(D-.11-.8),.22,.03,.05,brass)
 }
 B(edge,0,v,.85,1.98,.74,0xadb4ae,true)
 B(u,.97,back,.82,.02,.47,iron)
 }else if(label==='Salen'||label==='Spisestue'){
 table(u,sign*(D-depth*.41),rw*.64)
 }else if(/Bad|WC|Vaskerom/.test(label)){
 B(u-.89,0,back,1.05,.89,.76,trim,true);B(u-.89,.9,back,.72,.03,.46,0x9baaa6)
 B(u+.91,0,back,.66,.56,.74,trim,true);B(u+.91,.56,back+sign*.26,.63,.45,.17,trim)
 if(label==='Bad')B(edge,0,sign*(C+.78),.94,1.98,1.04,0x88a7ab,true)
 }else if(label==='Garderobe'){
 for(let k=0;k<4;k++)B(edge,0,sign*(C+.62+k*.69),.72,2.13,.66,wood,true)
 }else if(label==='Kontor'){
 table(u,back-sign*.59,1.86);B(u,.86,back-sign*.59,.74,.51,.1,iron)
 }else{
 B(u,0,back,2.86,.53,.91,green,true)
 B(u,.53,back+sign*.36,2.9,.56,.24,green)
 for(let a of [-1,1])B(u+1.36*a,.5,back,.23,.35,.92,green)
 B(u,.02,back-sign*1.25,1.43,.43,.61,wood,true)
 if(label==='Peisestue'){B(edge,0,v,.86,1.26,.86,iron,true);B(edge,1.24,v,.26,1.5,.28,iron);B(edge+.44,.29,v,.02,.57,.54,0xf78e37)}
 }
 }
 }
 g=10+index;B(0,H,0,w+.2,.13,d+.2,trim)
 for(let a=-W+1;a<W;a+=2.8){B(a,H-.08,0,1.23,.08,.32,0xffeec5);if(!store)B(a,H-.14,0,.12,.14,d,wood)}
}
g=0
const fleet=[['Husqvarna',1,2.5,1.64,0xe46529],['STIGA',1.25,2.8,1.35,0xffbd29],['John Deere',1.5,3.1,1.08,0x368343]]
const lawn=local(0,0,.32)
function grassPoint(u,v){let [a,,b]=lawn(u,0,v);return [a,ground(a,b)+.096,b]}
for(let [j,[name,width,max,turn,color]] of fleet.entries()){
 g=groups.length;groups.push([])
 let steel=0x303b40,black=0x181f22,accent=j===2?0xeeb733:0xbfc4bc,B=(...a)=>box(O,...a)
 B(0,.21,0,.59,.23,1.52,steel);B(0,.13,-.18,width,.105,.54,color)
 B(0,.25,.44,.72,.27,.67,color);B(0,.47,.35,.5,.13,.45,black)
 B(0,.53,.58,.53,.4,.115,black);B(0,.64,.64,.36,.12,.025,color)
 B(0,.39,-.45,.51,.34+j*.045,.71,color)
 B(0,.4,-.82,.44,.21,.045,steel)
 for(let i=0;i<4;i++)B(0,.425+i*.05,-.85,.39,.013,.012,0x929da1)
 B(0,.47,-.06,.06,.44,.06,steel);B(0,.9,-.06,.4,.045,.09,black)
 for(let s of [-1,1]){
 B(s*.36,.49,.43,.24,.07,.64,color);B(s*.17,.65,-.816,.118,.075,.03,0xffefc2)
 for(let rear of [0,1]){
 let r=rear?.24:.17,z=rear?.46:-.59,x=s*(rear?.365:.325)
 function pt(t,dx,k){return [x+dx,r+r*k*Math.cos(t),z+r*k*Math.sin(t)]}
 for(let i=0;i<16;i++){
 let t=i*Math.PI/8,u=t+Math.PI/8
 quad(pt(t,-.095,1),pt(t,.095,1),pt(u,.095,1),pt(u,-.095,1),i%2?black:steel)
 for(let a of [-1,1]){
 tri(pt(t,a*.095,1),pt(u,a*.095,1),[x+a*.095,r,z],black)
 tri(pt(t,a*.098,.6),pt(u,a*.098,.6),[x+a*.098,r,z],accent)
 }
 }
 }
 }
}
g=groups.length;groups.push([])
for(let j=0;j<52;j++)for(let i=0;i<44;i++){
 let u=-18+i/4,v=-1+j/4
 quad(grassPoint(u,v+.25),grassPoint(u+.25,v+.25),grassPoint(u+.25,v),grassPoint(u,v),0x486b2f,.91+rnd()*.15)
}
g=0
const goods=[['Konstruksjonsvirke · 20 lengder',1890,0xe0b376],['Kryssfiner · 8 plater',2480,0xc58d53],['Betong · 12 sekker',1140,0xb6babe],['Skruer · 10 esker',790,0x44717b],['Gressfrø · 4 sekker',620,0x739447],['Gjerde · 20 stolper',1450,0x99683f]]
const tractors=[['Valtra',0xb4382a,8],['John Deere',0x408445,7.5],['New Holland',0x2b619e,8.5]]
const driveLine=[[6,56],[4,80],[1,112],[-2,151],[-2,190]]
{
 const amber=0xffba46,coal=0x243439,pine=0x20504b
 patch(1,190,23,26,0,.1,0xbcb19d)
 patch(6,56,13,13,0,.1,0xbcb19d)
 for(let [a,b] of [driveLine[0],driveLine[4]]){
 for(let s of [-1,1]){
 patch(a+s*4,b,.19,8,0,.19,amber);patch(a,b+s*4,8,.19,0,.19,amber)
 box(placed(a+s*4,b+4,0),0,0,0,.13,1.3,.13,amber)
 }}
 let P=placed(17,190,0),B=(...args)=>box(P,...args)
 B(0,-2,0,12,7,22,pine,true);B(0,5,0,13,.45,23,coal)
 B(-6.15,4,0,.32,.65,22,amber)
 for(let z of [-7,0,7]){
 B(-6.1,0,z,.18,3.74,5.5,0xe3ded1)
 for(let i=0;i<9;i++)B(-6.22,i*.4,z,.08,.05,5.5,0x978f84)
 B(-8,0,z+2.9,.19,4,.19,coal)
 }
 B(-7.5,3.84,0,3.3,.17,22,coal)
 B(0,2,-11.08,9,1.54,.16,amber)
 for(let i=0;i<3;i++)B(-2+i*2,2.33,-11.2,1,.84,.12,pine)
 for(let k=0;k<3;k++)for(let i=0;i<5;i++)B(-10,.18*i,k*3-7,2.2,.16,1.75,0xbf8b55)
 for(let s of [-1,1])for(let z of [92,119,143,167])box(placed(s*3+(z<120?2:-2),z,0),0,0,0,.12,.82,.12,white)
 for(let [index,[name,col]] of tractors.entries()){
 g=groups.length;groups.push([])
 let part=(...v)=>box(O,...v),tire=0x192124,hub=index===1?0xf2c934:0xa9b4b3
 part(0,.51,0,1.28,.53,3.85,coal);part(0,1,-1.06,1.33,.67,1.95,col)
 part(0,.91,-2.05,1.11,.62,.075,tire)
 for(let j=0;j<6;j++)part(0,1+j*.08,-2.1,.78,.018,.02,0x8a9996)
 part(0,1,.6,1.56,.45,1.79,col);part(0,2.8,.59,1.98,.2,2.12,col)
 part(0,1.49,1.43,1.6,1.32,.07,0x65848b)
 for(let s of [-1,1]){
 part(s*.79,1.45,.58,.07,1.36,1.74,0x54727a)
 for(let z of [-.32,1.47])part(s*.8,1.3,z,.105,1.55,.1,tire)
 part(s*.98,1.63,1,.67,.13,1.58,col)
 part(s*.48,1.42,-2.1,.22,.13,.08,0xfff1cf)
 part(s*.73,1.59,1.82,.3,.14,.08,0xe74021)
 for(let rear of [0,1]){
 let r=rear?.78:.51,z=rear?1.02:-1.35,x=s*1.01
 function pt(t,dx,k){return [x+dx,r+r*k*Math.cos(t),z+r*k*Math.sin(t)]}
 for(let i=0;i<22;i++){
 let t=i*Math.PI/11,u=t+Math.PI/11
 quad(pt(t,-.235,1),pt(t,.235,1),pt(u,.235,1),pt(u,-.235,1),i%2?tire:0x323a3b)
 for(let a of [-1,1]){
 tri(pt(t,a*.235,1),pt(u,a*.235,1),[x+a*.235,r,z],tire)
 tri(pt(t,a*.24,.57),pt(u,a*.24,.57),[x+a*.24,r,z],hub)
 }
 }
 }
 }
 part(.6,1.5,-.67,.13,1.19,.12,tire);part(.66,3,.8,.16,.19,.16,amber)
 }
 groups.push([]);g=23
 for(let s of [-1,1]){box(O,s*.48,0,-2.99,.13,.08,1.4,coal);box(O,s*.88,0,-2.31,.13,.8,.15,coal)}
 box(O,0,.14,-2.29,1.94,.14,.17,coal)
 for(let s of [-1,1]){
 groups.push([]);g++
 box(O,s*.87,-.086,-1.18,.155,.172,2.36,pine)
 }
 for(let [j,[name,price,col]] of goods.entries()){
 groups.push([]);g++
 for(let u of [-.84,0,.84])box(O,u,0,0,.16,.13,1.13,0x896748)
 box(O,0,.13,0,2.16,.08,1.14,0xad8052)
 for(let i=0;i<4;i++)for(let k=0;k<3;k++)box(O,0,.22+i*.19,(k-1)*.37,j===0?3.7:2.05,.174,.345,col)
 for(let s of [-1,1])box(O,s*.7,.21,0,.05,.78,1.14,coal)
 }
 g=0
}
