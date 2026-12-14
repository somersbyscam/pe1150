import api

proc construct(self: var BlockState) {.impl: "blockstate_construct".} =
  self.endBit = 0
  self.numBits = 0
  self.initialized = false

proc initState(self: var BlockState, startBit: var uint32, numBits: uint32) {.impl: "blockstate_initState".} =
  if not self.initialized:
    self.numBits = numBits
    self.endBit = (numBits - 1) + startBit
    self.initialized = true
    startBit = startBit + numBits

proc isInitialized(self: BlockState): bool {.impl: "blockstate_isInitialized".} =
  self.initialized

proc getBool(self: BlockState, data: uint8): bool {.impl: "blockstate_getBool".} =
  ((uint32(data) shr (self.endBit and 0x1f)) and 1) != 0

proc getMask(self: BlockState): uint32 {.impl: "blockstate_getMask".} =
  ((0xf'u32 shl ((4'u32 - self.numBits) and 0x1f)) and 0xf'u32) shr ((3'u32 - self.endBit) and 0x1f)
