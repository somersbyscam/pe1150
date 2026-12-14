import api

proc construct(self: PrismarineBlock, name: string, id: int32) {.impl: "prismarineblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))
  self.mapColor = Color(r: 0.0, g: 1.0, b: 1.0, a: 1.0)

proc getResource(self: PrismarineBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "prismarineblock_getResource".} =
  int32(Block.mPrismarine.blockId.value)

proc getSpawnResourcesAuxValue(self: PrismarineBlock, aux: uint8): uint8 {.impl: "prismarineblock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc buildDescriptionName(self: PrismarineBlock, aux: uint8): string {.impl: "prismarineblock_buildDescriptionName".} =
  const names = ["rough", "dark", "bricks"]
  var s = self.descriptionId
  s.add "."
  s.add names[if aux < 3: int(aux) else: 0]
  s.add ".name"
  I18n.get(s)

proc getMapColor(self: PrismarineBlock, region: BlockSource, pos: BlockPos): Color {.impl: "prismarineblock_getMapColor".} =
  if region.getBlockAndData(pos).data == 0:
    Color(r: 0.2980392277240753'f32, g: 0.49803924560546875'f32, b: 0.6000000238418579'f32, a: 0)
  else:
    Color(r: 0.3607843220233917'f32, g: 0.8588235974311829'f32, b: 0.8352941870689392'f32, a: 0)

proc destruct(self: PrismarineBlock) {.impl: "prismarineblock_destruct".} =
  Block_destruct(self)
