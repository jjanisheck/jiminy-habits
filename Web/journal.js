const $ = s => document.querySelector(s)
const book = $('#book'), dialog = $('dialog'), panel = $('#panel')
const escapeText = value => String(value).replaceAll('&','&amp;').replaceAll('<','&lt;')
  .replaceAll('>','&gt;').replaceAll('"','&quot;')
const icon = (name,size=20) => `<svg width="${size}" height="${size}" aria-hidden="true" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><use href="#icon-${name}"/></svg>`
const disabled = flag => flag ? ' disabled' : ''
const label = text => `aria-label="${escapeText(text)}" title="${escapeText(text)}"`
const ink = color => `--tint:${pigment(color)};--symbol:${color%8===0?"#00edff":"white"}`
const repeat = (n,fn) => Array.from({length:n},(_,i)=>fn(i)).join('')
const metrics = fn => Object.keys(metricNames).map(fn).join('')
const isTouch = () => matchMedia('(pointer:coarse)').matches
// Retain a blank copy, before any notes, ratings or habits are drawn.
const cleanHTML = '<!doctype html>\n'+document.documentElement.outerHTML
const defaultFace='fraunces'
const faceSetting='jiminy.typeface'

let journal = emptyJournal(), saved = null, issue = '', volatileChanges = false
let today = new Date(), month = monthKey(today), selected = today.getDate(), group = 0
let midnightTimer
let current, locked, count, last, noticeTimer
const firstMonth = () => [monthKey(today),...Object.keys(journal.months)].sort()[0]
const dateTitle = day => monthName(month)+' '+day

function notify(text) {
  if (dialog.open) { $('#error').textContent=text; return }
  clearTimeout(noticeTimer)
  $('#notice').textContent = text
  $('#notice').hidden = false
  noticeTimer = setTimeout(()=>$('#notice').hidden=true,5500)
}

// Typography belongs to this browser, separately from the journal and its backups.
function readTypeface() {
  try {
    const choice=localStorage.getItem(faceSetting)
    if (choice==='syne') return 'caprasimo'
    return Object.hasOwn(faces,choice) ? choice : defaultFace
  } catch { return defaultFace }
}
function applyTypeface(choice) {
  document.body.dataset.face=choice
  for(const option of panel.querySelectorAll('.faces button')) {
    option.setAttribute('aria-pressed',String(option.dataset.face===choice))
  }
  layout()
  document.fonts.ready.then(layout)
}

function readStore() {
  let raw
  try {
    raw = localStorage.getItem(storageKey)
    const value = raw===null ? emptyJournal() : decode(raw)
    journal=value
    saved=raw
  } catch {
    issue = raw != null ? 'damaged' : 'unavailable'
    return
  }
  if (!raw) {
    try {
      localStorage.setItem(storageKey+'.test','1')
      localStorage.removeItem(storageKey+'.test')
    } catch { issue='unavailable' }
  }
}

// Save one snapshot atomically. Never overwrite unreadable data or a newer
// snapshot in a second tab while a form is being edited here.
function commit(next) {
  const value = JSON.stringify(next)
  if (issue==='damaged') {
    notify('The original journal could not be read. Download it from the warning button before recovering it.')
    return false
  }
  if (issue==='unavailable') {
    volatileChanges=true
  } else {
    try {
      if (localStorage.getItem(storageKey)!==saved) {
        notify('Your journal changed in another window. Close this editor and try again.')
        return false
      }
      localStorage.setItem(storageKey,value)
      saved=value
    } catch {
      notify('Couldn’t save. Check browser storage space and permissions, then try again.')
      return false
    }
  }
  journal=next
  return true
}
function change(edit) {
  const now = new Date()
  if (month!==monthKey(now) || selected>now.getDate()) {
    refreshDate()
    notify('Only days through today in the current month can be edited.')
    return false
  }
  const updated = structuredClone(current)
  edit(updated)
  if (!commit({version:1,months:{...journal.months,[month]:updated}})) return false
  render()
  return true
}
function syncTabs() {
  if (dialog.open || issue) return
  try {
    if (saved===localStorage.getItem(storageKey)) return
    readStore()
    if (month<firstMonth()) moveTo(monthKey(today))
    else render()
  } catch { notify('Couldn’t read this browser’s storage.') }
}
function scheduleMidnight() {
  clearTimeout(midnightTimer)
  const now=new Date()
  const midnight=new Date(now.getFullYear(),now.getMonth(),now.getDate()+1)
  midnightTimer=setTimeout(()=>{
    refreshDate()
    scheduleMidnight()
  },midnight-now+50)
}
function refreshDate() {
  const now = new Date()
  const newMonth = monthKey(now)!==monthKey(today)
  const newDay = newMonth || now.getDate()!==today.getDate()
  today=now
  if (newMonth) {
    if (dialog.open) dialog.close()
    moveTo(monthKey(today))
  } else if (newDay && !locked && !dialog.open) {
    selected=today.getDate()
    render()
  }
}
function moveTo(key) {
  if (key<firstMonth() || key>monthKey(today)) return
  group=0
  month=key
  selected=key===monthKey(today) ? today.getDate() : daysIn(key)
  render()
}

function controls() {
  const action = (name,text,symbol,off=false) => `<button class="${name}" ${label(text)}${disabled(off)}><i>${icon(symbol,name.includes('arrow')?16:19)}</i></button>`
  $('nav').innerHTML =
    action('arrow previous','Previous month','chevron-left',month<=firstMonth())+
    action('arrow following','Next month','chevron-right',!locked)+
    (locked?'<div class="locked"><span>Locked</span></div>':action('add','Add habit','plus'))+
    action(issue?'storage issue':'storage','Local storage, display and help',issue?'triangle-alert':'hard-drive')
}
function slots() {
  return Math.min(8,Math.max(6,current.habits.length-group*8))
}
function headings() {
  const more = current.habits.length>8
  const wrap = (group+1)*8>=current.habits.length
  const pager = more ? `<button class="group" ${label(wrap?'First habits':'More habits')}>${icon(wrap?'chevron-left':'chevron-right',17)}</button>` : ''
  $('#headings').innerHTML =
    `<div class="dates"><span>D</span><span>#</span></div><div class="notes">NOTE${pager}</div>`+
    repeat(slots(),i=>{
      const index=group*8+i, h=current.habits[index]
      if (!h) return locked ? '<div></div>' :
        `<button class="label add" ${label('New habit')}><span class="tile">${icon('plus')}</span></button>`
      return `<button class="label edit" data-index="${index}" style="${ink(h.color)}" ${label(h.name)}${disabled(locked)}><span class="tile">${icon(h.icon)}</span></button>`
    })+metrics(key=>`<div></div><div class="metric" aria-label="${metricNames[key]}">
      <span>${key==='day'?'RATING':'SLEEP'}</span>
      <div>${scores.map(n=>'<small>'+n+'</small>').join('')}</div></div>`)
}
function dailyRow(d) {
  const future=d>last, active=d===selected, writable=!locked && !future
  const note=current.memories[d]||''
  const prompt=active && writable ? '<span>Write a note…</span>' : ''
  const desc=dateTitle(d)
  const memory = `<button class="memory" aria-label="Memory for ${desc}" title="${escapeText(note || 'Write a note')}"${disabled(!writable&&!note)}>${note?escapeText(note):prompt}</button>`
  const columns = slots()
  const marks = repeat(columns,i=>{
    const index=group*8+i, h=current.habits[index]
    const band='--band:'+scale[Math.round(i*(scale.length-1)/(columns-1))]
    if (!h) return `<div class="mark" aria-hidden="true" style="${band}"></div>`
    return `<button class="mark active" data-index="${index}" style="${band};${ink(h.color)}" ${label(h.name+', '+desc)} aria-pressed="${h.days.includes(d)}"${disabled(!writable)}></button>`
  })
  const date = `<button class="date dates" ${label(desc)} aria-pressed="${active}"${disabled(future)}><span>${"SMTWTFS"[monthDate(month,0,d).getDay()]}</span><span>${d}</span></button>`
  const plots = metrics(key=>{
    const value = current[key][d]
    const descText = metricNames[key]+', '+desc+', '+(value?value+' out of 5':'Unrated')
    return `<div></div><button class="score" ${label(descText)}${disabled(!writable)}></button>`
  })
  return `<div class="grid row${future?' future':''}${active?' selected':''}" data-day="${d}">${date+memory+marks+plots}</div>`
}
function render() {
  const focus=document.activeElement
  const oldRow=focus?.closest('.row')
  const index=oldRow?[...oldRow.children].indexOf(focus):-1
  current=pageFor(journal,month)
  count=daysIn(month)
  locked=month!==monthKey(today)
  last=locked ? count : today.getDate()
  selected=Math.min(last,selected)
  group=Math.min(group,Math.max(0,Math.ceil(current.habits.length/8)-1))
  book.dataset.month=monthDate(month).getMonth()+1
  book.style.setProperty('--days',count)
  $('h1').innerHTML=`<span><b>${monthName(month)}</b><small>${month.slice(0,4)}</small></span>`
  controls()
  headings()
  $('#rows').innerHTML=repeat(count,i=>dailyRow(i+1))
  layout()
  if (oldRow) $('#rows').children[oldRow.dataset.day-1]?.children[index]?.focus({preventScroll:true})
}

const scoreColors = {5:'#42dd78',4:'#b2e443',3:'#ffda32',2:'#ff952b',1:'#ff5055'}
const traceStops = scores.map((score,i)=>
  `<stop offset="${i/(scores.length-1)}" stop-color="${scoreColors[score]}"/>`).join('')

function drawGraphs(plot,height,gap) {
  const row=height/count, radius=Math.min(6.1,plot*.046,row*.26)
  const stroke=Math.min(2.4,Math.max(1.3,radius*.48))
  const extra=Math.min(6,gap*.25)
  const highlight=`<rect x="${-extra}" y="${(selected-1)*row}" width="${plot+2*extra}" height="${row}" rx="${Math.min(6,row*.24)}" fill="url(#selection)"/>`
  const rules=repeat(count-1,i=>`M0 ${(i+1)*row}h${plot}`)
  $('#graphs').innerHTML=metrics(key=>{
    // Anchor the shared line and dot gradient to the centers of the outer score columns.
    const rainbow=`url(#trace-${key})`
    const inset=plot/(2*scores.length)
    let path='', dots='', connected=false
    for(let d=1;d<=last;d++) {
      const value=current[key][d]
      if(!value) { connected=false; continue }
      const x=(5.5-value)*plot/5, y=(d-.5)*row
      path+=(connected?'L':'M')+x+' '+y
      connected=true
      const point=d===selected ? `r="${radius*1.36}" fill="#6338b9" stroke="${rainbow}" stroke-width="${stroke}"` : `r="${radius}"`
      dots+=`<circle cx="${x}" cy="${y}" ${point}/>`
    }
    const bands=scale.map(color=>`<i style="--band:${color}"></i>`).join('')
    return `<div class="graph">${bands}<svg viewBox="0 0 ${plot} ${height}" preserveAspectRatio="none" fill="currentColor">
      <defs><linearGradient id="trace-${key}" gradientUnits="userSpaceOnUse" x1="${inset}" x2="${plot-inset}" y1="0" y2="0">${traceStops}</linearGradient></defs>
      <path d="${rules}" fill="none" stroke="var(--rule)" stroke-width="${1/devicePixelRatio}" shape-rendering="crispEdges"/>
      ${highlight}
      <g fill="${rainbow}"><path d="${path}" fill="none" stroke="${rainbow}" stroke-width="${stroke}" stroke-linejoin="round"/>${dots}</g>
    </svg></div>`
  })
}
function layout() {
  const width=book.clientWidth, height=book.clientHeight
  if (!width || !height) return
  const short=height<510
  const margin=width<620 ? 9 : Math.min(38,width*.016)
  const usable=width-2*margin, grid=usable*2/3
  const narrow=grid<450, compact=usable<700
  const banner=short?40:Math.max(50,Math.min(102,width*.061,height*.109))
  const labels=short?29:Math.min(60,Math.max(37,grid*.06))
  const control=Math.min(usable<345?32:compact?38:64,banner*.82)
  const logo=Math.min(banner*.55,usable*.084)
  const share=(slots()===6 ? .46 : .51) + (narrow ? .055 : 0)
  const step=grid*share/slots()
  const tile=step*(narrow ? .91 : .79)
  const gap=usable/3<220 ? 5 : Math.min(usable/3*.083,45)
  const plot=usable/6-gap
  const px=(name,n)=>book.style.setProperty('--'+name,n+'px')
  book.classList.toggle('narrow',narrow)
  // December's workshop needs room to the left of the month title.
  book.classList.toggle('wide',book.dataset.month==='12' ? width>=620 : width/banner>10)
  book.style.setProperty('--slots',slots())
  px('margin',margin)
  px('foot',short?4:width<620?6:Math.min(28,height*.03))
  px('banner',banner)
  px('labels',labels)
  px('control',control)
  px('logo',logo)
  px('logo-start',compact?0:10)
  px('title-start',compact?logo+6:4*control+16)
  px('title-end',4*control+(compact?6:16))
  px('title-size',Math.min(46,banner*.47))
  px('weekday',narrow?14:Math.min(37,Math.max(22,grid*.035)))
  px('number',narrow?21:Math.min(60,Math.max(32,grid*.055)))
  px('inset',narrow?3:Math.min(20,grid*.019))
  px('step',step)
  px('tile',tile)
  px('tile-height',Math.min(labels*.82,tile*1.22))
  px('plot',plot)
  px('gutter',gap)
  px('rule-width',1/devicePixelRatio)
  const entries=$('#entries').getBoundingClientRect().height
  px('row',entries/count)
  fitMonthTitle()
  drawGraphs(plot,entries,gap)
}
function fitMonthTitle() {
  const title=$('h1 span')
  title.style.transform='scale('+Math.min(1,title.parentElement.clientWidth/title.offsetWidth)+')'
}
function start() {
  readStore()
  document.body.dataset.face=readTypeface()
  render()
  $('#launch').remove()
  // Resize the title as soon as the viewport changes, before the next grid layout.
  window.addEventListener('resize',fitMonthTitle)
  new ResizeObserver(layout).observe(document.body)
  document.fonts.ready.then(layout)
  window.addEventListener('storage',event=>{
    if(event.key===faceSetting || event.key===null) applyTypeface(readTypeface())
    if(event.key===storageKey || event.key===null) syncTabs()
  })
  window.addEventListener('focus',()=>{ refreshDate(); syncTabs() })
  document.addEventListener('visibilitychange',()=>{ if (!document.hidden) {refreshDate(); syncTabs()} })
  scheduleMidnight()
  setInterval(refreshDate,30000) // Also pick up time-zone and system clock changes.
  if(issue) showTools()
}
// Editors share native dialog focus handling and Escape dismissal.
function show(type,html) {
  dialog.dataset.type=type
  panel.innerHTML=html
  panel.onclick=null
  panel.onsubmit=null
  $('#error').textContent=''
  $('#notice').hidden=true
  if(!dialog.open) dialog.showModal()
  dialog.scrollTop=0
}
const title = text=>`<h2 id="editor-title">${escapeText(text)}</h2>`
const done='<button type="button" class="close primary">Done</button>'
const formBar = action=>`<div class="bar"><button type="button" class="close">Cancel</button><button type="submit" class="primary">${action}</button></div>`
const badge = h=>`<span class="badge" style="${ink(h.color)}">${icon(h.icon,22)}</span>`

function habitEditor(index) {
  if (locked) return
  const old=current.habits[index]
  const taken=new Set(current.habits.filter(h=>h!==old).map(h=>h.color))
  let next=0
  while (taken.has(next)) next++
  const draft=old?{...old}:{name:'',color:next,icon:'leaf',days:[]}
  show('habit',`<form>${formBar(old?'Save':'Add habit')}
    ${title(old?'Edit habit':'New habit')}
    <div class="entry">${badge(draft)}<input id="name" autocomplete="off" aria-label="Habit name" placeholder="Habit name" value="${escapeText(draft.name)}"></div>
    <p id="hint">Use one word for the habit name.</p>
    <fieldset><legend>Color</legend><div class="colors"></div></fieldset>
    <fieldset><legend>Icon</legend><div class="icons"></div></fieldset>
    <p>Applies to ${monthName(month)} and future months. Previous months stay locked.</p>
    ${old?'<button class="danger" type="button">Remove habit</button>':''}</form>`)
  const field=$('#name')
  function validate() {
    draft.name=field.value.trim()
    const valid=validName(draft.name)
    $('#hint').classList.toggle('invalid',!valid && !!draft.name)
    $('form .primary').disabled=!valid
  }
  function choices() {
    const start=Math.floor(draft.color/8)*8
    $('.badge').outerHTML=badge(draft)
    $('.colors').innerHTML=repeat(8,i=>{
      const n=start+i, chosen=draft.color===n
      return `<button type="button" data-color="${n}" ${label(palette[i][0])} aria-pressed="${chosen}"${disabled(taken.has(n))}><i style="${ink(n)}">${chosen?icon('check',18):''}</i></button>`
    })
    $('.icons').style.setProperty('--tint',pigment(draft.color))
    $('.icons').innerHTML=Object.entries(symbols).map(([key,name])=>
      `<button type="button" data-icon="${key}" ${label(name)} aria-pressed="${key===draft.icon}">${icon(key)}</button>`).join('')
  }
  field.oninput=validate
  validate()
  choices()
  panel.onclick=event=>{
    const b=event.target.closest('button')
    if(!b) return
    if(b.matches('.danger')) {
      if (confirm('Remove '+old.name+' and its marks for this month? It will stop carrying over. Earlier months stay locked.') &&
          change(p=>{ p.habits.splice(index,1); arrangeColors(p.habits) })) dialog.close()
    } else if(b.hasAttribute('data-color')) {
      draft.color=+b.dataset.color
      choices()
      $('.colors [aria-pressed=true]').focus({preventScroll:true})
    } else if(b.dataset.icon) {
      draft.icon=b.dataset.icon
      choices()
      $('.icons [aria-pressed=true]').focus({preventScroll:true})
    }
  }
  panel.onsubmit=event=>{
    event.preventDefault()
    validate()
    if(!validName(draft.name)) return
    if(change(p=>{
      if (old) p.habits[index]=draft
      else p.habits.push(draft)
    })) {
      if(!old) { group=Math.floor((current.habits.length-1)/8); render() }
      dialog.close()
    }
  }
  if(!old) field.focus()
}
function memoryEditor() {
  const original=current.memories[selected]||''
  const name=title(dateTitle(selected)+', '+month.slice(0,4))
  if(locked) {
    show('memory',`<div class="bar">${name}${done}</div><div class="read-only">${escapeText(original)}</div>`)
    return
  }
  show('memory',`<form>${formBar('Save')}${name}<textarea aria-label="Daily memory" placeholder="Write a note…"></textarea></form>`)
  const field=$('textarea')
  field.value=original
  field.focus()
  field.setSelectionRange(original.length,original.length)
  panel.onsubmit=event=>{
    event.preventDefault()
    const text=field.value.trim()
    if(change(p=>{
      if(text) p.memories[selected]=text
      else delete p.memories[selected]
    })) dialog.close()
  }
}
function toggle(index) {
  return change(p=>{
    const h=p.habits[index]
    if(h.days.includes(selected)) h.days=h.days.filter(n=>n!==selected)
    else h.days.push(selected)
  })
}
function dayEditor(type) {
  function draw() {
    const bar=`<div class="bar"><button class="prev" ${label('Previous day')}${disabled(selected===1)}>${icon('chevron-left')}</button>
      ${title(dateTitle(selected))}
      <button class="next" ${label('Next day')}${disabled(selected===last)}>${icon('chevron-right')}</button>${done}</div>`
    if(type==='checklist') {
      const list=current.habits.map((habit,i)=>{
        const checked=habit.days.includes(selected)
        return `<button class="line" data-index="${i}" aria-pressed="${checked}" style="${ink(habit.color)}">${badge(habit)}${escapeText(habit.name)}<i>${checked?icon('check',17):''}</i></button>`
      }).join('')
      return bar+'<div class="list">'+list+'</div>'
    }
    return bar+metrics(key=>{
      const choices=scores.map((n,i)=>`<button data-metric="${key}" data-score="${n}" ${label(metricNames[key]+', '+n+' out of 5')} aria-pressed="${current[key][selected]===n}" style="--band:${scale[i]}">${n}</button>`).join('')
      return `<fieldset><legend>${metricNames[key]}</legend><div class="rating">${choices}</div></fieldset>`
    })+'<p>5 is best. Tap the selected score again to clear it.</p>'
  }
  show(type,draw())
  panel.onclick=event=>{
    const b=event.target.closest('button')
    if(!b || b.disabled) return
    const offset=$('.list')?.scrollTop
    const focus=[...panel.querySelectorAll('button')].indexOf(b)
    if(b.matches('.prev,.next')) {
      selected+=b.matches('.prev')?-1:1
      render()
    } else if(b.matches('.line')) {
      if(!toggle(+b.dataset.index)) return
    } else if(b.dataset.metric) {
      const key=b.dataset.metric, score=+b.dataset.score
      if(!change(p=>{
        if(p[key][selected]===score) delete p[key][selected]
        else p[key][selected]=score
      })) return
    } else return
    panel.innerHTML=draw()
    if($('.list')) $('.list').scrollTop=offset
    panel.querySelectorAll('button')[focus]?.focus({preventScroll:true})
  }
}
// WebKit can report a mouse click after a touch pointerdown.
let lastPointer
book.addEventListener('pointerdown',event=>{ lastPointer=event.pointerType })
book.addEventListener('click',event=>{
  const pointer=event.detail ? lastPointer || event.pointerType : event.pointerType
  lastPointer=undefined
  const b=event.target.closest('button')
  if(!b || b.disabled) return
  if (b.matches('.storage')) return showTools()
  if (b.matches('.arrow')) return moveTo(monthKey(monthDate(month,b.matches('.previous')?-1:1)))
  if (b.matches('.add')) return habitEditor()
  if (b.matches('.edit')) return habitEditor(+b.dataset.index)
  if (b.matches('.group')) {
    group=(group+1)%Math.ceil(current.habits.length/8)
    render()
    return
  }
  const d=+b.closest('.row')?.dataset.day
  if(!d || d>last) return
  selected=d
  const touch=pointer==='touch' || (!pointer && isTouch())
  if (b.matches('.mark') && !touch) {toggle(+b.dataset.index);return}
  render()
  if (b.matches('.mark')) dayEditor('checklist')
  if (b.matches('.score')) dayEditor('scores')
  if (b.matches('.memory')) memoryEditor()
})
dialog.addEventListener('click',e=>{
  if(e.target.closest('.close')) dialog.close()
})
dialog.addEventListener('close',()=>{ panel.replaceChildren(); syncTabs() })
document.addEventListener('keydown',e=>{
  if(e.key==='s' && (e.metaKey || e.ctrlKey) && dialog.open && $('form')) {
    e.preventDefault()
    $('form').requestSubmit()
  }
})
function download(filename,data,type) {
  const url=URL.createObjectURL(new Blob([data],{type}))
  const link=document.createElement('a')
  link.href=url
  link.download=filename
  document.body.append(link)
  link.click()
  link.remove()
  setTimeout(()=>URL.revokeObjectURL(url),60000)
}
function showTools() {
  const fullscreen=document.fullscreenElement || document.webkitFullscreenElement
  const supportsFullscreen=document.fullscreenEnabled || document.webkitFullscreenEnabled
  const place=location.protocol==='file:'?'file':'site'
  const tools=(key,name,pic)=>`<button class="line" data-tool="${key}">${icon(pic)}${name}</button>`
  const options=Object.entries(faces).map(([choice,[display,body]])=>
    `<button data-face="${choice}" aria-pressed="${choice===document.body.dataset.face}" aria-label="${display} + ${body}">
      <strong>${display}</strong><span>+ ${body}</span></button>`).join('')
  const message=issue==='unavailable'?
    'Saving is blocked. Entries will disappear when you close this window. Export a backup before leaving.':
    issue==='damaged'?'The saved journal is unreadable. Editing is paused. Download the original data before restoring a backup.':
    `Jiminy saves in this browser on this device. Keep using the same ${place} and browser profile. Private browsing and clearing site data can erase entries.`
  show('tools',`<div class="bar">${title(issue?'Storage warning':'On this device')}${done}</div>
    <fieldset class="typeface"><legend>Journal typeface</legend><div class="faces">${options}</div></fieldset>
    <p class="${issue?'invalid':''}">${message}</p>
    <details class="guide">
      <summary>How to use Jiminy</summary>
      <ol>
        <li>Choose <strong>+</strong> and enter one word, like <em>Walk</em>. Pick a color and icon. Select the icon above its column to edit it.</li>
        <li>Find today’s highlighted row. Tap a habit for the day’s checklist, or click it with a mouse to mark it directly.</li>
        <li>Choose the Note column to save a memory. Choose a graph on the right to rate your day and sleep. Five is best. Select a score again to clear it.</li>
        <li>Catch up on missed days before the month ends. At midnight on the first, the old page locks and your habits carry over.</li>
        <li>Use the arrows at the top to revisit past months. To move your journal to another browser or copy of Jiminy, export a backup here and restore it there.</li>
      </ol>
    </details>
    <div class="tools">
      ${tools('export',issue==='damaged'?'Download original data':'Export journal backup','download')}
      ${tools('restore','Restore journal backup','upload')}
      ${supportsFullscreen?tools('fullscreen',fullscreen?'Exit full screen':'Full screen',fullscreen?'shrink':'expand'):''}
      ${tools('html','Save a blank HTML copy','file-code-2')}
    </div>
    <p>Backups include all months and memories in plain text. Keep them private. The HTML copy contains only the app. The website and downloaded file save separately.</p>
    <input hidden type="file" accept=".json,application/json" id="restore">`)
  panel.onclick=async e=>{
    const face=e.target.closest('.faces button')?.dataset.face
    if(face) {
      applyTypeface(face)
      try { localStorage.setItem(faceSetting,face) }
      catch { notify('This browser can only keep the typeface until you close this page.') }
      return
    }
    const button=e.target.closest('[data-tool]')
    if(!button) return
    const action=button.dataset.tool
    if(action==='export') {
      const data=issue==='damaged'?localStorage.getItem(storageKey):JSON.stringify(journal,null,2)
      download('Jiminy-'+monthKey(today)+'-'+String(today.getDate()).padStart(2,'0')+'.json',data,'application/json')
    }
    if(action==='restore') $('#restore').click()
    if(action==='html') download('Jiminy.html',cleanHTML,'text/html;charset=utf-8')
    if(action==='fullscreen') {
      dialog.close()
      const root=document.documentElement
      try {
        if(fullscreen) await (document.exitFullscreen||document.webkitExitFullscreen).call(document)
        else await (root.requestFullscreen||root.webkitRequestFullscreen).call(root)
      } catch { notify('This browser could not switch to full screen.') }
    }
  }
  $('#restore').onchange=async e=>{
    const input=e.target, file=input.files[0]
    if(!file) return
    input.value=''
    let next
    try { next=decode(await file.text()) }
    catch { notify('Choose a valid Jiminy JSON backup. Your journal is unchanged.');return }
    if(!dialog.open || !input.isConnected) return
    if(!confirm('Replace your entire journal, including locked months, with this backup? This cannot be undone.')) return
    if(issue==='damaged') {
      try { saved=localStorage.getItem(storageKey); issue='' }
      catch { notify('There is no access to browser storage.'); return }
      if (!commit(next)) {issue='damaged';return}
    } else if(!commit(next)) return
    dialog.close()
    moveTo(monthKey(today))
    notify(issue?'Restored for this session only.':'Journal restored.')
  }
}
window.addEventListener('beforeunload',e=>{
  if(volatileChanges) { e.preventDefault(); e.returnValue=true }
})
start()
