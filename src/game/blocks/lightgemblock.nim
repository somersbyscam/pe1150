import api
import game/blocks/blockstypes

proc construct(self: LightGemBlock, name: string, id: int32, material: Material) {.impl: "lightgemblock_construct".} =
  construct(Block(self), name, id, material)
  self.properties = BlockProperty(int32(self.properties) or 0xc00000)

proc getResourceCount(self: LightGemBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "lightgemblock_getResourceCount".} =
  var n = 2'i32
  if uint32(bonusLevel) + 3 != 0:
    n = int32(random.genrand_int32() mod (uint32(bonusLevel) + 3)) + 2
  min(n, 4'i32)

proc getResource(self: LightGemBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "lightgemblock_getResource".} =
  int32(Item.mYellowDust.id)

proc destruct(self: LightGemBlock) {.impl: "lightgemblock_destruct".} =
  Block_destruct(self)
