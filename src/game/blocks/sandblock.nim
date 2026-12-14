import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: SandBlock, name: string, id: int32) {.impl: "sandblock_construct".} =
  construct(HeavyBlock(self), name, id, Material.getMaterial(MaterialType(0xe)))
  self.unk24 = 0.55'f32

proc getVariant(self: SandBlock, a0: int32): int32 {.impl: "sandblock_getVariant".} =
  typeof(result)(ord(a0 != 0))

proc getSpawnResourcesAuxValue(self: SandBlock, aux: uint8): uint8 {.impl: "sandblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc buildDescriptionName(self: SandBlock, aux: uint8): string {.impl: "sandblock_buildDescriptionName".} =
  var s = self.descriptionId
  if stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux) == 0:
    s.add ".default.name"
  else:
    s.add ".red.name"
  I18n.get(s)

proc getDustColor(self: SandBlock, aux: uint8): Color {.impl: "sandblock_getDustColor".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  if v == 1:
    Color(r: 0.6627451'f32, g: 0.34509805'f32, b: 0.12941177'f32, a: 1'f32)
  elif v == 0:
    Color(r: 0.8588236'f32, g: 0.82745105'f32, b: 0.627451'f32, a: 1'f32)
  else:
    Color.NIL

proc getMapColor(self: SandBlock, region: BlockSource, pos: BlockPos): Color {.impl: "sandblock_getMapColor".} =
  if stateGet(self.getBlockState(BlockStateBlockStates(0x18)), region.getData(pos)) == 1:
    Color(r: 0.8470589'f32, g: 0.49803925'f32, b: 0.20000002'f32, a: 0'f32)
  else:
    Color(r: 0.9686275'f32, g: 0.91372555'f32, b: 0.6392157'f32, a: 0'f32)

proc destruct(self: SandBlock) {.impl: "sandblock_destruct".} =
  Block_destruct(self)
