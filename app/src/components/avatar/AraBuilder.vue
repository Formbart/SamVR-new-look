<script setup lang="ts">
import { computed, ref } from 'vue';
import type { AraAvatar } from 'schemas';
import AraOptionGrid from './AraOptionGrid.vue';
import {
  AGES, BAGS, BEARDS, BUILDS, COLOUR_SLOTS, DEFAULT_HAIR, DEFAULT_UI, EARRINGS, EXPRESSIONS, EYES, GENDERS, GLASSES, HAIRS, HAIR_COLOURS, HATS,
  HEIGHTS, HERITAGES, JEWELLERY, STYLES, STYLE_GROUPS, SWATCHES, TATTOOS, composeAraParams, hairColourProblem, isMinorUi, randomAraUi,
  styleProblem, type AraUi, type Opt,
} from '@/ts/ara-options';

const props = defineProps<{ modelValue: AraAvatar | undefined; presets: readonly string[] }>();
const emit = defineEmits<{ 'update:modelValue': [value: AraAvatar] }>();

const tabs = [
  { id: 'start', label: 'Start' }, { id: 'body', label: 'Kropp' }, { id: 'face', label: 'Ansikte & hår' },
  { id: 'clothes', label: 'Kläder' }, { id: 'extra', label: 'Extra' }, { id: 'colours', label: 'Färger' },
] as const;
const tab = ref<(typeof tabs)[number]['id']>('start');

const custom = computed(() => !!props.modelValue?.ui);
const ui = computed<AraUi>(() => ({ ...DEFAULT_UI, ...props.modelValue?.ui }));
const minor = computed(() => isMinorUi(ui.value));

function commit(next: AraUi) {
  emit('update:modelValue', {
    ...(props.modelValue?.colors ? { colors: props.modelValue.colors } : {}),
    ...(props.modelValue?.detail ? { detail: props.modelValue.detail } : {}),
    ui: next,
    params: composeAraParams(next),
  });
}

/** Ändrar ett eller flera val och rättar sådant som inte längre passar (kön, ålder, frisyr). */
function set(patch: AraUi) {
  const next: AraUi = { ...ui.value, ...patch };
  if ('hair' in patch) next.hairChosen = '1';
  if ('gender' in patch) {
    if (next.gender === 'woman') next.beard = 'none';
    if (!next.hairChosen) next.hair = DEFAULT_HAIR[next.gender === 'man' ? 'man' : 'woman'];
  }
  if (isMinorUi(next)) next.tattoos = '';
  // Stilen finns inte för det här könet/åldern: byt till dess närmaste, annars Vardag.
  const st = STYLES.find((x) => x.id === next.style);
  if (!st || styleProblem(st, next)) {
    const alt = st?.alt ? STYLES.find((x) => x.id === st.alt) : undefined;
    next.style = alt && !styleProblem(alt, next) ? alt.id : 'casual';
  }
  if (hairColourProblem(next.hair, next.hairColour)) next.hairColour = 'natural';
  commit(next);
}
const bind = (key: string) => ({ modelValue: ui.value[key] ?? '', 'onUpdate:modelValue': (v: string) => set({ [key]: v }) });

function startCustom() {
  commit({ ...DEFAULT_UI, ...randomAraUi() });
}
function startBlank() {
  commit({ ...DEFAULT_UI });
}
function randomize() {
  commit(randomAraUi());
}
function setPreset(name: string) {
  emit('update:modelValue', { preset: name, ...(props.modelValue?.colors ? { colors: props.modelValue.colors } : {}) });
}
function setColour(slot: string, color: string) {
  emit('update:modelValue', { ...props.modelValue, colors: { ...props.modelValue?.colors, [slot]: color } });
}
function clearColour(slot: string) {
  const { [slot]: _drop, ...rest } = props.modelValue?.colors ?? {};
  emit('update:modelValue', { ...props.modelValue, colors: Object.keys(rest).length ? rest : undefined });
}

const styleOptions = (group: string): Opt[] => STYLES.filter((s) => s.group === group).map((s) => ({ id: s.id, label: s.label }));
const styleProblemFor = (o: Opt) => {
  const s = STYLES.find((x) => x.id === o.id);
  return s ? styleProblem(s, ui.value) : '';
};
const hairColourProblemFor = (o: Opt) => hairColourProblem(ui.value.hair, o.id);
const tattooProblem = () => (minor.value ? 'Tatueringar är bara för vuxna.' : '');
const beardOptions = computed(() => (ui.value.gender === 'woman' ? BEARDS.slice(0, 1) : BEARDS));
const hairColourOptions = HAIR_COLOURS;
const eyeOptions: Opt[] = [{ id: '', label: 'Följer ursprung' }, ...EYES];
</script>

<template>
  <div class="flex h-full min-h-0 flex-col gap-3 normal-case">
    <div role="tablist" class="tabs tabs-boxed shrink-0 bg-slate-300">
      <button v-for="t in tabs" :key="t.id" role="tab" type="button" class="tab flex-1" :class="{ 'tab-active': tab === t.id }"
        @click="tab = t.id">{{ t.label }}</button>
    </div>

    <div class="min-h-0 grow space-y-4 overflow-y-auto pr-1">
      <!-- START -->
      <template v-if="tab === 'start'">
        <p class="text-sm text-slate-700">Bygg din egen människa steg för steg, eller utgå från en färdig karaktär.</p>
        <div class="flex flex-wrap gap-2">
          <button class="btn btn-primary" type="button" @click="custom ? (tab = 'body') : startBlank()">
            {{ custom ? 'Fortsätt bygga' : 'Bygg egen karaktär' }}
          </button>
          <button class="btn btn-secondary" type="button" @click="randomize">Slumpa utseende</button>
        </div>
        <div>
          <h3 class="mb-1 font-semibold">Färdiga karaktärer</h3>
          <select class="select select-bordered w-full" :value="modelValue?.preset ?? ''"
            @change="setPreset(($event.target as HTMLSelectElement).value)">
            <option value="" disabled>{{ custom ? 'Din egen karaktär' : 'Välj…' }}</option>
            <option v-for="name in presets" :key="name" :value="name">{{ name }}</option>
          </select>
          <p class="mt-1 text-xs text-slate-600">Att välja en färdig karaktär ersätter din egen. Färgerna behålls.</p>
        </div>
      </template>

      <!-- Alla flikar utom Start kräver en egen karaktär -->
      <template v-else-if="!custom">
        <div class="rounded-md bg-white p-4 text-sm">
          <p class="mb-3">Det här är en färdig karaktär. Starta en egen karaktär för att ändra kropp, ansikte och kläder.</p>
          <button class="btn btn-primary btn-sm" type="button" @click="startCustom">Bygg egen karaktär</button>
        </div>
      </template>

      <!-- KROPP -->
      <template v-else-if="tab === 'body'">
        <section><h3 class="mb-1 font-semibold">Kön</h3><AraOptionGrid :options="GENDERS" v-bind="bind('gender')" /></section>
        <section><h3 class="mb-1 font-semibold">Ålder</h3>
          <AraOptionGrid :options="AGES.map((a) => ({ id: a.id, label: `${a.label} (${a.years})` }))" v-bind="bind('age')" /></section>
        <section><h3 class="mb-1 font-semibold">Kroppsbyggnad</h3><AraOptionGrid :options="[...BUILDS]" v-bind="bind('build')" /></section>
        <section><h3 class="mb-1 font-semibold">Längd</h3><AraOptionGrid :options="[...HEIGHTS]" v-bind="bind('height')" /></section>
        <section><h3 class="mb-1 font-semibold">Ursprung (hud och ansiktsform)</h3><AraOptionGrid :options="[...HERITAGES]" v-bind="bind('heritage')" /></section>
      </template>

      <!-- ANSIKTE & HÅR -->
      <template v-else-if="tab === 'face'">
        <section><h3 class="mb-1 font-semibold">Ansiktsuttryck</h3><AraOptionGrid :options="EXPRESSIONS" v-bind="bind('expression')" /></section>
        <section><h3 class="mb-1 font-semibold">Ögonfärg</h3><AraOptionGrid :options="eyeOptions" v-bind="bind('eyes')" /></section>
        <section><h3 class="mb-1 font-semibold">Frisyr</h3><AraOptionGrid :options="HAIRS" v-bind="bind('hair')" /></section>
        <section><h3 class="mb-1 font-semibold">Hårfärg</h3>
          <AraOptionGrid :options="hairColourOptions" :problem="hairColourProblemFor" v-bind="bind('hairColour')" /></section>
        <section><h3 class="mb-1 font-semibold">Skägg</h3>
          <AraOptionGrid :options="beardOptions" v-bind="bind('beard')" />
          <p v-if="ui.gender === 'woman'" class="mt-1 text-xs text-slate-600">Skägg finns för män.</p></section>
        <section v-if="ui.beard !== 'none'"><h3 class="mb-1 font-semibold">Skäggfärg</h3>
          <AraOptionGrid :options="hairColourOptions" v-bind="bind('beardColour')" /></section>
      </template>

      <!-- KLÄDER -->
      <template v-else-if="tab === 'clothes'">
        <section v-for="g in STYLE_GROUPS" :key="g">
          <h3 class="mb-1 font-semibold">{{ g }}</h3>
          <AraOptionGrid :options="styleOptions(g)" :problem="styleProblemFor" v-bind="bind('style')" />
        </section>
      </template>

      <!-- EXTRA -->
      <template v-else-if="tab === 'extra'">
        <section><h3 class="mb-1 font-semibold">Glasögon</h3><AraOptionGrid :options="GLASSES" v-bind="bind('glasses')" /></section>
        <section><h3 class="mb-1 font-semibold">Hatt och mössa</h3><AraOptionGrid :options="HATS" v-bind="bind('hat')" /></section>
        <section><h3 class="mb-1 font-semibold">Örhängen</h3><AraOptionGrid :options="EARRINGS" v-bind="bind('earrings')" /></section>
        <section><h3 class="mb-1 font-semibold">Smycken och klocka (flera går att välja)</h3>
          <AraOptionGrid :options="JEWELLERY" multi v-bind="bind('jewellery')" /></section>
        <section><h3 class="mb-1 font-semibold">Väska och föremål</h3><AraOptionGrid :options="BAGS" v-bind="bind('bag')" /></section>
        <section><h3 class="mb-1 font-semibold">Tatueringar (bara vuxna)</h3>
          <AraOptionGrid :options="TATTOOS" multi :problem="tattooProblem" v-bind="bind('tattoos')" /></section>
      </template>

      <!-- FÄRGER -->
      <template v-else>
        <p class="text-sm text-slate-700">Färga om kläderna. Delar som den valda outfiten saknar (till exempel jacka på en T-shirt) hoppas över.</p>
        <section v-for="slot in COLOUR_SLOTS" :key="slot.id" class="rounded-md bg-white p-2">
          <div class="mb-1 flex items-center justify-between">
            <span class="font-semibold">{{ slot.label }}</span>
            <div class="flex items-center gap-2">
              <input type="color" class="h-7 w-10 cursor-pointer" :value="modelValue?.colors?.[slot.id] ?? '#808080'"
                @change="setColour(slot.id, ($event.target as HTMLInputElement).value)">
              <button class="btn btn-xs btn-ghost" type="button" :disabled="!modelValue?.colors?.[slot.id]" @click="clearColour(slot.id)">Återställ</button>
            </div>
          </div>
          <div class="flex flex-wrap gap-1">
            <button v-for="c in SWATCHES" :key="c" type="button" class="size-6 rounded-full border border-black/30" :title="c"
              :style="{ background: c }" @click="setColour(slot.id, c)" />
          </div>
        </section>
      </template>
    </div>
  </div>
</template>
