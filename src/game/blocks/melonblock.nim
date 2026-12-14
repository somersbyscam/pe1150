import api

proc construct(self: MelonBlock, name: string, id: int32) {.impl: "melonblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x18)))
  self.properties = BlockProperty(0x2200000)

proc getResource(self: MelonBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "melonblock_getResource".} =
  int32(Item.mMelonSlice.id)

proc getResourceCount(self: MelonBlock, a0: var Random, a1: int32, a2: int32): int32 {.impl: "melonblock_getResourceCount".} =
  var n = 3'i32
  let m = cast[uint32](a2) + 5'u32
  if m != 0:
    n = cast[int32](a0.genrand_int32() mod m + 3)
  if n < 10: n else: 9

proc destruct(self: MelonBlock) {.impl: "melonblock_destruct".} =
  Block_destruct(self)
