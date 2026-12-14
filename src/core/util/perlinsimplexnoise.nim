import api

func seeded(seed: uint32): Random =
  result.seed = seed
  result.mt[0] = seed
  for i in 1 ..< 624:
    result.mt[i] = 1812433253'u32 * (result.mt[i - 1] xor (result.mt[i - 1] shr 30)) + uint32(i)
  result.mti = 624
  result.initedIdx = 624
proc construct(self: var PerlinSimplexNoise, seed: uint32, levels: int32) {.impl: "perlinsimplexnoise_construct".} =
  self.levels = levels
  self.noises = @[]
  var r = seeded(seed)
  self.init(r)

proc init(self: var PerlinSimplexNoise, random: var Random) {.impl: "perlinsimplexnoise_init".} =
  for i in 0 ..< self.levels:
    self.noises.add initSimplexNoise(random)

proc construct(self: var PerlinSimplexNoise, random: var Random, levels: int32) {.impl: "perlinsimplexnoise_constructV2".} =
  self.levels = levels
  self.noises = @[]
  self.init(random)

proc destruct(self: var PerlinSimplexNoise) {.impl: "perlinsimplexnoise_destruct".} =
  discard

proc getValue(self: PerlinSimplexNoise, x: float32, y: float32): float32 {.impl: "perlinsimplexnoise_getValue".} =
  var f = 1.0'f32
  for i in 0 ..< self.levels:
    let v = self.noises[i].getValue(Vec2(x: f * x, y: f * y))
    result = result + v / f
    f = f * 0.5'f32

proc getValue(self: PerlinSimplexNoise, p: Vec3): float32 {.impl: "perlinsimplexnoise_getValueV2".} =
  var f = 1.0'f32
  for i in 0 ..< self.levels:
    let v = self.noises[i].getValue(Vec3(x: p.x * f, y: p.y * f, z: p.z * f))
    result = result + v / f
    f = f * 0.5'f32

proc getRegion(self: PerlinSimplexNoise, buffer: ptr float32, origin: Vec2, sizeX: int32, sizeY: int32, scale: Vec2, scaleStep: float32, amplitudeStep: float32): ptr float32 {.impl: "perlinsimplexnoise_getRegion".} =
  let count = sizeX * sizeY
  if count > 0:
    zeroMem(buffer, int(count) * 4)
  var amp = 1.0'f32
  var freq = 1.0'f32
  for i in 0 ..< self.levels:
    let f = amp * freq
    self.noises[i].add(buffer, origin.x, origin.y, sizeX, sizeY,
      scale.x * f, f * scale.y, 0.55'f32 / amp)
    freq = freq * scaleStep
    amp = amp * amplitudeStep
  buffer

proc getRegion(self: PerlinSimplexNoise, buffer: ptr float32, origin: Vec3, sizeX: int32, sizeY: int32, sizeZ: int32, scale: Vec3): ptr float32 {.impl: "perlinsimplexnoise_getRegionV2".} =
  let count = sizeY * sizeZ * sizeX
  if count > 0:
    zeroMem(buffer, int(count) * 4)
  var f = 1.0'f32
  for i in 0 ..< self.levels:
    self.noises[i].add(buffer, origin, sizeX, sizeY, sizeZ,
      Vec3(x: scale.x * f, y: scale.y * f, z: scale.z * f), 0.55'f32 / f)
    f = f * 0.5'f32
  buffer
