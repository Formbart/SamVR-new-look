<template>
  <!-- Keeps the body upright (follows the head's yaw only), like the torso of the classic avatar. -->
  <a-entity lock-rotation-axis>
    <!-- The avatar entity sits at head height. Ara characters have their origin at the feet, so move the body down. -->
    <a-entity :position="`0 ${-bodyOffsetY} 0`" ref="bodyTag" />
  </a-entity>
</template>

<script setup lang="ts">
import type { Entity } from 'aframe';
import type { AraAvatar } from 'schemas';
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';

const props = defineProps<{
  design: AraAvatar,
  /** World position of the avatar's head [x, y, z]. Used for body height and for working out walking speed. */
  headPosition?: readonly [number, number, number]
}>();

const bodyTag = ref<Entity>();

// Head height over the ground decides where the feet are. Clamped so a glitchy tracker can't bury or lift the body.
const bodyOffsetY = computed(() => {
  const y = props.headPosition?.[1] ?? 1.7;
  return Math.min(Math.max(y, 0.9), 2.1);
});

// Horizontal speed from consecutive position updates, smoothed. Decays to 0 when updates stop.
const speed = ref(0);
let last: { x: number, z: number, t: number } | undefined;

watch(() => props.headPosition, (pos) => {
  if (!pos) return;
  const now = performance.now();
  if (last) {
    const dt = (now - last.t) / 1000;
    // Ignore too-quick (duplicate) updates and long gaps (teleport / reconnect)
    if (dt > 0.02 && dt < 1) {
      const dist = Math.hypot(pos[0] - last.x, pos[2] - last.z);
      const instant = dist / dt;
      // Teleports (e.g. blink movement in VR) would look like absurd speeds. Treat as standing still.
      const plausible = instant < 8 ? instant : 0;
      speed.value = speed.value * 0.6 + plausible * 0.4;
    }
  }
  last = { x: pos[0], z: pos[2], t: now };
}, { immediate: true });

let decayTimer: ReturnType<typeof setInterval> | undefined;
onMounted(() => {
  decayTimer = setInterval(() => {
    if (last && performance.now() - last.t > 400) speed.value *= 0.5;
    if (speed.value < 0.02) speed.value = 0;
  }, 200);
});
onBeforeUnmount(() => clearInterval(decayTimer));

const designJson = computed(() => JSON.stringify(props.design));

// Object form so A-Frame doesn't try to parse the JSON as a style string.
function apply() {
  const el = bodyTag.value;
  if (!el) return;
  el.setAttribute('ara-character', { design: designJson.value, speed: Number(speed.value.toFixed(2)) });
}

onMounted(apply);
watch([designJson, speed], apply);
</script>
