<script setup>
// The blips of the game. The pictures are one file, public/blips.webp: blips.json says which tile is whose.
import { computed, ref } from 'vue'
import { withBase } from 'vitepress'
import data from './blips.json'

const { tile, columns, groups, blips } = data
const sheet = withBase('/blips.webp')
const all = blips.map(([name, group, pin, what], i) => ({ name, group, pin, what, label: name.replace(/^blip_/, '').replaceAll('_', '_\u200b'), find: `${name.replaceAll('_', ' ')} ${name} ${what}`.toLowerCase(), style: { backgroundPosition: `-${(i % columns) * tile}px -${Math.floor(i / columns) * tile}px` } }))
const search = ref(''), group = ref(-1), kind = ref('all'), copied = ref('')
const words = computed(() => search.value.toLowerCase().trim().split(/\s+/).filter(Boolean))
const shown = computed(() => all.filter(b => (group.value < 0 || b.group === group.value) && (kind.value === 'all' || (kind.value === 'pin') === !!b.pin) && words.value.every(w => b.find.includes(w))))
const parts = computed(() => groups.map((title, i) => ({ title, i, list: shown.value.filter(b => b.group === i) })).filter(p => p.list.length))
let timer
async function copy(name) {
  try { await navigator.clipboard.writeText(name) } catch { return }
  copied.value = name
  clearTimeout(timer)
  timer = setTimeout(() => { copied.value = '' }, 1500)
}
</script>

<template>
  <div class="blips" :style="{ '--sheet': `url(${sheet})`, '--wide': `${columns * tile}px`, '--tile': `${tile}px` }">
    <div class="bar">
      <input v-model="search" type="search" placeholder="Search: gun, car, race, heart…" aria-label="Search a blip">
      <select v-model="group" aria-label="Family">
        <option :value="-1">Every family</option>
        <option v-for="(title, i) in groups" :key="i" :value="i">{{ title }}</option>
      </select>
      <select v-model="kind" aria-label="Kind">
        <option value="all">With and without a pin</option>
        <option value="pin">On a pin</option>
        <option value="bare">Without a pin</option>
      </select>
      <span class="count" aria-live="polite">{{ copied ? `${copied} copied` : `${shown.length} blips` }}</span>
    </div>
    <section v-for="part in parts" :key="part.i">
      <h3>{{ part.title }} <small>{{ part.list.length }}</small></h3>
      <div class="grid">
        <button v-for="b in part.list" :key="b.name" type="button" :class="{ done: copied === b.name }" :title="`${b.name}${b.what ? ` (${b.what})` : ''}: click to copy`" @click="copy(b.name)">
          <i :style="b.style" />
          <span>{{ b.label }}</span>
        </button>
      </div>
    </section>
    <p v-if="!shown.length">No blip has these words in its name. Try with one word only.</p>
  </div>
</template>

<style scoped>
.bar { position: sticky; top: calc(var(--vp-nav-height, 64px) + var(--vp-layout-top-height, 0px)); z-index: 5; display: flex; flex-wrap: wrap; gap: 8px; align-items: center; padding: 12px 0; background: var(--vp-c-bg); }
.bar input, .bar select { height: 38px; padding: 0 12px; border: 1px solid var(--vp-c-divider); border-radius: 8px; background: var(--vp-c-bg-alt); color: var(--vp-c-text-1); font: inherit; font-size: 14px; }
.bar input { flex: 1 1 200px; min-width: 0; }
.bar input:focus-visible, .bar select:focus-visible, .grid button:focus-visible { outline: 2px solid var(--vp-c-brand-1); outline-offset: 1px; }
.count { flex: 1 1 100%; font-size: 13px; color: var(--vp-c-text-2); overflow-wrap: anywhere; }
h3 small { margin-left: 6px; font-weight: 400; color: var(--vp-c-text-3); }
section { content-visibility: auto; contain-intrinsic-size: auto 900px; }
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(104px, 1fr)); gap: 8px; margin: 12px 0 8px; }
.grid button { display: flex; flex-direction: column; align-items: center; gap: 6px; padding: 10px 6px 8px; border-radius: 8px; border: 1px solid transparent; background: var(--vp-c-bg-alt); cursor: pointer; }
.grid button:hover { border-color: var(--vp-c-brand-1); }
.grid button.done { border-color: var(--vp-c-brand-1); background: var(--vp-c-brand-soft); }
i { width: var(--tile); height: var(--tile); flex: none; border-radius: 8px; background-color: #7fb4d8; background-image: var(--sheet); background-size: var(--wide) auto; background-repeat: no-repeat; }
.grid span { max-width: 100%; font-size: 11.5px; line-height: 1.3; text-align: center; color: var(--vp-c-text-2); overflow-wrap: anywhere; }
</style>
