import { THREE, type Entity } from 'aframe';

/**
 * Third-person view: a second camera that follows the player's head from behind, and a component that makes an
 * entity (the player's own avatar) follow the head's position and orientation.
 *
 * The first-person camera entity stays in charge of movement (wasd-controls, look-controls, navmesh) and of what is
 * sent to other players, so nothing about networking changes.
 */
export default () => {
  const tmpPos = new THREE.Vector3();
  const tmpQuat = new THREE.Quaternion();
  const tmpForward = new THREE.Vector3();

  // Copies the world position and rotation of `target` onto this entity (which must be a child of the scene).
  AFRAME.registerComponent('follow-object', {
    schema: {
      target: { type: 'selector' },
    },
    tick() {
      const target = this.data.target as Entity | null;
      if (!target || !target.object3D) return;
      target.object3D.getWorldPosition(tmpPos);
      target.object3D.getWorldQuaternion(tmpQuat);
      this.el.object3D.position.copy(tmpPos);
      this.el.object3D.quaternion.copy(tmpQuat);
    },
  });

  // Puts this camera behind and a little above `target`, looking the way `target` looks.
  AFRAME.registerComponent('third-person-camera', {
    schema: {
      target: { type: 'selector' },
      distance: { type: 'number', default: 2.6 },
      height: { type: 'number', default: 0.35 },
    },
    tick() {
      const target = this.data.target as Entity | null;
      if (!target || !target.object3D) return;
      // A-Frame pauses the camera that is not active. The head camera carries WASD and mouse look, so keep it running.
      if (!target.isPlaying) target.play();
      target.object3D.getWorldPosition(tmpPos);
      target.object3D.getWorldQuaternion(tmpQuat);
      tmpForward.set(0, 0, -1).applyQuaternion(tmpQuat);
      const o = this.el.object3D;
      o.position.set(
        tmpPos.x - tmpForward.x * this.data.distance,
        tmpPos.y - tmpForward.y * this.data.distance + this.data.height,
        tmpPos.z - tmpForward.z * this.data.distance,
      );
      o.quaternion.copy(tmpQuat);
    },
  });

  // Jump with the space bar. The height above the ground is shared with simple-navmesh-constraint through el.jumpOffset,
  // so the navmesh keeps limiting where you can walk while you are in the air.
  AFRAME.registerComponent('jump-controls', {
    schema: {
      speed: { type: 'number', default: 4.2 },
      gravity: { type: 'number', default: 12 },
    },
    init() {
      this.vy = 0;
      this.el.jumpOffset = 0;
      this.onKeyDown = (e: KeyboardEvent) => {
        if (e.code !== 'Space' || e.repeat || e.ctrlKey || e.metaKey || e.altKey) return;
        if (document.activeElement !== document.body) return;
        e.preventDefault();
        if (this.el.jumpOffset === 0) this.vy = this.data.speed;
      };
      window.addEventListener('keydown', this.onKeyDown);
    },
    remove() {
      window.removeEventListener('keydown', this.onKeyDown);
    },
    tick(_time: number, delta: number) {
      const off = this.el.jumpOffset as number;
      if (off === 0 && this.vy === 0) return;
      const dt = Math.min(delta, 50) / 1000;
      this.vy -= this.data.gravity * dt;
      const next = Math.max(0, off + this.vy * dt);
      this.el.object3D.position.y += next - off;
      this.el.jumpOffset = next;
      if (next === 0) this.vy = 0;
    },
  });

  // Mouse look fix: browsers (Chrome on Windows especially) now and then report a huge, bogus mouse movement, and a drag
  // that leaves and re-enters the window gives a big jump too. A-Frame turns that straight into a sudden turn, so the
  // view jumps. Here such spikes are ignored and normal movements are capped.
  const lookControls = (AFRAME.components as any)['look-controls'];
  if (lookControls?.Component?.prototype) {
    const MAX_STEP = 120; // pixels per mouse event that count as a real movement
    const SPIKE = 400; // anything above this in one event is treated as a glitch and ignored
    const PI_2 = Math.PI / 2;
    lookControls.Component.prototype.onMouseMove = function (evt: MouseEvent & { mozMovementX?: number, mozMovementY?: number }) {
      if (!this.data.enabled || (!this.mouseDown && !this.pointerLocked)) return;
      let movementX: number;
      let movementY: number;
      if (this.pointerLocked) {
        movementX = evt.movementX || evt.mozMovementX || 0;
        movementY = evt.movementY || evt.mozMovementY || 0;
      } else {
        const prev = this.previousMouseEvent;
        movementX = prev ? evt.screenX - prev.screenX : 0;
        movementY = prev ? evt.screenY - prev.screenY : 0;
      }
      this.previousMouseEvent = { screenX: evt.screenX, screenY: evt.screenY };
      if (Math.abs(movementX) > SPIKE || Math.abs(movementY) > SPIKE) return;
      movementX = Math.max(-MAX_STEP, Math.min(MAX_STEP, movementX));
      movementY = Math.max(-MAX_STEP, Math.min(MAX_STEP, movementY));
      const direction = this.data.reverseMouseDrag ? 1 : -1;
      this.yawObject.rotation.y += movementX * 0.002 * direction;
      this.pitchObject.rotation.x += movementY * 0.002 * direction;
      this.pitchObject.rotation.x = Math.max(-PI_2, Math.min(PI_2, this.pitchObject.rotation.x));
    };
  }
};
