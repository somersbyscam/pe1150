import api

proc construct(self: Llama, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "llama_construct".} =
  construct(Animal(self), definitions, identifier)
  self.unkf4 = 0x38

proc getEntityTypeId(self: Llama): int32 {.impl: "llama_getEntityTypeId".} =
  0x131d

proc playStepSound(self: Llama, pos: BlockPos, blockId: int32) {.impl: "llama_playStepSound".} =
  self.playSound(LevelSoundEvent(2), self.getAttachPos(EntityLocation(0)), -1)

proc useNewAi(self: Llama): bool {.impl: "llama_useNewAi".} =
  true

proc feed(self: Llama, amount: int32) {.impl: "llama_feed".} =
  let packet = EntityEventPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), eventId: 0x39'u8, data: amount)
  self.getLevel().getPacketSender().send(packet)

proc getArmorValue(self: Llama): int32 {.impl: "llama_getArmorValue".} =
  0

proc causeFallDamage(self: Llama, distance: float32) {.impl: "llama_causeFallDamage".} =
  let amount = distance * 0.5'f32 + -3.0'f32
  if 0.0'f32 < amount:
    var damage = ftoi(amount)
    damage = damage +% int32(zfNe(float32(damage), amount))
    if damage > 0:
      if self.getLevel().isClientSide():
        let packet = EntityFallPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), fallDistance: distance,
          inVoid: false)
        self.getLevel().getPacketSender().send(packet)
      if 6.0'f32 <= distance:
        discard self.hurt(newEntityDamageSource(EntityDamageCause(5)), damage, true, false)
        if self.riders.len != 0 and self.riders[0] != nil:
          discard self.riders[0].hurt(newEntityDamageSource(EntityDamageCause(5)), damage, true, false)
      let p = self.getPos()
      let below = initBlockPos(p.x, (p.y + -0.20000000298023224'f32) - self.yRotA, p.z)
      let blk = self.getRegion().getBlock(below)
      if not blk.getMaterial().isType(MaterialType(0)):
        self.playSynchronizedSound(LevelSoundEvent(8), self.getAttachPos(EntityLocation(0)),
          int32(blk.blockId.value), false)

proc onFailedTame(self: Llama) {.impl: "llama_onFailedTame".} =
  self.playSynchronizedSound(LevelSoundEvent(0x12), self.getAttachPos(EntityLocation(3)), -1, false)

proc getHeadHeight(self: Llama): float32 {.impl: "llama_getHeadHeight".} =
  self.height * 1.100000023841858'f32

proc destruct(self: Llama) {.impl: "llama_destruct".} =
  Mob_destruct(self)
