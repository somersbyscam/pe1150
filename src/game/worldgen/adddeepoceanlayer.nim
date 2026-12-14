import api

proc construct(self: AddDeepOceanLayer, seedMixup: uint32, parent: Layer) {.impl: "adddeepoceanlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: AddDeepOceanLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "adddeepoceanlayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      let c = front[(j + 1) * pw + i + 1]
      var n = 0
      if front[j * pw + i + 1] == 0: inc n
      if front[(j + 1) * pw + i + 2] == 0: inc n
      if front[(j + 1) * pw + i] == 0: inc n
      if front[(j + 2) * pw + i + 1] == 0: inc n
      if c == 0 and n > 3:
        back[j * width + i] = Biome.deepOcean.id
      else:
        back[j * width + i] = c
  data.swap()

proc destruct(self: AddDeepOceanLayer) {.impl: "adddeepoceanlayer_destruct".} =
  discard
