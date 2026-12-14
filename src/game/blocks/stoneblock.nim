import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: StoneBlock, name: string, id: int32) {.impl: "stoneblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))

proc getResource(self: StoneBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "stoneblock_getResource".} =
  let host = if stateGet(self.getBlockState(BlockStateBlockStates(0x18)), a1 and 0xff) == 0: Block.mCobblestone else: Block.mStone
  int32(host.blockId.value)

proc getSpawnResourcesAuxValue(self: StoneBlock, aux: uint8): uint8 {.impl: "stoneblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc buildDescriptionName(self: StoneBlock, aux: uint8): string {.impl: "stoneblock_buildDescriptionName".} =
  let names = ["stone", "granite", "graniteSmooth", "diorite", "dioriteSmooth", "andesite", "andesiteSmooth"]
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  var s = self.descriptionId
  s.add "."
  s.add names[if v < 7: int(v) else: 0]
  s.add ".name"
  I18n.get(s)

proc destruct(self: StoneBlock) {.impl: "stoneblock_destruct".} =
  Block_destruct(self)
