import assert from 'node:assert/strict'
import {readFile, mkdir} from 'node:fs/promises'
import {fileURLToPath, pathToFileURL} from 'node:url'
import {chromium, webkit} from 'playwright'

const pageURL=new URL('./Jiminy.html',import.meta.url).href
const out=fileURLToPath(new URL('../DerivedData/Web/',import.meta.url))
await mkdir(out,{recursive:true})
const errors=[]
const key='jiminy.journal.v1'
const monday=new Date(2028,0,31,12)
const nextMonth=new Date(2028,1,1,9)
const marker='Sun on the water 🌊\n<script>bad()</script>'

async function open(browser,touch,init) {
  // WebKit's emulated offline mode also rejects file: navigation.
  const page=await browser.newPage({viewport:touch?{width:390,height:770}:{width:1240,height:890},hasTouch:touch,isMobile:touch,offline:browser.browserType().name()==='chromium'})
  await page.route(/^https?:/,route=>route.abort())
  page.setDefaultTimeout(3500)
  page.on('pageerror',e=>errors.push(e.message))
  page.on('request',r=>{if (/^https?:/.test(r.url())) errors.push(r.url())})
  await page.clock.setFixedTime(monday)
  if(init) await page.addInitScript(init)
  await page.goto(pageURL)
  await page.waitForSelector('.selected')
  return page
}
async function snap(page,filename) {
  await page.evaluate(async()=>{
    await document.fonts.ready
    await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)))
  })
  await page.screenshot({path:out+filename+'.png'})
}
async function checkBands(page,indices) {
  const colors=selector=>page.locator(selector).evaluateAll(cells=>cells.map(cell=>{
    const {backgroundColor,opacity}=getComputedStyle(cell)
    return [backgroundColor,opacity]
  }))
  const graph=await colors('.graph:first-child i')
  assert.equal(graph.length,5)
  assert.deepEqual(await colors('.row:first-child .mark'),indices.map(i=>graph[i]))
}
async function checkScoreTraces(page) {
  const colors=['#42dd78','#b2e443','#ffda32','#ff952b','#ff5055']
  for (const key of ['day','sleep']) {
    const gradient=page.locator('#trace-'+key)
    const paint='url(#trace-'+key+')'
    const graph=page.locator('.graph').filter({has:gradient})
    assert.equal(await gradient.getAttribute('gradientUnits'),'userSpaceOnUse')
    const columns=await gradient.evaluate(g=>{
      const width=g.ownerSVGElement.viewBox.baseVal.width
      const start=g.x1.baseVal.value, end=g.x2.baseVal.value
      return [...g.children].map(s=>Math.round((start+s.offset.baseVal*(end-start))*100/width))
    })
    assert.deepEqual(columns,[10,30,50,70,90])
    assert.equal(await gradient.getAttribute('y1'),await gradient.getAttribute('y2'))
    assert.deepEqual(await gradient.locator('stop').evaluateAll(stops=>stops.map(s=>s.getAttribute('stop-color'))),colors)
    assert.equal(await graph.locator('g path').getAttribute('stroke'),paint)
    assert.equal(await graph.locator('g').getAttribute('fill'),paint)
    assert.equal(await graph.locator('circle[stroke]').getAttribute('stroke'),paint)
    assert.equal(await graph.locator('rect').getAttribute('fill'),'url(#selection)')
  }
}
async function checkFlow(browser,touch) {
  const page=await open(browser,touch)
  const act=selector=>touch?page.tap(selector):page.click(selector)
  const button=name=>page.getByRole('button',{name,exact:true})
  const pressed=async(selector,expected)=>assert.equal(await page.getAttribute(selector,'aria-pressed'),String(expected))
  const tag=browser.browserType().name()+(touch?'-touch':'-desktop')
  async function newHabit(name) {
    await act('nav .add')
    await page.fill('input#name',name)
    await act('form .primary')
  }
  assert.equal(await page.locator('.row').count(),31)
  assert.equal(await page.locator('.mark').count(),31*6)
  await checkBands(page,[0,1,2,2,3,4])
  assert.deepEqual(await page.locator('#headings .dates span, #headings .notes').allTextContents(),['D','#','NOTE'])
  assert.equal(await page.textContent('.selected .date'),'M31')
  assert.deepEqual(await page.locator('.metric span').allTextContents(),['RATING','SLEEP'])
  assert.equal(await page.locator('.metric svg').count(),0)
  assert.deepEqual(await page.locator('.metric div').allTextContents(),['54321','54321'])
  await act('nav .add')
  await page.fill('input#name','Two words')
  assert(await page.isDisabled('form .primary'))
  await page.fill('input#name','Walk')
  await act('[data-color="2"]')
  await act('[data-icon="footprints"]')
  await snap(page,tag+'-habit')
  await act('form .primary')
  assert.equal(await page.getAttribute('.edit','title'),'Walk')
  assert.equal(await page.getAttribute('.edit use','href'),'#icon-footprints')
  await newHabit('Read')
  await act('.selected .mark.active')
  if (touch) {
    await act('dialog [data-index="0"]')
    await act('.prev')
    await act('dialog [data-index="1"]')
    await act('.next')
    await pressed('dialog [data-index="0"]',true)
    await snap(page,tag+'-checklist')
    await act('.close')
  }
  await pressed('.selected .active',true)
  await act('.selected .memory')
  await page.fill('textarea',marker)
  await act('form .primary')
  await act('.selected .score')
  await act('[data-metric=day][data-score="5"]')
  await act('[data-metric=sleep][data-score="3"]')
  await act('[data-metric=sleep][data-score="3"]')
  await pressed('[data-metric=sleep][data-score="3"]',false)
  await act('[data-metric=sleep][data-score="4"]')
  await act('.prev')
  await act('[data-metric=day][data-score="2"]')
  await snap(page,tag+'-score')
  await act('.close')
  await page.reload()
  assert.equal(await page.textContent('.selected .memory'),marker)
  assert.equal(await page.locator('.graph circle').count(),3)
  await checkScoreTraces(page)
  await pressed('.selected .active',true)
  await act('.storage')
  await snap(page,tag+'-tools')
  assert.match(await page.textContent('#panel'), /same file and browser profile/)
  await act('.guide summary')
  assert(await page.isVisible('.guide ol'))
  await act('.guide summary')
  const download=async tool=>{
    const event=page.waitForEvent('download')
    await act('[data-tool='+tool+']')
    return (await event).path()
  }
  const backup=await download('export')
  const raw=await readFile(backup,'utf8')
  assert.equal(JSON.parse(raw).months['2028-01'].habits[0].icon,'footprints')
  const blank=await download('html')
  const html=await readFile(blank,'utf8')
  assert(html.includes('@@')===false && html.includes('Jiminy') && !html.includes('Sun on the water'))
  await page.setInputFiles('#restore',{name:'bad.json',mimeType:'application/json',buffer:Buffer.from('{"version":1,"months":{"bad":1}}')})
  await page.waitForSelector('#error:not(:empty)')
  assert.equal(await page.textContent('.selected .memory'),marker)
  await act('.close')
  await act('.selected .memory')
  await page.fill('textarea','Changed')
  await act('form .primary')
  await act('.storage')
  page.once('dialog',d=>d.accept())
  await page.setInputFiles('#restore',{name:'journal.json',mimeType:'application/json',buffer:Buffer.from(raw)})
  await page.waitForSelector('dialog',{state:'hidden'})
  assert.equal(await page.textContent('.selected .memory'),marker)
  await page.clock.setFixedTime(nextMonth)
  await page.evaluate(()=>window.dispatchEvent(new Event('focus')))
  assert.equal(await page.textContent('h1 b'),'February')
  assert.equal(await page.locator('.row').count(),29)
  assert.equal(await page.locator('.mark[aria-pressed=true],.graph circle').count(),0)
  assert.equal(await page.getAttribute('.edit','title'),'Walk')
  assert(await page.isDisabled('.future .active'))
  assert(await page.isDisabled('.future .memory'))
  assert(await page.isDisabled('.future .score'))
  assert(await page.isDisabled('.future .date'))
  assert(await page.locator('.future .date').first().evaluate(date=>{
    const style=getComputedStyle(date)
    return style.opacity==='1' && style.fontWeight==='400' &&
      style.color===getComputedStyle(document.querySelector('.metric span')).color
  }))
  await act('.edit')
  await page.fill('#name','Hike')
  await act('form .primary')
  await act('.previous')
  assert.equal(await page.getAttribute('.edit','title'),'Walk')
  await pressed('.selected .active',true)
  assert(await page.isDisabled('.edit'))
  assert(await page.isDisabled('.selected .active'))
  assert(await page.isDisabled('.selected .score'))
  await act('.selected .memory')
  assert.equal(await page.textContent('.read-only'),marker)
  await act('.close')
  await act('.following')
  assert.equal(await page.getAttribute('.edit','title'),'Hike')
  if (!touch) {
    for (const name of ['Run','Sleep','Draw','Lift','Cook','Bike','Water']) await newHabit(name)
    assert.equal(await page.getAttribute('.edit','title'),'Water')
    await act('.group')
    assert.equal(await page.locator('.edit').count(),8)
    await act('.edit')
    page.once('dialog',d=>d.accept())
    await act('.danger')
    assert.equal(await page.locator('.edit').count(),8)
    await page.reload()
    assert.equal(await page.getAttribute('.edit','title'),'Read')
  }
  await page.close()
  console.log(tag,'check-ins, notes, scores, backup and leap-year rollover passed')
}
async function website(browser) {
  // Serve the checked-in file at a simulated HTTPS origin with no real network.
  const url='https://journal.example/'
  const page=await browser.newPage({viewport:{width:390,height:770},hasTouch:true,isMobile:true})
  page.setDefaultTimeout(5000)
  page.on('pageerror',e=>errors.push(e.message))
  await page.route(/^https?:/,route=>{
    const req=route.request()
    if (req.url()===url && req.method()==='GET' && req.isNavigationRequest()) {
      return route.fulfill({path:fileURLToPath(pageURL),contentType:'text/html; charset=utf-8'})
    }
    errors.push(req.url())
    return route.abort()
  })
  await page.goto(url)
  await page.tap('.selected .memory')
  await page.fill('textarea',marker)
  await page.tap('form .primary')
  await page.reload()
  assert.equal(await page.textContent('.selected .memory'),marker)
  await page.tap('.storage')
  assert.match(await page.textContent('#panel'),/same site and browser profile/)
  await page.tap('.guide summary')
  await snap(page,browser.browserType().name()+'-guide')
  await page.tap('.guide summary')
  const download=async tool=>{
    const event=page.waitForEvent('download')
    await page.tap('[data-tool='+tool+']')
    return await event
  }
  const copy=await download('html')
  const backup=await download('export')
  const file=out+browser.browserType().name()+'-offline.html'
  await copy.saveAs(file)
  assert(!(await readFile(file,'utf8')).includes('Sun on the water'))
  await page.goto(pathToFileURL(file).href)
  assert(!(await page.textContent('.selected .memory')).includes('Sun on the water'))
  await page.tap('.storage')
  page.once('dialog',d=>d.accept())
  await page.setInputFiles('#restore',{name:'journal.json',mimeType:'application/json',buffer:await readFile(await backup.path())})
  await page.waitForSelector('dialog',{state:'hidden'})
  assert.equal(await page.textContent('.selected .memory'),marker)
  await page.close()
  console.log(browser.browserType().name(),'website, blank HTML download and private backup transfer passed')
}
async function sizes(browser) {
  const page=await open(browser,true)
  // The ninth habit puts a page arrow beside NOTE while all eight columns are visible.
  await page.evaluate(key=>{
    const icons=['droplet','bike','dumbbell','apple','book-open','lotus','heart','music-2','leaf']
    const habits=icons.map((icon,color)=>({name:'Habit'+color,color,icon,days:[31]}))
    const january={habits,day:{31:5},sleep:{31:3},memories:{31:'A full row'}}
    localStorage.setItem(key,JSON.stringify({version:1,months:{'2028-01':january}}))
  },key)
  await page.reload()
  assert.equal(await page.locator('.selected .active').count(),8)
  await checkBands(page,[0,1,1,2,2,3,3,4])
  const dims=[[280,585],[320,560],[360,655],[390,780],[430,910],[525,765],[696,820],[720,540],[768,1024],[1024,768],[844,390],[932,430],[1240,890],[1920,1080],[462,674,82],[674,462,0,82],[568,320]]
  for(const [width,height,right=0,left=0] of dims) {
    await page.evaluate(([r,l])=>{
      document.body.style.setProperty('--right',r+'px')
      document.body.style.setProperty('--left',l+'px')
    },[right,left])
    await page.setViewportSize({width,height})
    await snap(page,browser.browserType().name()+'-size-'+width)
    const result=await page.evaluate(()=>{
      const bounds=s=>document.querySelector(s).getBoundingClientRect()
      const marks=[...document.querySelectorAll('.selected .mark')].map(e=>e.getBoundingClientRect())
      const icons=[...document.querySelectorAll('.edit')].map(e=>e.getBoundingClientRect())
      const row=bounds('.selected'), ring=bounds('.graph circle')
      const empty=getComputedStyle(document.querySelector('.row .mark'))
      const cell=document.querySelector('.selected .mark')
      const checked=getComputedStyle(cell)
      const tick=getComputedStyle(cell,'::after')
      const shadow=getComputedStyle(cell,'::before')
      const metric=getComputedStyle(document.querySelector('.metric'))
      const title=getComputedStyle(document.querySelector('.metric span'))
      const headings=[...document.querySelectorAll('#headings .dates span, #headings .notes, .metric span')]
      const pager=bounds('.group'), arrow=bounds('.group svg')
      const narrow=document.querySelector('#book').classList.contains('narrow')
      const fontSize=selector=>parseFloat(getComputedStyle(document.querySelector(selector)).fontSize)
      const dateSize=Math.min(narrow?12:16,row.height*.84)*.8
      const noteSize=Math.min(narrow?13:17,row.height*.86)*.8
      return {
        horizontal:document.documentElement.scrollWidth>innerWidth+1,
        vertical:bounds('.row:last-child').bottom>innerHeight+1,
        overlap:bounds('h1 span').right>bounds('nav').left,
        order:bounds('.date').right>bounds('.memory').left+1 || bounds('.memory').right>bounds('.mark').left+1,
        split:Math.abs(marks.at(-1).right-row.left-row.width*2/3)>1,
        offColumn:icons.some((icon,i)=>Math.abs(icon.left-marks[i].left)>1 || Math.abs(icon.width-marks[i].width)>1),
        gaps:marks.some((cell,i)=>Math.abs(cell.height-row.height)>0.1 ||
          (i>0 && Math.abs(cell.left-marks[i-1].right)>0.1)),
        rounded:empty.borderRadius!=='0px' || checked.borderRadius!=='0px',
        missingFill:empty.backgroundColor==='rgba(0, 0, 0, 0)' || checked.backgroundImage==='none',
        missingBevel:tick.opacity!=='0.1' || shadow.transform===tick.transform || checked.opacity!=='1',
        titleSize:Math.abs(parseFloat(title.fontSize)-parseFloat(metric.fontSize)*2/3)>.1 ||
          !(parseFloat(title.letterSpacing)>0),
        crowdedNote:Math.abs((pager.left+pager.right-arrow.left-arrow.right)/2)>1,
        rowText:Math.abs(fontSize('.date span')-dateSize)>.1 || Math.abs(fontSize('.date span:last-child')-dateSize)>.1 ||
          Math.abs(fontSize('.selected .memory')-noteSize)>.1,
        dateStyle:[...document.querySelectorAll('.date span')].some(element=>{
          const style=getComputedStyle(element)
          return style.color!==title.color || style.fontWeight!=='400' || getComputedStyle(element.parentElement).opacity!=='1'
        }),
        headingStyle:headings.some(element=>{
          const style=getComputedStyle(element)
          return style.fontSize!==title.fontSize || style.letterSpacing!==title.letterSpacing ||
            style.fontWeight!==(element.closest('.dates')?'400':'600') || style.color!=='rgb(146, 149, 167)'
        }),
        offRow:Math.abs((row.top+row.bottom-ring.top-ring.bottom)/2)>1,
        misaligned:Math.abs(bounds('.score').left-bounds('.graph').left)>1,
        cutoff:bounds('#book').right>innerWidth-parseFloat(getComputedStyle(document.body).paddingRight)+1
      }
    })
    for (const flag in result) assert(!result[flag],width+' '+flag)
  }
  await page.close()
  console.log(browser.browserType().name(),dims.length,'sizes passed')
}
async function months(browser) {
  const page=await open(browser,false)
  await page.setViewportSize({width:360,height:670})
  await page.evaluate(key=>{
    const first={habits:[{name:'Meditation',color:0,icon:'leaf',days:[1]}],day:{},sleep:{},memories:{}}
    localStorage.setItem(key,JSON.stringify({version:1,months:{'2027-01':first}}))
  },key)
  await page.reload()
  const scenes=new Set()
  for(let m=12;m>=1;m--) {
    await page.click('.previous')
    const scene=await page.evaluate(async()=>{
      const title=document.querySelector('h1 span').getBoundingClientRect()
      const controls=document.querySelector('nav').getBoundingClientRect()
      if (title.right>controls.left || title.bottom>controls.bottom+1) throw Error('Title overflow')
      const image=new Image()
      image.src=getComputedStyle(document.querySelector('.landscape')).backgroundImage.slice(5,-2)
      await image.decode()
      return image.src.length
    })
    scenes.add(scene)
    assert.equal(await page.textContent('h1 small'),'2027')
    assert.equal(await page.locator('.row').count(),new Date(2027,m,0).getDate())
    assert.equal(await page.locator('[aria-pressed=true].active').count(),m===1?1:0)
    assert.equal(await page.getAttribute('.edit','title'),'Meditation')
  }
  assert.equal(scenes.size,12)
  await page.close()
  console.log(browser.browserType().name(),'all twelve headers and skipped months passed')
}
async function storageFailures(browser) {
  const page=await open(browser,false,()=>{
    Object.defineProperty(window,'localStorage',{get(){throw new DOMException('Denied','SecurityError')}})
  })
  assert.equal(await page.textContent('#editor-title'),'Storage warning')
  await page.close()
  const invalid=await open(browser,false)
  await invalid.evaluate(key=>localStorage.setItem(key,'broken'),key)
  await invalid.reload()
  assert.equal(await invalid.textContent('#editor-title'),'Storage warning')
  assert.equal(await invalid.evaluate(key=>localStorage.getItem(key),key),'broken')
  await invalid.close()
  const full=await open(browser,false)
  await full.evaluate(()=>{Storage.prototype.setItem=()=>{throw Error('Full')}})
  await full.click('.memory')
  await full.fill('textarea','Keep this draft')
  await full.click('form .primary')
  assert((await full.textContent('#error')).includes('save'))
  assert.equal(await full.inputValue('textarea'),'Keep this draft')
  await full.close()
  console.log(browser.browserType().name(),'blocked, unreadable and full storage passed')
}
async function typography(browser) {
  const page=await open(browser,false)
  const pairs=[
    ['fraunces','Fraunces','Figtree'], ['bricolage','Bricolage Grotesque','Geist'],
    ['newsreader','Newsreader','Instrument Sans'], ['caprasimo','Caprasimo','Sometype Mono']
  ]
  await page.emulateMedia({colorScheme:'light'})
  await page.evaluate(()=>localStorage.setItem('jiminy.typeface','retired-option'))
  await page.reload()
  const card=page.locator('body')
  assert.equal(await card.getAttribute('data-face'),'fraunces')
  // Safari also uses the document’s declaration when choosing its appearance.
  assert.equal(await page.getAttribute('meta[name=color-scheme]','content'),'only dark')
  assert(await page.evaluate(async()=>{
    await document.fonts.ready
    return getComputedStyle(document.documentElement).backgroundColor==='rgb(7, 9, 25)' &&
      getComputedStyle(document.documentElement).colorScheme.includes('dark') &&
      CSS.supports('color-scheme','only dark') &&
      getComputedStyle(document.documentElement).colorScheme.includes('only')
  }))
  // The name input's intrinsic width depends on the typeface.
  await page.setViewportSize({width:280,height:585})
  await page.click('nav .add')
  assert(await page.locator('dialog').evaluate(dialog=>
    dialog.scrollWidth<=dialog.clientWidth+1 && dialog.scrollHeight<=dialog.clientHeight+1 &&
    dialog.querySelector('.primary').getBoundingClientRect().right<=dialog.getBoundingClientRect().right-12
  ),'Habit editor exceeds the compact viewport')
  await page.fill('#name','Exercise')
  await page.click('form .primary')
  await page.click('.selected .active')
  await page.click('.selected .memory')
  await page.fill('textarea','First snow')
  await page.click('form .primary')
  const history=await page.evaluate(k=>localStorage.getItem(k),key)
  await page.evaluate(()=>localStorage.setItem('jiminy.typeface','syne'))
  await page.reload()
  assert.equal(await card.getAttribute('data-face'),'caprasimo')
  for (const [choice,display,body] of pairs) {
    await page.setViewportSize({width:320,height:640})
    await page.click('.storage')
    assert.deepEqual(await page.locator('.faces button').evaluateAll(buttons=>buttons.map(b=>b.getAttribute('aria-label'))),
      pairs.map(([,title,text])=>title+' + '+text))
    const option=page.locator('.faces [data-face='+choice+']')
    await option.click()
    assert.equal(await option.getAttribute('aria-pressed'),'true')
    assert((await page.locator('.close').evaluate(e=>getComputedStyle(e).fontFamily)).includes(body))
    await page.click('.close')
    await page.reload()
    assert.equal(await card.getAttribute('data-face'),choice)
    assert.equal(await page.locator('h1 b').evaluate(el=>getComputedStyle(el).fontWeight),choice==='caprasimo'?'400':'650')
    for (const [selector,family] of [['h1 b',display],['h1 small',display],['.date',body],['.selected .memory',body],['.metric span',body]]) {
      assert(await page.locator(selector).first().evaluate(async (el,name)=>{
        const style=getComputedStyle(el)
        const loaded=await document.fonts.load(style.fontWeight+' '+style.fontSize+' "'+name+'"')
        return loaded.length>0 && style.fontFamily.includes(name)
      },family),selector+' did not load '+family)
    }
    assert.equal(await page.textContent('.selected .memory'),'First snow')
    await page.click('.selected .memory')
    assert.equal(await page.inputValue('textarea'),'First snow')
    assert((await page.locator('textarea').evaluate(el=>getComputedStyle(el).fontFamily)).includes(body),choice+' note editor')
    await page.click('dialog .close')
    assert.equal(await page.evaluate(k=>localStorage.getItem(k),key),history)
    for(const [width,height] of [[280,585],[320,568],[390,770],[480,790],[520,790],[844,390],[1240,890],[1777,1216]]) {
      await page.setViewportSize({width,height})
      const clipped=await page.evaluate(async()=>{
        await document.fonts.ready
        // Measure after the journal's resize observer has laid out the new viewport.
        await new Promise(resolve=>{
          const observer=new ResizeObserver(()=>{ observer.disconnect(); resolve() })
          observer.observe(document.body)
        })
        const [day,sleep]=[...document.querySelectorAll('.metric div')].map(el=>el.getBoundingClientRect().top)
        if (Math.abs(day-sleep)>.5) return true
        const month=document.querySelector('h1 span').getBoundingClientRect()
        const space=document.querySelector('h1').getBoundingClientRect()
        if (month.left<space.left-1 || month.right>space.right+1) return true
        return [...document.querySelectorAll('.metric span,.label span')].some(text=>{
          const box=text.getBoundingClientRect(),space=text.parentElement.getBoundingClientRect()
          return box.left<space.left-1 || box.right>space.right+1 ||
            box.top<space.top-1 || box.bottom>space.bottom+1
        })
      })
      assert(!clipped,'Clipped or misaligned header at '+width+' using '+choice)
    }
  }
  await page.close()
  console.log(browser.browserType().name(),'dark appearance, offline fonts and typography preferences passed')
}
for (const engine of [chromium,webkit]) {
  const browser=await engine.launch()
  try {
    await typography(browser)
    await checkFlow(browser,false)
    await checkFlow(browser,true)
    await website(browser)
    await sizes(browser)
    await months(browser)
    await storageFailures(browser)
  } finally { await browser.close() }
}
assert.deepEqual(errors,[])
