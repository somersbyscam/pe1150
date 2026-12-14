import api

proc construct(self: OldLeafBlock, name: string, id: int32) {.impl: "oldleafblock_construct".} =
  construct(LeafBlock(self), name, id)

proc getColor(self: OldLeafBlock, a0: BlockSource, a1: BlockPos, a2: uint8): int32 {.impl: "oldleafblock_getColor".} =
  let leafType = self.getLeafType(int32(a2)) and 0xff
  if self.isSeasonTinted(a0, a1):
    if leafType == 2:
      return self.getSeasonsColor(a0, a1, 2, 4).toARGB()
    if leafType == 1:
      return self.getSeasonsColor(a0, a1, 1, 1).toARGB()
    return LeafBlock_getColor(self, a0, a1, a2)
  var r, g, b = 0'i32
  let sx = [-4'i32, 0, 4]
  for dx in sx:
    template sample(zOff: int32): uint32 =
      let biome = a0.getBiome(BlockPos(x: a1.x + dx, y: a1.y, z: zOff))
      if leafType == 2: cast[uint32](biome.getBirchFoliageColor())
      elif leafType == 1: cast[uint32](biome.getEvergreenFoliageColor())
      else: cast[uint32](biome.getFoliageColor())
    var col = sample(a1.z - 4)
    r = r + int32((col shr 16) and 0xff)
    g = g + int32((col shr 8) and 0xff)
    b = b + int32(col and 0xff)
    if dx != 0:
      col = sample(a1.z)
      r = r + int32((col shr 16) and 0xff)
      g = g + int32((col shr 8) and 0xff)
      b = b + int32(col and 0xff)
    col = sample(a1.z + 4)
    r = r + int32((col shr 16) and 0xff)
    g = g + int32((col shr 8) and 0xff)
    b = b + int32(col and 0xff)
  proc adj(s: int32): uint32 =
    cast[uint32](s + int32(cast[uint32](s shr 31) shr 29))
  cast[int32](((adj(b) shr 3) and 0xff) or ((adj(g) shl 5) and 0xff00) or ((adj(r) shl 13) and 0xff0000))

proc getMapColor(self: OldLeafBlock, region: BlockSource, pos: BlockPos): Color {.impl: "oldleafblock_getMapColor".} =
  let leafType = self.getLeafType(int32(region.getData(pos)))
  var r, g, b = 0'i32
  let sx = [-4'i32, 0, 4]
  for dx in sx:
    template sample(zOff: int32): uint32 =
      let biome = region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: zOff))
      if leafType == 2: cast[uint32](biome.getMapBirchFoliageColor())
      elif leafType == 1: cast[uint32](biome.getMapEvergreenFoliageColor())
      else: cast[uint32](biome.getMapFoliageColor())
    var col = sample(pos.z - 4)
    r = r + int32((col shr 16) and 0xff)
    g = g + int32((col shr 8) and 0xff)
    b = b + int32(col and 0xff)
    if dx != 0:
      col = sample(pos.z)
      r = r + int32((col shr 16) and 0xff)
      g = g + int32((col shr 8) and 0xff)
      b = b + int32(col and 0xff)
    col = sample(pos.z + 4)
    r = r + int32((col shr 16) and 0xff)
    g = g + int32((col shr 8) and 0xff)
    b = b + int32(col and 0xff)
  let k = cast[float32](0x3b0b15a1'u32)
  proc avg(s: int32): int32 =
    ((s + int32((cast[uint32](s shr 31)) shr 29)) shr 3) and 0xff
  Color(r: float32(avg(r)) * k, g: float32(avg(g)) * k, b: float32(avg(b)) * k, a: 0'f32)

proc dropExtraLoot(self: OldLeafBlock, a0: BlockSource, a1: BlockPos, a2: int32) {.impl: "oldleafblock_dropExtraLoot".} =
  if self.getLeafType(a2) == 0:
    discard self.popResource(a0, a1, initItemInstance(Item.mApple, 1, 0))

proc getVariant(self: OldLeafBlock, a0: int32): int32 {.impl: "oldleafblock_getVariant".} =
  let t = self.getLeafType(a0)
  if not self.unk27d:
    t mod 4 + 4
  else:
    t mod 4

proc buildDescriptionName(self: OldLeafBlock, aux: uint8): string {.impl: "oldleafblock_buildDescriptionName".} =
  const names = ["oak", "spruce", "birch", "jungle"]
  let t = self.getLeafType(int32(aux))
  var s = self.descriptionId
  s.add "."
  s.add names[t mod 4]
  s.add ".name"
  I18n.get(s)

proc getSpawnResourcesAuxValue(self: OldLeafBlock, aux: uint8): uint8 {.impl: "oldleafblock_getSpawnResourcesAuxValue".} =
  uint8(self.getLeafType(int32(aux)) and 0xff)

proc destruct(self: OldLeafBlock) {.impl: "oldleafblock_destruct".} =
  LeafBlock_destruct(self)
