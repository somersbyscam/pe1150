import api

proc construct(self: ChorusPlantBlock, name: string, id: int32) {.impl: "chorusplantblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(2)))
  self.setSolid(false)
  self.properties = BlockProperty(int32(self.properties) or 0x2000000)

proc tick(self: ChorusPlantBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "chorusplantblock_tick".} =
  if not self.canSurvive(region, pos):
    discard region.getLevel2().destroyBlock(region, pos, true)

proc getResource(self: ChorusPlantBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "chorusplantblock_getResource".} =
  int32(Item.mChorusFruit.id)

proc getResourceCount(self: ChorusPlantBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "chorusplantblock_getResourceCount".} =
  int32(random.genrand_int32() and 1)

proc mayPlace(self: ChorusPlantBlock, region: BlockSource, pos: BlockPos): bool {.impl: "chorusplantblock_mayPlace".} =
  if not Block_mayPlace(self, region, pos):
    return false
  self.canSurvive(region, pos)

proc isWaterBlocking(self: ChorusPlantBlock): bool {.impl: "chorusplantblock_isWaterBlocking".} =
  false

proc neighborChanged(self: ChorusPlantBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "chorusplantblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    let chunk = region.getChunk(initChunkPos(pos))
    if chunk != nil:
      chunk.getTickQueue()[].add(region, pos, self.blockId, 1, 0)

proc canSurvive(self: ChorusPlantBlock, region: BlockSource, pos: BlockPos): bool {.impl: "chorusplantblock_canSurvive".} =
  let anyEmpty = region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)) or
    region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  for face in FacingPlane.HORIZONTAL:
    let n = pos.neighbor(face)
    if anyEmpty:
      if region.getBlock(n).canGrowChorus():
        if region.getBlock(BlockPos(x: n.x, y: n.y - 1, z: n.z)).canGrowChorus():
          return true
    else:
      if region.getBlock(n).canGrowChorus():
        return false
  region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).canGrowChorus()

proc checkIsPathable(self: ChorusPlantBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "chorusplantblock_checkIsPathable".} =
  false

proc connectsTo(self: ChorusPlantBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos): bool {.impl: "chorusplantblock_connectsTo".} =
  let b = region.getBlock(neighborPos)
  if b.canGrowChorus():
    return true
  b.isType(Block.mChorusFlowerBlock)

proc canBeSilkTouched(self: ChorusPlantBlock): bool {.impl: "chorusplantblock_canBeSilkTouched".} =
  false

proc canProvideSupport(self: ChorusPlantBlock, region: BlockSource, pos: BlockPos, face: int8, supportType: BlockSupportType): bool {.impl: "chorusplantblock_canProvideSupport".} =
  false

proc destruct(self: ChorusPlantBlock) {.impl: "chorusplantblock_destruct".} =
  Block_destruct(self)
