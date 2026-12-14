import api
import game/entity/entityutil

proc construct(self: MinecartCommandBlock, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "minecartcommandblock_construct".} =
  construct(Minecart(self), definitions, identifier)

proc canShowNameTag(self: MinecartCommandBlock): bool {.impl: "minecartcommandblock_canShowNameTag".} =
  true

proc readAdditionalSaveData(self: MinecartCommandBlock, tag: CompoundTag) {.impl: "minecartcommandblock_readAdditionalSaveData".} =
  Minecart_readAdditionalSaveData(self, tag)
  Minecart(self).setDisplayData(1)

proc addAdditionalSaveData(self: MinecartCommandBlock, tag: CompoundTag) {.impl: "minecartcommandblock_addAdditionalSaveData".} =
  Minecart_addAdditionalSaveData(self, tag)

proc initializeComponents(self: MinecartCommandBlock, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "minecartcommandblock_initializeComponents".} =
  if not self.initialized:
    let changed = self.definitionList.getChangedDescription()
    if changed.inventory != nil:
      changed.inventory.containerType = ctMinecartCommandBlock
      changed.inventory.inventorySize = 1
    let block0 = changed.commandBlock
    if block0 != nil:
      block0.ticksPerCommand = 4
      block0.currentTickCount = 0
      block0.ticking = false
      if not tryInitComponent(self.description.commandBlock != nil, self.commandBlockComponent, newCommandBlockComponent(self)):
        self.entityData.setByte(0x46, 0)
        self.entityData.setString(0x47, "")
        self.entityData.setString(0x48, "")
        self.entityData.setByte(0x49, 1)
  Entity_initializeComponents(self, initMethod, params)

proc applyNaturalSlowdown(self: MinecartCommandBlock) {.impl: "minecartcommandblock_applyNaturalSlowdown".} =
  if self.containerComponent == nil:
    Minecart_applyNaturalSlowdown(self)
  else:
    let signal = self.containerComponent.container.getRedstoneSignalFromContainer()
    let factor = float32(15'i32 -% signal) * 0.0010000000474974513'f32 + 0.9800000190734863'f32
    self.velocity.x = self.velocity.x * factor
    self.velocity.y = 0
    self.velocity.z = factor * self.velocity.z

proc getType(self: MinecartCommandBlock): int32 {.impl: "minecartcommandblock_getType".} =
  6

proc getDefaultDisplayBlock(self: MinecartCommandBlock): Block {.impl: "minecartcommandblock_getDefaultDisplayBlock".} =
  Block.mRepeatingCommandBlock

proc getEntityTypeId(self: MinecartCommandBlock): int32 {.impl: "minecartcommandblock_getEntityTypeId".} =
  0x80064

proc destruct(self: MinecartCommandBlock) {.impl: "minecartcommandblock_destruct".} =
  Minecart_destruct(self)
