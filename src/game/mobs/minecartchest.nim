import api

proc construct(self: MinecartChest, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "minecartchest_construct".} =
  construct(Minecart(self), definitions, identifier)

proc destroy(self: MinecartChest, source: EntityDamageSource, dropMinecartComponents: bool) {.impl: "minecartchest_destroy".} =
  if dropMinecartComponents:
    discard self.spawnAtLocation(initItemInstance(Block.mChest, 1), 0.0'f32)
  Minecart_destroy(self, source, dropMinecartComponents)

proc applyNaturalSlowdown(self: MinecartChest) {.impl: "minecartchest_applyNaturalSlowdown".} =
  if self.containerComponent == nil:
    Minecart_applyNaturalSlowdown(self)
  else:
    let signal = self.containerComponent.container.getRedstoneSignalFromContainer()
    let factor = float32(15'i32 -% signal) * 0.0010000000474974513'f32 + 0.9800000190734863'f32
    self.velocity.x = self.velocity.x * factor
    self.velocity.y = 0
    self.velocity.z = factor * self.velocity.z

proc getType(self: MinecartChest): int32 {.impl: "minecartchest_getType".} =
  1

proc getDefaultDisplayBlock(self: MinecartChest): Block {.impl: "minecartchest_getDefaultDisplayBlock".} =
  Block.mChest

proc getEntityTypeId(self: MinecartChest): int32 {.impl: "minecartchest_getEntityTypeId".} =
  0x80062

proc destruct(self: MinecartChest) {.impl: "minecartchest_destruct".} =
  Minecart_destruct(self)
