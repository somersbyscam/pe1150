import api

proc construct(self: IslandLayer, seedMixup: uint32) {.impl: "islandlayer_construct".} =
  construct(Layer(self), seedMixup)

proc fillArea(self: IslandLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "islandlayer_fillArea".} =
  let back = cast[ptr UncheckedArray[int32]](data.back)
  if height != 0 and width != 0:
    for j in 0'i32 ..< height:
      for i in 0'i32 ..< width:
        self.initRandom(int64(x + i), int64(j + z))
        back[j * width + i] = int32(self.nextRandom(10) == 0)
  if x < 1 and -width < x and z < 1 and -height < z:
    back[-z * width - x] = 1
  data.swap()

proc destruct(self: IslandLayer) {.impl: "islandlayer_destruct".} =
  discard
