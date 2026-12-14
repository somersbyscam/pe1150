import api

proc construct(self: RareBiomeSpotLayer, seedMixup: uint32, parent: Layer) {.impl: "rarebiomespotlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: RareBiomeSpotLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "rarebiomespotlayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      self.initRandom(int64(x + i), int64(j + z))
      var c = front[(j + 1) * pw + i + 1]
      if self.nextRandom(57) == 0:
        if c == Biome.plains.id:
          c = c + 0x80
      back[j * width + i] = c
  data.swap()

proc destruct(self: RareBiomeSpotLayer) {.impl: "rarebiomespotlayer_destruct".} =
  discard
