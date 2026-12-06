import { THREE } from 'aframe';

/**
 * A frame of thin bars around an entity (WebGL lines can't be made thicker than 1px, so real bars are used).
 * The frame follows the entity's orientation and is kept in sync as it moves, scales or finishes loading.
 */
export default function () {
  AFRAME.registerComponent('selection-frame', {
    schema: {
      color: { type: 'color', default: '#ff2020' },
      thickness: { type: 'number', default: 0.015 },
    },
    init: function (this: any) {
      this.group = new THREE.Group();
      this.group.matrixAutoUpdate = true;
      this.bars = [] as THREE.Mesh[];
      this.geometry = new THREE.BoxGeometry(1, 1, 1);
      this.material = new THREE.MeshBasicMaterial({ color: this.data.color });
      for (let i = 0; i < 12; i++) {
        const bar = new THREE.Mesh(this.geometry, this.material);
        bar.raycast = () => { }; // never block clicks on the object itself
        this.bars.push(bar);
        this.group.add(bar);
      }
      this.el.sceneEl?.object3D.add(this.group);
      this.frameCounter = 0;
      this.pos = new THREE.Vector3();
      this.quat = new THREE.Quaternion();
      this.scl = new THREE.Vector3();
      this.inv = new THREE.Matrix4();
      this.tmp = new THREE.Matrix4();
      this.box = new THREE.Box3();
      this.partBox = new THREE.Box3();
      this.size = new THREE.Vector3();
      this.center = new THREE.Vector3();
      this.updateFrame();
    },
    update: function (this: any) {
      this.material.color.set(this.data.color);
      this.updateFrame();
    },
    tick: function (this: any) {
      // Models and textures load after the entity exists, so re-measure now and then.
      this.frameCounter++;
      if (this.frameCounter % 5 === 0) this.updateFrame();
    },
    updateFrame: function (this: any) {
      const obj: THREE.Object3D = this.el.object3D;
      obj.updateWorldMatrix(true, true);
      obj.matrixWorld.decompose(this.pos, this.quat, this.scl);
      this.inv.copy(obj.matrixWorld).invert();

      // The entity's bounding box in its own (unscaled) coordinates
      this.box.makeEmpty();
      obj.traverse((o: any) => {
        if (!o.isMesh || !o.visible || !o.geometry) return;
        if (!o.geometry.boundingBox) o.geometry.computeBoundingBox();
        this.tmp.multiplyMatrices(this.inv, o.matrixWorld);
        this.partBox.copy(o.geometry.boundingBox).applyMatrix4(this.tmp);
        this.box.union(this.partBox);
      });
      if (this.box.isEmpty()) {
        this.group.visible = false;
        return;
      }
      this.group.visible = true;

      this.box.getSize(this.size).multiply(this.scl);
      this.box.getCenter(this.center).multiply(this.scl);
      this.group.position.copy(this.pos);
      this.group.quaternion.copy(this.quat);
      this.group.scale.set(1, 1, 1);
      this.group.position.add(this.center.clone().applyQuaternion(this.quat));

      const t: number = this.data.thickness;
      const hx = this.size.x / 2, hy = this.size.y / 2, hz = this.size.z / 2;
      let i = 0;
      const place = (sx: number, sy: number, sz: number, px: number, py: number, pz: number) => {
        const bar = this.bars[i++];
        bar.scale.set(sx, sy, sz);
        bar.position.set(px, py, pz);
      };
      for (const sy of [-1, 1]) for (const sz of [-1, 1]) place(this.size.x + t, t, t, 0, sy * hy, sz * hz); // along x
      for (const sx of [-1, 1]) for (const sz of [-1, 1]) place(t, this.size.y + t, t, sx * hx, 0, sz * hz); // along y
      for (const sx of [-1, 1]) for (const sy of [-1, 1]) place(t, t, this.size.z + t, sx * hx, sy * hy, 0); // along z
    },
    remove: function (this: any) {
      this.el.sceneEl?.object3D.remove(this.group);
      this.geometry.dispose();
      this.material.dispose();
    },
  });
}
