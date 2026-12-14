import api

proc construct(self: VoronoiZoom, seedMixup: uint32, parent: Layer) {.impl: "voronoizoom_construct".} =
  construct(Layer(self), seedMixup)
  self.parent = parent

proc fillArea(self: VoronoiZoom, data: var LayerData, x: int32, z: int32, width: int32, height: int32) {.impl: "voronoizoom_fillArea".} =
  const
    k = -0.0035156249068677425'f32
    a = 1.7999999523162842'f32
    b = -2.200000047683716'f32
  let px = ashr(x - 2, 2)
  let pz = ashr(z - 2, 2)
  let hw = ashr(width, 2)
  let hh = ashr(height, 2)
  let pw = hw + 2
  self.parent.fillArea(data, px, pz, pw, hh + 2)
  let stride = int(hw) * 4 + 4
  var tmp = newSeq[int32](max(1024, stride * (int(hh) * 4 + 5) + 4))
  if hh != -1:
    for j in 0'i32 .. hh:
      if hw > -1:
        var front = cast[ptr UncheckedArray[int32]](data.front)
        let z0 = (j + pz) * 4
        let z1 = z0 + 4
        var ul = front[j * pw]
        var dl = front[(j + 1) * pw]
        for i in 0'i32 .. hw:
          let x0 = (i + px) * 4
          let x1 = x0 + 4
          self.initRandom(int64(x0), int64(z0))
          let r8 = self.nextRandom(1024)
          let r9 = self.nextRandom(1024)
          self.initRandom(int64(x1), int64(z0))
          let r10 = self.nextRandom(1024)
          let r11 = self.nextRandom(1024)
          self.initRandom(int64(x0), int64(z1))
          let r12 = self.nextRandom(1024)
          let r13 = self.nextRandom(1024)
          self.initRandom(int64(x1), int64(z1))
          let r14 = self.nextRandom(1024)
          let r15 = self.nextRandom(1024)
          front = cast[ptr UncheckedArray[int32]](data.front)
          let ur = front[i + 1 + j * pw] and 0xff
          let dr = front[i + 1 + (j + 1) * pw] and 0xff
          for yy in 0 ..< 4:
            let fy = float32(yy)
            let y00 = float32(r9) * k + a + fy
            let y10 = float32(r11) * k + a + fy
            let y01 = float32(r13) * k + b + fy
            let y11 = fy + (float32(r15) * k + b)
            for xx in 0 ..< 4:
              let fx = float32(xx)
              var t = float32(r8) * k + a + fx
              let d00 = t * t + y00 * y00
              t = float32(r10) * k + b + fx
              let d10 = t * t + y10 * y10
              t = float32(r12) * k + a + fx
              let d01 = t * t + y01 * y01
              t = fx + (float32(r14) * k + b)
              let d11 = t * t + y11 * y11
              var v: int32
              if d11 <= d00 or d10 <= d00 or d01 <= d00:
                if d11 <= d10 or d00 <= d10 or d01 <= d10:
                  if d11 <= d01 or d00 <= d01 or d10 <= d01:
                    v = dr
                  else:
                    v = dl
                else:
                  v = ur
              else:
                v = ul
              tmp[(int(j) * 4 + yy) * stride + int(i) * 4 + xx] = v
          ul = ur
          dl = dr
  let back = cast[ptr UncheckedArray[int32]](data.back)
  var off = int(cast[uint32](z - 2) and 3) * stride
  for j in 0 ..< int(height):
    let s = off or int(cast[uint32](x - 2) and 3)
    for i in 0 ..< int(width):
      back[j * int(width) + i] = tmp[s + i]
    off += stride
  data.swap()

proc destruct(self: VoronoiZoom) {.impl: "voronoizoom_destruct".} =
  discard
