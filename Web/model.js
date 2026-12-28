// Local calendar keys sort chronologically and never pass through UTC.
const storageKey = 'jiminy.journal.v1'
const monthKey = date => date.getFullYear() + '-' + String(date.getMonth()+1).padStart(2,'0')
function monthDate(key, offset=0, day=1) {
  const [year, month] = key.split('-').map(Number)
  return new Date(year, month-1+offset, day, 12)
}
const daysIn = key => monthDate(key, 1, 0).getDate()
const monthName = key => monthDate(key).toLocaleString('en-US', {month:'long'})
const metricNames = { day:'Day Rating', sleep:'Sleep Score' }
const scores = [5,4,3,2,1]
const scale = ['#16182f','#242642','#393960','#242642','#16182f']
const palette = [
  ['Aqua',187,1,.92], ['Coral',9,.65,1], ['Lime',99,.70,.88], ['Gold',47,1,1],
  ['Blue',214,.80,1], ['Violet',267,.60,1], ['Pink',326,.62,1], ['Mint',159,.76,.91]
]
const symbols = {
  leaf:'Leaf', droplet:'Water', 'book-open':'Book', footprints:'Walk', sun:'Sun',
  'moon-star':'Moon', pencil:'Pencil', heart:'Heart', dumbbell:'Weights',
  coffee:'Coffee', 'music-2':'Music', utensils:'Meal', house:'Home', brain:'Mind',
  'circle-dollar-sign':'Money', star:'Star', bike:'Bike', 'bed-double':'Bed',
  apple:'Fruit', lotus:'Meditation', 'person-standing':'Stretch', paintbrush:'Paint',
  wind:'Breathe', pill:'Medication'
}
function pigment(color) {
  const [,hue,saturation,value] = palette[color%8]
  const shifted = hue + Math.floor(color/8) * .61803399 % 1 * 24
  const light = value * (1-saturation/2)
  const sat = (value-light)/Math.min(light,1-light)
  return 'hsl(' + shifted + ' ' + sat*100 + '% ' + light*100 + '%)'
}
const emptyJournal = () => ({version:1, months:{}})

// Store a snapshot only for months with changes. Skipped months inherit the
// last known roster, including removals, without carrying any daily entries.
function pageFor(journal, key) {
  const months = journal.months
  if (months[key]) return months[key]
  const prior = Object.keys(months).filter(k=>k<key).sort().pop()
  const habits = (months[prior]?.habits || []).map(h=>({...h, days:[]}))
  return {habits, memories:{}, day:{}, sleep:{}}
}

function arrangeColors(habits) {
  for (let start=0; start<habits.length; start+=8) {
    const available = new Set(palette.map((_,i)=>start+i))
    const waiting = []
    for (const habit of habits.slice(start,start+8)) {
      const color = start + habit.color%8
      if (available.delete(color)) habit.color = color
      else waiting.push(habit)
    }
    const unused = [...available]
    waiting.forEach((habit,i)=>habit.color=unused[i])
  }
}

function validName(text) {
  return typeof text==='string' && text.length>0 && !/\s/u.test(text)
}

// Only accept the exact data types used by this version, including when
// reading a saved file. Never render imported markup, URLs or arbitrary CSS.
function decode(text) {
  const data = JSON.parse(text)
  const object = o => !!o && typeof o==='object' && !Array.isArray(o)
  function requireValue(ok) { if (!ok) throw Error('Invalid Jiminy journal') }
  requireValue(data?.version===1 && object(data.months))
  for (const [key,page] of Object.entries(data.months)) {
    requireValue(/^[1-9]\d{3}-(0[1-9]|1[012])$/.test(key) && object(page) && Array.isArray(page.habits))
    const count = daysIn(key)
    const date = n=>Number.isInteger(n) && n>=1 && n<=count
    const used = new Set()
    page.habits.forEach((h,i)=>{
      requireValue(validName(h?.name) && typeof h.icon==='string' && Object.hasOwn(symbols,h.icon))
      requireValue(Number.isInteger(h.color) && Math.floor(h.color/8)===Math.floor(i/8) && !used.has(h.color))
      used.add(h.color)
      requireValue(Array.isArray(h.days) && h.days.every(date) && new Set(h.days).size===h.days.length)
    })
    for (const field of ['memories','day','sleep']) {
      requireValue(object(page[field]))
      for (const [d,value] of Object.entries(page[field])) {
        requireValue(date(+d) && String(+d)===d)
        requireValue(field==='memories' ? typeof value==='string' : scores.includes(value))
      }
    }
  }
  return data
}
