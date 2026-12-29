import { existsSync, readFileSync, writeFileSync } from 'node:fs'

const read = path => readFileSync(path, 'utf8')
const uri = (path, type) => 'data:' + type + ';base64,' + readFileSync(path).toString('base64')
const art = name => uri('../DerivedData/Web/' + name + '.webp', 'image/webp')
const faces = {
  fraunces: ['Fraunces', 'Figtree'],
  bricolage: ['Bricolage Grotesque', 'Geist'],
  newsreader: ['Newsreader', 'Instrument Sans'],
  syne: ['Syne', 'Space Grotesk']
}
const families = Object.values(faces).flat()
const slug = family => family.toLowerCase().replaceAll(' ', '-')
const fonts = families.map(family => {
  const name = slug(family)
  const base = 'node_modules/@fontsource-variable/' + name + '/files/' + name + '-latin-'
  const file = existsSync(base + 'standard-normal.woff2') ? 'standard-normal.woff2' : 'wght-normal.woff2'
  return `@font-face{font-family:"${family}";font-weight:400 700;src:url("${uri(base + file, 'font/woff2')}") format("woff2")}`
}).join('\n')
const pairs = Object.entries(faces).map(([key, [display, body]]) =>
  `[data-face="${key}"]{--display:"${display}";--reading:"${body}"}`
).join('\n')
const iconList = [
  'leaf','droplet','book-open','footprints','sun','moon-star','pencil','heart','dumbbell',
  'coffee','music-2','utensils','house','brain','circle-dollar-sign','star','bike','bed-double',
  'hard-drive','expand','shrink','download','plus','check','chevron-left','chevron-right',
  'upload','triangle-alert','file-code-2','apple','person-standing','paintbrush','wind','pill'
]
const symbols = iconList.map(name => {
  const svg = read('node_modules/lucide-static/icons/' + name + '.svg')
  return '<symbol viewBox="0 0 24 24" id="icon-' + name + '">' +
    svg.match(/<svg[^>]*>([\s\S]*?)<\/svg>/)[1].trim() + '</symbol>'
}).join('\n')
const scenes = Array.from({length:12}, (_, i) =>
  ['narrow','wide'].map((width, j) =>
    '#book[data-month="' + (i+1) + '"]' + (j ? '.wide' : '') +
    ' .landscape{background-image:url("' + art((i+1) + '-' + width) + '")}').join('\n')
).join('\n')
const licenses = ['lucide-static', ...families.map(family => '@fontsource-variable/' + slug(family))]
  .map(name => name + '\n' + read('node_modules/' + name + '/LICENSE').replace(/[ \t]+$/gm,'')).join('\n')
const values = {
  css: read('journal.css'), scenes, symbols, licenses,
  script: ['model.js','journal.js'].map(read).join('\n'),
  fonts, pairs, faces:JSON.stringify(faces),
  launch:art('launch'),
  icon:uri('../Jiminy/Assets.xcassets/AppIcon.appiconset/Mac256.png','image/png')
}
const html = read('template.html').replace(/@@(\w+)@@/g, (_, key) => {
  if (!(key in values)) throw Error(key)
  return values[key]
})
writeFileSync('Jiminy.html', html)
console.log('Built Jiminy.html (' + Math.round(Buffer.byteLength(html)/1024) + ' KiB)')
