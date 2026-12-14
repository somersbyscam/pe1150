import api
import entitydatautil

proc construct(self: Fireball, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "fireball_construct".} =
  construct(Entity(self), definitions, identifier)
  self.unkce8 = 0
  self.unkce4 = 0
  self.unkcec = [-1'i32, -1'i32, -1'i32]
  self.unkcf8 = 0
  self.unkcfc = false
  construct(self.interpolator)
  self.defineEntityData()
  self.setSize(1.0'f32, 1.0'f32)
  self.setPower(Vec3())
  self.enableAutoSendPosRot(true)

proc defineEntityData(self: Fireball) {.impl: "fireball_defineEntityData".} =
  self.entityData.defineFloat(0x1e, 0)
  self.entityData.defineFloat(0x1f, 0)
  self.entityData.defineFloat(0x20, 0)

proc setPower(self: Fireball, power: Vec3) {.impl: "fireball_setPower".} =
  self.entityData.setFloat(0x1e, power.x)
  self.entityData.setFloat(0x1f, power.y)
  self.entityData.setFloat(0x20, power.z)

proc addAdditionalSaveData(self: Fireball, a0: CompoundTag) {.impl: "fireball_addAdditionalSaveData".} =
  a0.putShort("xTile", lo16(self.unkcec[0]))
  a0.putShort("yTile", lo16(self.unkcec[1]))
  a0.putShort("zTile", lo16(self.unkcec[2]))
  a0.putByte("inTile", uint8(self.unkcf8 and 0xff))
  a0.putByte("inGround", uint8(self.unkcfc))
  a0.put("direction", floatList(self.velocity.x, self.velocity.y, self.velocity.z))
  let px = self.entityData.getFloat(0x1e)
  let py = self.entityData.getFloat(0x1f)
  let pz = self.entityData.getFloat(0x20)
  a0.put("power", floatList(px, py, pz))

proc getPower(self: Fireball): Vec3 {.impl: "fireball_getPower".} =
  Vec3(x: self.entityData.getFloat(0x1e), y: self.entityData.getFloat(0x1f), z: self.entityData.getFloat(0x20))

proc readAdditionalSaveData(self: Fireball, a0: CompoundTag) {.impl: "fireball_readAdditionalSaveData".} =
  self.unkcec[0] = int32(a0.getShort("xTile"))
  self.unkcec[1] = int32(a0.getShort("yTile"))
  self.unkcec[2] = int32(a0.getShort("zTile"))
  self.unkcf8 = int32(a0.getByte("inTile"))
  self.unkcfc = a0.getByte("inGround") == 1
  if not a0.contains("direction", TagType(9)):
    self.remove()
  else:
    let dir = a0.getList("direction")
    self.velocity.x = dir.getFloat(0)
    self.velocity.y = dir.getFloat(1)
    self.velocity.z = dir.getFloat(2)
  if a0.contains("power", TagType(9)):
    let power = a0.getList("power")
    let x = power.getFloat(0)
    let y = power.getFloat(1)
    let z = power.getFloat(2)
    self.setPower(Vec3(x: x, y: y, z: z))

proc onHit(self: Fireball, hit: HitResult) {.impl: "fireball_onHit".} =
  discard

proc normalTick(self: Fireball) {.impl: "fireball_normalTick".} =
  Entity_normalTick(self)
  if self.shouldBurn():
    self.setOnFire(1)
  self.interpolator.tick(self)
  discard self.getLevel().addParticle(ParticleType(self.getTrailParticle()), Vec3(x: self.pos.x, y: self.pos.y + 0.5'f32, z: self.pos.z), Vec3(), 0)

proc lerpTo(self: Fireball, a0: Vec3, a1: Vec2, a2: int32) {.impl: "fireball_lerpTo".} =
  self.interpolator.lerpTo(a0, a1, a2)

proc getTrailParticle(self: Fireball): int32 {.impl: "fireball_getTrailParticle".} =
  4

proc shouldBurn(self: Fireball): bool {.impl: "fireball_shouldBurn".} =
  true

proc isPickable(self: Fireball): bool {.impl: "fireball_isPickable".} =
  true

proc getPickRadius(self: Fireball): float32 {.impl: "fireball_getPickRadius".} =
  1

proc getShadowHeightOffs(self: Fireball): float32 {.impl: "fireball_getShadowHeightOffs".} =
  0

proc getBrightness(self: Fireball, alpha: float32): float32 {.impl: "fireball_getBrightness".} =
  1.0'f32

proc getInertia(self: Fireball): float32 {.impl: "fireball_getInertia".} =
  0.95

proc getSourceUniqueID(self: Fireball): EntityUniqueID {.impl: "fireball_getSourceUniqueID".} =
  EntityUniqueID(id: self.entityData.getInt64(5))

proc destruct(self: Fireball) {.impl: "fireball_destruct".} =
  Entity_destruct(self)
