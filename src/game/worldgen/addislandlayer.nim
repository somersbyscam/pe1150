import api

proc construct(self: AddIslandLayer, seedMixup: uint32, parent: Layer) {.impl: "addislandlayer_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: AddIslandLayer, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "addislandlayer_fillArea".} =
  self.parent.fillArea(data, x - 1, z - 1, width + 2, height + 2)
  let pw = width + 2
  let front = cast[ptr UncheckedArray[int32]](data.front)
  let back = cast[ptr UncheckedArray[int32]](data.back)
  for j in 0'i32 ..< height:
    for i in 0'i32 ..< width:
      var ul = front[j * pw + i]
      let ur = front[j * pw + i + 2]
      let dl = front[(j + 2) * pw + i]
      let dr = front[(j + 2) * pw + i + 2]
      var c = front[(j + 1) * pw + i + 1]
      self.initRandom(int64(x + i), int64(j + z))
      let o = j * width + i
      if c == 0:
        if ur == 0 and ul == 0 and dl == 0 and dr == 0:
          back[o] = c
          continue
        var cnt: int32 = 1
        c = 1
        if ul != 0:
          if self.nextRandom(1) != 0:
            ul = 1
          cnt = 2
          c = ul
        if ur != 0:
          let n = cnt
          inc cnt
          if self.nextRandom(n) == 0: c = ur
        if dl != 0:
          let n = cnt
          inc cnt
          if self.nextRandom(n) == 0: c = dl
        if dr != 0 and self.nextRandom(cnt) == 0:
          c = dr
        if self.nextRandom(3) != 0:
          back[o] = if c == 4: 4 else: 0
        else:
          back[o] = c
      elif c < 1 or (ul != 0 and ur != 0 and dl != 0 and dr != 0):
        back[o] = c
      else:
        if self.nextRandom(5) != 0:
          back[o] = c
        else:
          back[o] = if c == 4: 4 else: 0
  data.swap()

proc destruct(self: AddIslandLayer) {.impl: "addislandlayer_destruct".} =
  discard
