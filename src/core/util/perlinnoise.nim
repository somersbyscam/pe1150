import api

func seeded(seed: uint32): Random =
  result.seed = seed
  result.mt[0] = seed
  for i in 1 ..< 624:
    result.mt[i] = 1812433253'u32 * (result.mt[i - 1] xor (result.mt[i - 1] shr 30)) + uint32(i)
  result.mti = 624
  result.initedIdx = 624
proc init(self: var PerlinNoise, random: var Random) {.impl: "perlinnoise_init".} =
  self.noises.setLen(int(cast[uint32](self.levels)))
  for n in self.noises.mitems:
    n.init(random)

proc destruct(self: var PerlinNoise) {.impl: "perlinnoise_destruct".} =
  discard

proc construct(self: var PerlinNoise, levels: int32) {.impl: "perlinnoise_construct".} =
  self.levels = levels
  self.minLevel = 0
  self.noises = @[]
  var r: Random
  r.construct()
  self.init(r)

proc construct(self: var PerlinNoise, seed: uint32, levels: int32, minLevel: int32) {.impl: "perlinnoise_constructV2".} =
  self.levels = levels
  self.minLevel = minLevel
  self.noises = @[]
  var r = seeded(seed)
  self.init(r)

proc construct(self: var PerlinNoise, random: var Random, levels: int32, minLevel: int32) {.impl: "perlinnoise_constructV3".} =
  self.levels = levels
  self.minLevel = minLevel
  self.noises = @[]
  self.init(random)

proc getValue(self: PerlinNoise, p: Vec3): float32 {.impl: "perlinnoise_getValue".} =
  var scale = 1.0'f32
  var i = 0'i32
  while i < self.minLevel:
    inc i
    scale = scale * 0.5'f32
  while i < self.levels:
    let v = self.noises[i].getValue(Vec3(x: p.x * scale, y: p.y * scale, z: p.z * scale))
    result = result + v / scale
    scale = scale * 0.5'f32
    inc i

proc getRegion(self: PerlinNoise, buffer: ptr float32, origin: Vec3, sizeX: int32, sizeY: int32, sizeZ: int32, scale: Vec3) {.impl: "perlinnoise_getRegion".} =
  let count = sizeY * sizeZ * sizeX
  if count > 0:
    zeroMem(buffer, int(count) * 4)
  var f = 1.0'f32
  var i = 0'i32
  while i < self.minLevel:
    f = f * 0.5'f32
    inc i
  while i < self.levels:
    self.noises[i].readArea(buffer, origin, sizeX, sizeY, sizeZ,
      Vec3(x: scale.x * f, y: scale.y * f, z: scale.z * f), f)
    f = f * 0.5'f32
    inc i

proc getRegion(self: PerlinNoise, buffer: ptr float32, origin: Vec2, sizeX: int32, sizeZ: int32, scale: Vec2, unused: float32) {.impl: "perlinnoise_getRegionV2".} =
  let org = Vec3(x: origin.x, y: 10.0'f32, z: origin.y)
  let sx = scale.x
  let sz = scale.y
  let count = sizeX * sizeZ
  if count > 0:
    zeroMem(buffer, int(count) * 4)
  var f = 1.0'f32
  var i = 0'i32
  while i < self.minLevel:
    f = f * 0.5'f32
    inc i
  while i < self.levels:
    self.noises[i].readArea(buffer, org, sizeX, 1, sizeZ, Vec3(x: f * sx, y: f, z: f * sz), f)
    f = f * 0.5'f32
    inc i

proc hashCode(self: PerlinNoise): int32 {.impl: "perlinnoise_hashCode".} =
  result = 0x1267
  for i in 0 ..< self.levels:
    result = result *% self.noises[i].hashCode()
