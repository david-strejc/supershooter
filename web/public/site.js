const $ = selector => document.querySelector(selector)
const dialog = $('dialog'), form = $('form'), status = $('[role=status]'), player = $('audio')
const record = $('#record'), send = $('#submit'), clear = $('#clear')
let filter = '', cursor = '', request = 0, recorder, timer, encoded = ''
function element(tag, text) {
  const el = document.createElement(tag)
  el.textContent = text
  return el
}
async function load(append = false) {
  const id = ++request
  try {
    const response = await fetch('/api/board?kind=' + filter + (append ? '&before=' + cursor : ''))
    if (!response.ok) throw Error()
    const {scores, posts} = await response.json()
    if (id !== request) return
    $('tbody').replaceChildren()
    scores.forEach(({name,sector,score}, i) => {
      const row = element('tr','')
      for (const cell of [i+1,name,sector,score.toLocaleString()]) row.append(element('td',cell))
      $('tbody').append(row)
    })
    $('#rankNote').textContent = scores.length ? 'Personal bests · player-submitted scores' : 'No scores yet. Claim the first spot.'
    const list = $('#list')
    if (!append) list.textContent = posts.length ? '' : 'No dispatches yet. Send the first one.'
    for (const post of posts) {
      const el = element('article','')
      el.className = post.kind
      el.append(element('b',post.kind === 'bug' ? 'Bug' : 'Feature request'),
        element('span', '  #'+post.id+' · '+post.source+' · '+new Date(post.created*1000).toLocaleDateString()))
      if (post.message) el.append(element('p',post.message))
      if (post.voice) {
        const audio = new Audio()
        audio.controls = true
        audio.preload = 'none'
        audio.src = '/api/voice/'+post.id
        el.append(audio)
      }
      list.append(el)
      cursor = post.id
    }
    $('#more').hidden = posts.length < 20
  } catch {
    if (id === request) $('#rankNote').textContent = $('#list').textContent = 'Dispatch offline. Reload to retry.'
  }
}
function select(value) {
  filter = value
  for (const b of document.querySelectorAll('#filters button')) b.setAttribute('aria-pressed', b.value === filter)
  load()
}
$('#filters').onclick = e => { if (e.target.matches('button')) select(e.target.value) }
$('#more').onclick = () => load(true)
$('#write').onclick = () => { $('#kind').value = filter || 'bug'; dialog.showModal() }
$('#close').onclick = () => dialog.close()
function discard() {
  player.pause()
  URL.revokeObjectURL(player.src)
  player.removeAttribute('src')
  player.hidden = clear.hidden = true
  encoded = ''
}
clear.onclick = discard
dialog.onclose = () => {
  if (recorder?.state === 'recording') recorder.stop()
  discard()
  status.textContent = ''
}
function ready() {
  clearInterval(timer)
  record.textContent = '● Record voice'
  record.disabled = send.disabled = false
}
record.onclick = async () => {
  if (recorder?.state === 'recording') { recorder.stop(); return }
  let stream
  record.disabled = send.disabled = true
  status.textContent = 'Waiting for microphone…'
  try {
    stream = await navigator.mediaDevices.getUserMedia({audio:true})
    if (!dialog.open) { stream.getTracks().forEach(t=>t.stop()); ready(); return }
    recorder = new MediaRecorder(stream)
    const chunks = []
    recorder.ondataavailable = e => chunks.push(e.data)
    recorder.onstop = async () => {
      stream.getTracks().forEach(t=>t.stop())
      clearInterval(timer)
      record.disabled = true
      try {
        if (!dialog.open) return
        const blob = new Blob(chunks,{type:recorder.mimeType})
        const context = new OfflineAudioContext(1,1,16000)
        const clip = await context.decodeAudioData(await blob.arrayBuffer())
        const samples = clip.getChannelData(0).subarray(0,480000)
        if (samples.length < 1600) throw Error()
        const pcm = Int16Array.from(samples,v=>32767*Math.max(-1,Math.min(v,1)))
        if (!dialog.open) return
        discard()
        const bytes = new Uint8Array(pcm.buffer)
        let binary = ''
        for (let i=0;i<bytes.length;i+=8192) binary += String.fromCharCode(...bytes.subarray(i,i+8192))
        encoded = btoa(binary)
        player.src = URL.createObjectURL(blob)
        player.hidden = clear.hidden = false
        status.textContent = 'Voice attached'
      } catch { status.textContent = 'Recording failed. Try again or type.' }
      finally { ready() }
    }
    recorder.start()
    record.disabled = false
    record.textContent = '■ Stop'
    let seconds = 30
    status.textContent = 'Recording…'
    timer = setInterval(()=>{
      status.textContent = 'Recording · '+ --seconds+' s left'
      if (!seconds) recorder.stop()
    },1000)
  } catch {
    stream?.getTracks().forEach(t=>t.stop())
    ready()
    status.textContent = 'Microphone unavailable. Allow access or type below.'
  }
}
form.onsubmit = async e => {
  e.preventDefault()
  const message = $('textarea').value.trim(), kind = $('#kind').value
  if (!message && !encoded) { status.textContent = 'Add text or voice first.'; return }
  send.disabled = record.disabled = true
  status.textContent = 'Publishing…'
  try {
    const result = await fetch('/api/posts',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({kind,message,audio:encoded})})
    const data = await result.json()
    if (!result.ok) { status.textContent = data.error; return }
    form.reset()
    dialog.close()
    select(kind)
    location.hash = 'board'
  } catch { status.textContent = 'Connection failed. Try again.' }
  finally { ready() }
}
load()
