import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: StoneSlabBlock2, name: string, id: int32, a2: bool) {.impl: "stoneslabblock2_construct".} =
  construct(SlabBlock(self), name, id, a2, Material.getMaterial(MaterialType(3)))
  self.unk27c = 1

proc getVariant(self: StoneSlabBlock2, a0: int32): int32 {.impl: "stoneslabblock2_getVariant".} =
  int32(stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff) != 0)

proc buildDescriptionName(self: StoneSlabBlock2, aux: uint8): string {.impl: "stoneslabblock2_buildDescriptionName".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  var s = self.descriptionId
  s.add "."
  let v = stateGet(st, aux)
  let idx = if v < 3: int(v) else: 0

  if idx < 2:
    s.add StoneSlabBlock2.SLAB_NAMES[idx]
  s.add ".name"
  I18n.get(s)

proc getResource(self: StoneSlabBlock2, a0: var Random, a1: int32, a2: int32): int32 {.impl: "stoneslabblock2_getResource".} =
  int32(Block.mStoneSlab2.blockId.value)

proc getSpawnResourcesAuxValue(self: StoneSlabBlock2, aux: uint8): uint8 {.impl: "stoneslabblock2_getSpawnResourcesAuxValue".} =
  uint8(stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux))

proc asItemInstance(self: StoneSlabBlock2, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "stoneslabblock2_asItemInstance".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  initItemInstance(Block.mStoneSlab2, 1, int32((stateGet(st, aux and 0xff) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff))

proc destruct(self: StoneSlabBlock2) {.impl: "stoneslabblock2_destruct".} =
  Block_destruct(self)
