import api

proc construct(self: PressurePlateBlock, name: string, id: int32, a2: Material, a3: PressurePlateBlockSensitivity) {.impl: "pressureplateblock_construct".} =
  construct(BasePressurePlateBlock(self), name, id, a2)
  self.sensitivity = a3

proc asItemInstance(self: PressurePlateBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "pressureplateblock_asItemInstance".} =
  let blk = if cast[uint32](int32(self.sensitivity) - 1) < 2: Block.mStonePressurePlate else: Block.mWoodPressurePlate
  initItemInstance(blk)

proc getDataForSignal(self: PressurePlateBlock, a0: int32): int32 {.impl: "pressureplateblock_getDataForSignal".} =
  int32(a0 > 0)

proc getSignalForData(self: PressurePlateBlock, a0: int32): int32 {.impl: "pressureplateblock_getSignalForData".} =
  if a0 == 1: Redstone.SIGNAL_MAX else: 0

proc getSignalStrength(self: PressurePlateBlock, a0: BlockSource, a1: BlockPos): int32 {.impl: "pressureplateblock_getSignalStrength".} =
  var found: seq[Unowned[Entity]]
  case int32(self.sensitivity)
  of 0:
    found = a0.getEntities(nil, self.getSensitiveAABB(a1))[]
  of 1:
    found = a0.getEntities(EntityType(0x100), self.getSensitiveAABB(a1), nil)[]
  of 2:
    found = a0.getEntities(EntityType(0x13f), self.getSensitiveAABB(a1), nil)[]
  else:
    discard
  for e in found:
    if e.getEntityTypeId() != 0x45:
      return Redstone.SIGNAL_MAX
  Redstone.SIGNAL_NONE

proc destruct(self: PressurePlateBlock) {.impl: "pressureplateblock_destruct".} =
  self.unk27c = ""
  Block_destruct(self)
