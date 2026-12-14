import ../models/gfxmodelstypes
import api

proc render(self: MobSpawnerRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "mobspawnerrenderer_render".} =
  let spawner = MobSpawnerBlockEntity(entity).getSpawner()
  let display = spawner.getDisplayEntity(region)
  if display == nil:
    return
  discard BlockEntityRenderDispatcher.getInstance()
  let player = BlockEntityRenderDispatcher.getPlayerPosition()
  var outer = worldStack().push()
  matTranslate(outer.deref()[], pos.x + 0.5'f32, pos.y, 0.5'f32 + pos.z)
  var size = 1'f32 / (display.height + display.width)
  if size >= 1'f32:
    size = 1'f32
  var inner = worldStack().push()
  let lifted = inner.deref()
  for i in 0 .. 3:
    lifted.m[12 + i] = lifted.m[4 + i] * 0.4'f32 + lifted.m[12 + i]
  let oldSpin = spawner.getOSpin()
  let spin = spawner.getSpin()
  let oldSpinAgain = spawner.getOSpin()
  glmRotate(inner.deref()[], ((spin - oldSpinAgain) * a4 + oldSpin) * 10'f32, 0, 1, 0)
  glmRotate(inner.deref()[], -30'f32, 1, 0, 0)
  let lowered = inner.deref()
  for i in 0 .. 3:
    lowered.m[12 + i] = lowered.m[12 + i] - lowered.m[4 + i] * 0.4'f32
  matScale(inner.deref()[], size)
  display.moveTo(Vec3(x: player.x + pos.x, y: player.y + pos.y, z: player.z + pos.z), Vec2(x: 0'f32, y: 0'f32))
  EntityRenderDispatcher.getInstance().render(display, vec3Zero(), 0'f32, a4)
  destruct(inner)
  destruct(outer)

proc destruct(self: MobSpawnerRenderer) {.impl: "mobspawnerrenderer_destruct".} =
  BlockEntityRenderer_destruct(self)
