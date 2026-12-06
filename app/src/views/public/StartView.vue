<template>
  <MaxWidth7xl>
    <!-- <h1 class="text-3xl font-bold">
      Välkommen {{ authStore.username }}!
    </h1> -->
    <div class="space-y-4">
      <UserBanner />
      <p class="text-lg italic text-gray-600">
        Välkommen till SamVR! Här kan du utforska och fördjupa dig i fantastiska VR-miljöer som tar din
        upplevelse till en ny nivå.
      </p>

      <div class="flex items-center justify-between gap-2">
        <h2 class="text-2xl font-bold">
          VR-miljöer
        </h2>
        <div class="flex gap-2">
          <RouterLink v-if="isGod" :to="{ name: 'adminPresets' }" class="btn btn-outline btn-sm px-2">
            <span class="material-icons">landscape</span>
            Färdiga miljöer
          </RouterLink>
          <button v-if="canCreateVrSpace" class="btn btn-primary btn-outline btn-sm px-2" @click="onCreateClicked">
            <span class="material-icons">add</span>
            Skapa ny VR-miljö
          </button>
        </div>
      </div>
      <div v-if="pickerOpen" class="card bg-base-200 p-4 space-y-3">
        <div class="flex items-center justify-between">
          <h3 class="font-bold text-lg">
            Välj utgångspunkt för din nya miljö
          </h3>
          <button class="btn btn-ghost btn-sm" @click="pickerOpen = false">
            Avbryt
          </button>
        </div>
        <PresetPicker :presets="presets" allow-empty @pick="createVrSpace" />
      </div>
      <VRList />
    </div>
  </MaxWidth7xl>
</template>

<script setup lang="ts">
import MaxWidth7xl from '@/components/layout/MaxWidth7xl.vue';
import UserBanner from '@/components/UserBanner.vue';
import VRList from '@/components/VRList.vue';
import { useVrSpaceStore } from '@/stores/vrSpaceStore';
import { useAuthStore } from '@/stores/authStore';
import { RouterLink, useRouter } from 'vue-router';
import PresetPicker, { type PresetListItem } from '@/components/lobby/PresetPicker.vue';
import { useConnectionStore } from '@/stores/connectionStore';
import { computed, onMounted, ref } from 'vue';
import { orgApi } from '@/modules/authClient';
import { hasAtLeastSecurityRole } from 'schemas';

const router = useRouter();
const authStore = useAuthStore();
const vrSpaceStore = useVrSpaceStore();
const connection = useConnectionStore();
const presets = ref<PresetListItem[]>([]);
const pickerOpen = ref(false);
const isGod = computed(() => !!authStore.role && hasAtLeastSecurityRole(authStore.role, 'god'));

// People whose role is "Användare" in every organization they belong to may visit environments but not create them.
// The media server enforces this too; this only hides the button.
const basicOnly = ref(false);
onMounted(async () => {
  if (!authStore.role || !hasAtLeastSecurityRole(authStore.role, 'user') || hasAtLeastSecurityRole(authStore.role, 'superadmin')) return;
  try {
    const mine = await orgApi.list();
    basicOnly.value = mine.length > 0 && mine.every(o => o.myRole === 'basic');
  } catch {
    basicOnly.value = false;
  }
});
const canCreateVrSpace = computed(() => {
  if (!authStore.role) { return false; }
  return hasAtLeastSecurityRole(authStore.role, 'user') && !basicOnly.value;
});
async function onCreateClicked() {
  try {
    presets.value = await connection.client.preset.list.query();
  } catch {
    presets.value = [];
  }
  // With no ready-made environments there is nothing to choose between
  if (!presets.value.length) return createVrSpace(undefined);
  pickerOpen.value = true;
}
async function createVrSpace(presetId?: string) {
  pickerOpen.value = false;
  const prefix = authStore.username ? authStore.username + 's' : '';
  const name = 'plats'
  const suffix = crypto.randomUUID().substring(0, 5);
  const vrSpaceId = await vrSpaceStore.createVrSpace(`${prefix} ${name} ${suffix}`, presetId);
  router.push({ name: 'vrSpaceSettings', params: { vrSpaceId } });
}
</script>

