// Rebuild authored models through Sculta's stdio MCP. No client library required.
import { readFileSync, readdirSync } from 'node:fs'
import { spawnSync } from 'node:child_process'
const models = process.argv.slice(2)
for (const name of models.length ? models : readdirSync('models').filter(f => f.endsWith('.sculta')).map(f => f.slice(0,-7))) {
  const path = 'models/' + name
  const code = readFileSync(path+'.sculta','utf8')
  const call = (method,params,id) => JSON.stringify({jsonrpc:'2.0',method,params,id})+'\n'
  const input = call('initialize',{protocolVersion:'2025-03-26',capabilities:{},clientInfo:{name:'supershooter',version:'1'}},1)
    + call('notifications/initialized',{})
    + call('tools/call',{name:'eval',arguments:{code,strict:true,scene:true,out:[path+'.glb']}},2)
  const run = spawnSync('sculta-mcp',[],{input,encoding:'utf8'})
  if (run.status !== 0) throw run.error || Error(run.stderr)
  const result = run.stdout.trim().split('\n').map(s=>JSON.parse(s)).find(r=>r.id===2)?.result
  const report = result?.content[0].text
  if (result?.isError || !report?.includes('OK exported')) throw Error(name+' '+report)
  console.log(report.split('\n').at(-1))
}
