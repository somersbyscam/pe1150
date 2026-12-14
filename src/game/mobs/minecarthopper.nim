import api

proc construct(self: MinecartHopper, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "minecarthopper_construct".} =
  construct(Minecart(self), definitions, identifier)
  self.unkd1c = default(BlockPos)

proc destroy(self: MinecartHopper, source: EntityDamageSource, dropMinecartComponents: bool) {.impl: "minecarthopper_destroy".} =
  if dropMinecartComponents:
    discard self.spawnAtLocation(initItemInstance(Item.mHopper, 1), 0.0'f32)
  Minecart_destroy(self, source, dropMinecartComponents)

proc applyNaturalSlowdown(self: MinecartHopper) {.impl: "minecarthopper_applyNaturalSlowdown".} =
  if self.containerComponent == nil:
    Minecart_applyNaturalSlowdown(self)
  else:
    let signal = self.containerComponent.container.getRedstoneSignalFromContainer()
    let factor = float32(15'i32 -% signal) * 0.0010000000474974513'f32 + 0.9800000190734863'f32
    self.velocity.x = self.velocity.x * factor
    self.velocity.y = 0
    self.velocity.z = factor * self.velocity.z

proc getType(self: MinecartHopper): int32 {.impl: "minecarthopper_getType".} =
  5

proc getDefaultDisplayBlock(self: MinecartHopper): Block {.impl: "minecarthopper_getDefaultDisplayBlock".} =
  Block.mHopper

proc getDefaultDisplayOffset(self: MinecartHopper): int32 {.impl: "minecarthopper_getDefaultDisplayOffset".} =
  1

proc getEntityTypeId(self: MinecartHopper): int32 {.impl: "minecarthopper_getEntityTypeId".} =
  0x80060

proc destruct(self: MinecartHopper) {.impl: "minecarthopper_destruct".} =
  Minecart_destruct(self)
