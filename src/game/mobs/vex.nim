import api
import game/components/componentstypes

proc construct(self: Vex, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "vex_construct".} =
  construct(Monster(self), definitions, identifier)
  self.unkf4 = 0x4c
  self.unkd5 = true
  self.unke1 = true
  self.setStatusFlag(EntityFlags(0x2a), true)

proc initializeComponents(self: Vex, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "vex_initializeComponents".} =
  var wander = initGoalDefinition()
  wander.name = "minecraft:behavior.vex_random_move"
  var wanderJson = JsonValue()
  discard wander.parse(wanderJson, 8)
  self.description[].goals.add(wander)
  var copyTarget = initGoalDefinition()
  copyTarget.name = "minecraft:behavior.vex_copy_owner_target"
  var copyJson = JsonValue()
  discard copyTarget.parse(copyJson, 2)
  self.description[].goals.add(copyTarget)
  Mob_initializeComponents(self, initMethod, params)

proc reloadHardcoded(self: Vex, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "vex_reloadHardcoded".} =
  if int32(initMethod) == 2:
    self.handDropChance[0] = 0
    self.handDropChance[1] = 0

proc normalTick(self: Vex) {.impl: "vex_normalTick".} =
  self.unkd4 = true
  Monster_normalTick(self)
  self.unkd4 = false
  self.unkd5 = true

proc getExperienceReward(self: Vex): int32 {.impl: "vex_getExperienceReward".} =
  if self.unkd04 > 0:
    let count = self.getEquipmentCount()
    let r = self.getLevelConst().getRandom().genrand_int32()
    return (int32(r and 1) +% 1) *% count +% 5
  0

proc getEntityTypeId(self: Vex): int32 {.impl: "vex_getEntityTypeId".} =
  0xb69

proc isInWall(self: Vex): bool {.impl: "vex_isInWall".} =
  false

proc push(self: Vex, other: Entity, a1: bool) {.impl: "vex_push".} =
  discard

proc addAdditionalSaveData(self: Vex, tag: CompoundTag) {.impl: "vex_addAdditionalSaveData".} =
  Monster_addAdditionalSaveData(self, tag)
  if not self.hand[0].isNull():
    tag.putCompound("ItemInHand", self.hand[0].save())

proc readAdditionalSaveData(self: Vex, tag: CompoundTag) {.impl: "vex_readAdditionalSaveData".} =
  Monster_readAdditionalSaveData(self, tag)
  let held = tag.getCompound("ItemInHand")
  if held != nil and not held.isEmpty():
    self.hand[0].load(held)

proc destruct(self: Vex) {.impl: "vex_destruct".} =
  Mob_destruct(self)
