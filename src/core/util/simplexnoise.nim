import api

const
  grad3: array[12, tuple[x, y, z: float32]] = [
    (1.0'f32, 1.0'f32, 0.0'f32), (-1.0'f32, 1.0'f32, 0.0'f32), (1.0'f32, -1.0'f32, 0.0'f32),
    (-1.0'f32, -1.0'f32, 0.0'f32), (1.0'f32, 0.0'f32, 1.0'f32), (-1.0'f32, 0.0'f32, 1.0'f32),
    (1.0'f32, 0.0'f32, -1.0'f32), (-1.0'f32, 0.0'f32, -1.0'f32), (0.0'f32, 1.0'f32, 1.0'f32),
    (0.0'f32, -1.0'f32, 1.0'f32), (0.0'f32, 1.0'f32, -1.0'f32), (0.0'f32, -1.0'f32, -1.0'f32)]
  simplexF2 = 0.3660253882408142'f32
  simplexG2 = 0.21132487058639526'f32
  simplexF3 = 0.3333333432674408'f32
  simplexG3 = 0.1666666716337204'f32

func unitFloat(r: var Random): float32 =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

func fastFloor(v: float32): int32 =
  result = if v >= -2147483648'f32 and v < 2147483648'f32: ftoi(v) else: int32.low
  if not (v > 0.0'f32):
    result = result -% 1

func corner2(g: int32, x, y, t: float32): float32 =
  let t2 = t * t
  let d = grad3[g].y * y + grad3[g].x * x
  (d * t2) * t2

func corner3(g: int32, x, y, z, t: float32): float32 =
  let t2 = t * t
  let d = (grad3[g].z * z + grad3[g].x * x) + grad3[g].y * y
  (d * t2) * t2

proc construct(self: var SimplexNoise, random: var Random) {.impl: "simplexnoise_construct".} =
  self.origin.z = unitFloat(random) * 256.0'f32
  self.origin.y = unitFloat(random) * 256.0'f32
  self.origin.x = unitFloat(random) * 256.0'f32
  for i in 0 ..< 256:
    self.perm[i] = int32(i)
  for i in 0 ..< 256:
    let j = i + int(random.genrand_int32() mod uint32(256 - i))
    swap(self.perm[i], self.perm[j])
    self.perm[i + 256] = self.perm[i]

proc getValue(self: SimplexNoise, p: Vec2): float32 {.impl: "simplexnoise_getValue".} =
  let px = p.x
  let py = p.y
  let s = (py + px) * simplexF2
  let i = fastFloor(s + px)
  let j = fastFloor(s + py)
  let t = float32(i +% j) * simplexG2
  let x0 = (t - float32(i)) + px
  let y0 = (t - float32(j)) + py
  let i1 = if x0 > y0: 1'i32 else: 0'i32
  let j1 = i1 xor 1
  let x1 = (x0 - float32(i1)) + simplexG2
  let y1 = (y0 - float32(j1)) + simplexG2
  let last = (simplexG2 + simplexG2) + -1.0'f32
  let x2 = x0 + last
  let y2 = y0 + last
  let ii = i and 255
  let jj = j and 255
  var n0, n1, n2: float32
  let t0 = (0.5'f32 - x0 * x0) - y0 * y0
  if t0 >= 0.0'f32:
    n0 = corner2(self.perm[ii + self.perm[jj]] mod 12, x0, y0, t0)
  let t1 = (0.5'f32 - x1 * x1) - y1 * y1
  if t1 >= 0.0'f32:
    n1 = corner2(self.perm[ii + i1 + self.perm[jj + j1]] mod 12, x1, y1, t1)
  let t2 = (0.5'f32 - x2 * x2) - y2 * y2
  if t2 >= 0.0'f32:
    n2 = corner2(self.perm[ii + 1 + self.perm[jj + 1]] mod 12, x2, y2, t2)
  ((n1 + n0) + n2) * 70.0'f32

proc getValue(self: SimplexNoise, p: Vec3): float32 {.impl: "simplexnoise_getValueV2".} =
  let s = ((p.x + p.z) + p.y) * simplexF3
  let i = fastFloor(s + p.x)
  let j = fastFloor(s + p.y)
  let k = fastFloor(s + p.z)
  let t = float32(i +% j +% k) * simplexG3
  let x0 = (t - float32(i)) + p.x
  let y0 = (t - float32(j)) + p.y
  let z0 = (t - float32(k)) + p.z
  var i1, j1, k1: int32
  var i2, j2, k2: int32
  if x0 >= y0:
    if y0 >= z0:
      i1 = 1; i2 = 1; j2 = 1
    elif x0 >= z0:
      i1 = 1; i2 = 1; k2 = 1
    else:
      k1 = 1; i2 = 1; k2 = 1
  elif y0 >= z0:
    j1 = 1
    if x0 >= z0:
      i2 = 1; j2 = 1
    else:
      j2 = 1; k2 = 1
  else:
    k1 = 1; j2 = 1; k2 = 1
  let x1 = (x0 - float32(i1)) + simplexG3
  let y1 = (y0 - float32(j1)) + simplexG3
  let z1 = (z0 - float32(k1)) + simplexG3
  let x2 = (x0 - float32(i2)) + simplexF3
  let y2 = (y0 - float32(j2)) + simplexF3
  let z2 = (z0 - float32(k2)) + simplexF3
  let x3 = x0 + -0.5'f32
  let y3 = y0 + -0.5'f32
  let z3 = z0 + -0.5'f32
  let ii = i and 255
  let jj = j and 255
  let kk = k and 255
  var n0, n1, n2, n3: float32
  let t0 = (0.6'f32 - x0 * x0) - (z0 * z0 + y0 * y0)
  if t0 >= 0.0'f32:
    n0 = corner3(self.perm[ii + self.perm[jj + self.perm[kk]]] mod 12, x0, y0, z0, t0)
  let t1 = (0.6'f32 - x1 * x1) - (z1 * z1 + y1 * y1)
  if t1 >= 0.0'f32:
    n1 = corner3(self.perm[ii + i1 + self.perm[jj + j1 + self.perm[kk + k1]]] mod 12, x1, y1, z1, t1)
  let t2 = (0.6'f32 - x2 * x2) - (z2 * z2 + y2 * y2)
  if t2 >= 0.0'f32:
    n2 = corner3(self.perm[ii + i2 + self.perm[jj + j2 + self.perm[kk + k2]]] mod 12, x2, y2, z2, t2)
  let t3 = (0.6'f32 - x3 * x3) - (z3 * z3 + y3 * y3)
  if t3 >= 0.0'f32:
    n3 = corner3(self.perm[ii + 1 + self.perm[jj + 1 + self.perm[kk + 1]]] mod 12, x3, y3, z3, t3)
  (((n1 + n0) + n2) + n3) * 32.0'f32

proc add(self: SimplexNoise, buffer: ptr float32, x: float32, y: float32, sizeX: int32, sizeY: int32, scaleX: float32, scaleY: float32, amplitude: float32) {.impl: "simplexnoise_add".} =
  if sizeY == 0 or sizeX == 0:
    return
  let buf = cast[ptr UncheckedArray[float32]](buffer)
  var idx = 0
  for j in 0 ..< sizeY:
    for i in 0 ..< sizeX:
      let p = Vec2(x: (float32(i) + x) * scaleX + self.origin.x,
                   y: (float32(j) + y) * scaleY + self.origin.y)
      buf[idx] = self.getValue(p) * amplitude + buf[idx]
      inc idx

proc add(self: SimplexNoise, buffer: ptr float32, origin: Vec3, sizeX: int32, sizeY: int32, sizeZ: int32, scale: Vec3, amplitude: float32) {.impl: "simplexnoise_addV2".} =
  if sizeX == 0 or sizeZ == 0:
    return
  let buf = cast[ptr UncheckedArray[float32]](buffer)
  var base = 0
  var i = 0'i32
  while true:
    if sizeY != 0:
      let px = (float32(i) + origin.x) * scale.x + self.origin.x
      var k = 0'i32
      while true:
        let pz = (float32(k) + origin.z) * scale.z + self.origin.z
        let col = base + int(k) * int(sizeY)
        var j = 0'i32
        while true:
          let py = (float32(j) + origin.y) * scale.y + self.origin.y
          let v = self.getValue(Vec3(x: px, y: py, z: pz))
          buf[col + int(j)] = v * amplitude + buf[col + int(j)]
          j = j +% 1
          if j == sizeY: break
        k = k +% 1
        if k == sizeZ: break
      base += int(sizeZ) * int(sizeY)
    i = i +% 1
    if i == sizeX: break
