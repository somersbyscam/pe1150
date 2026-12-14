import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: StoneSlabBlock, name: string, id: int32, a2: bool) {.impl: "stoneslabblock_construct".} =
  construct(SlabBlock(self), name, id, a2, Material.getMaterial(MaterialType(3)))
  self.unk27c = 1

proc getVariant(self: StoneSlabBlock, a0: int32): int32 {.impl: "stoneslabblock_getVariant".} =
  int32(stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a0 and 0xff))

proc buildDescriptionName(self: StoneSlabBlock, aux: uint8): string {.impl: "stoneslabblock_buildDescriptionName".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  var s = self.descriptionId
  s.add "."
  let v = stateGet(st, aux)
  let idx = if v < 9: int(v) else: 0
  if idx < 8:
    s.add StoneSlabBlock.SLAB_NAMES[idx]
  s.add ".name"
  I18n.get(s)

proc isValidAuxValue(self: StoneSlabBlock, a0: int32): bool {.impl: "stoneslabblock_isValidAuxValue".} =
  cast[uint32](a0) < 8

proc getResource(self: StoneSlabBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "stoneslabblock_getResource".} =
  let blk = if stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a1 and 0xff) == 2: Block.mWoodenSlab else: Block.mStoneSlab
  int32(blk.blockId.value)

proc getSpawnResourcesAuxValue(self: StoneSlabBlock, aux: uint8): uint8 {.impl: "stoneslabblock_getSpawnResourcesAuxValue".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  uint8(if v == 2: 0'u32 else: v)

proc asItemInstance(self: StoneSlabBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "stoneslabblock_asItemInstance".} =
  let st = self.getBlockState(BlockStateBlockStates(0x18))
  initItemInstance(Block.mStoneSlab, 1, int32((stateGet(st, aux and 0xff) shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff))

proc destruct(self: StoneSlabBlock) {.impl: "stoneslabblock_destruct".} =
  Block_destruct(self)
