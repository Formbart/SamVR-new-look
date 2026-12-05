import type { AraAvatar } from 'schemas';

/**
 * Builds a full-body, animated human character with the Ara 3D library and plays idle / walk / run on it.
 *
 * Design note: we ask ara3d for a GLB (createCharacterGLB) and load it with A-Frame's own glTF loader, instead of
 * adding ara3d's three.js objects to the scene directly. That way no three.js objects cross the library boundary,
 * so it doesn't matter that ara3d and A-Frame may have different three.js copies.
 *
 * Usage (set with an object so the JSON isn't parsed as a style string):
 *   el.setAttribute('ara-character', { design: JSON.stringify(araAvatar), speed: 0 });
 */

const ANIMATIONS = ['idle', 'walk', 'run'] as const;
type AnimId = typeof ANIMATIONS[number];

// Speeds in m/s with hysteresis so the clip does not flicker around a threshold.
const WALK_ENTER = 0.35;
const WALK_EXIT = 0.2;
const RUN_ENTER = 2.6;
const RUN_EXIT = 2.2;
const CROSSFADE_SECONDS = 0.25;

// Same design -> same GLB. Many clients may use the same preset; building takes a few seconds and ~7 MB.
const glbUrlCache = new Map<string, Promise<string>>();

export function araDesignKey(design: AraAvatar): string {
  // `ui` only records the builder's choices; the character is fully described by the rest.
  const { ui: _ui, ...rest } = design;
  return JSON.stringify(rest);
}

async function buildGlbUrl(design: AraAvatar): Promise<string> {
  const key = araDesignKey(design);
  const cached = glbUrlCache.get(key);
  if (cached) return cached;

  const promise = (async () => {
    // Loaded on demand so people who never use Ara avatars never download the library.
    const { createCharacterGLB } = await import('ara3d');

    let input: string | Record<string, unknown>;
    if (design.random !== undefined) {
      input = { random: design.random };
    } else if (design.preset) {
      input = design.params ? { preset: design.preset, params: design.params } : design.preset;
    } else if (design.params) {
      // Settings without a base preset: applied over Ara's default character.
      input = design.params;
    } else {
      input = { random: 1 };
    }

    const assetsUrl = import.meta.env.EXPOSED_ARA_ASSETS_URL as string | undefined;
    const bytes = await createCharacterGLB(input as any, {
      animations: [...ANIMATIONS],
      detail: design.detail ?? 'low',
      colors: design.colors,
      ...(assetsUrl ? { assetsUrl } : {}),
    } as any);
    return URL.createObjectURL(new Blob([bytes as BlobPart], { type: 'model/gltf-binary' }));
  })();

  glbUrlCache.set(key, promise);
  // Do not cache failures, so a retry is possible.
  promise.catch(() => glbUrlCache.delete(key));
  return promise;
}

function pickClip(clips: THREE.AnimationClip[], id: AnimId): THREE.AnimationClip | undefined {
  const lower = (s: string) => s.toLowerCase();
  const exact = clips.find((c) => lower(c.name) === id);
  if (exact) return exact;
  // "model@walk", "Armature|walk", "ara_walk": the id as the last word of the name
  const suffix = clips.find((c) => lower(c.name).split(/[|/:@._-]/).pop() === id);
  if (suffix) return suffix;
  // Shortest name that contains the id, so "walk" does not pick "walk_backwards_left" over "walk".
  return clips
    .filter((c) => lower(c.name).includes(id))
    .sort((a, b) => a.name.length - b.name.length)[0];
}

export default () => {
  AFRAME.registerComponent('ara-character', {
    schema: {
      // JSON of an AraAvatar (see packages/schemas)
      design: { type: 'string', default: '' },
      // Current ground speed in m/s. Drives idle / walk / run.
      speed: { type: 'number', default: 0 },
    },

    mixer: undefined as THREE.AnimationMixer | undefined,
    actions: {} as Partial<Record<AnimId, THREE.AnimationAction>>,
    current: undefined as AnimId | undefined,
    buildToken: 0,
    modelEl: undefined as HTMLElement | undefined,
    loadedKey: '',

    init() {
      this.onModelLoaded = this.onModelLoaded.bind(this);
    },

    update(oldData: { design?: string; speed?: number }) {
      if (this.data.design !== oldData.design) {
        this.rebuild();
      } else if (this.data.speed !== oldData.speed) {
        this.applySpeed();
      }
    },

    async rebuild() {
      const token = ++this.buildToken;
      if (!this.data.design) return;

      let design: AraAvatar;
      try {
        design = JSON.parse(this.data.design) as AraAvatar;
      } catch (e) {
        console.error('ara-character: design is not valid JSON', e);
        return;
      }

      try {
        const url = await buildGlbUrl(design);
        if (token !== this.buildToken) return; // a newer design was requested while we were building
        this.clearModel();
        this.loadedKey = araDesignKey(design);
        // A-Frame's own glTF loader. The blob URL is shared via the cache, so it is never revoked while in use.
        this.el.setAttribute('gltf-model', `url(${url})`);
        this.el.addEventListener('model-loaded', this.onModelLoaded, { once: true });
      } catch (e) {
        console.error('ara-character: failed to build character', e);
        this.el.emit('ara-character-error', { error: e });
      }
    },

    clearModel() {
      this.mixer?.stopAllAction();
      this.mixer = undefined;
      this.actions = {};
      this.current = undefined;
    },

    onModelLoaded(evt: CustomEvent) {
      const model = (evt.detail?.model ?? this.el.getObject3D('mesh')) as THREE.Object3D | undefined;
      if (!model) return;
      const clips: THREE.AnimationClip[] = (model as any).animations?.length
        ? (model as any).animations
        : (evt.detail?.gltf?.animations ?? []);

      this.mixer = new THREE.AnimationMixer(model);
      this.actions = {};
      for (const id of ANIMATIONS) {
        const clip = pickClip(clips, id);
        if (!clip) {
          console.warn(`ara-character: no "${id}" clip found. Available:`, clips.map((c) => c.name));
          continue;
        }
        this.actions[id] = this.mixer.clipAction(clip);
      }
      this.current = undefined;
      this.applySpeed(true);
      this.el.emit('ara-character-ready');
    },

    wantedAnimation(speed: number): AnimId {
      const cur = this.current;
      if (cur === 'run') return speed > RUN_EXIT ? 'run' : speed > WALK_EXIT ? 'walk' : 'idle';
      if (cur === 'walk') return speed > RUN_ENTER ? 'run' : speed > WALK_EXIT ? 'walk' : 'idle';
      return speed > RUN_ENTER ? 'run' : speed > WALK_ENTER ? 'walk' : 'idle';
    },

    applySpeed(force = false) {
      if (!this.mixer) return;
      const speed = this.data.speed;
      const next = this.wantedAnimation(speed);
      const nextAction = this.actions[next] ?? this.actions.idle;
      if (!nextAction) return;

      // Keep the stride roughly in step with the ground speed.
      if (next === 'walk') nextAction.timeScale = Math.min(Math.max(speed / 1.4, 0.7), 1.4);
      else if (next === 'run') nextAction.timeScale = Math.min(Math.max(speed / 3.7, 0.8), 1.5);
      else nextAction.timeScale = 1;

      if (!force && next === this.current) return;
      const prev = this.current ? this.actions[this.current] : undefined;
      nextAction.reset().fadeIn(CROSSFADE_SECONDS).play();
      if (prev && prev !== nextAction) prev.fadeOut(CROSSFADE_SECONDS);
      this.current = next;
    },

    tick(_time: number, deltaMs: number) {
      this.mixer?.update(Math.min(deltaMs, 100) / 1000);
    },

    remove() {
      this.buildToken++;
      this.clearModel();
      this.el.removeEventListener('model-loaded', this.onModelLoaded);
      this.el.removeAttribute('gltf-model');
    },
  });
};
