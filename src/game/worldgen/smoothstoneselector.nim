import api
import game/worldgen/worldgentypes

proc next(self: SmoothStoneSelector, random: var Random, x: int32, y: int32, z: int32, isEdge: bool) {.impl: "smoothstoneselector_next".} =
  if not isEdge:
    self.next = FullBlock.AIR
    return
  self.next = FullBlock(id: Block.mStoneBrick.blockId, data: 0)
  let f = random.nextFloat()
  if not (f >= 0.20000000298023224'f32):
    self.next.data = 2
  elif not (f >= 0.5'f32):
    self.next.data = 1
  elif not (f >= 0.550000011920929'f32):
    self.next = FullBlock(id: Block.mMonsterStoneEgg.blockId, data: 2)
  else:
    self.next.data = 0

proc destruct(self: SmoothStoneSelector) {.impl: "smoothstoneselector_destruct".} =
  discard
