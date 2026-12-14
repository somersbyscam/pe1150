import api

proc construct(self: ObsidianBlock, name: string, id: int32, a2: bool) {.impl: "obsidianblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(3)))
  self.glowing = a2
  self.unk24 = 2'f32
  self.properties = BlockProperty(0x1200000)

proc getResourceCount(self: ObsidianBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "obsidianblock_getResourceCount".} =
  1

proc getResource(self: ObsidianBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "obsidianblock_getResource".} =
  int32(Block.mObsidian.blockId.value)

proc animateTick(self: ObsidianBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "obsidianblock_animateTick".} =
  if self.glowing:
    self.poofParticles(a0, a1)

proc poofParticles(self: ObsidianBlock, region: BlockSource, pos: BlockPos) {.impl: "obsidianblock_poofParticles".} =
  let level = region.getLevel2()
  for i in 0 .. 5:
    var x = float32(float64(level.getRandom().genrand_int32()) * 2.3283064365386963e-10)
    var y = float32(float64(level.getRandom().genrand_int32()) * 2.3283064365386963e-10)
    var z = float32(float64(level.getRandom().genrand_int32()) * 2.3283064365386963e-10)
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

proc destruct(self: ObsidianBlock) {.impl: "obsidianblock_destruct".} =
  Block_destruct(self)
