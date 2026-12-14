import api
import game/components/componentstypes

proc construct(self: var ExplodeComponent, entity: Entity) {.impl: "explodecomponent_construct".} =
  self.entity = entity
  self.fuse = -1
  self.power = 3.0
  self.maxResistance = 3.4028235e38
  self.primed = false
  self.causesFire = false
  self.breaksBlocks = true
  self.fireAffectedByGriefing = false
  self.destroyAffectedByGriefing = false
  entity.entityData.defineIntData(0x38'u16, 99)

proc initFromDefinition(self: var ExplodeComponent) {.impl: "explodecomponent_initFromDefinition".} =
  let d = self.entity.description.explode
  let ticks = d.fuseLength.getValue(self.entity.random) * 20'f32
  self.fuse = ftoi(ticks)
  self.maxFuse = ftoi(ticks)
  self.power = d.power
  self.maxResistance = d.maxResistance
  self.primed = d.fuseLit
  self.causesFire = d.causesFire
  self.breaksBlocks = d.breaksBlocks
  self.fireAffectedByGriefing = d.fireAffectedByGriefing
  self.destroyAffectedByGriefing = d.destroyAffectedByGriefing

proc readAdditionalSaveData(self: var ExplodeComponent, tag: CompoundTag) {.impl: "explodecomponent_readAdditionalSaveData".} =
  self.fuse = int32(tag.getByte("Fuse"))
  self.primed = tag.getByte("IsFuseLit") != 0
  if not self.primed:
    self.fuse = -1

proc addAdditionalSaveData(self: var ExplodeComponent, tag: CompoundTag) {.impl: "explodecomponent_addAdditionalSaveData".} =
  if 0 < self.fuse:
    tag.putByte("Fuse", uint8(self.fuse and 0xff))
    tag.putByte("IsFuseLit", uint8(ord(self.primed)))

proc tick(self: var ExplodeComponent) {.impl: "explodecomponent_tick".} =
  if not self.primed:
    self.entity.setStatusFlag(EntityFlags(10), false)
  else:
    self.entity.setStatusFlag(EntityFlags(10), true)
    if self.fuse < 1:
      if self.entity.isAlive():
        self.explode(self.entity.getRegion(), self.entity.getPos(), 1.0'f32)
    else:
      self.fuse = self.fuse - 1
  self.entity.entityData.setIntData(0x38'u16, self.fuse)

proc explode(self: var ExplodeComponent, region: BlockSource, pos: Vec3, power: float32) {.impl: "explodecomponent_explode".} =
  let level = region.getLevel2()
  if not level.isClientSide():
    var fire = false
    if self.causesFire:
      fire = true
      if self.fireAffectedByGriefing:
        fire = level.getGameRules().getBool(GameRules.MOB_GRIEFING)
    var breaks = false
    if self.breaksBlocks:
      breaks = true
      if self.destroyAffectedByGriefing:
        breaks = level.getGameRules().getBool(GameRules.MOB_GRIEFING)
    level.explode(region, self.entity, pos, power * self.power, fire, breaks, self.maxResistance)
    self.entity.remove()

proc triggerFuse(self: var ExplodeComponent) {.impl: "explodecomponent_triggerFuse".} =
  if self.fuse < 1:
    self.explode(self.entity.getRegion(), self.entity.getPos(), 1.0'f32)
  elif not self.primed:
    self.primed = true

proc isPrimed(self: var ExplodeComponent): bool {.impl: "explodecomponent_isPrimed".} = self.primed

proc getFuse(self: var ExplodeComponent): int32 {.impl: "explodecomponent_getFuse".} = self.fuse

proc getMaxFuse(self: var ExplodeComponent): int32 {.impl: "explodecomponent_getMaxFuse".} = self.maxFuse

proc setFuseLength(self: var ExplodeComponent, fuse: int32) {.impl: "explodecomponent_setFuseLength".} = self.fuse = fuse
