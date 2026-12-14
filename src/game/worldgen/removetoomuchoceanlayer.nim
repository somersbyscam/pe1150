import api

proc construct(self: RemoveTooMuchOceanLayer, seedMixup: uint32, parent: Layer) {.impl: "removetoomuchoceanlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: RemoveTooMuchOceanLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "removetoomuchoceanlayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      let right = front[(j + 1) * pw + i + 2]
      let up = front[j * pw + i + 1]
      let left = front[(j + 1) * pw + i]
      let c = front[(j + 1) * pw + i + 1]
      let down = front[(j + 2) * pw + i + 1]
      back[j * width + i] = c
      self.initRandom(int64(x + i), int64(j + z))
      if right == 0 and up == 0 and left == 0 and down == 0 and c == 0:
        if self.nextRandom(2) == 0:
          back[j * width + i] = 1
  data.swap()

proc destruct(self: RemoveTooMuchOceanLayer) {.impl: "removetoomuchoceanlayer_destruct".} =
  discard
