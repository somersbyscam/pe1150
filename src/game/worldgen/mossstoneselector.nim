import api
import game/worldgen/worldgentypes

proc next(self: MossStoneSelector, random: var Random, x: int32, y: int32, z: int32, isEdge: bool) {.impl: "mossstoneselector_next".} =
  let cobble = not (random.nextFloat() >= 0.4000000059604645'f32)
  self.next = FullBlock(id: (if cobble: Block.mCobblestone.blockId else: Block.mMossyCobblestone.blockId), data: 0)

proc destruct(self: MossStoneSelector) {.impl: "mossstoneselector_destruct".} =
  discard
