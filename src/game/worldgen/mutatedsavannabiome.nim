import api

template blk(x: untyped): Block = x

proc setCoarseDirt(self: Biome, dirt: Block) =
  self.topBlock.id = dirt.blockId
  let st = dirt.getBlockState(BlockStateBlockStates(0x18))
  self.topBlock.data = (not uint8(st.getMask()) and self.topBlock.data) or
    uint8(1'u32 shl ((uint32(st.endBit) + 1 - uint32(st.numBits)) and 0x1f))

proc construct(self: MutatedSavannaBiome, id: int32, base: Biome) {.impl: "mutatedsavannabiome_construct".} =
  construct(MutatedBiome(self), id, base)
  self.decorator.treeCount = 2.0
  self.decorator.flowerCount = 2
  self.decorator.grassCount = 5

proc buildSurfaceAt(self: MutatedSavannaBiome, random: var Random, blocks: var BlockVolume, pos: BlockPos, noise: float32, seaLevel: int16) {.impl: "mutatedsavannabiome_buildSurfaceAt".} =
  self.topBlock = FullBlock(id: blk(Block.mGrass).blockId, data: 0)
  let dirt = blk(Block.mDirt)
  self.fillerBlock.id = dirt.blockId
  if noise <= 1.75'f32:
    if -0.5'f32 < noise:
      setCoarseDirt(self, dirt)
  else:
    let stone = blk(Block.mStone)
    self.topBlock.id = stone.blockId
    self.fillerBlock.id = stone.blockId
  self.buildSurfaceAtDefault(random, blocks, pos, noise, seaLevel)

proc destruct(self: MutatedSavannaBiome) {.impl: "mutatedsavannabiome_destruct".} =
  discard
