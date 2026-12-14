import api
import game/worldgen/worldgentypes

proc construct(self: LargeFeature) {.impl: "largefeature_construct".} =
  self.radius = 8

proc destruct(self: LargeFeature) {.impl: "largefeature_destruct".} =
  discard

proc apply(self: LargeFeature, chunk: LevelChunk, dimension: Dimension, random: var Random) {.impl: "largefeature_apply".} =
  let radius = self.radius
  random.setSeed(dimension.getBiomes().getLocal().seed)
  let a = random.genrand_int32() shr 1 or 1
  let b = random.genrand_int32() shr 1 or 1
  let pos = chunk.getPosition()
  if pos.x - radius <= pos.x + radius:
    var x = pos.x - radius
    while true:
      if pos.z - radius <= pos.z + radius:
        var z = pos.z - radius
        while true:
          random.setSeed((cast[uint32](z) * b + cast[uint32](x) * a) xor dimension.getBiomes().getLocal().seed)
          self.addFeature(chunk, dimension, random, x, z)
          let more = z < pos.z + radius
          z = z + 1
          if not more: break
      let more = x < pos.x + radius
      x = x + 1
      if not more: break

proc setupChunkSeed(T: typedesc[LargeFeature], seed: uint32, random: var Random, x: int32, z: int32) {.impl: "largefeature_setupChunkSeed".} =
  random.setSeed(seed)
  let a = random.genrand_int32() shr 1
  let b = random.genrand_int32() shr 1
  random.setSeed((a * cast[uint32](x)) xor seed xor (b * cast[uint32](z)))
