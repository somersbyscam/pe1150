import api

proc construct(self: RiverLayer, seedMixup: uint32, parent: Layer) {.impl: "riverlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

func riverFilter(v: int32): int32 {.inline.} =
  if v < 2: v else: (v and 1) or 2

proc fillArea(self: RiverLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "riverlayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      let right = riverFilter(front[(j + 1) * pw + i + 2])
      let up = riverFilter(front[j * pw + i + 1])
      let down = riverFilter(front[(j + 2) * pw + i + 1])
      let left = riverFilter(front[(j + 1) * pw + i])
      let c = riverFilter(front[(j + 1) * pw + i + 1])
      if c == down and c == right and c == left and c == up:
        back[j * width + i] = -1
      else:
        back[j * width + i] = Biome.river.id
  data.swap()

proc riverFilter(self: RiverLayer, value: int32): int32 {.impl: "riverlayer_riverFilter".} =
  if value < 2: value else: (value and 1) or 2

proc destruct(self: RiverLayer) {.impl: "riverlayer_destruct".} =
  discard
