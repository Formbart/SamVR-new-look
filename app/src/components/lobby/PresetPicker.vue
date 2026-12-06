<template>
  <div class="space-y-3">
    <p v-if="!presets.length" class="text-sm text-gray-600">
      Det finns inga färdiga miljöer ännu.
    </p>
    <div class="grid grid-cols-[repeat(auto-fill,minmax(12rem,1fr))] gap-3">
      <button v-if="allowEmpty" type="button" class="card card-compact shadow-md text-left hover:ring-2 ring-primary"
        @click="emit('pick', undefined)">
        <figure class="w-full h-24 bg-base-200 grid place-content-center">
          <span class="material-icons text-4xl">crop_free</span>
        </figure>
        <div class="card-body">
          <h3 class="card-title text-base">
            Tom miljö
          </h3>
          <p class="text-sm">
            Ladda upp egna modeller senare.
          </p>
        </div>
      </button>
      <button v-for="preset in presets" :key="preset.presetId" type="button"
        class="card card-compact shadow-md text-left hover:ring-2 ring-primary" @click="emit('pick', preset.presetId)">
        <figure class="w-full h-24 bg-base-200 bg-cover bg-center"
          :style="preset.previewImage ? { backgroundImage: `url(${getAssetUrl(preset.previewImage)}?scaledown=8)` } : {}">
          <span v-if="!preset.previewImage" class="material-icons text-4xl">landscape</span>
        </figure>
        <div class="card-body">
          <h3 class="card-title text-base">
            {{ preset.name }}
          </h3>
          <p v-if="preset.description" class="text-sm">
            {{ preset.description }}
          </p>
        </div>
      </button>
    </div>
  </div>
</template>

<script setup lang="ts">
import { getAssetUrl } from '@/modules/utils';

export type PresetListItem = { presetId: string, name: string, description: string | null, previewImage: string | null };

withDefaults(defineProps<{
  presets: PresetListItem[],
  allowEmpty?: boolean,
}>(), { allowEmpty: false });
const emit = defineEmits<{ pick: [presetId: string | undefined] }>();
</script>
