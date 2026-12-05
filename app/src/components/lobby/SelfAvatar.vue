<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from 'vue';
import { THREE, type Entity } from 'aframe';
import type { AvatarDesign } from 'schemas';
import AraAvatar from './AraAvatar.vue';

// The player's own avatar, drawn locally at the head so it can be seen in third-person view.
// It is always present (just hidden in first person) so the character is already built when the view is switched.
defineProps<{
  design?: AvatarDesign,
  shown: boolean,
}>();

const headPosition = ref<[number, number, number]>([0, 1.6, 0]);
const p = new THREE.Vector3();
let timer: ReturnType<typeof setInterval> | undefined;
onMounted(() => {
  timer = setInterval(() => {
    const cam = document.querySelector('#camera') as Entity | null;
    if (!cam?.object3D) return;
    cam.object3D.getWorldPosition(p);
    headPosition.value = [p.x, p.y, p.z];
  }, 50);
});
onBeforeUnmount(() => clearInterval(timer));
</script>

<template>
  <a-entity :visible="shown" follow-object="target: #camera">
    <a-entity rotation="0 180 0">
      <AraAvatar v-if="design?.ara" :design="design.ara" :head-position="headPosition" />
      <template v-else>
        <!-- Classic avatars have no body: show a simple stand-in so there is something to see. -->
        <a-sphere radius="0.13" position="0 0 0" color="#e0b49a" />
        <a-cylinder radius="0.2" height="0.7" position="0 -0.5 0" color="#3f6fb0" />
      </template>
    </a-entity>
  </a-entity>
</template>
