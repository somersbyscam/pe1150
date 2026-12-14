import api

proc construct(self: SmoothLayer, seedMixup: uint32, parent: Layer) {.impl: "smoothlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: SmoothLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "smoothlayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      var v = front[(j + 1) * pw + i]
      let right = front[(j + 1) * pw + i + 2]
      let up = front[j * pw + i + 1]
      let down = front[(j + 2) * pw + i + 1]
      if v == right and up == down:
        self.initRandom(int64(x + i), int64(j + z))
        if self.nextRandom(2) != 0:
          v = up
      else:
        if v != right:
          v = front[(j + 1) * pw + i + 1]
        if up == down:
          v = up
      back[j * width + i] = v
  data.swap()

proc destruct(self: SmoothLayer) {.impl: "smoothlayer_destruct".} =
  discard
