let elements={},glmock=new Proxy({},{get:()=>()=>true}),document={getElementById:id=>elements[id]??={setAttribute(){},getContext:()=>glmock}},innerWidth=1280,innerHeight=720,requestAnimationFrame=()=>{},assert=require('assert')
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
action('KeyL');tx=-2;tz=190;action('KeyE');action('Digit1');assert.equal(credit,23110);action('KeyF');assert(loaded);keys.KeyI=1;driveJob(.5);keys={};assert(fork>.7);tx=6;tz=56;action('KeyF');assert(!stock[0]);keys.KeyK=1;driveJob(.5);action('KeyF');assert.equal(stock[0],1);console.log('manual pallet ok')
`)
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
action('KeyL');angle=-Math.PI/2;keys.KeyW=1;
for(let i=0;i<450;i++)driveJob(.05);
assert(tx < -120, 'Tractor must cross the old western corridor limit');
angle=0;
for(let i=0;i<1300;i++)driveJob(.05);
assert(tz < -400, 'Free driving must include the fields north of the yard');
assert(travel>550);assert(Number.isFinite(gradeLength));
assert(tractorBlocked(pads[0][0],pads[0][1],0),'House must block the tractor');
action('KeyJ');assert(!assisted);
action('KeyR');action('KeyJ');assert(assisted);
console.log('Free driving, building collision and return to delivery route OK');
`)
