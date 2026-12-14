import api
import game/blocks/blockstypes

proc construct(self: GravelBlock, name: string, id: int32) {.impl: "gravelblock_construct".} =
  construct(HeavyBlock(self), name, id, Material.getMaterial(MaterialType(0xe)))

proc getResource(self: GravelBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "gravelblock_getResource".} =
  let n = uint32(10 - 3 * min(bonusLevel, 3))
  if n == 0 or random.genrand_int32() mod n == 0:
    return int32(Item.mFlint.id)
  int32(self.blockId.value)

proc getDustColor(self: GravelBlock, aux: uint8): Color {.impl: "gravelblock_getDustColor".} =
  Color(r: 0.501960813999176'f32, g: 0.4862745404243469'f32, b: 0.48235297203063965'f32, a: 1'f32)

proc destruct(self: GravelBlock) {.impl: "gravelblock_destruct".} =
  Block_destruct(self)
