<template>
  <div class="fixed top-0 right-0 z-[60] h-svh flex items-start pointer-events-none">
    <!-- Collapsed: small buttons on the right edge -->
    <div v-if="!open" class="pointer-events-auto flex flex-col gap-2 m-2">
      <button class="btn btn-sm btn-primary" @click="open = true">
        <span class="material-icons">photo_library</span> Mediabibliotek
      </button>
      <button class="btn btn-sm" @click="backToEdit">
        <span class="material-icons">arrow_back</span> Tillbaka till redigering
      </button>
    </div>

    <!-- Open panel -->
    <aside v-else class="pointer-events-auto w-80 max-w-[85vw] h-full bg-base-100 shadow-xl flex flex-col">
      <div class="flex items-center gap-2 p-2 border-b border-base-300">
        <button class="btn btn-sm" @click="backToEdit">
          <span class="material-icons">arrow_back</span> Tillbaka till redigering
        </button>
        <button class="btn btn-sm btn-ghost btn-square ml-auto" aria-label="Dölj mediabiblioteket" @click="open = false">
          <span class="material-icons">chevron_right</span>
        </button>
      </div>

      <div role="tablist" class="tabs tabs-bordered">
        <button role="tab" class="tab" :class="{ 'tab-active': tab === 'library' }" @click="tab = 'library'">Bibliotek</button>
        <button role="tab" class="tab" :class="{ 'tab-active': tab === 'properties' }" @click="tab = 'properties'">
          Egenskaper
          <span v-if="selectedPlacedObject" class="badge badge-primary badge-xs ml-1"></span>
        </button>
      </div>

      <div class="grow min-h-0 overflow-y-auto p-3 space-y-3">
        <!-- Library -->
        <template v-if="tab === 'library'">
          <div v-if="currentlyMovedObject" class="alert alert-info py-2 text-sm flex flex-col items-start gap-2">
            <span>Klicka i scenen för att placera objektet. Esc avbryter.</span>
            <button class="btn btn-xs" @click="cancelPlacing">Avbryt</button>
          </div>

          <div class="divider my-0">Ladda upp till ditt bibliotek</div>
          <AssetUpload @uploaded="clientStore.reloadDbData"
            :accepted-asset-types="['document', 'image', 'video', 'model']" name="object" :show-in-user-library="true" />

          <div class="divider my-0">Placera objekt i miljön</div>
          <AssetLibrary @asset-deleted="vrSpaceStore.reloadVrSpaceFromDB" :assets="libraryAssets"
            @asset-picked="onAssetPicked" />
        </template>

        <!-- Properties: pick a placed object, then change position / size / rotation -->
        <template v-else>
          <div v-if="transformedSelectedObject"
            class="grid grid-cols-[auto_1fr_auto] items-center justify-items-stretch gap-x-2 gap-y-2 font-bold lowercase text-base-content">
            <div class="col-span-3 flex items-center gap-2 justify-between">
              <span class="grow self-center divider divider-start text-xs m-0">Position</span>
              <button class="btn btn-xs btn-circle material-icons" title="Flytta i scenen" @click="startMovingObject">ads_click</button>
            </div>
            <div class="contents" v-if="placedObjectPosition">
              <span class="-mt-1">x</span>
              <OffsetSlider class="col-span-2" inverted v-model.number="placedObjectPosition[0]" />
              <span class="-mt-1">y</span>
              <OffsetSlider class="col-span-2" v-model.number="placedObjectPosition[1]" />
              <span class="-mt-1">z</span>
              <OffsetSlider class="col-span-2" v-model.number="placedObjectPosition[2]" />
            </div>
            <template v-if="transformedSelectedObject.type !== 'vrPortal'">
              <div class="col-span-3 flex items-center gap-2 justify-between">
                <span class="grow self-center divider divider-start text-xs m-0">Storlek</span>
                <button class="btn btn-xs btn-circle material-icons" title="Ursprunglig storlek" @click="placedObjectScale = undefined">replay</button>
              </div>
              <span class="material-icons">zoom_out_map</span>
              <OffsetSlider :offset="0.7" v-model.number="uniformScale" />
              <label class="flex items-center gap-1 normal-case font-normal" title="1 = samma storlek, 2 = dubbelt så stort, 0.5 = hälften">
                <span>×</span>
                <input type="number" class="input input-bordered input-xs w-16" min="0.01" step="0.1"
                  :value="roundTo(uniformScale, 2)" @change="onScaleInput">
              </label>
              <div class="col-span-3 flex items-center gap-2 justify-between">
                <span class="grow self-center divider divider-start text-xs m-0">Rotation</span>
                <button class="btn btn-xs btn-circle material-icons" title="Nollställ rotation" @click="placedObjectRotation = [0, 0, 0]">replay</button>
              </div>
              <div class="contents" v-if="placedObjectRotation">
                <span class="material-icons">360</span>
                <input type="range" class="accent-primary" min="-180" max="180" v-model.number="placedObjectRotation[1]">
                <label class="flex items-center gap-0.5 normal-case font-normal">
                  <input type="number" class="input input-bordered input-xs w-16" step="1"
                    :value="roundTo(placedObjectRotation[1], 1)" @change="onRotationInput(1, $event)">°
                </label>
                <span class="rotate-90 material-icons">360</span>
                <input type="range" class="accent-primary" min="-90" max="90" v-model.number="placedObjectRotation[0]">
                <label class="flex items-center gap-0.5 normal-case font-normal">
                  <input type="number" class="input input-bordered input-xs w-16" step="1"
                    :value="roundTo(placedObjectRotation[0], 1)" @change="onRotationInput(0, $event)">°
                </label>
                <span class="material-icons">refresh</span>
                <input type="range" class="accent-primary" min="-180" max="180" v-model.number="placedObjectRotation[2]">
                <label class="flex items-center gap-0.5 normal-case font-normal">
                  <input type="number" class="input input-bordered input-xs w-16" step="1"
                    :value="roundTo(placedObjectRotation[2], 1)" @change="onRotationInput(2, $event)">°
                </label>
              </div>
            </template>
            <div class="flex justify-end gap-2 col-span-3">
              <button class="btn btn-xs" @click="selectedPlacedObject = undefined">Stäng</button>
              <button class="btn btn-xs btn-error" @click="removeSelectedObject">Radera</button>
            </div>
          </div>

          <div class="divider my-0">Utplacerade objekt</div>
          <p v-if="!placedObjects.length" class="text-sm text-base-content/60">Inga objekt är utplacerade ännu.</p>
          <PlacedObjectsList v-else :placed-objects="placedObjects" @placed-object-picked="onPlacedObjectPicked"
            @remove-placed-object="onRemovePlacedObject" />
        </template>
      </div>
    </aside>
  </div>
</template>

<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import { useRouter } from 'vue-router';
import type { Asset, Json } from 'schemas';
import type { PlacedObjectWithIncludes } from 'database';
import AssetLibrary from '@/components/lobby/AssetLibrary.vue';
import PlacedObjectsList from '@/components/lobby/PlacedObjectsList.vue';
import OffsetSlider from '@/components/OffsetSlider.vue';
import AssetUpload from '@/views/user/AssetUpload.vue';
import { useClientStore } from '@/stores/clientStore';
import { useVrSpaceStore } from '@/stores/vrSpaceStore';
import { placedObjectsSelectable, useCurrentCursorIntersection, useCurrentlyMovedObject, useSelectedPlacedObject } from '@/composables/vrSpaceComposables';

const router = useRouter();
const clientStore = useClientStore();
const vrSpaceStore = useVrSpaceStore();
const { setCursorMode } = useCurrentCursorIntersection();
const { currentlyMovedObject } = useCurrentlyMovedObject();
const { selectedPlacedObject, transformedSelectedObject, placedObjectPosition, placedObjectRotation, placedObjectScale, onTransformUpdate } = useSelectedPlacedObject();

const open = ref(true);
const tab = ref<'library' | 'properties'>('library');

// Selecting an object (clicking it in the scene or in the list) opens the properties tab.
watch(selectedPlacedObject, po => {
  if (!po) return;
  open.value = true;
  tab.value = 'properties';
});

// Tell the scene that placed objects may be clicked (only for editors, who get this panel).
onMounted(() => { placedObjectsSelectable.value = true; });
onBeforeUnmount(() => { placedObjectsSelectable.value = false; });

const libraryAssets = computed(() => clientStore.clientState?.assets.filter(a => a.showInUserLibrary) ?? []);
const placedObjects = computed(() => vrSpaceStore.currentVrSpace?.dbData.placedObjects ?? []);

const uniformScale = computed<number>({
  get() {
    return placedObjectScale.value ? placedObjectScale.value[0] : 1;
  },
  set(newValue: number) {
    placedObjectScale.value = [newValue, newValue, newValue];
  },
});

const roundTo = (n: number, decimals: number) => Math.round(n * 10 ** decimals) / 10 ** decimals;

/** Size as a multiple of the original: 1 = same size, 2 = twice as big. */
function onScaleInput(e: Event) {
  const v = (e.target as HTMLInputElement).valueAsNumber;
  if (Number.isNaN(v)) return;
  uniformScale.value = Math.max(0.01, v);
}

/**
 * Rotation in degrees, same axes and limits as the sliders:
 * index 1 (turn) and 2 (tilt sideways) wrap around within -180..180 (so 270 becomes -90),
 * index 0 (tilt forward) is limited to -90..90.
 */
function onRotationInput(axis: 0 | 1 | 2, e: Event) {
  const input = e.target as HTMLInputElement;
  const v = input.valueAsNumber;
  if (Number.isNaN(v) || !placedObjectRotation.value) return;
  const value = axis === 0
    ? Math.min(90, Math.max(-90, v))
    : ((((v + 180) % 360) + 360) % 360) - 180;
  const next = [...placedObjectRotation.value] as [number, number, number];
  next[axis] = value;
  placedObjectRotation.value = next;
  input.value = String(roundTo(value, 1));
}

// Save position / size / rotation changes (the composable debounces them).
onTransformUpdate(spo => {
  // an object from another VR space must never be saved into this one
  // (objects sent to the scene by the server may lack vrSpaceId, so only block when it is present and different)
  if (spo.vrSpaceId && spo.vrSpaceId !== vrSpaceStore.currentVrSpace?.dbData.vrSpaceId) return;
  const { objectSettings, ...data } = spo;
  void vrSpaceStore.upsertPlacedObject({
    ...data,
    objectSettings: objectSettings as Json,
  });
});

function onAssetPicked(asset: Asset) {
  selectedPlacedObject.value = undefined;
  currentlyMovedObject.value = asset;
  setCursorMode('place-asset');
}

function cancelPlacing() {
  currentlyMovedObject.value = undefined;
  setCursorMode(undefined);
}

function onPlacedObjectPicked(placedObject: PlacedObjectWithIncludes) {
  cancelPlacing();
  selectedPlacedObject.value = placedObject;
}

async function onRemovePlacedObject(placedObject: PlacedObjectWithIncludes) {
  await vrSpaceStore.removePlacedObject(placedObject.placedObjectId);
  if (selectedPlacedObject.value?.placedObjectId === placedObject.placedObjectId) {
    selectedPlacedObject.value = undefined;
  }
}

async function removeSelectedObject() {
  if (!selectedPlacedObject.value) return;
  await onRemovePlacedObject(selectedPlacedObject.value);
}

/** The target icon next to "Position": pick the object up and click in the scene to drop it somewhere else. */
function startMovingObject() {
  const id = selectedPlacedObject.value?.placedObjectId;
  const inScene = placedObjects.value.find(po => po.placedObjectId === id);
  if (!inScene) return;
  selectedPlacedObject.value = undefined;
  currentlyMovedObject.value = inScene;
  setCursorMode('place-asset');
  tab.value = 'library';
}

function backToEdit() {
  cancelPlacing();
  selectedPlacedObject.value = undefined;
  const vrSpaceId = vrSpaceStore.currentVrSpace?.dbData.vrSpaceId;
  if (!vrSpaceId) return;
  void router.push({ name: 'vrSpaceSettings', params: { vrSpaceId } });
}

// Keep the right-hand overlay ("Personer i rummet") clear of the panel instead of hidden behind it.
const PANEL_WIDTH = '20rem';
watch(open, isOpen => {
  const ui = document.getElementById('ui');
  if (ui) ui.style.paddingRight = isOpen ? `calc(${PANEL_WIDTH} + 0.5rem)` : '';
}, { immediate: true });
onMounted(() => {
  // the overlay may not exist yet on first run
  if (open.value) {
    const ui = document.getElementById('ui');
    if (ui) ui.style.paddingRight = `calc(${PANEL_WIDTH} + 0.5rem)`;
  }
});

function onKeydown(e: KeyboardEvent) {
  if (e.key === 'Escape' && currentlyMovedObject.value) cancelPlacing();
}
onMounted(() => window.addEventListener('keydown', onKeydown));
onBeforeUnmount(() => {
  window.removeEventListener('keydown', onKeydown);
  const ui = document.getElementById('ui');
  if (ui) ui.style.paddingRight = '';
  currentlyMovedObject.value = undefined;
  selectedPlacedObject.value = undefined;
  setCursorMode(undefined);
});
</script>
