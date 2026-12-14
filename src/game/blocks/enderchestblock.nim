import api
import game/blocks/blockstypes

proc construct(self: EnderChestBlock, name: string, id: int32) {.impl: "enderchestblock_construct".} =
  construct(ChestBlock(self), name, id, ChestBlockChestType(2), MaterialType(3))
  self.blockEntityType = BlockEntityType(0x17)
  self.properties = BlockProperty(0x1000000)

proc animateTick(self: EnderChestBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "enderchestblock_animateTick".} =
  for i in 0 ..< 0x1e:
    let a = random.genrand_int32()
    let b = random.genrand_int32()
    let c = randUnit(random)
    let sx = float32(int32(a and 1) * 2 - 1)
    let d = randUnit(random)
    let e = randUnit(random)
    let sz = float32(int32(b and 1) * 2 - 1)
    let py = randUnit(random) + float32(pos.y)
    let p = Vec3(x: float32(pos.x) + 0.5'f32 + sx * 0.25'f32, y: py, z: float32(pos.z) + 0.5'f32 + sz * 0.25'f32)
    let level = region.getLevel2()
    discard level.addParticle(ParticleType.ptPortal, p, Vec3(x: c * sx, y: (d + -0.5'f32) * 0.125'f32, z: e * sz), 0)

proc canBeSilkTouched(self: EnderChestBlock): bool {.impl: "enderchestblock_canBeSilkTouched".} =
  true

proc getResource(self: EnderChestBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "enderchestblock_getResource".} =
  int32(Block.mObsidian.blockId.value)

proc getResourceCount(self: EnderChestBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "enderchestblock_getResourceCount".} =
  8

proc destruct(self: EnderChestBlock) {.impl: "enderchestblock_destruct".} =
  Block_destruct(self)
