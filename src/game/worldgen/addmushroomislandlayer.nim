import api

proc construct(self: AddMushroomIslandLayer, seedMixup: uint32, parent: Layer) {.impl: "addmushroomislandlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: AddMushroomIslandLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "addmushroomislandlayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      let ur = front[j * pw + i + 2]
      let dr = front[(j + 2) * pw + i + 2]
      let ul = front[j * pw + i]
      let c = front[(j + 1) * pw + i + 1]
      let dl = front[(j + 2) * pw + i]
      self.initRandom(int64(x + i), int64(j + z))
      if ur == 0 and ul == 0 and dl == 0 and dr == 0 and c == 0 and self.nextRandom(100) == 0:
        back[j * width + i] = Biome.mushroomIsland.id
      else:
        back[j * width + i] = c
  data.swap()

proc destruct(self: AddMushroomIslandLayer) {.impl: "addmushroomislandlayer_destruct".} =
  discard
