let elements={},glmock=new Proxy({},{get:()=>()=>true}),document={getElementById:id=>elements[id]??={setAttribute(){},getContext:()=>glmock}},innerWidth=1280,innerHeight=720,requestAnimationFrame=()=>{},assert=require('assert')
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
assert(mode===1);camera(1);frame(1);keys.KeyW=1;for(let i=1;i<19;i++)frame(i*50)
action('KeyF');assert(carry)
yaw=Math.atan2(door[0]-x,z-door[2])
for(let i=19;i<103;i++)frame(i*50)
console.log(x,z,dist(door));assert(dist(door)<4);assert(!distCrate());action('KeyE');assert(open)
for(let i=103;i<130;i++)frame(i*50)
action('KeyF');assert(!carry);assert(distCrate());frame(6550);console.log(elements.hint.textContent)`)
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
for(let i=0;i<3;i++){action('KeyH');frame(7000+i*50)}
for(let [x,z,c,s,w,d,h] of pads){console.log('pad',222+h);if(x<28)assert(Math.abs(h-ground(x,z))<.001);else for(let l of [-w,w])for(let r of [-d,d]){let dh=ground(x+l*c-r*s,z+l*s+r*c)-ground(x,z);console.log("foundation",dh);assert(dh>=-4)}}
for(let [idx,profileData] of [ns,ew].entries()){section=idx+1;let errors=profileData.map(([t,h])=>Math.abs(ground(...locate(t))+222-h));console.log('max error',Math.max(...errors));assert(Math.max(...errors)<1.7)}
`)
glmock=new Proxy({},{get:(o,k)=>k==='createImageData'?()=>({data:new Uint8ClampedArray(600*440*4)}):()=>true})
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
for(let i=0;i<3;i++)action('KeyB');assert(!relief);console.log("relief ok")`)
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
for(let [u,v] of pads)assert.equal(zone(u,v),0)
for(let [a,b,r] of [[440,202,-1],[460,142,1],[416,553,0],[602,388,-1],[280,838,0],[268,840,-1],[53,390,-1]])assert.equal(zone(...mapPoint([a,b])),r)
action('KeyM');frame(101);assert(showLand);action('KeyM');assert(!showLand);for(let j=1;j<=4;j++){action("Digit"+j);frame(30*j);assert(Math.abs(x*Math.cos(yaw)+z*Math.sin(yaw))<.01)};console.log("M and views ok")
`)
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
for(let i=0;i<6;i++){
 visit(i);frame(100);assert(!blocked(x,z));action('KeyP');frame(110);assert(planView);action('KeyP')
 for(let [id,n,u,v,w,d] of rooms.filter(a=>a[0]===i)){
 for(let t=0;t<=1;t+=.05)assert(!blocked(u,(v-Math.sign(v)*(d/2-.55))*t),n)
 }
 action('KeyE');assert(inside===-1);assert(!blocked(x,z));action('KeyE');assert.equal(inside,plans.findIndex(a=>a[1]===plans[i][1]));leave()
}
console.log('Rooms OK',rooms.length)
`)
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
action('KeyG');frame(1);assert(riding);action('Space');keys.KeyW=1
for(let i=1;i<=50;i++)frame(50*i)
assert(score>0);keys={};console.log('manual',score)
for(let b=0;b<3;b++){
action('KeyR');action('KeyJ');for(let i=0;i<6000&&automatic;i++)mow(.033)
console.log(fleet[brand][0],score,elapsed);assert.equal(score,2288);action('KeyC')}
action('KeyG');assert(!riding)
`)
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
action('KeyL');frame(1);assert(truck);buy(1);assert(credit===25000)
for(let i=0;i<6;i++){
 action('KeyJ')
 for(let n=0;n<1500&&!shopOpen;n++)driveJob(.05)
 assert(shopOpen);frame(500);buy(i);buy(i);assert(goodsId===i);assert(!shopOpen)
 for(let n=0;n<1500&&assisted;n++)driveJob(.05)
 assert(stock[i]===1);assert(roadDist(0)<2);assert(!loaded);action('KeyC')
}
assert(credit===25000-goods.reduce((a,p)=>a+p[1],0));console.log('shopped',stock,credit)
action('KeyL');assert(!truck)
`)
