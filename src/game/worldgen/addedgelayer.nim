import api

proc construct(self: AddEdgeLayer, seedMixup: uint32, parent: Layer, mode: AddEdgeLayerMode) {.impl: "addedgelayer_construct".} =
  construct(Layer(self), seedMixup)
  self.mode = mode
  self.parent = parent

proc fillArea(self: AddEdgeLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "addedgelayer_fillArea".} =
  if self.mode.int32 == 1:
    self.fillHeatIce(data, x, z, width, height)
  elif self.mode.int32 == 2:
    self.fillIntroduceSpecial(data, x, z, width, height)
  else:
    self.fillCoolWarm(data, x, z, width, height)

proc fillCoolWarm(self: AddEdgeLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "addedgelayer_fillCoolWarm".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      self.initRandom(int64(x + i), int64(j + z))
      var c = front[(j + 1) * pw + i + 1]
      if c == 1:
        let up = front[j * pw + i + 1]
        let left = front[(j + 1) * pw + i]
        let right = front[(j + 1) * pw + i + 2]
        let down = front[(j + 2) * pw + i + 1]
        c = int32(down == 4) + 1
        if left == 4 or right == 4 or up == 4 or down == 3 or left == 3 or right == 3 or up == 3:
          c = 2
      back[j * width + i] = c
  data.swap()

proc fillHeatIce(self: AddEdgeLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "addedgelayer_fillHeatIce".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      var c = front[(j + 1) * pw + i + 1]
      if c == 4:
        let up = front[j * pw + i + 1]
        let left = front[(j + 1) * pw + i]
        let right = front[(j + 1) * pw + i + 2]
        let down = front[(j + 2) * pw + i + 1]
        c = int32(cast[uint32](down - 1) > 1) + 3
        if left == 2 or right == 2 or up == 2 or left == 1 or right == 1 or up == 1:
          c = 3
      back[j * width + i] = c
  data.swap()

proc fillIntroduceSpecial(self: AddEdgeLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "addedgelayer_fillIntroduceSpecial".} =
  self.parent.fillArea(data, x, z, width, height)
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      self.initRandom(int64(x + i), int64(j + z))
      let v = cast[uint32](front[j * width + i])
      var r = 0'u32
      if v != 0:
        r = v
        if self.nextRandom(13) == 0:
          let n = self.nextRandom(15)
          r = (cast[uint32](n * 0x100 + 0x100) and 0xf00'u32) or v
      back[j * width + i] = cast[int32](r)
  data.swap()

proc destruct(self: AddEdgeLayer) {.impl: "addedgelayer_destruct".} =
  discard
