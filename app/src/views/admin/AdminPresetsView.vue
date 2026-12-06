<template>
  <MaxWidth7xl>
    <div class="space-y-6">
      <h1 class="text-3xl font-bold">
        Färdiga miljöer
      </h1>
      <p class="text-gray-600">
        Här laddar du upp färdiga VR-miljöer (3D-modell och navmesh) som alla som kan skapa miljöer kan välja.
      </p>

      <div class="card bg-base-200 p-4 space-y-3">
        <h2 class="text-xl font-bold">
          Ny färdig miljö
        </h2>
        <input v-model="name" class="input input-bordered w-full" placeholder="Namn" maxlength="100">
        <textarea v-model="description" class="textarea textarea-bordered w-full" placeholder="Beskrivning (valfritt)"
          maxlength="1000" />

        <div class="space-y-1">
          <div class="font-bold">
            3D-modell för miljön (obligatorisk)
          </div>
          <pre v-if="modelAsset" class="whitespace-normal">{{ modelAsset.originalFileName }}</pre>
          <AssetUpload :accepted-asset-types="['model']" :show-in-user-library="false" name="miljömodell"
            :uploaded-asset-data="null" @uploaded="onModelUploaded" v-if="!modelAsset" />
        </div>
        <div class="space-y-1">
          <div class="font-bold">
            Navmesh (obligatorisk)
          </div>
          <pre v-if="navmeshAsset" class="whitespace-normal">{{ navmeshAsset.originalFileName }}</pre>
          <AssetUpload :accepted-asset-types="['navmesh']" :show-in-user-library="false" name="navmesh"
            :uploaded-asset-data="null" @uploaded="onNavmeshUploaded" v-if="!navmeshAsset" />
        </div>
        <div class="space-y-1">
          <div class="font-bold">
            Förhandsbild (valfri)
          </div>
          <pre v-if="previewAsset" class="whitespace-normal">{{ previewAsset.originalFileName }}</pre>
          <AssetUpload :accepted-asset-types="['image']" :show-in-user-library="false" name="förhandsbild"
            :uploaded-asset-data="null" @uploaded="onPreviewUploaded" v-if="!previewAsset" />
        </div>

        <div v-if="errorMessage" class="text-error">
          {{ errorMessage }}
        </div>
        <div class="flex gap-2">
          <button class="btn btn-primary" :disabled="!canSave" @click="save">
            Spara färdig miljö
          </button>
          <button class="btn btn-ghost" @click="resetForm">
            Rensa formuläret
          </button>
        </div>
        <p class="text-xs text-gray-600">
          Har du laddat upp fel fil? Rensa formuläret och ladda upp igen. Filer som inte sparats som färdig miljö
          kan tas bort via filhanteringen.
        </p>
      </div>

      <div>
        <h2 class="text-xl font-bold mb-2">
          Befintliga färdiga miljöer
        </h2>
        <PresetPicker :presets="presets" />
        <div v-if="presets.length" class="mt-4 space-y-2">
          <div v-for="preset in presets" :key="preset.presetId" class="flex items-center gap-2">
            <span class="grow">{{ preset.name }}</span>
            <button class="btn btn-error btn-sm" @click="remove(preset.presetId, preset.name)">
              <span class="material-icons">delete</span>Ta bort
            </button>
          </div>
          <p class="text-xs text-gray-600">
            Borttagning tar bara bort miljön ur listan. Miljöer som redan använder den fortsätter fungera.
          </p>
        </div>
      </div>
    </div>
  </MaxWidth7xl>
</template>

<script setup lang="ts">
import MaxWidth7xl from '@/components/layout/MaxWidth7xl.vue';
import PresetPicker, { type PresetListItem } from '@/components/lobby/PresetPicker.vue';
import AssetUpload, { type AssetUploadEmitUploadedPayload } from '@/views/user/AssetUpload.vue';
import { useConnectionStore } from '@/stores/connectionStore';
import { computed, onMounted, ref } from 'vue';

const connection = useConnectionStore();
const presets = ref<PresetListItem[]>([]);
const name = ref('');
const description = ref('');
const modelAsset = ref<AssetUploadEmitUploadedPayload>();
const navmeshAsset = ref<AssetUploadEmitUploadedPayload>();
const previewAsset = ref<AssetUploadEmitUploadedPayload>();
const errorMessage = ref('');

const canSave = computed(() => !!name.value.trim() && !!modelAsset.value && !!navmeshAsset.value);

function onModelUploaded(p: AssetUploadEmitUploadedPayload) { modelAsset.value = p; }
function onNavmeshUploaded(p: AssetUploadEmitUploadedPayload) { navmeshAsset.value = p; }
function onPreviewUploaded(p: AssetUploadEmitUploadedPayload) { previewAsset.value = p; }

async function load() {
  presets.value = await connection.client.preset.list.query();
}
onMounted(load);

function resetForm() {
  name.value = '';
  description.value = '';
  modelAsset.value = undefined;
  navmeshAsset.value = undefined;
  previewAsset.value = undefined;
  errorMessage.value = '';
}

async function save() {
  errorMessage.value = '';
  if (!modelAsset.value || !navmeshAsset.value) return;
  try {
    await connection.client.preset.create.mutate({
      name: name.value,
      description: description.value || undefined,
      worldModelAssetId: modelAsset.value.assetId,
      navMeshAssetId: navmeshAsset.value.assetId,
      previewAssetId: previewAsset.value?.assetId,
    });
    resetForm();
    await load();
  } catch (e) {
    errorMessage.value = e instanceof Error ? e.message : 'Kunde inte spara';
  }
}

async function remove(presetId: string, presetName: string) {
  if (!window.confirm(`Ta bort "${presetName}" ur listan? Miljöer som redan använder den påverkas inte.`)) return;
  await connection.client.preset.delete.mutate({ presetId });
  await load();
}
</script>
