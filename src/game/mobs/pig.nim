import api
import game/achievements/progress

proc construct(self: Pig, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "pig_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf4 = 8
  self.unke78 = 1.8'f32

proc getEntityTypeId(self: Pig): int32 {.impl: "pig_getEntityTypeId".} =
  0x130c

proc hurtImpl(self: Pig, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "pig_hurtImpl".} =
  if int32(source.getCause()) == 5 and not self.getLevel().isClientSide():
    for rider in self.riders:
      if rider.hasCategory(EntityCategory(1)):
        let player = Player(rider.get)
        player.sendEventPacket(newEventPacket(player, EventPacketData(eventType: 0, usePlayerId: 1, unk8: 0x38)))
        achievementsGrant(player, achFlyPig)
  Animal_hurtImpl(self, source, damage, knock, ignite)

proc normalTick(self: Pig) {.impl: "pig_normalTick".} =
  Mob_normalTick(self)

proc playStepSound(self: Pig, pos: BlockPos, blockId: int32) {.impl: "pig_playStepSound".} =
  self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), -1)

proc useNewAi(self: Pig): bool {.impl: "pig_useNewAi".} =
  true

proc destruct(self: Pig) {.impl: "pig_destruct".} =
  Mob_destruct(self)
