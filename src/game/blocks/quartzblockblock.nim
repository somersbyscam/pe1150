import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: QuartzBlockBlock, name: string, id: int32) {.impl: "quartzblockblock_construct".} =
  construct(RotatedPillarBlock(self), name, id, Material.getMaterial(MaterialType(3)))

proc destruct(self: QuartzBlockBlock) {.impl: "quartzblockblock_destruct".} =
  Block_destruct(self)

proc getPlacementDataValue(self: QuartzBlockBlock, a0: Entity, a1: BlockPos, a2: int8, a3: Vec3, a4: int32): int32 {.impl: "quartzblockblock_getPlacementDataValue".} =
  if stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a4 and 0xff) == 0:
    Block_getPlacementDataValue(self, a0, a1, a2, a3, a4)
  else:
    RotatedPillarBlock_getPlacementDataValue(self, a0, a1, a2, a3, a4)

proc buildDescriptionName(self: QuartzBlockBlock, aux: uint8): string {.impl: "quartzblockblock_buildDescriptionName".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  var s = self.descriptionId
  if v == 2:
    s.add ".lines"
  elif v == 1:
    s.add ".chiseled"
  else:
    s.add ".default"
  s.add ".name"
  I18n.get(s)

proc getSpawnResourcesAuxValue(self: QuartzBlockBlock, aux: uint8): uint8 {.impl: "quartzblockblock_getSpawnResourcesAuxValue".} =
  uint8(stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux))
