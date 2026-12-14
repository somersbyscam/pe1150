import api
import game/blocks/blockstypes

proc construct(self: FarmBlock, name: string, id: int32) {.impl: "farmblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(1)))
  Block_setTicking(self, true)
  self.setVisualShape(Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.9375'f32, z: 1'f32))
  discard self.setLightBlock(Brightness.MAX)
  self.setSolid(false)
  self.properties = BlockProperty(0)

proc getAABB(self: FarmBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, aux: int32, isClipping: bool, clipData: int32): AABB {.impl: "farmblock_getAABB".} =
  bufferAABB.set(0'f32, 0'f32, 0'f32, 1'f32, 1'f32, 1'f32)
  bufferAABB.move(initVec3(pos))
  bufferAABB

proc getVariant(self: FarmBlock, aux: int32): int32 {.impl: "farmblock_getVariant".} =
  int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0x16)), uint8(aux and 0xff)) == 0)

proc tick(self: FarmBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "farmblock_tick".} =
  let data = region.getData(pos)
  let st = self.getBlockState(BlockStateBlockStates(0x16))
  var moisture = 7'u32
  if not self.isNearWater(region, pos):
    let weather = region.getDimension2().getWeather()
    if not weather.isRainingAt(region, BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)):
      let m = blockStateValue(st, data)
      if m == 0:
        if not self.isUnderCrops(region, pos):
          discard region.setBlock(pos, Block.mDirt.blockId, 3)
        return
      moisture = m - 1
  discard region.setBlockAndData(pos, self.blockId, blockStateInsert(st, data, moisture), 2, nil)

proc isNearWater(self: FarmBlock, region: BlockSource, pos: BlockPos): bool {.impl: "farmblock_isNearWater".} =
  for x in pos.x - 4 .. pos.x + 4:
    for dy in 0'i32 .. 1:
      for z in pos.z - 4 .. pos.z + 4:
        if region.getMaterial(x, pos.y + dy, z).isType(MaterialType(5)):
          return true
  false

proc isUnderCrops(self: FarmBlock, region: BlockSource, pos: BlockPos): bool {.impl: "farmblock_isUnderCrops".} =
  let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  region.getBlock(above).isType(Block.mWheatCrop) or region.getBlock(above).isType(Block.mCarrotCrop) or
    region.getBlock(above).isType(Block.mPotatoCrop) or region.getBlock(above).isType(Block.mBeetrootCrop)

proc transformOnFall(self: FarmBlock, region: BlockSource, pos: BlockPos, entity: Entity, fallDistance: float32) {.impl: "farmblock_transformOnFall".} =
  if EntityClassTree.isMob(EntityType(entity.getEntityTypeId())):
    if not region.getLevel2().isClientSide():
      if not (randUnit(region.getLevel2().getRandom()) >= fallDistance + -0.5'f32):
        if not entity.hasType(EntityType(0x13f)):
          if not region.getLevel2().getGameRules().getBool(GameRules.MOB_GRIEFING):
            return
        discard region.setBlock(pos, Block.mDirt.blockId, 3)

proc neighborChanged(self: FarmBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "farmblock_neighborChanged".} =
  Block_neighborChanged(self, region, pos, neighborPos)
  if region.getMaterial(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).isSolid():
    discard region.setBlock(pos, Block.mDirt.blockId, 3)

proc getResource(self: FarmBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "farmblock_getResource".} =
  Block.mDirt.getResource(random, 0, bonusLevel)

proc asItemInstance(self: FarmBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "farmblock_asItemInstance".} =
  initItemInstance(Block.mDirt)

proc canBeSilkTouched(self: FarmBlock): bool {.impl: "farmblock_canBeSilkTouched".} =
  false

proc destruct(self: FarmBlock) {.impl: "farmblock_destruct".} =
  Block_destruct(self)
