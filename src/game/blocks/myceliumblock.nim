import api
import game/blocks/blockstypes

proc construct(self: MyceliumBlock, name: string, id: int32) {.impl: "myceliumblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(1)))
  Block_setTicking(self, true)

proc tick(self: MyceliumBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "myceliumblock_tick".} =
  if a0.getLevel2().isClientSide():
    return
  let above = BlockPos(x: a1.x, y: a1.y + 1, z: a1.z)
  if a0.getRawBrightness(above, true).value < MyceliumBlock.MIN_BRIGHTNESS:
    if a0.getMaterial(above).isSolid() or not a0.getMaterial(above).isLiquid():
      discard a0.setBlockAndData(a1, FullBlock(id: Block.mDirt.blockId, data: 0), 3, nil)
      return
  if int32(a0.getRawBrightness(above, true).value) < int32(Brightness.MAX.value) - 6:
    return
  for i in 0 ..< 4:
    let rz = a2.genrand_int32() mod 3'u32
    let ry = a2.genrand_int32() mod 5'u32
    let rx = a2.genrand_int32() mod 3'u32
    let p = BlockPos(x: a1.x + int32(rx) - 1, y: a1.y + int32(ry) - 3, z: a1.z + int32(rz) - 1)
    let full = a0.getBlockAndData(p)
    let up = BlockPos(x: p.x, y: p.y + 1, z: p.z)
    let mat = a0.getMaterial(up)
    if full.id.value == Block.mDirt.blockId.value and blockStateValue(Block.mDirt.getBlockState(BlockStateBlockStates(0x18)), full.data) == 0:
      if a0.getRawBrightness(up, true).value >= MyceliumBlock.MIN_BRIGHTNESS and not mat.isSolid() and not mat.isLiquid():
        discard a0.setBlockAndData(p, FullBlock(id: self.blockId, data: 0), 3, nil)

proc animateTick(self: MyceliumBlock, a0: BlockSource, a1: BlockPos, a2: var Random) {.impl: "myceliumblock_animateTick".} =
  Block_animateTick(self, a0, a1, a2)
  let rx = a2.genrand_int32()
  let rz = a2.genrand_int32()
  let level = a0.getLevel2()
  let p = Vec3(x: float32(float64(rx) * 2.3283064365386963e-10) + float32(a1.x),
    y: float32(a1.y) + 1.1'f32,
    z: float32(float64(rz) * 2.3283064365386963e-10) + float32(a1.z))
  discard level.addParticle(ParticleType(0x13), p, Vec3(x: 0, y: 0, z: 0), 0)

proc getResource(self: MyceliumBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "myceliumblock_getResource".} =
  int32(Block.mDirt.blockId.value)

proc getMobToSpawn(self: MyceliumBlock, region: BlockSource, pos: BlockPos): ptr MobSpawnerData {.impl: "myceliumblock_getMobToSpawn".} =
  Block.mGrass.getMobToSpawn(region, pos)

proc destruct(self: MyceliumBlock) {.impl: "myceliumblock_destruct".} =
  Block_destruct(self)
