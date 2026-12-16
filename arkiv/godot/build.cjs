const fs=require('fs')
eval(fs.readFileSync('scene.js','utf8')+`
if(groups.some(arr=>arr.some(a=>!Number.isFinite(a))))throw Error()
console.log(groups.map(a=>a.length/6),door,crate)
fs.writeFileSync('tun.json',JSON.stringify({groups,walls,door,crate,gridAxis,heights,parcels,plans,rooms,entry,fleet,goods,tractors,driveLine},(k,v)=>typeof v==='number'?+v.toFixed(4):v))`)
