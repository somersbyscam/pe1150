import api

proc construct(self: MagmaBlock, name: string, id: int32) {.impl: "magmablock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))
  Block_setTicking(self, true)
  self.unk20 = true

proc getVariant(self: MagmaBlock, a0: int32): int32 {.impl: "magmablock_getVariant".} =
  0

proc getSpawnResourcesAuxValue(self: MagmaBlock, aux: uint8): uint8 {.impl: "magmablock_getSpawnResourcesAuxValue".} =
  typeof(result)(aux)

proc getTickDelay(self: MagmaBlock): int32 {.impl: "magmablock_getTickDelay".} =
  0xa0

proc tick(self: MagmaBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "magmablock_tick".} =
  let above = BlockPos(x: a1.x, y: a1.y + 1, z: a1.z)
  let blk = a0.getBlock(above)
  if not blk.isType(Block.mStillWater) and not blk.isType(Block.mFlowingWater) and not blk.isType(Block.mTopSnow):
    return
  if (a2.genrand_int32() and 7'u32) == 0:
    discard a0.setBlockAndData(above, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)
    a0.getLevel2().broadcastLevelEvent(LevelEvent(0x7df), initVec3(above), 200, nil)
    let level = a0.getLevel2()
    let half = initBlockPos(Vec3(x: 0.5'f32, y: 0'f32, z: 0.5'f32))
    let p = BlockPos(x: half.x + above.x, y: half.y + above.y, z: half.z + above.z)
    level.broadcastSoundEvent(a0, LevelSoundEvent(0x3a), initVec3(p), -1, EntityType(1), false, false)
  self.addToTickQueue(a0, a1, a2)

proc addToTickQueue(self: MagmaBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "magmablock_addToTickQueue".} =
  let queue = region.getTickQueue(pos)
  if not queue[].isInstaticking():
    if not queue[].hasTickNextTick(pos, self.blockId):
      let r = random.genrand_int32()
      queue[].add(region, pos, self.blockId, int32(r mod 0xa0 + 0xa0), 0)

proc animateTick(self: MagmaBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "magmablock_animateTick".} =
  let weather = a0.getDimension2().getWeather()
  if weather.isRainingAt(a0, BlockPos(x: a1.x, y: a1.y + 1, z: a1.z)):
    let level = a0.getLevel2()
    for i in 0 .. 3:
      let rx = a2.genrand_int32()
      let rz = a2.genrand_int32()
      let p = Vec3(x: float32(float64(rx) * 2.3283064365386963e-10) + float32(a1.x),
        y: float32(a1.y + 1),
        z: float32(float64(rz) * 2.3283064365386963e-10) + float32(a1.z))
      discard level.addParticle(ParticleType(4), p, Vec3(x: 0, y: 0, z: 0), 0x7d)

proc neighborChanged(self: MagmaBlock, a0: BlockSource, a1: BlockPos, a2: BlockPos) {.impl: "magmablock_neighborChanged".} =
  if a1.x == a2.x and a1.y + 1 == a2.y and a1.z == a2.z:
    let blk = a0.getBlock(a2)
    if not blk.isType(Block.mStillWater) and not blk.isType(Block.mFlowingWater) and not blk.isType(Block.mTopSnow):
      return
    self.addToTickQueue(a0, a1, a0.getLevel2().getRandom())

proc checkIsPathable(self: MagmaBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "magmablock_checkIsPathable".} =
  entity.isFireImmune()

proc destruct(self: MagmaBlock) {.impl: "magmablock_destruct".} =
  Block_destruct(self)
