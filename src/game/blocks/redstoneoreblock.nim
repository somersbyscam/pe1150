import api

proc construct(self: RedStoneOreBlock, name: string, id: int32, a2: bool) {.impl: "redstoneoreblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))
  if a2:
    Block_setTicking(self, true)
  self.lit = a2

proc attack(self: RedStoneOreBlock, player: Player, pos: BlockPos): bool {.impl: "redstoneoreblock_attack".} =
  let region = player.getRegion()
  self.poofParticles(region, pos)
  if self.blockId.value == Block.mRedStoneOre.blockId.value:
    discard region.setBlock(pos, Block.mLitRedStoneOre.blockId, 2)
  Block_attack(self, player, pos)

proc interact(self: RedStoneOreBlock, region: BlockSource, pos: BlockPos) {.impl: "redstoneoreblock_interact".} =
  self.poofParticles(region, pos)
  if self.blockId.value == Block.mRedStoneOre.blockId.value:
    discard region.setBlock(pos, Block.mLitRedStoneOre.blockId, 2)

proc onStepOn(self: RedStoneOreBlock, a0: Entity, a1: BlockPos) {.impl: "redstoneoreblock_onStepOn".} =
  let region = a0.getRegion()
  self.poofParticles(region, a1)
  if self.blockId.value == Block.mRedStoneOre.blockId.value:
    discard region.setBlock(a1, Block.mLitRedStoneOre.blockId, 2)
  Block_onStepOn(self, a0, a1)

proc use(self: RedStoneOreBlock, player: Player, pos: BlockPos): bool {.impl: "redstoneoreblock_use".} =
  let region = player.getRegion()
  self.poofParticles(region, pos)
  if self.blockId.value == Block.mRedStoneOre.blockId.value:
    discard region.setBlock(pos, Block.mLitRedStoneOre.blockId, 2)
  Block_use(self, player, pos)

proc getTickDelay(self: RedStoneOreBlock): int32 {.impl: "redstoneoreblock_getTickDelay".} =
  0x1e

proc tick(self: RedStoneOreBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "redstoneoreblock_tick".} =
  if self.blockId.value == Block.mLitRedStoneOre.blockId.value:
    discard a0.setBlock(a1.x, a1.y, a1.z, Block.mRedStoneOre.blockId, 2)

proc animateTick(self: RedStoneOreBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "redstoneoreblock_animateTick".} =
  if self.lit:
    self.poofParticles(a0, a1)

proc poofParticles(self: RedStoneOreBlock, region: BlockSource, pos: BlockPos) {.impl: "redstoneoreblock_poofParticles".} =
  let level = region.getLevel2()
  let rnd = addr level.getRandom()
  for i in 0 .. 5:
    let base = initVec3(pos)
    let r1 = rnd[].genrand_int32()
    let r2 = rnd[].genrand_int32()
    let r3 = rnd[].genrand_int32()
    var x = float32(float64(r1) * 2.3283064365386963e-10) + base.x
    var y = float32(float64(r2) * 2.3283064365386963e-10) + base.y
    var z = float32(float64(r3) * 2.3283064365386963e-10) + base.z
    case i
    of 0:
      if not region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)):
        y = float32(pos.y + 1) + 0.0625'f32
    of 1:
      if not region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)):
        y = float32(pos.y) + -0.0625'f32
    of 2:
      if not region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)):
        z = float32(pos.z + 1) + 0.0625'f32
    of 3:
      if not region.isSolidBlockingBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)):
        z = float32(pos.z) + -0.0625'f32
    of 4:
      if not region.isSolidBlockingBlock(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)):
        x = float32(pos.x + 1) + 0.0625'f32
    else:
      if not region.isSolidBlockingBlock(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)):
        x = float32(pos.x) + -0.0625'f32
    if x < float32(pos.x) or float32(pos.x + 1) < x or y < 0.0'f32 or float32(pos.y + 1) < y or
        z < float32(pos.z) or float32(pos.z + 1) < z:
      discard level.addParticle(ParticleType(10), Vec3(x: x, y: y, z: z), Vec3(x: 0, y: 0, z: 0), 0)

proc getResource(self: RedStoneOreBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "redstoneoreblock_getResource".} =
  int32(Item.mRedStone.id)

proc getResourceCount(self: RedStoneOreBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "redstoneoreblock_getResourceCount".} =
  let m = cast[uint32](a2) + 2'u32
  if m != 0:
    return cast[int32](a0.genrand_int32() mod m + 4)
  4

proc getExperienceDrop(self: RedStoneOreBlock, a0: var Random): int32 {.impl: "redstoneoreblock_getExperienceDrop".} =
  int32((a0.genrand_int32() and 3) + 1)

proc getSilkTouchItemInstance(self: RedStoneOreBlock, a0: uint8): ItemInstance {.impl: "redstoneoreblock_getSilkTouchItemInstance".} =
  initItemInstance(Block.mRedStoneOre)

proc destruct(self: RedStoneOreBlock) {.impl: "redstoneoreblock_destruct".} =
  Block_destruct(self)
