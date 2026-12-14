import api
import game/blocks/blockstypes

proc construct(self: CakeBlock, name: string, id: int32) {.impl: "cakeblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x1a)))
  self.properties = BlockProperty(0x2000000)
  self.setSolid(false)
  self.setPushesOutItems(true)

proc use(self: CakeBlock, player: Player, pos: BlockPos): bool {.impl: "cakeblock_use".} =
  let region = player.getRegion()
  if not player.abilities.getBool(Abilities.INVULNERABLE):
    if player.isHungry():
      player.eat(2, FoodConstants.FOOD_SATURATION_POOR)
      let cur = region.getBlockAndData(pos)
      let st = self.getBlockState(BlockStateBlockStates(4))
      let bites = blockStateValue(st, cur.data)
      if bites < 6:
        discard region.setBlockAndData(pos, FullBlock(id: cur.id, data: blockStateInsert(st, cur.data, bites + 1)), 3, player)
      else:
        discard region.removeBlock(pos.x, pos.y, pos.z)
  true

proc mayPlace(self: CakeBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "cakeblock_mayPlace".} =
  if not Block_mayPlace(self, region, pos, face):
    return false
  self.canSurvive(region, pos)

proc getVisualShape(self: CakeBlock, aux: uint8, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "cakeblock_getVisualShape".} =
  let bites = blockStateValue(self.getBlockState(BlockStateBlockStates(4)), aux)
  bufferAABB.set(float32(bites * 2 + 1) * 0.0625'f32, 0'f32, 0.0625'f32, 0.9375'f32, 0.5'f32, 0.9375'f32)
  bufferAABB

proc canSurvive(self: CakeBlock, region: BlockSource, pos: BlockPos): bool {.impl: "cakeblock_canSurvive".} =
  region.getMaterial(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).isSolid()

proc neighborChanged(self: CakeBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "cakeblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32(self.blockId.value), nil)
    discard region.removeBlock(pos)

proc getResourceCount(self: CakeBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "cakeblock_getResourceCount".} =
  0

proc asItemInstance(self: CakeBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "cakeblock_asItemInstance".} =
  initItemInstance(Item.mCake)

proc hasComparatorSignal(self: CakeBlock): bool {.impl: "cakeblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: CakeBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "cakeblock_getComparatorSignal".} =
  (7 - int32(blockStateValue(self.getBlockState(BlockStateBlockStates(4)), region.getData(pos)))) * 2

proc canBeSilkTouched(self: CakeBlock): bool {.impl: "cakeblock_canBeSilkTouched".} =
  false

proc destruct(self: CakeBlock) {.impl: "cakeblock_destruct".} =
  Block_destruct(self)
