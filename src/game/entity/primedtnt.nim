import api
import entitydatautil

proc construct(self: PrimedTnt, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "primedtnt_construct".} =
  construct(Entity(self), definitions, identifier)
  self.sourceId = EntityUniqueID(id: -1)
  self.unkf4 = 2
  self.enableAutoSendPosRot(true)
  self.entityData.defineInt(0x38, 99)

proc reloadHardcoded(self: PrimedTnt, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "primedtnt_reloadHardcoded".} =
  if self.initialized:
    return
  self.unk1d8 = true
  self.setSize(0.98'f32, 0.98'f32)
  self.heightOffset = self.height * 0.5'f32
  var other: Entity = nil
  if a1.hasParameter("other"):
    other = a1.getEntityParameter("other")
  if other != nil and not self.isRemoved():
    let uid = other.getUniqueID()
    let source = other.getSourceUniqueID()
    if source.id == -1:
      self.sourceId = other.getUniqueID()
      self.ownerEntityType = other.getEntityTypeId()
    else:
      self.sourceId = source
      self.ownerEntityType = int32(other.getOwnerEntityType())
    self.entityData.setInt64(5, uid.id)
  if int32(a0) == 2:
    let r = Math.random()
    let f = (Math.PI + Math.PI) * r * Math.DEGRAD * Math.mSinScale
    self.velocity.x = Math.mSin[truncToInt(f) and 0xffff] * -0.02'f32
    self.velocity.y = 0.2'f32
    self.velocity.z = -0.02'f32 * Math.mSin[truncToInt(f + 16384.0'f32) and 0xffff]

proc inheritOwners(self: PrimedTnt, owner: Entity) {.impl: "primedtnt_inheritOwners".} =
  if owner == nil:
    self.sourceId = EntityUniqueID(id: -1)
    self.ownerEntityType = 1
  else:
    let source = owner.getSourceUniqueID()
    if source.id == -1:
      self.sourceId = owner.getUniqueID()
      self.ownerEntityType = owner.getEntityTypeId()
    else:
      self.sourceId = source
      self.ownerEntityType = int32(owner.getOwnerEntityType())

proc reloadHardcodedClient(self: PrimedTnt, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "primedtnt_reloadHardcodedClient".} =
  self.setSize(0.98'f32, 0.98'f32)
  self.heightOffset = self.height * 0.5'f32

proc isPickable(self: PrimedTnt): bool {.impl: "primedtnt_isPickable".} =
  not self.isRemoved()

proc isPushableByPiston(self: PrimedTnt): bool {.impl: "primedtnt_isPushableByPiston".} =
  true

proc normalTick(self: PrimedTnt) {.impl: "primedtnt_normalTick".} =
  if not self.level.isClientSide():
    template rules: untyped = self.level.getGameRules()
    if not self.level.isClientSide():
      if rules.hasRule("allowdestructiveobjects"):
        if not rules.getBool("allowdestructiveobjects") and self.explodeComponent != nil:
          if self.explodeComponent[].isPrimed():
            self.remove()
    Entity_normalTick(self)
    self.posOld = self.pos
    self.velocity.y = self.velocity.y + -0.04'f32
    self.move(self.velocity)
    let vx = self.velocity.x
    self.velocity.x = vx * 0.98'f32
    let vy = self.velocity.y
    self.velocity.y = vy * 0.98'f32
    let vz = self.velocity.z
    self.velocity.z = 0.98'f32 * vz
    if (self.unkd9 and not (self.velocity.y > 0.0'f32)) or self.onGround:

      self.velocity.x = vx * 0.686'f32
      self.velocity.z = vz * 0.686'f32
      self.velocity.y = vy * -0.49'f32
    if self.explodeComponent != nil:
      if self.explodeComponent[].isPrimed():
        discard self.updateWaterState()
        discard self.getLevel().addParticle(ParticleType(4), Vec3(x: self.pos.x, y: self.pos.y + 0.5'f32, z: self.pos.z), Vec3(), 0)

proc getShadowHeightOffs(self: PrimedTnt): float32 {.impl: "primedtnt_getShadowHeightOffs".} =
  0

proc getSourceUniqueID(self: PrimedTnt): EntityUniqueID {.impl: "primedtnt_getSourceUniqueID".} =
  self.sourceId

proc getOwnerEntityType(self: PrimedTnt): EntityType {.impl: "primedtnt_getOwnerEntityType".} =
  EntityType(self.ownerEntityType)

proc hurtImpl(self: PrimedTnt, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "primedtnt_hurtImpl".} =
  if int32(source.getCause()) == 0xd:
    self.markHurt()
    self.remove()
  Entity_hurtImpl(self, source, damage, knock, ignite)

proc addAdditionalSaveData(self: PrimedTnt, a0: CompoundTag) {.impl: "primedtnt_addAdditionalSaveData".} =
  discard

proc readAdditionalSaveData(self: PrimedTnt, a0: CompoundTag) {.impl: "primedtnt_readAdditionalSaveData".} =
  discard

proc getEntityTypeId(self: PrimedTnt): int32 {.impl: "primedtnt_getEntityTypeId".} =
  0x41

proc destruct(self: PrimedTnt) {.impl: "primedtnt_destruct".} =
  Entity_destruct(self)

proc getShadowRadius(self: PrimedTnt): float32 {.impl: "primedtnt_getShadowRadius".} =
  0
