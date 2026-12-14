import api
import game/worldgen/worldgentypes

proc place(self: VinesFeature, region: BlockSource, pos: BlockPos, random: var Random): bool {.impl: "vinesfeature_place".} =
  var p = pos
  while p.y < int32(region.maxHeight):
    if not region.isEmptyBlock(p):
      let r1 = random.genrand_int32()
      let r2 = random.genrand_int32()
      p.x = cast[int32]((r1 and 3) + cast[uint32](pos.x) - (r2 and 3))
      let r3 = random.genrand_int32()
      let r4 = random.genrand_int32()
      p.z = cast[int32]((r3 and 3) + cast[uint32](pos.z) - (r4 and 3))
    else:
      var face = 0'i32
      for f in 2'i32 .. 5'i32:
        if Block.mVine.mayPlace(region, p, int8(f)):
          face = f
          break
      if face != 0:
        let dir = cast[uint8](Direction.FACING_DIRECTION[int(Facing.OPPOSITE_FACING[face])])
        let state = Block.mVine.getBlockState(BlockStateBlockStates(0x29))
        discard state.getMask()
        let data = cast[uint8]((1'u32 shl (uint32(dir) and 0x1f)) shl ((state.endBit + 1 - state.numBits) and 0x1f))
        discard self.setBlockAndData(region, p, FullBlock(id: Block.mVine.blockId, data: data))
    p.y = p.y + 1
  true

proc destruct(self: VinesFeature) {.impl: "vinesfeature_destruct".} =
  discard
