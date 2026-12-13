// High Line, an original 64-bar drum and bass loop in F minor.
// Render stereo f32le to stdout. Delays wrap into the opening bars.
import { writeFileSync } from 'node:fs'
const rate = 44100, bpm = 174, step = 15/bpm, frames = Math.round(1024*step*rate)
const mix = new Float32Array(frames*2), send = new Float32Array(frames*2)
const {PI, sin, exp, tanh, min, max, pow} = Math, tau = PI*2
const freq = key => 440*pow(2,(key-69)/12)
let seed = 997
function noise() {
  seed = (Math.imul(seed,1664525)+1013904223)>>>0
  return seed/2147483648-1
}
function note(at, duration, level, pan, fx, synth) {
  let index = Math.round((at+1024)*step*rate)%frames
  for (let n=0;n<duration*rate;n++) {
    const value = synth(n/rate,n)*level
    const l = value*(1-pan), r = value*(1+pan)
    mix[2*index] += l
    mix[2*index+1] += r
    send[2*index] += fx*l
    send[2*index+1] += fx*r
    if (++index===frames) index=0
  }
}
function kick(at, level) {
  note(at,0.28,level,0,0,t => {
    const body = sin(tau*(49*t+2.32*(1-exp(-62*t))))
    return tanh(1.94*body)*exp(-17*t)+noise()*exp(-470*t)*0.4
  })
}
function snare(at, level, pan=0) {
  let prev=0
  note(at,0.28,level,pan,0.09,t=>{
    const v=noise(), snap=v-prev*0.68
    prev=v
    const tone=sin(tau*(183*t+0.69*(1-exp(-97*t))))
    return 0.79*tone*exp(-29*t)+snap*exp(-18*t)*(0.72+0.21*sin(152*t))+0.14*sin(2192*t)*exp(-26*t)
  })
}
function hat(at,level,open,pan) {
  let prev=0
  note(at,open?0.27:0.076,level,pan,0.13,t=>{
    const v=noise(), h=v-prev
    prev=v
    return (h+0.28*sin(tau*7123*t)*sin(tau*3191*t))*exp(-(open?19:73)*t)
  })
}
function bass(at,key,len,grit) {
  const hz = freq(key), duration=len*step
  let lp=0
  note(at,duration,0.56,0,0,t=>{
    const x=t*tau*hz, wobble=0.5+0.5*sin(t*tau/(step*grit)-0.9)
    const reese=tanh(2.7*(sin(x*1.987+0.82*sin(x*3))+sin(x*2.016)+0.4*sin(4*x)))
    lp+=(reese-lp)*(0.035+wobble*wobble*0.38)
    return (0.67*sin(x)+0.39*lp+0.11*sin(3*x))*min(1,t*45,(duration-t)*70)
  })
}
function bell(at,key,len,level,pan) {
  const hz=freq(key), duration=len*step
  note(at,duration,level,pan,0.48,t=>{
    const x=hz*t*tau
    const a=sin(x+1.55*sin(x*2.002)*exp(-13*t))
    return (a+0.38*sin(x*1.008)+0.23*sin(x*3))*exp(-4.4*t)*min(1,270*t,48*(duration-t))
  })
}
const chords = [[29,60,63,68,72],[25,60,65,68,73],[32,60,63,67,72],[27,58,62,65,70]]
for (let bar=0;bar<64;bar++) {
  const at=bar*16, section=bar%32, gap=section>=24 && section<28
  const [root,...voicing] = chords[Math.floor(bar/2)%4]
  const fill=bar%8===7, thin=section<4 || section>=28
  if (!gap) {
    for (const i of (bar%2?[0,7,10]:[0,10])) kick(at+i,i===7?0.54:0.9)
    if (!thin && bar%4===2) kick(at+14,0.52)
    snare(at+4.032,0.81)
    snare(at+12.02,0.84)
    if (!thin) {
      snare(at+7.13,0.21,-0.28)
      snare(at+(bar%2?9.14:15.06),0.17,0.36)
    }
    for (let i=0;i<16;i++) {
      if (i%2 && thin) continue
      hat(at+i+(i%2)*0.081,i%4===2?0.185:i%2?0.066:0.103,i%8===2,0.29*sin(7*i))
    }
    if (!fill || !thin) {
      bass(at,root,bar%2?5.8:8.8,bar>=32?2:4)
      if (bar%2) bass(at+6,root+12,3,3)
      bass(at+10,root+(bar%4===3?7:0),fill?2:5.8,3)
    }
  }
  if (fill) {
    for (let i=0;i<7;i++) snare(at+12+i/2,0.12+i*0.061,0.5-i/6)
    note(at,16*step,0.13,-0.09,0.3,t=>noise()*pow(t/(16*step),3))
  }
  if (bar%8===0) hat(at,0.36,true,-0.07)
  if (bar%2===0) {
    voicing.forEach((key,i)=>{
      const hz=freq(key)
      note(at,step*32,gap?0.09:0.047,i%2?0.45:-0.45,0.31,t=>{
        const x=hz*t*tau
        return (sin(x)+sin(0.995*x))*sin(PI*t/(32*step))
      })
    })
  }
  if (section<16 || gap) {
    for (const [i,n] of [[0,2],[3,3],[6,1],[10,0],[14,bar%2?1:2]]) {
      bell(at+i,voicing[n]+(bar>=32?12:0),6,gap?0.14:0.095,0.34*sin(i))
    }
  } else {
    for (const i of [2,8,11]) for (const n of [0,2,3]) bell(at+i,voicing[n],2,0.071,n/5-0.3)
  }
}
// Alternating dotted echoes, short diffuse room and a soft master limiter.
for (const [beats,gain] of [[3,0.7],[6,0.39],[9,0.22],[0.41,0.23],[0.78,0.17]]) {
  const offset=Math.round(step*beats*rate)*2
  for (let i=0;i<mix.length;i++) mix[(i+offset)%mix.length] += send[i^1]*gain
}
for (let i=0;i<mix.length;i++) mix[i]=0.86*tanh(1.27*mix[i])
writeFileSync(1,new Uint8Array(mix.buffer))
