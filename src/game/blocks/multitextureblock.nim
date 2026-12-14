import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: MultiTextureBlock, name: string, id: int32, a2: Material) {.impl: "multitextureblock_construct".} =
  construct(Block(self), name, id, a2)

proc buildDescriptionName(self: MultiTextureBlock, aux: uint8): string {.impl: "multitextureblock_buildDescriptionName".} =
  var s = self.descriptionId
  case stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  of 0: s.add ".default"
  of 1: s.add ".mossy"
  of 2: s.add ".cracked"
  of 3: s.add ".chiseled"
  of 4: s.add ".smooth"
  else: discard
  s.add ".name"
  I18n.get(s)

proc getSpawnResourcesAuxValue(self: MultiTextureBlock, aux: uint8): uint8 {.impl: "multitextureblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc destruct(self: MultiTextureBlock) {.impl: "multitextureblock_destruct".} =
  Block_destruct(self)
