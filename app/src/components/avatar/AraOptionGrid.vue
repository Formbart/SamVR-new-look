<script setup lang="ts">
import type { Opt } from '@/ts/ara-options';

// Rutnät med stora knappar för ett val (eller flera val med `multi`).
const props = defineProps<{
  options: Opt[];
  modelValue: string;
  multi?: boolean;
  /** Returnerar en text om alternativet inte går att välja (visas som tips). */
  problem?: (o: Opt) => string;
  columns?: string;
}>();
const emit = defineEmits<{ 'update:modelValue': [value: string] }>();

const selected = () => (props.multi ? props.modelValue.split(',').filter(Boolean) : [props.modelValue]);
const isOn = (id: string) => selected().includes(id);

function pick(o: Opt) {
  if (props.problem?.(o)) return;
  if (!props.multi) return emit('update:modelValue', o.id);
  const now = selected();
  emit('update:modelValue', (now.includes(o.id) ? now.filter((x) => x !== o.id) : [...now, o.id]).join(','));
}
</script>

<template>
  <div class="grid gap-2 normal-case" :class="columns ?? 'grid-cols-[repeat(auto-fill,minmax(8.5rem,1fr))]'">
    <button v-for="o in options" :key="o.id" type="button" :title="problem?.(o) || o.label" :disabled="!!problem?.(o)"
      class="btn btn-sm h-auto min-h-10 justify-start gap-2 px-2 py-2 text-left font-normal normal-case leading-tight"
      :class="[isOn(o.id) ? 'btn-primary' : 'btn-outline bg-white', problem?.(o) ? 'opacity-40' : '']" @click="pick(o)">
      <span v-if="o.swatch" class="inline-block size-5 shrink-0 rounded-full border border-black/30" :style="{ background: o.swatch }" />
      <span class="grow">{{ o.label }}</span>
    </button>
  </div>
</template>
