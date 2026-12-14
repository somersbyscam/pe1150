import api

proc construct(self: var BlockPlacementProcessor, settings: StructureSettings) {.impl: "blockplacementprocessor_construct".} =
  construct(self.random)
  self.chance = settings.integrity
  if settings.seed == 0:
    construct(self.random)
  let seed = settings.seed
  self.random.seed = seed
  self.random.mti = 625
  self.random.haveNextNextGaussian = false
  self.random.nextNextGaussian = 0
  self.random.mt[0] = seed
  var prev = seed
  for i in 1 .. 397:
    let mixed = (prev shr 30 xor prev) * 0x6c078965'u32
    prev = mixed + uint32(i)
    self.random.mt[i] = mixed + uint32(i)
  self.random.mti = 624
  self.random.initedIdx = 398

proc canPlace(self: var BlockPlacementProcessor): bool {.impl: "blockplacementprocessor_canPlace".} =
  result = true
  if self.chance < 1.0'f32:
    let value = float32(float64(self.random.genrand_int32()) * 2.3283064365386963e-10)
    result = not (value > self.chance)
