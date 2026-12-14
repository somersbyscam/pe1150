import ../models/gfxmodelstypes
import api

proc render(self: MiningFatigueParticle, cameraPos: Vec3, partialTicks: float32, a2: float32) {.impl: "miningfatigueparticle_render".} =
  if MiningFatigueParticle.mDummyGuardian == nil:
    var identifier: EntityDefinitionIdentifier
    construct(identifier, cast[EntityType](0xb32'i32))
    let created = EntityFactory.createSpawnedEntity(identifier, nil, Vec3.ZERO, Vec2.ZERO)
    MiningFatigueParticle.mDummyGuardian = Guardian(created)
    MiningFatigueParticle.mDummyGuardian.unke0 = true
    MiningFatigueParticle.mDummyGuardian.setElderGhost()
  let dispatcher = EntityRenderDispatcher.getInstance()
  var mref = MatrixStack.World.push()
  let ticks = self.unk4
  let yaw = 180'f32 - dispatcher.getClientInstance().getCameraEntity().getRotation().y
  glmRotate(mref.deref()[], yaw, 0, 1, 0)
  let pitch = -dispatcher.getClientInstance().getCameraEntity().getRotation().x
  glmRotate(mref.deref()[], pitch, 1, 0, 0)
  let time = float32(ticks) + partialTicks
  var swing = 0.04'f32 * time + -1'f32
  swing = swing * swing * swing
  glmRotate(mref.deref()[], 90'f32 * swing, 1, 0, 0)
  let moved = mref.deref()
  for i in 0 .. 3:
    moved.m[12 + i] = moved.m[4 + i] * 0.5'f32 + moved.m[12 + i] + moved.m[8 + i] * -3'f32
  let fade = 1'f32 - abs(swing)
  let wave = mthTable(ftoi(time * Math.mSinScale))
  glmRotate(mref.deref()[], (wave + wave) * (fade * fade), 0, 0, 1)
  let guardian = MiningFatigueParticle.mDummyGuardian
  guardian.tickCount = self.unk4
  dispatcher.render(guardian, Vec3(x: 0'f32, y: 1.8'f32, z: 0'f32), 0'f32, partialTicks)
  destruct(mref)

proc normalTick(self: MiningFatigueParticle) {.impl: "miningfatigueparticle_normalTick".} =
  let n = self.unk4
  self.unk4 = n + 1
  if n > 0x30:
    self.removed = true

proc isRemoved(self: MiningFatigueParticle): bool {.impl: "miningfatigueparticle_isRemoved".} =
  self.removed

proc destruct(self: MiningFatigueParticle) {.impl: "miningfatigueparticle_destruct".} =
  discard
