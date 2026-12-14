import api

proc construct(self: HumanoidMonster, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "humanoidmonster_construct".} =
  construct(Monster(self), definitions, identifier)
  self.categories = self.categories or 0xc

proc doHurtTarget(self: HumanoidMonster, a0: Entity): bool {.impl: "humanoidmonster_doHurtTarget".} =
  Mob_doHurtTarget(self, a0)

proc addAdditionalSaveData(self: HumanoidMonster, a0: CompoundTag) {.impl: "humanoidmonster_addAdditionalSaveData".} =
  Monster_addAdditionalSaveData(self, a0)
  if not self.hand[0].isNull():
    a0.putCompound("ItemInHand", self.hand[0].save())

proc readAdditionalSaveData(self: HumanoidMonster, a0: CompoundTag) {.impl: "humanoidmonster_readAdditionalSaveData".} =
  Monster_readAdditionalSaveData(self, a0)
  let tag = a0.getCompound("ItemInHand")
  if tag != nil:
    if not tag.isEmpty():
      self.hand[0].load(tag)

proc getExperienceReward(self: HumanoidMonster): int32 {.impl: "humanoidmonster_getExperienceReward".} =
  if 0 < self.unkd04:
    var reward: int32 = if self.isBaby(): 0xc else: 5
    var count = self.getEquipmentCount()
    while 0 < count:
      reward = reward + 1 + int32(self.getLevelConst().getRandom().genrand_int32() and 1'u32)
      dec count
    return reward
  0

proc setEquippedSlot(self: HumanoidMonster, a0: ArmorSlot, a1: int32, a2: int32) {.impl: "humanoidmonster_setEquippedSlot".} =
  self.setEquippedSlot(a0, initItemInstance(a1, 1, a2))

proc setEquippedSlot(self: HumanoidMonster, a0: ArmorSlot, a1: ItemInstance) {.impl: "humanoidmonster_setEquippedSlotV2".} =
  discard self.armor[int32(a0)].assign(a1)

proc destruct(self: HumanoidMonster) {.impl: "humanoidmonster_destruct".} =
  Mob_destruct(self)
