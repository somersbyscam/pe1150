import api

proc construct(self: RiverInitLayer, seedMixup: uint32, parent: Layer) {.impl: "riverinitlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: RiverInitLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "riverinitlayer_fillArea".} =
  self.parent.fillArea(data, x, z, width, height)
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      self.initRandom(int64(x + i), int64(j + z))
      var v: int32 = 0
      if front[j * width + i] > 0:
        v = self.nextRandom(299999) + 2
      back[j * width + i] = v
  data.swap()

proc destruct(self: RiverInitLayer) {.impl: "riverinitlayer_destruct".} =
  discard
