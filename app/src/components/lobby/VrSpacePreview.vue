<template>
  <div class="relative">
    <div class="absolute right-0 z-10 flex flex-col gap-1 lowercase font-bold text-base-content *:bg-base-100/75">
      <div v-if="props.navmeshUrl" class="rounded-bl-lg py-1 px-2">
        <label class="flex items-center justify-between cursor-pointer select-none">
          <span class="label-text mr-1">visa navmesh</span>
          <input type="checkbox" class="toggle toggle-xs" v-model="showNavMesh">
        </label>
      </div>
      <div v-if="transformedSelectedObject"
        class="rounded-l-lg grid grid-cols-[auto_auto_auto] items-center justify-items-center gap-x-2 gap-y-2 py-1 px-2">
        <div class="col-span-3 justify-self-stretch flex items-center gap-2 justify-between">
          <span class="grow self-center divider divider-start text-xs m-0">Position</span>
          <button class="btn btn-xs btn-circle material-icons" @click="startMovingObject">ads_click</button>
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
          <div class="col-span-3 justify-self-stretch flex items-center gap-2 justify-between">
            <span class="grow self-center divider divider-start text-xs m-0">Storlek</span>
            <button class="btn btn-xs btn-circle material-icons" @click="placedObjectScale = undefined">replay</button>
          </div>
          <div class="contents">
            <span class=" material-icons">zoom_out_map</span>
            <OffsetSlider :offset="0.7" v-model.number="uniformScale" />
            <label class="flex items-center gap-1 normal-case font-normal" title="1 = samma storlek, 2 = dubbelt så stort, 0.5 = hälften">
              <span>×</span>
              <input type="number" class="input input-bordered input-xs w-16" min="0.01" step="0.1"
                :value="roundTo(uniformScale, 2)" @change="onScaleInput">
            </label>
          </div>
          <div class="col-span-3 justify-self-stretch flex items-center gap-2 justify-between">
            <span class="grow self-center divider divider-start text-xs m-0">Rotation</span>
            <button @click="placedObjectRotation = [0, 0, 0]"
              class="btn btn-xs btn-circle material-icons">replay</button>
          </div>
          <div class="contents" v-if="placedObjectRotation">
            <span class="material-icons">360</span>
            <input type="range" class="accent-primary" min="-180" max="180" v-model.number="placedObjectRotation[1]">
            <label class="flex items-center gap-0.5 normal-case font-normal">
              <input type="number" class="input input-bordered input-xs w-16" step="1"
                :value="roundTo(placedObjectRotation[1], 1)" @change="onRotationInput(1, $event)">°
            </label>
            <!-- <OffsetSlider :offset="90" v-model.number="placedObjectRotation[1]" /> -->
            <span class="rotate-90 material-icons">360</span>
            <input type="range" class="accent-primary" min="-90" max="90" v-model.number="placedObjectRotation[0]">
            <label class="flex items-center gap-0.5 normal-case font-normal">
              <input type="number" class="input input-bordered input-xs w-16" step="1"
                :value="roundTo(placedObjectRotation[0], 1)" @change="onRotationInput(0, $event)">°
            </label>
            <!-- <OffsetSlider :offset="90" v-model.number="placedObjectRotation[0]" /> -->
            <span class="material-icons">refresh</span>
            <input type="range" class="accent-primary" min="-180" max="180" v-model.number="placedObjectRotation[2]">
            <label class="flex items-center gap-0.5 normal-case font-normal">
              <input type="number" class="input input-bordered input-xs w-16" step="1"
                :value="roundTo(placedObjectRotation[2], 1)" @change="onRotationInput(2, $event)">°
            </label>
            <!-- <OffsetSlider :offset="90" v-model.number="placedObjectRotation[2]" /> -->
          </div>
        </template>
        <div class="flex justify-end justify-self-end gap-2 col-span-3">
          <button class="btn btn-xs" @click="cancelCursorStuff">Stäng</button>
          <button class="btn btn-xs btn-error" @click="removeSelectedObject">Radera</button>
        </div>
      </div>
    </div>
    <div class="absolute left-0 bottom-0 z-10 flex flex-col gap-1 lowercase font-bold text-base-content *:bg-base-100/75">
      <div v-if="!firstPersonViewActive" class="flex flex-col gap-1">
        <div v-if="jumpChoiceOpen" class="flex flex-col gap-1 p-1 rounded-tr-lg">
          <button class="btn btn-sm btn-primary" @click="chooseHere">Här</button>
          <button class="btn btn-sm btn-primary" @click="chooseFullScreen">Helbild</button>
        </div>
        <button
          @click="jumpChoiceOpen = !jumpChoiceOpen"
          class="rounded-bl-lg py-1 px-2 btn btn-sm">
          Hoppa in i scenen
        </button>
      </div>
      <button 
        v-else
        @click="exitFirstPerson"
        class="rounded-bl-lg py-1 px-2 btn btn-sm">
        Hoppa ut ur scenen
      </button>
    </div>
    <a-scene :background="`color: ${skyColor}`" tick-counter @renderstart="onRenderStart" @loaded="onSceneLoaded"
      @camera-set-active="onCameraSetActive" embedded class="min-h-[70svh]" ref="sceneTag" id="ascene"
      xr-mode-ui="enabled: false" @raycast-update="setCursorIntersection($event.detail)" @mousedown="onSceneMouseDown" @mousemove="onSceneMouseMove" @click="onSceneClick">
      <a-assets timeout="20000">
        <a-asset-item id="icon-font"
          src="https://fonts.gstatic.com/s/materialicons/v70/flUhRq6tzZclQEJ-Vdg-IuiaDsNa.woff" />
      </a-assets>
      <a-entity @loaded="onCameraEntityLoaded" camera ref="cameraTag" />
      <!-- <a-sky :color="skyColor" /> -->
      <slot />

      <!-- The model -->
      <a-entity :scale="worldModelScaleString">
        <a-gltf-model bvh :class="{ 'navmesh': !vrSpaceStore.navMeshUrl }" class="raycastable-surface"
          v-if="props.modelUrl" @model-loaded="onModelLoaded" id="model" ref="modelTag" :src="props.modelUrl"
          @click.stop="triggerCursorClick" />
        <a-gltf-model id="navmesh" class="raycastable-surface navmesh" ref="navmeshTag" @model-loaded="onNavMeshLoaded"
          :visible="showNavMesh" :model-opacity="`opacity: ${navMeshOpacity}`"
          :src="props.navmeshUrl ? props.navmeshUrl : props.modelUrl" @click.stop="triggerCursorClick" />
      </a-entity>
    </a-scene>
  </div>
</template>

<script setup lang="ts">
import { type Scene, type Entity, type DetailEvent, THREE } from 'aframe';
import { ref, watch, computed, onMounted, nextTick } from 'vue';
import { useTimeoutFn, usePointerLock } from '@vueuse/core';
import { useRouter } from 'vue-router';
import { useVrSpaceStore } from '@/stores/vrSpaceStore';
import { defaultHeightOverGround } from 'schemas';
import { useCurrentCursorIntersection, useSelectedPlacedObject, useCurrentlyMovedObject, useDeselectOnEmptyClick } from '@/composables/vrSpaceComposables';
import OffsetSlider from '@/components/OffsetSlider.vue';
import { arrToCoordString, attachOrbitControls } from '@/modules/3DUtils';

const vrSpaceStore = useVrSpaceStore();


const { onSceneMouseDown, onSceneMouseMove, onSceneClick } = useDeselectOnEmptyClick();
const { setCursorIntersection, isCursorOnNavmesh, triggerCursorClick, setCursorMode } = useCurrentCursorIntersection();
const { selectedPlacedObject, transformedSelectedObject, placedObjectPosition, placedObjectScale, placedObjectRotation } = useSelectedPlacedObject();
const { currentlyMovedObject } = useCurrentlyMovedObject();

const router = useRouter();
const jumpChoiceOpen = ref(false);

async function enterFirstPerson() {
  setCursorMode('enterFirstPersonView')
}

/** "Här": works as before, click in the preview to jump in. */
function chooseHere() {
  jumpChoiceOpen.value = false;
  void enterFirstPerson();
}

/** "Helbild": go to the full-page scene (the media library sits to the right for editors). */
function chooseFullScreen() {
  jumpChoiceOpen.value = false;
  const vrSpaceId = vrSpaceStore.currentVrSpace?.dbData.vrSpaceId;
  if (!vrSpaceId) return;
  void router.push({ name: 'vrSpace', params: { vrSpaceId } });
}

async function exitFirstPerson() {
  firstPersonViewActive.value = false;
  await exitFirstPersonView();
  setCursorMode('select-objects');
}

const uniformScale = computed<number>({
  get() {
    return placedObjectScale.value ? placedObjectScale.value[0] : 1
  },
  set(newValue: number) {
    placedObjectScale.value = [newValue, newValue, newValue];
  }
})

const roundTo = (n: number, decimals: number) => Math.round(n * 10 ** decimals) / 10 ** decimals;

/** Size as a multiple of the original: 1 = same size, 2 = twice as big. */
function onScaleInput(e: Event) {
  const v = (e.target as HTMLInputElement).valueAsNumber;
  if (Number.isNaN(v)) return;
  uniformScale.value = Math.max(0.01, v);
}

/** Rotation in degrees, same axes and limits as the sliders (270 becomes -90; forward tilt is limited to -90..90). */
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

  const worldModelScaleString = computed(() => {
    return `${vrSpaceStore.writableVrSpaceDbData?.worldModelScale} ${vrSpaceStore.writableVrSpaceDbData?.worldModelScale} ${vrSpaceStore.writableVrSpaceDbData?.worldModelScale}`
  })

async function removeSelectedObject() {
  if (!selectedPlacedObject.value) { return; }
  await vrSpaceStore.removePlacedObject(selectedPlacedObject.value.placedObjectId);
  selectedPlacedObject.value = undefined;
}

function startMovingObject() {
  const placedObjectId = selectedPlacedObject.value?.placedObjectId;
  selectedPlacedObject.value = undefined;

  const selectedObjectInVrSpace = vrSpaceStore.currentVrSpace?.dbData.placedObjects.find(po => po.placedObjectId === placedObjectId)
  currentlyMovedObject.value = selectedObjectInVrSpace;
  setCursorMode('place-asset');
}

function cancelCursorStuff() {
  setCursorMode('select-objects');
  selectedPlacedObject.value = undefined;
  currentlyMovedObject.value = undefined;
}

const { lock, unlock, element } = usePointerLock();

const props = withDefaults(defineProps<{
  modelUrl?: string,
  navmeshUrl?: string,
  autoRotate?: boolean,
  raycastSelector?: string,
}>(), {
  modelUrl: undefined,
  navmeshUrl: undefined,
  autoRotate: true,
  raycastSelector: undefined,
});

onMounted(() => {
  if (props.raycastSelector) {
    attachRaycaster(props.raycastSelector)
  }
});

const firstPersonViewActive = ref(false);

defineExpose({
  getPanoScreenshotFromPoint,
  enterFirstPersonView,
  exitFirstPersonView,
  firstPersonViewActive,
});

// A-frame
const sceneTag = ref<Scene>();
const modelTag = ref<Entity>();
const navmeshTag = ref<Entity>();
const cameraTag = ref<Entity>();

const showNavMesh = ref(false);
const navMeshOpacity = computed(() => {
  return showNavMesh.value ? 0.7 : 0.0;
});

let stopAutoRotateTimeout: ReturnType<typeof useTimeoutFn>['stop'] | undefined = undefined;

watch(() => props.autoRotate, (rotate) => {
  console.log('autorotate updated!');
  if (!rotate) {
    if (stopAutoRotateTimeout) stopAutoRotateTimeout();

    if (cameraTag.value?.getAttribute('orbit-controls')) {
      cameraTag.value!.setAttribute('orbit-controls', 'autoRotate', false);
    }

  } else {
    stopAutoRotateTimeout = useTimeoutFn(() => {
      if (cameraTag.value?.getAttribute('orbit-controls')) {
        cameraTag.value!.setAttribute('orbit-controls', 'autoRotate', true);
      }
    }, 5000).stop;
  }
});

watch(selectedPlacedObject, (newSO) => {
  if (newSO) {
    const pos = newSO.position;
    if (cameraTag.value?.getAttribute('orbit-controls')) {
      cameraTag.value!.setAttribute('orbit-controls', 'target', arrToCoordString(pos));
    }
  }
})

watch(() => props.raycastSelector, (selector) => {
  if (selector) {
    attachRaycaster(selector);
  } else {
    removeRaycaster();
  }
});

function lockMouseOnCanvas() {
  lock(sceneTag.value!.canvas);
}
const navmeshId = computed(() => {
  return vrSpaceStore.currentVrSpace?.dbData.navMeshAssetId !== undefined ? 'navmesh' : 'model';
});

const skyColor = computed(() => {
  const storeSkyColor = vrSpaceStore.currentVrSpace?.dbData.skyColor;
  if (!storeSkyColor) return 'lightskyblue';
  return storeSkyColor;
});

const orbitTarget = computed(() => {
  if (!modelTag.value) {
    console.warn('no modelTag provided to orbitTarget computed');
    return undefined;
  }
  const spawnPoint = vrSpaceStore.currentVrSpace?.dbData.spawnPosition;
  if (spawnPoint) {
    return new THREE.Vector3(...spawnPoint);
  }
  console.log('no spawnpoint. Setting orbitTarget on model bbox center');
  const obj3D = modelTag.value.getObject3D('mesh');

  const bbox = new THREE.Box3().setFromObject(obj3D);
  const modelCenter = new THREE.Vector3();
  bbox.getCenter(modelCenter);
  return modelCenter;
});


async function onSceneLoaded(event: CustomEvent<unknown>) {
  console.log('scene loaded:', event);
  // console.log(sceneTag.value?.components['tick-counter']);
  // console.log(JSON.stringify(sceneTag.value?.components['tick-counter'].waiters));
}

function onRenderStart(event: CustomEvent<unknown>) {
  console.log('scene render start:', event);
}

function onModelLoaded(evt: DetailEvent<{ model: THREE.Object3D, format: string }>) {
  console.log('model loaded', evt);
  if (!cameraTag.value || !orbitTarget.value) {
    console.error('cameraTag or orbitTarget was undefined');
    return
  }
  attachOrbitControls(cameraTag.value, orbitTarget.value, props.autoRotate);
}

async function onCameraSetActive(event: CustomEvent<unknown>) {
  console.log('camera set active:', event.detail);
}

function onCameraEntityLoaded(evt: CustomEvent<unknown>) {
  console.log('camera entity loaded', evt);
}

function removeOrbitControls() {
  if (!cameraTag.value) {
    console.warn('no cameraTag provided to remove orbit-controls from');
    return;
  };
  cameraTag.value.removeAttribute('orbit-controls');
}

function attachRaycaster(selector: string) {
  if (!sceneTag.value) {
    console.warn('no sceneTag provided to attach raycaster to');
  }
// console.log('attaching raycaster to scene');
// console.log('scene:', sceneTag.value);
  // the raycaster seem to keep a reference to the intersected object which leads to us missing "new" intersection after reattaching raycaster-listen.
  // This is a hacky work-around to "reset" the raycasting logic
  sceneTag.value?.setAttribute('raycaster', 'objects', selector);
  sceneTag.value?.setAttribute('cursor', { fuse: false, rayOrigin: 'mouse', mouseCursorStylesEnabled: true });
  sceneTag.value?.setAttribute('raycaster-update', true);

}
function removeRaycaster() {
  sceneTag.value?.removeAttribute('cursor');
  sceneTag.value?.removeAttribute('raycaster');
  sceneTag.value?.removeAttribute('raycaster-update');
}

async function enterFirstPersonView(point: THREE.Vector3Tuple) {
  console.log('enter first person triggered');
  firstPersonViewActive.value = true;
  const camTag = cameraTag.value;
  if (!camTag || !point) {
    console.error('no cameraTag or point provided');
    return;
  }
  removeOrbitControls();
  attachFPSComponents(camTag);
  point[1] += defaultHeightOverGround;
  camTag.object3D.position.set(...point);
  const canvas = sceneTag.value!.canvas
  canvas.addEventListener('mousedown', lockMouseOnCanvas);
  window.addEventListener('mouseup', unlock)
}

function attachFPSComponents(camTag: Entity) {
  camTag.setAttribute('look-controls', { reverseMouseDrag: false, reverseTouchDrag: false, pointerLockEnabled: true, })
  camTag.setAttribute('wasd-controls', { fly: false });
  camTag.setAttribute('simple-navmesh-constraint', `navmesh:.navmesh; fall:0.3; height: ${defaultHeightOverGround};`);
}

function removeFPSComponents(camTag: Entity) {
  camTag.removeAttribute('look-controls');
  camTag.removeAttribute('wasd-controls');
  camTag.removeAttribute('simple-navmesh-constraint');
}

async function exitFirstPersonView() {
  firstPersonViewActive.value = false;
  const camTag = cameraTag.value;
  if (!camTag) {
    console.error('cameratag undefined when exiting first person view');
    return;
  }
  removeFPSComponents(camTag);
  await nextTick();
  const target = orbitTarget.value;
  if (target) {
    attachOrbitControls(camTag, target, props.autoRotate);
  }
  const canvas = sceneTag.value!.canvas
  canvas.removeEventListener('mousedown', lockMouseOnCanvas);
  window.removeEventListener('mouseup', unlock)
}

async function getPanoScreenshotFromPoint(point: THREE.Vector3Tuple) {
  const camTag = cameraTag.value;
  if (!camTag || !point) {
    console.error('no cameraEntity or point provided when getting pano screenshot');
    return;
  }
  const navMeshVisibleRestoreState = navmeshTag.value?.getAttribute('visible');
  if (firstPersonViewActive.value) {
    removeFPSComponents(camTag);
  } else {
    removeOrbitControls();
  }

  navmeshTag.value?.setAttribute('visible', 'false');
  const pointAsVector3 = new THREE.Vector3(...point);
  pointAsVector3.y += defaultHeightOverGround;
  // we save all the camera pos and rot stuff so we can restore it afterwards
  const savedEntityPos = camTag.object3D.position.clone();
  const savedEntityRot = camTag.object3D.rotation.clone();
  const savedCameraPos = camTag.getObject3D('camera').position.clone();
  const savedCameraRot = camTag.getObject3D('camera').rotation.clone();
  camTag.object3D.position.copy(pointAsVector3);
  camTag.object3D.rotation.set(0, THREE.MathUtils.degToRad(180), 0);
  camTag.getObject3D('camera').position.set(0, 0, 0);
  camTag.getObject3D('camera').rotation.set(0, 0, 0);
  const screenshotComponent = camTag.sceneEl?.components.screenshot;

  // We need to wait for some components to have their tick called before we take the screenshot.
  // The look-at component is one of them. It needs to tick once to update its orientation towards the camera.
  await sceneTag.value?.components['tick-counter'].waitForTicks(1);
  // await new Promise(resolve => setTimeout(resolve, 0));
  // @ts-ignore
  const canvasScreenshot: HTMLCanvasElement = screenshotComponent.getCanvas();
  camTag.object3D.position.copy(savedEntityPos);
  camTag.object3D.rotation.copy(savedEntityRot);
  camTag.getObject3D('camera').position.copy(savedCameraPos);
  camTag.getObject3D('camera').rotation.copy(savedCameraRot);
  navmeshTag.value?.setAttribute('visible', navMeshVisibleRestoreState);
  if (firstPersonViewActive.value) {
    attachFPSComponents(camTag);
  } else {
    const target = orbitTarget.value;
    if (target) {
      attachOrbitControls(camTag, target, props.autoRotate);
    }
  }
  return canvasScreenshot;
}

function onNavMeshLoaded() {
  // Hack to trigger update of model opacity when its loaded. The aframe model-opacity component doesnt initialize properly for some reason.
  navmeshTag.value?.setAttribute('model-opacity', 'opacity', navMeshOpacity.value);
}

</script>

<style scoped></style>
