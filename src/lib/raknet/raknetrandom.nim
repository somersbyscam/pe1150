import api

proc construct(self: var RakNetRakNetRandom) {.impl: "raknetraknetrandom_construct".} =
  self.left = -1

proc destruct(self: var RakNetRakNetRandom) {.impl: "raknetraknetrandom_destruct".} =
  discard

proc seedMT(self: var RakNetRakNetRandom, a0: uint32) {.impl: "raknetraknetrandom_seedMT".} =
  var word = a0 or 1
  self.left = 0
  self.state[0] = word
  for i in 1 .. 623:
    word = word * 0x10dcd'u32
    self.state[i] = word

proc reloadMT(self: var RakNetRakNetRandom) {.impl: "raknetraknetrandom_reloadMT".} =
  discard RakNet.reloadMT(addr self.state[0], self.next, self.left)

proc randomMT(self: var RakNetRakNetRandom): uint32 {.impl: "raknetraknetrandom_randomMT".} =
  RakNet.randomMT(addr self.state[0], self.next, self.left)

proc frandomMT(self: var RakNetRakNetRandom): float32 {.impl: "raknetraknetrandom_frandomMT".} =
  rakMtToFloat(RakNet.randomMT(addr self.state[0], self.next, self.left))

proc fillBufferMT(self: var RakNetRakNetRandom, a0: pointer, a1: uint32) {.impl: "raknetraknetrandom_fillBufferMT".} =
  RakNet.fillBufferMT(a0, a1, addr self.state[0], self.next, self.left)
