let elements={},glmock=new Proxy({},{get:()=>()=>true}),document={getElementById:id=>elements[id]??={setAttribute(){},getContext:()=>glmock}},innerWidth=1280,innerHeight=720,requestAnimationFrame=()=>{},assert=require('assert')
eval(require('fs').readFileSync(require('path').join(__dirname,'../index.html'),'utf8').split('<script>')[1].split('</script>')[0]+`
action('KeyL');tx=-2;tz=190;action('KeyE');action('Digit1');assert.equal(credit,23110);action('KeyF');assert(loaded);keys.KeyI=1;driveJob(.5);keys={};assert(fork>.7);tx=6;tz=56;action('KeyF');assert(!stock[0]);keys.KeyK=1;driveJob(.5);action('KeyF');assert.equal(stock[0],1);console.log('manual pallet ok')
`)
