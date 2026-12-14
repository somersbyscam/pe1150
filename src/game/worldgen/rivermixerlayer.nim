import api

proc construct(self: RiverMixerLayer, seedMixup: uint32, biomes: Layer, rivers: Layer) {.impl: "rivermixerlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.biomes = biomes
  self.rivers = rivers

proc init(self: RiverMixerLayer, seed: int64) {.impl: "rivermixerlayer_init".} =
  self.biomes.init(seed)
  self.rivers.init(seed)
  Layer_init(self, seed)

proc fillArea(self: RiverMixerLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "rivermixerlayer_fillArea".} =
  self.biomes.fillArea(data, x, z, width, height)
  var bufA: array[576, int32]
  var bufB: array[576, int32]
  var rd = LayerData(front: addr bufA[0], back: addr bufB[0])
  self.rivers.fillArea(rd, x, z, width, height)
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  let rv = cast[ptr UncheckedArray[int32]](rd.front)
  for o in 0 ..< int(height * width):
    let b = front[o]
    if b == Biome.ocean.id or b == Biome.deepOcean.id:
      back[o] = b
    elif rv[o] == Biome.river.id:
      if b == Biome.iceFlats.id:
        back[o] = Biome.frozenRiver.id
      elif b == Biome.mushroomIsland.id:
        back[o] = Biome.mushroomIslandShore.id
      elif b == Biome.mushroomIslandShore.id:
        back[o] = b
      else:
        back[o] = rv[o] and 0xff
    else:
      back[o] = b
  data.swap()

proc destruct(self: RiverMixerLayer) {.impl: "rivermixerlayer_destruct".} =
  discard
