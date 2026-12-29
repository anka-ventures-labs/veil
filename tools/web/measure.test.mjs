import assert from 'node:assert/strict'
import { mkdtempSync, mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { createServer } from 'node:http'
import { runInNewContext } from 'node:vm'
import { dual } from './dual.mjs'
import { installField } from './field.mjs'
import { valid } from './measure.mjs'

const temp = mkdtempSync(join(tmpdir(),'veil-metrics-'))
const log = join(temp,'records')
const session = 'abcdef0123456789', pack = 'mobile'
const connect = {session,pack,phase:'connect'}
for (const name of ['desktop','mobile']) {
  mkdirSync(join(temp,name))
  writeFileSync(join(temp,name,'index.html'),'<script src="occlusion.js"></script>')
}
const server = createServer(dual(temp,log))
try {
  await new Promise(r => server.listen(0,'127.0.0.1',r))
  const base = 'http://127.0.0.1:'+server.address().port
  const send = (data,extra={}) => fetch(base+'/measure',{method:'POST',
    headers:{'X-Veil-Measure':'1','Content-Type':'application/json',...extra},body:JSON.stringify(data)})
  assert.equal((await fetch(base+'/measure')).status,405)
  assert.equal((await send({...connect,extra:'no'})).status,400)
  assert.equal((await send({...connect,session:'bad'})).status,400)
  assert.equal((await send({...connect,extra:'a'.repeat(3000)})).status,413)
  assert.equal((await send(connect,{'X-Veil-Measure':'0'})).status,403)
  assert.equal((await send(connect,{'Sec-Fetch-Site':'cross-site'})).status,403)
  assert.deepEqual(await (await send(connect)).json(),{ok:true})
  const file = readdirSync(log)[0]
  assert.equal((await fetch(base+'/records/'+file)).status,404)
  assert.equal(readFileSync(join(log,file),'utf8').trim().split('\n').length,1)
  assert.match(await (await fetch(base+'/')).text(),/Start performance test/)
  assert.doesNotMatch(await (await fetch(base+'/mobile/')).text(),/installField/)
  assert.match(await (await fetch(base+'/mobile/test')).text(),/installField/)
} finally {
  server.close()
  rmSync(temp,{recursive:true,force:true})
}

for (const local of [false,true]) {
  let clock = 0, callback, tick, meter, saved
  const canvas = {width:844,height:390,addEventListener(){}}
  class GL {
    canvas = canvas
    viewport() {}
    linkProgram() {}
    drawElementsInstanced() { return 17 }
    getExtension(){return null}
  }
  const packets = []
  const ctx = {performance:{now:()=>clock},WebGL2RenderingContext:GL,
    veilBoot:{start:0,loaded:2,ready:5},requestAnimationFrame:cb=>{callback=cb},
    setInterval:fn=>{tick=fn},clearInterval(){},setTimeout(){},clearTimeout(){},
    addEventListener(){},AbortController,Blob,
    URL:{createObjectURL:blob=>{saved=blob}},
    document:{querySelector:()=>canvas,body:{append:el=>{meter=el}},
      createElement:()=>({style:{},click(){}}),getElementById:()=>null,addEventListener(){}},
    fetch:async (url,opt)=>{assert.equal(url,'/measure');packets.push(JSON.parse(opt.body));return {ok:true,json:async()=>({ok:true})}}}
  ctx.window = ctx
  const request = ctx.requestAnimationFrame
  runInNewContext('('+installField+')("'+session+'","mobile",'+local+')',ctx)
  const gl = new GL()
  gl.viewport(0,0,844,390)
  for (let i=0;i<301;i++) {
    clock = i*1000/60
    ctx.requestAnimationFrame(()=>{
      clock+=4
      assert.equal(gl.drawElementsInstanced(4,12,0,0,7),17)
      clock+=2
    })
    callback(clock)
    await Promise.resolve()
  }
  tick()
  meter.onclick()
  const records = JSON.parse(await saved.text())
  const play = records.find(r=>r.frames)
  assert.ok(records.every(valid))
  assert.equal(play.triangles,28)
  assert.equal(play.frames,301)
  assert.equal(play.cpu95,6)
  assert.equal(play.before95,4)
  assert.equal(play.fps,60)
  assert.equal(play.gpuSamples,0)
  assert.equal(ctx.requestAnimationFrame,request)
  if (local) assert.equal(packets.length,0)
  else assert.ok(packets.some(p=>p.frames===301))
}
console.log('Performance collector, consent routes, local recording, frame timing and stop passed')
