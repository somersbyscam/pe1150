import api

proc construct(self: LiquidBlockStatic, name: string, id: int32, dynamicId: BlockID, material: Material) {.impl: "liquidblockstatic_construct".} =
  construct(LiquidBlock(self), name, id, material)
  self.dynamicId = dynamicId
  Block_setTicking(self, material.isType(MaterialType(6)))

proc neighborChanged(self: LiquidBlockStatic, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "liquidblockstatic_neighborChanged".} =
  LiquidBlock_neighborChanged(self, region, pos, neighborPos)
  let id = region.getBlockID(pos)
  if id.value == self.blockId.value:
    discard region.setBlockAndData(pos, BlockID(value: id.value - 1), region.getData(pos), 2, nil)
    region.getTickQueue(pos)[].add(region, pos, self.dynamicId, self.getTickDelay(region), 0)

proc setDynamic(self: LiquidBlockStatic, region: BlockSource, pos: BlockPos) {.impl: "liquidblockstatic_setDynamic".} =
  discard region.setBlockAndData(pos, BlockID(value: self.blockId.value - 1), region.getData(pos), 2, nil)
  region.getTickQueue(pos)[].add(region, pos, self.dynamicId, self.getTickDelay(region), 0)

proc tick(self: LiquidBlockStatic, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "liquidblockstatic_tick".} =
  if self.material.isType(MaterialType(6)):
    self.trySpreadFire(region, pos, random)

proc isFlammable(T: typedesc[LiquidBlockStatic], region: BlockSource, pos: BlockPos): bool {.impl: "liquidblockstatic_isFlammable".} =
  region.getMaterial(pos).isFlammable()

proc destruct(self: LiquidBlockStatic) {.impl: "liquidblockstatic_destruct".} =
  Block_destruct(self)
