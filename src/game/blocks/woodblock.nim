import api

template stateGet(st: BlockState, data: untyped): uint32 =
  (uint32(uint8(data)) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))

proc construct(self: WoodBlock, name: string, id: int32) {.impl: "woodblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(2)))

proc getSpawnResourcesAuxValue(self: WoodBlock, aux: uint8): uint8 {.impl: "woodblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc getWoodMaterialColor(T: typedesc[WoodBlock], a0: WoodBlockType): Color {.impl: "woodblock_getWoodMaterialColor".} =
  let colors = [
    Color(r: 0.56078434'f32, g: 0.4666667'f32, b: 0.28235295'f32, a: 0'f32),
    Color(r: 0.5058824'f32, g: 0.3372549'f32, b: 0.19215688'f32, a: 0'f32),
    Color(r: 0.9686275'f32, g: 0.91372555'f32, b: 0.6392157'f32, a: 0'f32),
    Color(r: 0.5921569'f32, g: 0.427451'f32, b: 0.3019608'f32, a: 0'f32),
    Color(r: 0.8470589'f32, g: 0.49803925'f32, b: 0.20000002'f32, a: 0'f32),
    Color(r: 0.40000004'f32, g: 0.29803923'f32, b: 0.20000002'f32, a: 0'f32)]
  colors[int(a0)]

proc isValidWoodMaterial(T: typedesc[WoodBlock], a0: int32): bool {.impl: "woodblock_isValidWoodMaterial".} =
  cast[uint32](a0) < 6

proc buildDescriptionName(self: WoodBlock, aux: uint8): string {.impl: "woodblock_buildDescriptionName".} =
  let v = stateGet(self.getBlockState(BlockStateBlockStates(0x18)), aux)
  var s = self.descriptionId
  s.add "."
  s.add WoodBlock.WOOD_NAMES[if v < 6: int(v) else: 0]
  s.add ".name"
  I18n.get(s)

proc destruct(self: WoodBlock) {.impl: "woodblock_destruct".} =
  Block_destruct(self)
