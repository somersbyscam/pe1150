import api

proc construct(self: ShooterComponent, entity: Entity) {.impl: "shootercomponent_construct".} =
  self.entity = entity
  self.def = ""

proc initFromDefinition(self: ShooterComponent) {.impl: "shootercomponent_initFromDefinition".} =
  let d = self.entity.description.shooter
  self.def = d.def
  self.auxValue = d.auxVal

proc addAdditionalSaveData(self: ShooterComponent, tag: CompoundTag) {.impl: "shootercomponent_addAdditionalSaveData".} = discard

proc readAdditionalSaveData(self: ShooterComponent, tag: CompoundTag) {.impl: "shootercomponent_readAdditionalSaveData".} = discard

proc onShoot(self: ShooterComponent) {.impl: "shootercomponent_onShoot".} =
  let factory = self.entity.getLevel().getProjectileFactory()
  discard factory[].shootProjectileFromDefinition(self.def, Mob(self.entity), Vec3(x: 0'f32, y: 0'f32, z: 0'f32))
  let pos = self.entity.getAttachPos(EntityLocation(2))
  self.entity.playSynchronizedSound(LevelSoundEvent(0x33), pos, -1, false)

proc getAuxValue(self: ShooterComponent): int32 {.impl: "shootercomponent_getAuxValue".} = self.auxValue
