import api

proc construct(self: LlamaSpit, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "llamaspit_construct".} =
  construct(Entity(self), definitions, identifier)
  self.unkce8 = 0
  self.unkce4 = 0
  construct(self.interpolator)
  self.setSize(1.0'f32, 1.0'f32)
  self.enableAutoSendPosRot(true)
  self.unkf4 = 0x2c

proc normalTick(self: LlamaSpit) {.impl: "llamaspit_normalTick".} =
  Entity_normalTick(self)
  self.interpolator.tick(self)
  let pos = Vec3(x: self.pos.x, y: self.pos.y + 0.5'f32, z: self.pos.z)
  discard self.getLevel().addParticle(ParticleType(0x2a), pos, Vec3(), 1)

proc lerpTo(self: LlamaSpit, pos: Vec3, rot: Vec2, steps: int32) {.impl: "llamaspit_lerpTo".} =
  self.interpolator.lerpTo(pos, rot, steps)

proc isPickable(self: LlamaSpit): bool {.impl: "llamaspit_isPickable".} =
  true

proc getPickRadius(self: LlamaSpit): float32 {.impl: "llamaspit_getPickRadius".} =
  1

proc getShadowHeightOffs(self: LlamaSpit): float32 {.impl: "llamaspit_getShadowHeightOffs".} =
  0

proc getBrightness(self: LlamaSpit, alpha: float32): float32 {.impl: "llamaspit_getBrightness".} =
  1.0'f32

proc getEntityTypeId(self: LlamaSpit): int32 {.impl: "llamaspit_getEntityTypeId".} =
  0x400066

proc getSourceUniqueID(self: LlamaSpit): EntityUniqueID {.impl: "llamaspit_getSourceUniqueID".} =
  EntityUniqueID(id: self.entityData.getInt64(5))

proc destruct(self: LlamaSpit) {.impl: "llamaspit_destruct".} =
  Entity_destruct(self)
