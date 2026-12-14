import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: SandStoneBlock, name: string, id: int32) {.impl: "sandstoneblock_construct".} =
  construct(MultiTextureBlock(self), name, id, Material.getMaterial(MaterialType(3)))
  self.unk24 = 0.7'f32

proc buildDescriptionName(self: SandStoneBlock, aux: uint8): string {.impl: "sandstoneblock_buildDescriptionName".} =
  var s = self.descriptionId
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  if v == 0:
    s.add ".default"
  elif v == 1:
    s.add ".chiseled"
  elif v == 2:
    s.add ".smooth"
  s.add ".name"
  I18n.get(s)

proc destruct(self: SandStoneBlock) {.impl: "sandstoneblock_destruct".} =
  Block_destruct(self)
