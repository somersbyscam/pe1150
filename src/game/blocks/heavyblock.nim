import api
import game/blocks/blockstypes

proc construct(self: HeavyBlock, name: string, id: int32, material: Material) {.impl: "heavyblock_construct".} =
  construct(Block(self), name, id, material)
  self.canSlide = true
  self.heavy = true

proc scheduleCheck(self: HeavyBlock, region: BlockSource, pos: BlockPos, blk: Block, delay: int32) {.impl: "heavyblock_scheduleCheck".} =
  var wait = delay
  if wait < 0:
    wait = int32(region.getLevel2().getRandom().genrand_int32() mod 6 + 2)
  let queue = region.getTickQueue(pos)
  if not queue[].isInstaticking():
    queue[].add(region, pos, blk.blockId, wait, 0)

proc getTickDelay(self: HeavyBlock): int32 {.impl: "heavyblock_getTickDelay".} =
  2

proc scheduleCheckIfSliding(self: HeavyBlock, region: BlockSource, pos: BlockPos, blk: Block) {.impl: "heavyblock_scheduleCheckIfSliding".} =
  let b = region.getBlock(pos)
  if b.canSlide():
    let r = region.getLevel2().getRandom().genrand_int32()
    let queue = region.getTickQueue(pos)
    if not queue[].isInstaticking():
      queue[].add(region, pos, b.blockId, int32(r mod 6 + 2), 0)

proc findBottomSlidingBlock(self: HeavyBlock, region: BlockSource, pos: BlockPos): BlockPos {.impl: "heavyblock_findBottomSlidingBlock".} =
  var bottom = pos.y
  if 0 < pos.y:
    var cur = pos.y
    while true:
      if not region.getBlock(BlockPos(x: pos.x, y: cur, z: pos.z)).canSlide():
        bottom = cur
        break
      bottom = cur - 1
      let more = 1 < cur
      cur = bottom
      if not more:
        break
  BlockPos(x: pos.x, y: bottom + 1, z: pos.z)

proc tickBlocksAround2D(self: HeavyBlock, region: BlockSource, pos: BlockPos, blk: Block) {.impl: "heavyblock_tickBlocksAround2D".} =
  self.scheduleCheckIfSliding(region, BlockPos(x: pos.x - 1, y: pos.y, z: pos.z), blk)
  self.scheduleCheckIfSliding(region, BlockPos(x: pos.x + 1, y: pos.y, z: pos.z), blk)
  self.scheduleCheckIfSliding(region, BlockPos(x: pos.x, y: pos.y, z: pos.z - 1), blk)
  self.scheduleCheckIfSliding(region, BlockPos(x: pos.x, y: pos.y, z: pos.z + 1), blk)

proc startFalling(self: HeavyBlock, region: BlockSource, pos: BlockPos, blk: Block, creative: bool) {.impl: "heavyblock_startFalling".} =
  let spawnPos = Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32)
  let entity = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x42)), nil, spawnPos, Vec2.ZERO)
  if entity != nil:
    FallingBlock(entity).setBlock(FullBlock(id: blk.blockId, data: region.getData(pos)), creative)
    discard region.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)
    for dy in [1'i32, -1'i32]:
      self.scheduleCheckIfSliding(region, BlockPos(x: pos.x - 1, y: pos.y + dy, z: pos.z), blk)
      self.scheduleCheckIfSliding(region, BlockPos(x: pos.x + 1, y: pos.y + dy, z: pos.z), blk)
      self.scheduleCheckIfSliding(region, BlockPos(x: pos.x, y: pos.y + dy, z: pos.z - 1), blk)
      self.scheduleCheckIfSliding(region, BlockPos(x: pos.x, y: pos.y + dy, z: pos.z + 1), blk)
    discard region.getLevel2().addEntity(region, entity)

proc isFree(self: HeavyBlock, region: BlockSource, pos: BlockPos): bool {.impl: "heavyblock_isFree".} =
  let blk = Block.mBlocks[region.getBlockID(pos).value]
  if blk == nil:
    return true
  if blk.isType(Block.mAir):
    return true
  if blk == Block.mFire:
    return true
  let mat = blk.getMaterial()
  mat.isType(MaterialType(0)) or mat.isType(MaterialType(5)) or mat.isType(MaterialType(6))

proc checkSlide(self: HeavyBlock, region: BlockSource, pos: BlockPos) {.impl: "heavyblock_checkSlide".} =
  var y = pos.y
  if 0 < y:
    while true:
      if not region.getBlock(BlockPos(x: pos.x, y: y, z: pos.z)).canSlide():
        break
      let more = 1 < y
      dec y
      if not more:
        break
  let bottomPos = BlockPos(x: pos.x, y: y + 1, z: pos.z)
  if -1 < y:
    if self.isFree(region, BlockPos(x: pos.x, y: y, z: pos.z)):
      let gameType = int32(region.getLevel2().getLevelData().getGameType())
      self.startFalling(region, bottomPos, region.getBlock(bottomPos), gameType == 1)

proc tick(self: HeavyBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "heavyblock_tick".} =
  if not region.getLevel2().isClientSide():
    self.checkSlide(region, pos)

proc triggerFallCheck(self: HeavyBlock, region: BlockSource, pos: BlockPos) {.impl: "heavyblock_triggerFallCheck".} =
  let r = region.getLevel2().getRandom().genrand_int32()
  let queue = region.getTickQueue(pos)
  if not queue[].isInstaticking():
    queue[].add(region, pos, self.blockId, int32(r mod 6 + 2), 0)

proc onPlace(self: HeavyBlock, region: BlockSource, pos: BlockPos) {.impl: "heavyblock_onPlace".} =
  let r = region.getLevel2().getRandom().genrand_int32()
  let queue = region.getTickQueue(pos)
  if not queue[].isInstaticking():
    queue[].add(region, pos, self.blockId, int32(r mod 6 + 2), 0)
  Entity.checkEntityOnewayCollision(region, pos)

proc neighborChanged(self: HeavyBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "heavyblock_neighborChanged".} =
  var delay = 1'i32
  if not (neighborPos.y < pos.y and pos.x == neighborPos.x and neighborPos.z == pos.z):
    delay = int32(region.getLevel2().getRandom().genrand_int32() mod 6 + 2)
  let queue = region.getTickQueue(pos)
  if not queue[].isInstaticking():
    queue[].add(region, pos, self.blockId, delay, 0)

proc animateTick(self: HeavyBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "heavyblock_animateTick".} =
  if (random.genrand_int32() and 3) == 0:
    if self.isFree(region, BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)):
      let data = region.getData(pos)
      let px = randUnit(random) + float32(pos.x)
      let py = float32(pos.y) + 0.30000001192092896'f32
      let pz = randUnit(random) + float32(pos.z)
      let level = region.getLevel2()
      discard level.addParticle(ParticleType.ptFallingDust, Vec3(x: px, y: py, z: pz), Vec3(x: 0, y: 0, z: 0), self.getDustColor(data).toARGB())

proc onLand(self: HeavyBlock, region: BlockSource, pos: BlockPos) {.impl: "heavyblock_onLand".} =
  discard

proc falling(self: HeavyBlock): bool {.impl: "heavyblock_falling".} =
  false

proc destruct(self: HeavyBlock) {.impl: "heavyblock_destruct".} =
  Block_destruct(self)
