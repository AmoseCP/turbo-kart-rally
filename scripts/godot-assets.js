// Run once in a browser during asset conversion. The game itself is pure Godot.
import * as T from 'three';
import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';
import { createTrack } from '../src/track.js';
import { createKartModel, createCharacterPortrait, createItemModel } from '../src/models.js';
import { CHARACTERS, ITEMS, PHYSICS } from '../src/config.js';

window.convert = async function () {
  const files = window.assets = {};
  const scene = new T.Scene();
  const track = createTrack(scene, null);
  const data = {
    roster: CHARACTERS, items: ITEMS, physics: PHYSICS,
    length: track.length, pads: track.boostPads, ramps: track.jumpRamps,
    points: [], boxes: [], instances: {},
  };
  for (let i = 0; i < 2000; ++i) {
    const t = i / 2000, p = track.getPointAt(t);
    const right = track.getTangentAt(t).cross(new T.Vector3(0, 1, 0)).normalize();
    const wall = track.getWallOffsets(t);
    data.points.push([...p.toArray(), wall.left, wall.right, track.getRacingLine(t).sub(p).dot(right)]);
    for (const box of track.itemBoxPositions) {
      const delta = box.clone().sub(p);
      if (Math.abs(delta.dot(track.getTangentAt(t))) < .25 && delta.length() < 10)
        data.boxes.push([t * track.length, Math.round(delta.dot(right))]);
    }
  }
  const root = scene.getObjectByName('track');
  const objects = [];
  root.traverse(o => objects.push(o));
  for (const obj of objects) {
    if (obj.name === 'sky') obj.removeFromParent();
    if (obj.name === 'water') obj.material = new T.MeshStandardMaterial({color:0x16bde4});
    if (!obj.isInstancedMesh) continue;
    const mesh = new T.Mesh(obj.geometry, obj.material);
    mesh.name = 'batch' + Object.keys(data.instances).length;
    data.instances[mesh.name] = Array.from({length:obj.count}, (_,i) => {
      const m = new T.Matrix4(), c = new T.Color();
      obj.getMatrixAt(i,m);
      if (obj.instanceColor) obj.getColorAt(i,c);
      return [...m.elements,...c.toArray()];
    });
    obj.parent.add(mesh);
    obj.removeFromParent();
  }
  async function save(name, object) {
    const buf = await new GLTFExporter().parseAsync(object, {binary:true, maxTextureSize:2048});
    const r = new FileReader();
    await new Promise(resolve => {r.onload = resolve; r.readAsDataURL(new Blob([buf]));});
    files[name+'.glb'] = r.result.split(',')[1];
  }
  await save('circuit', root);
  for (const ch of CHARACTERS) {
    await save(ch.id, createKartModel(ch).root);
    files[ch.id+'.png'] = createCharacterPortrait(ch).split(',')[1];
  }
  for (const type of ['item_box','banana','green_shell','red_shell','blue_shell'])
    await save(type, createItemModel(type));
  files['race.json'] = btoa(JSON.stringify(data, (_,v)=>typeof v==='number'? +v.toFixed(6):v));
  return Object.keys(files);
};
