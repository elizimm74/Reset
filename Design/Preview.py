"""Make an offline preview from Reset's own UI test on the iPhone simulator."""

import argparse
import base64
from html import escape
import json
from pathlib import Path
import re
import subprocess
import tempfile

PROJECT = Path(__file__).resolve().parents[1]
APP = PROJECT / "Reset"

# ID in testCompleteReset, navigation title, artwork.
# Group related states together even when the test visits them out of order.
SCREENS = [
    (1, "Welcome", "Dusk"),
    (2, "Choose a reset", "Dawn"),
    (3, "One-minute timer", "Tarn"),
    (4, "First win", "Grove"),
    (5, "Main goal", "Ridge"),
    (6, "Scrolling estimate", "Coast"),
    (7, "Trade time", "BloomSky"),
    (8, "Your week", "Tarn"),
    (9, "Obstacle", "Noon"),
    (10, "Personal rule", "Grove"),
    (11, "Alarm sounds", "Dawn"),
    (12, "Movement", "Tarn"),
    (13, "Work project", "Noon"),
    (14, "First action", "Coast"),
    (15, "Skill library", "BloomSky"),
    (16, "Experience", "Grove"),
    (17, "Practice plan", "Ridge"),
    (18, "Daily split", "Tarn"),
    (19, "Schedule", "Dawn"),
    (20, "Journal prompt", "Coast"),
    (21, "Reminders", "BloomSky"),
    (22, "Six months", "Ridge"),
    (23, "Your routine", "Dusk"),
    (24, "Today", "Dusk"),
    (25, "Focus", "Tarn"),
    (27, "My plan", "Grove"),
    (28, "Edit routine", "Grove"),
    (33, "Journal", "Coast"),
    (29, "Mood check-in", "BloomSky"),
    (26, "Progress", "Ridge"),
    (31, "Calendar", "Noon"),
    (32, "Challenge", "BloomSky"),
    (30, "Day complete", "Dusk"),
]
SCENES = [
    ("Dawn", "Sunrise", "#ffacce", 2),
    ("Tarn", "Lake", "#54ffb3", 25),
    ("Grove", "Forest", "#c2f69a", 27),
    ("Coast", "Coast", "#aabdff", 33),
    ("BloomSky", "Bloom", "#ffaaed", 29),
    ("Ridge", "Summit", "#ceb0ff", 26),
    ("Noon", "Glacier", "#4dd6ff", 31),
    ("Dusk", "Dusk", "#ceb0ff", 30),
]


def uri(path, kind="image/png"):
    return "data:" + kind + ";base64," + base64.b64encode(path.read_bytes()).decode("ascii")


def render(destination, folder):
    manifest = json.loads((folder / "manifest.json").read_text())
    photos = {}
    reactions = {"Sleepy":40, "Determined":41, "Relaxed":42}
    for test in manifest:
        if not any(name in test["testIdentifier"] for name in ("testCompleteReset","testImportFromFiles","testNotebookAndGuidance")):
            continue
        for shot in test["attachments"]:
            match = re.match(r"^(\d\d)-", shot["suggestedHumanReadableName"])
            if shot["suggestedHumanReadableName"].startswith("Guide_"):
                photos[39] = folder / shot["exportedFileName"]
            variant = reactions.get(shot["suggestedHumanReadableName"].split("_")[0])
            if variant is not None:
                photos[variant] = folder / shot["exportedFileName"]
            if match:
                photos[int(match[1])] = folder / shot["exportedFileName"]
    screens = SCREENS.copy()
    if 39 in photos:
        screens.insert(24,(39, "Workout guide", "Dawn"))
    if all(key in photos for key in (34,37,38)):
        index = next(i for i, screen in enumerate(screens) if screen[0] == 28)
        screens[index:index] = [(34, "Alarm settings", "Dawn"), (37, "Trim your sound", "Tarn"),
                                (38, "My sounds", "Dawn")]
    for key, after, label, art in [(40,2,"My energy","Dawn"), (41,40,"My focus","Dawn"), (42,12,"Yoga","Tarn")]:
        if key in photos and any(row[0] == after for row in screens):
            index = next(i for i, row in enumerate(screens) if row[0] == after)
            screens.insert(index + 1, (key,label,art))
    missing = [name for key, name, _ in screens if key not in photos]
    if missing:
        raise ValueError("Incomplete capture. Missing " + ", ".join(missing))
    for path in photos.values():
        if not path.read_bytes().startswith(b"\x89PNG"):
            raise ValueError(f"Expected a PNG capture for {path.name}")
    options, images, swatches = [], [], []
    for i, (key, name, art) in enumerate(screens, start=1):
        options.append(f'<option value="{key}">{i:02d} · {escape(name)}</option>')
        images.append(f'<img hidden alt="{escape(name)} screen" data-scene="{art}" src="{uri(photos[key])}">')
    for art, name, color, start in SCENES:
        picture = APP / "Assets.xcassets" / (art + ".imageset") / (art + ".png")
        swatches.append(
            f'<button data-art="{art}" data-start="{start}" data-color="{color}" '
            f'aria-label="Explore {name}" title="{name}" style="background-image:url({uri(picture)})"></button>'
        )
    clips = {name: uri(APP / (name + ".wav"), "audio/wav")
             for name in ("Drift", "Bloom", "Orbit", "Ripple", "Pulse", "Glass")}
    font = APP / "Fonts" / "bricolagegrotesque.ttf"
    tokens = {
        "APPICON": uri(APP / "Assets.xcassets/AppIcon.appiconset/Icon.png"),
        "TYPEFACE": uri(font, "font/ttf"),
        "LICENSE": font.with_name("bricolagegrotesque-OFL.txt").read_text(),
        "OPTIONS": "".join(options),
        "IMAGES": "".join(images),
        "SCENES": "".join(swatches),
        "CLIPS": json.dumps(clips),
    }
    page = re.sub(r"@@(\w+)@@", lambda m: tokens[m[1]], TEMPLATE)
    temp = destination.with_suffix(".html.tmp")
    temp.write_text(page)
    temp.replace(destination)
    print(f"Wrote {len(screens)} screens, {len(swatches)} scenes and {len(clips)} sounds to {destination}")


TEMPLATE = r'''<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Reset · iPhone preview</title>
<style>
@font-face{font-family:Bricolage;src:url(@@TYPEFACE@@) format('truetype');font-weight:200 800;font-display:swap}
*{box-sizing:border-box}
:root{color-scheme:dark;--accent:#ffacce;--muted:#bec0cb;--surface:#1b1c24}
body{margin:0;background:#08090d;color:#fff;font:500 16px/1.4 Bricolage,sans-serif}
main{min-height:100svh;padding:24px;display:flex;align-items:center;justify-content:center;gap:clamp(32px,7vw,120px)}
aside{width:326px;text-align:center}
.brand,h1{font-weight:800;font-variation-settings:'opsz' 96;letter-spacing:-.035em}
.brand{display:flex;align-items:center;justify-content:center;gap:7px;font-size:24px}
.brand img{width:36px;border-radius:9px}
h1{font-size:clamp(34px,4vw,44px);line-height:1.1;margin:20px 0 10px;text-wrap:balance}
small{display:block;color:var(--accent);font-size:12px;font-weight:700;letter-spacing:.12em;text-transform:uppercase}
p{font-size:15px;color:var(--muted);margin:0 auto 21px;max-width:275px;line-height:1.45}
nav,.links{display:flex;align-items:center;justify-content:center;gap:8px}
button,select{font:inherit;font-weight:650;background:var(--surface);color:white;border:0;cursor:pointer;touch-action:manipulation}
button{padding:0}
button:disabled{opacity:.33;cursor:default}
button:focus-visible,select:focus-visible{outline:3px solid var(--accent);outline-offset:3px}
nav button{width:44px;height:44px;display:grid;place-items:center;border-radius:50%}
nav svg{width:19px;fill:none;stroke:currentColor;stroke-linecap:round;stroke-linejoin:round;stroke-width:2.2}
#next{background:white;color:#08090d}
select{height:44px;padding:0 13px;border-radius:22px;font-size:15px;min-width:0;flex:1;text-align:center;text-align-last:center}
#scenes{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:9px;margin:12px 0 15px}
#scenes button{position:relative;aspect-ratio:1.3;border-radius:13px;background-position:center;background-size:cover}
#scenes button[aria-pressed=true]:after{content:'';width:7px;height:7px;border-radius:50%;background:#fff;position:absolute;left:calc(50% - 3.5px);bottom:5px}
#scenes button:hover{transform:translateY(-3px)}
.links{margin-top:10px;gap:16px}
.links button{background:none;min-height:40px;font-size:14px;color:var(--muted)}
.links button[aria-current=true],.links button:hover{color:var(--accent)}
#sounds:not([hidden]){display:grid;grid-template-columns:repeat(3,1fr);gap:7px;margin:10px 0}
#sounds button{padding:9px 3px;border-radius:13px;font-size:14px;color:var(--accent)}
#sounds button[aria-pressed=true]{color:#0d0e13;background:var(--accent)}
#custom{margin:12px 0 0;font-size:14px}
#custom button,#download{display:inline-block;min-height:40px;border-radius:23px;padding:10px 18px;color:var(--accent);font-weight:700;text-decoration:none;background:var(--surface)}
#custom #pick{background:var(--accent);color:#08090d}
#custom label{display:flex;align-items:center;justify-content:space-between;gap:10px;margin:12px 0 4px}
#custom input[type=range]{accent-color:var(--accent);width:100%;margin:0}
#custom output,#custom footer,#message{font-size:13px;color:var(--muted)}
#custom footer{margin:10px auto 0;max-width:290px}
#filename{display:block;max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;margin-top:12px;color:var(--accent)}
#controls{margin-top:12px}
#download[hidden],#scenes[hidden]{display:none}
main:has(#trim:not([hidden])) p,main:has(#trim:not([hidden])) small,main:has(#trim:not([hidden])) #scenes{display:none}
main:has(#trim:not([hidden])) h1{margin:10px 0 16px}
figure{margin:0;border-radius:min(6svh,57px);overflow:hidden;background:#0d0e13;isolation:isolate;touch-action:pan-y}
img:not([hidden]){height:min(calc(100svh - 48px),915px);display:block;pointer-events:none}
@media(prefers-reduced-motion:no-preference){
  button{transition:transform .18s ease,opacity .18s ease}
  button:active{transform:scale(.93)}
  img:not([hidden]){animation:enter .2s ease}
  @keyframes enter{from{opacity:.6}to{opacity:1}}
}
@media(max-width:740px){
  main{padding:12px;flex-direction:column-reverse;gap:10px}
  .brand,small,p,h1{display:none}
  aside{width:min(100%,390px)}
  #scenes{grid-template-columns:repeat(8,1fr);gap:5px;margin:10px 0 0}
  #scenes button{aspect-ratio:.95;border-radius:9px}
  #scenes button[aria-pressed=true]:after{width:5px;height:5px;left:calc(50% - 2.5px);bottom:3px}
  figure{border-radius:4.5svh}
  img:not([hidden]){width:min(90vw,calc((100svh - 190px)*.46));height:auto}
  .links{margin:0}
  #sounds:not([hidden]){grid-template-columns:repeat(6,1fr);gap:4px;margin:4px 0}
  #sounds button{font-size:12px;padding-block:7px}
}
@media(max-height:520px) and (orientation:landscape){
  main{flex-direction:row;padding:10px}
  .brand,p,small,h1{display:none}
  #scenes{margin:10px 0}
  #scenes button{aspect-ratio:1.8}
  aside{width:min(49vw,330px)}
  img:not([hidden]){height:93svh;width:auto}
}
</style>
<noscript>
<style>
  aside{display:none}
  figure{display:flex;flex-wrap:wrap;justify-content:center;gap:20px;background:none;border-radius:0}
  figure img[hidden]{display:block!important;width:min(88vw,345px);height:auto;border-radius:42px}
</style>
</noscript>
<main>
<aside>
 <div class="brand"><img alt="" src="@@APPICON@@">Reset</div>
 <h1 aria-live="polite"></h1>
 <p>Swipe through the iPhone screens or choose a landscape to explore.</p>
 <small>Jump to a scene</small>
 <div id="scenes" role="group" aria-label="Jump to a landscape">@@SCENES@@</div>
 <nav aria-label="Screen navigation">
  <button id="prev" aria-label="Previous screen"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 12H4m7-7-7 7 7 7"/></svg></button>
  <select aria-label="Choose a screen">@@OPTIONS@@</select>
  <button id="next" aria-label="Next screen"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M4 12H20m-7-7 7 7-7 7"/></svg></button>
 </nav>
 <div class="links"><button data-to="1">Onboarding</button><button data-to="24">Today</button><button data-to="11">Alarm sounds</button></div>
 <div id="sounds" hidden role="group" aria-label="Play an alarm sound"></div>
 <section id="custom" hidden>
   <input type="file" id="upload" accept="audio/*,.wav,.m4a,.mp3,.aif,.aiff,.caf" hidden>
   <button id="pick">Import audio</button>
   <div id="trim" hidden>
     <strong id="filename"></strong>
     <label for="offset">Start <output id="position"></output></label>
     <input type="range" id="offset" min="0" step="0.1" value="0" max="60">
     <label for="length">Length <output id="duration"></output></label>
     <input type="range" id="length" min="1" step="0.1" max="29" value="29">
     <div id="controls"><button id="listen">Preview clip</button> <a id="download" hidden>Save WAV</a></div>
   </div>
   <footer>Trim a sound locally, then import the WAV in Reset on your iPhone to set an alarm.</footer>
 </section>
 <div role="status" id="message"></div>
</aside>
<figure aria-label="iPhone screen">@@IMAGES@@</figure>
</main>
<script>
const q = selector => document.querySelector(selector)
const select = q('select'), prev = q('#prev'), next = q('#next')
const imgs = [...document.querySelectorAll('img[data-scene]')], opts = [...select.options], swatches = [...q('#scenes').children]
const jump = [...q('.links').children], sounds = q('#sounds'), clips = @@CLIPS@@
let current = -1, start, playing
function stopSound(){
  if(playing) playing.pause()
  playing = null
  q("#listen").textContent = "Preview clip"
  for(const button of sounds.children) button.ariaPressed = 'false'
  q('#message').textContent = ''
}
for(const [name, src] of Object.entries(clips)){
  const button = document.createElement('button')
  button.textContent = name
  button.ariaPressed = 'false'
  button.onclick = () => {
    const replay = button.ariaPressed === 'true'
    stopSound()
    if(replay) return
    const audio = new Audio(src)
    playing = audio
    button.ariaPressed = 'true'
    audio.onended = () => {if(playing === audio) stopSound()}
    audio.play().catch(() => {
      if(playing === audio){stopSound();q('#message').textContent = 'Preview unavailable'}
    })
  }
  sounds.appendChild(button)
}
// The browser preview processes local audio in memory. The iPhone app schedules the alarm.
const upload = q('#upload'), offset = q('#offset'), length = q('#length'), download = q('#download')
let track, objectURL, renderTimer
function wav(buffer,from,span){
  const rate = buffer.sampleRate, first = Math.round(from*rate)
  const n = Math.min(buffer.length-first,Math.round(Math.min(29,span)*rate))
  if(n<=0) return null
  const bytes = new ArrayBuffer(44+n*2), v = new DataView(bytes)
  const tag = (i,s) => [...s].forEach((c,j)=>v.setUint8(i+j,c.charCodeAt(0)))
  const uint = (i,n) => v.setUint32(i,n,true), short = (i,n) => v.setInt16(i,n,true)
  tag(0,'RIFF');uint(4,36+2*n);tag(8,'WAVEfmt ');uint(16,16);short(20,1)
  short(22,1);uint(24,rate);uint(28,rate*2);short(32,2);short(34,16);tag(36,'data');uint(40,2*n)
  const channels = Array.from({length:buffer.numberOfChannels},(_,i)=>buffer.getChannelData(i))
  let peak = 0
  for(let j=0;j<n;j++) {
    let sample = 0
    for(const channel of channels) sample += channel[first+j]
    const value = Math.round(Math.max(-1,Math.min(1,sample/channels.length))*32767)
    short(44+2*j,value)
    peak = Math.max(peak,Math.abs(value))
  }
  return peak ? new Blob([bytes],{type:'audio/wav'}) : null
}
function clearClip(){
  stopSound()
  clearTimeout(renderTimer)
  if(objectURL) URL.revokeObjectURL(objectURL)
  objectURL = null
  download.hidden = true
  q('#listen').disabled = true
}
function updateClip(){
  clearClip()
  const from = Number(offset.value), span = Math.min(track.duration-from,Number(length.value))
  q('#position').textContent = from.toFixed(1)+' s'
  q('#duration').textContent = span.toFixed(1)+' s'
  renderTimer = setTimeout(()=>{
    const result = wav(track,from,span)
    if(!result){q('#message').textContent='That section is silent. Choose another part.';return}
    objectURL = URL.createObjectURL(result)
    download.href = objectURL
    download.hidden = false
    q('#listen').disabled = false
  },110)
}
q('#pick').onclick = () => {stopSound();upload.click()}
upload.onchange = async () => {
  const file = upload.files[0]
  if(!file) return
  upload.value = ''
  clearClip()
  track = null
  q('#trim').hidden = true
  q('#pick').disabled = true
  q('#message').textContent = 'Reading audio…'
  try {
    const context = new OfflineAudioContext(1,1,44100)
    track = await context.decodeAudioData(await file.arrayBuffer())
    q('#filename').textContent = file.name
    download.download = file.name.replace(/\.[^.]+$/,'') + ' - Reset.wav'
    offset.max = Math.max(0,track.duration-1)
    offset.value = 0
    length.min = Math.min(1,track.duration)
    length.max = Math.min(29,track.duration)
    length.value = length.max
    q('#trim').hidden = false
    q('#pick').textContent = 'Choose another file'
    updateClip()
  } catch {
    q('#message').textContent = 'This browser couldn’t read the file. Try an MP3, WAV or M4A.'
  } finally {q('#pick').disabled = false}
}
offset.oninput = length.oninput = updateClip
q('#listen').onclick = () => {
  const wasPlaying = playing && playing.src === objectURL
  stopSound()
  if(wasPlaying || !objectURL) return
  const audio = new Audio(objectURL)
  playing = audio
  q('#listen').textContent = 'Stop preview'
  audio.onended = ()=>{if(playing === audio) stopSound()}
  audio.play().catch(()=>{if(playing === audio){stopSound();q('#message').textContent='Preview unavailable'}})
}
function show(index){
  if(index < 0 || index >= imgs.length || current === index) return
  stopSound()
  if(current !== -1) imgs[current].hidden = true
  current = index
  select.selectedIndex = index
  imgs[index].hidden = false
  const scene = imgs[index].dataset.scene
  for(const b of swatches){
    b.ariaPressed = String(b.dataset.art === scene)
    if(b.dataset.art === scene) document.documentElement.style.setProperty('--accent',b.dataset.color)
  }
  for(const b of jump) b.setAttribute('aria-current',String(b.dataset.to === select.value))
  const title = opts[index].textContent.split(' · ')[1]
  q('h1').textContent = title
  sounds.hidden = !['11','34','37','38'].includes(select.value)
  q('#custom').hidden = sounds.hidden
  prev.disabled = index === 0
  next.disabled = index === imgs.length - 1
}
const byId = id => show(opts.findIndex(o => o.value === String(id)))
for(const b of jump) b.onclick = () => byId(b.dataset.to)
for(const b of swatches) b.onclick = () => {
  if(imgs[current].dataset.scene !== b.dataset.art) return byId(b.dataset.start)
  for(let step=1; step<=imgs.length; step++){
    const index = (current+step)%imgs.length
    if(imgs[index].dataset.scene === b.dataset.art) return show(index)
  }
}
prev.onclick = () => show(current-1)
next.onclick = () => show(current+1)
select.onchange = () => show(select.selectedIndex)
document.onkeydown = e => {
  if(e.target === select || e.target?.tagName === 'INPUT' || e.metaKey || e.altKey || e.ctrlKey) return
  if(e.key === 'ArrowLeft') show(current-1)
  if(e.key === 'ArrowRight') show(current+1)
}
q('figure').onpointerdown = e => {start = [e.clientX,e.clientY]}
q('figure').onpointerup = e => {
  if(!start) return
  const dx = start[0]-e.clientX, dy = start[1]-e.clientY
  if(Math.abs(dx)>38 && Math.abs(dx)>Math.abs(dy)) show(current+Math.sign(dx))
  start = null
}
q('figure').onpointercancel = () => start = null
function route(){
  const page = opts.findIndex(o => o.textContent.split(' · ')[1].toLowerCase().replaceAll(' ','-') === location.hash.slice(1))
  if(page >= 0) show(page)
  else byId(24)
}
window.onhashchange = route
route()
</script>
<!--
@@LICENSE@@
-->
</html>
'''


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("result", type=Path, help="xcresult containing testCompleteReset")
    parser.add_argument("--output", type=Path, default=PROJECT.parent / "Reset-preview.html")
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as directory:
        subprocess.run(["xcrun", "xcresulttool", "export", "attachments", "--path",
                        str(args.result), "--output-path", directory],
                       check=True, stdout=subprocess.DEVNULL)
        render(args.output, Path(directory))
