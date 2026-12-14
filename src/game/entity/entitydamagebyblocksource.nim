import api

proc construct(self: EntityDamageByBlockSource, fullBlock: FullBlock, cause: EntityDamageCause) {.impl: "entitydamagebyblocksource_construct".} =
  self.cause = cause
  self.fullBlock = fullBlock

proc getBlock(self: EntityDamageByBlockSource): FullBlock {.impl: "entitydamagebyblocksource_getBlock".} =
  self.fullBlock

proc isBlockSource(self: EntityDamageByBlockSource): bool {.impl: "entitydamagebyblocksource_isBlockSource".} =
  true

proc getDeathMessage(self: EntityDamageByBlockSource, name: string, entity: Entity): tuple[message: string, params: seq[string]] {.impl: "entitydamagebyblocksource_getDeathMessage".} =
  if int32(self.cause) == 0x16:
    return (message: "death.attack.magma", params: @[name])
  if int32(self.cause) == 1 and self.fullBlock.id.value == Block.mCactus.blockId.value:
    return (message: "death.attack.cactus", params: @[name])
  EntityDamageSource_getDeathMessage(self, name, entity)

proc destruct(self: EntityDamageByBlockSource) {.impl: "EntityDamageByBlockSource_destruct".} =
  discard
