import api

proc construct(self: AddSnowLayer, seedMixup: uint32, parent: Layer) {.impl: "addsnowlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: AddSnowLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "addsnowlayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      let c = front[(j + 1) * pw + i + 1]
      self.initRandom(int64(x + i), int64(j + z))
      if c == 0:
        back[j * width + i] = 0
      else:
        let r = self.nextRandom(6)
        var v = int32(r < 2) * 2 + 1
        if r == 0: v = 4
        back[j * width + i] = v
  data.swap()

proc destruct(self: AddSnowLayer) {.impl: "addsnowlayer_destruct".} =
  discard
