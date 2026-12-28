import { readFileSync, writeFileSync } from 'node:fs'

const read = path => readFileSync(path, 'utf8')
const uri = (path, type) => 'data:' + type + ';base64,' + readFileSync(path).toString('base64')
const art = name => uri('../DerivedData/Web/' + name + '.webp', 'image/webp')
const font = name => uri('node_modules/@fontsource/' + name + '/files/' + name + '-latin-400-normal.woff2', 'font/woff2')
const variableFont = name => uri('node_modules/@fontsource-variable/' + name + '/files/' + name + '-latin-wght-normal.woff2', 'font/woff2')
const iconList = [
  'leaf','droplet','book-open','footprints','sun','moon-star','pencil','heart','dumbbell',
  'coffee','music-2','utensils','house','brain','circle-dollar-sign','star','bike','bed-double',
  'hard-drive','expand','shrink','download','plus','check','chevron-left','chevron-right',
  'upload','triangle-alert','file-code-2','moon','apple','person-standing','paintbrush','wind','pill'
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
const licenses = ['lucide-static', '@fontsource/great-vibes', '@fontsource/kalam',
  '@fontsource-variable/atkinson-hyperlegible-next', '@fontsource-variable/lora']
  .map(name => name + '\n' + read('node_modules/' + name + '/LICENSE').replace(/[ \t]+$/gm,'')).join('\n')
const values = {
  css: read('journal.css'), scenes, symbols, licenses,
  script: ['model.js','journal.js'].map(read).join('\n'),
  kalam:font('kalam'), scriptFont:font('great-vibes'),
  atkinson:variableFont('atkinson-hyperlegible-next'), lora:variableFont('lora'),
  launch:art('launch'),
  icon:uri('../Jiminy/Assets.xcassets/AppIcon.appiconset/Mac256.png','image/png')
}
const html = read('template.html').replace(/@@(\w+)@@/g, (_, key) => {
  if (!(key in values)) throw Error(key)
  return values[key]
})
writeFileSync('Jiminy.html', html)
console.log('Built Jiminy.html (' + Math.round(Buffer.byteLength(html)/1024) + ' KiB)')
