import api

func seeded(seed: uint32): Random =
  result.seed = seed
  result.mt[0] = seed
  for i in 1 ..< 624:
    result.mt[i] = 1812433253'u32 * (result.mt[i - 1] xor (result.mt[i - 1] shr 30)) + uint32(i)
  result.mti = 624
  result.initedIdx = 624
func unitFloat(r: var Random): float32 =
  float32(float64(r.genrand_int32()) * 2.3283064365386963e-10)

func trunc32(v: float32): int32 =
  if v >= -2147483648'f32 and v < 2147483648'f32: ftoi(v) else: int32.low

func cellFrac(v: float32, cell: var int32): float32 =
  var i = trunc32(v)
  if float32(i) > v: i = i -% 1
  cell = i and 0xff
  v - float32(i)

func fadePoly(t: float32): float32 =
  ((t * 6.0'f32 + -15.0'f32) * t + 10.0'f32) * (t * t)

func fade(t: float32): float32 =
  fadePoly(t) * t

func gradUV(hash: int32, x, y, z: float32): tuple[u, v: float32] =
  let h = cast[uint32](hash) and 15'u32
  var u = if h < 8'u32: x else: y
  var v = if h < 4'u32: y elif (h or 2'u32) == 14'u32: x else: z
  if (hash and 1) != 0: u = -u
  if (hash and 2) != 0: v = -v
  (u, v)

func corner(h0, h1: int32, x0, x1, y, z: float32, fadeX: float32): float32 =
  let (u0, v0) = gradUV(h0, x0, y, z)
  let (u1, v1) = gradUV(h1, x1, y, z)
  let g0 = v0 + u0
  ((u1 - g0) + v1) * fadeX + g0

func flatUV(hash: int32, x, z: float32, mulU: bool): tuple[u, v: float32] =
  let h = cast[uint32](hash) and 15'u32
  var u: float32
  if mulU: u = float32(int32((not (cast[uint32](hash) shr 3)) and 1'u32)) * x
  else: u = if h < 8'u32: x else: 0.0'f32
  var v = 0.0'f32
  if h >= 4'u32: v = if (h or 2'u32) == 14'u32: x else: z
  if (hash and 1) != 0: u = -u
  if (hash and 2) != 0: v = -v
  (u, v)

proc construct(self: var ImprovedNoise) {.impl: "improvednoise_construct".} =
  self.origin = Vec3()
  var r = seeded(1)
  self.init(r)

proc init(self: var ImprovedNoise, random: var Random) {.impl: "improvednoise_init".} =
  self.origin.x = unitFloat(random) * 256.0'f32
  self.origin.y = unitFloat(random) * 256.0'f32
  self.origin.z = unitFloat(random) * 256.0'f32
  for i in 0 ..< 256:
    self.perm[i] = int32(i)
  for i in 0 ..< 256:
    let j = i + int(random.genrand_int32() mod uint32(256 - i))
    swap(self.perm[i], self.perm[j])
    self.perm[i + 256] = self.perm[i]

proc construct(self: var ImprovedNoise, random: var Random) {.impl: "improvednoise_constructV2".} =
  self.origin = Vec3()
  self.init(random)

proc noise(self: ImprovedNoise, p: Vec3): float32 {.impl: "improvednoise_noise".} =
  var xi, yi, zi: int32
  var f: Vec3
  f.x = cellFrac(self.origin.x + p.x, xi)
  let fadeX = fade(f.x)
  f.y = cellFrac(self.origin.y + p.y, yi)
  let fadeY = fade(f.y)
  f.z = cellFrac(self.origin.z + p.z, zi)
  let polyZ = fadePoly(f.z)
  var o0, o1, o2, o3: float32
  self.blendCubeCorners(f, xi, yi, zi, fadeX, o0, o1, o2, o3)
  let l = (o1 - o0) * fadeY + o0
  let t = (o3 - o2) * fadeY

  ((o2 - l) + t) * polyZ * f.z + l

proc calcValues(T: typedesc[ImprovedNoise], v: float32, cell: var int32, faded: var float32): float32 {.impl: "improvednoise_calcValues".} =
  result = cellFrac(v, cell)
  faded = fade(result)

proc blendCubeCorners(self: ImprovedNoise, p: Vec3, xi: int32, yi: int32, zi: int32, fadeX: float32, o0: var float32, o1: var float32, o2: var float32, o3: var float32) {.impl: "improvednoise_blendCubeCorners".} =
  let a = self.perm[xi] + yi
  let aa = self.perm[a] + zi
  let ab = self.perm[a + 1] + zi
  let b = yi + self.perm[xi + 1]
  let ba = self.perm[b] + zi
  let bb = zi + self.perm[b + 1]
  let x = p.x
  let y = p.y
  let z = p.z
  let xm = x + -1.0'f32
  o0 = corner(self.perm[aa], self.perm[ba], x, xm, y, z, fadeX)
  let ym = y + -1.0'f32
  o1 = corner(self.perm[ab], self.perm[bb], x, xm, ym, z, fadeX)
  let zm = z + -1.0'f32
  o2 = corner(self.perm[aa + 1], self.perm[ba + 1], x, xm, y, zm, fadeX)
  o3 = corner(self.perm[ab + 1], self.perm[bb + 1], x, xm, ym, zm, fadeX)

proc lerp(T: typedesc[ImprovedNoise], t: float32, a: float32, b: float32): float32 {.impl: "improvednoise_lerp".} =
  (b - a) * t + a

proc grad2(T: typedesc[ImprovedNoise], hash: int32, x: float32, z: float32): float32 {.impl: "improvednoise_grad2".} =
  let h = cast[uint32](hash)
  var u = float32((not (h shr 3)) and 1'u32) * x
  var v = 0'f32
  if (h and 15'u32) >= 4'u32:
    v = if ((h and 15'u32) or 2'u32) == 14'u32: x else: z
  if (h and 1'u32) != 0'u32:
    u = -u
  if (h and 2'u32) != 0'u32:
    v = -v
  u + v

proc grad(T: typedesc[ImprovedNoise], hash: int32, p: Vec3): float32 {.impl: "improvednoise_grad".} =
  let h = cast[uint32](hash)
  let low = h and 15'u32
  var u = if low < 8'u32: p.x else: p.y
  var v = p.y
  if low >= 4'u32:
    v = if (low or 2'u32) == 14'u32: p.x else: p.z
  if (h and 1'u32) != 0'u32:
    u = -u
  if (h and 2'u32) != 0'u32:
    v = -v
  u + v

proc getValue(self: ImprovedNoise, p: Vec3): float32 {.impl: "improvednoise_getValue".} =
  self.noise(p)

proc readArea(self: ImprovedNoise, buffer: ptr float32, origin: Vec3, sizeX: int32, sizeY: int32, sizeZ: int32, scale: Vec3, amplitude: float32) {.impl: "improvednoise_readArea".} =
  let buf = cast[ptr UncheckedArray[float32]](buffer)
  let inv = 1.0'f32 / amplitude
  if sizeY == 1:
    if sizeX <= 0:
      return
    let stride = if sizeZ < 0: 0 else: int(sizeZ)
    var row = 0
    var i = 0'i32
    while true:
      if sizeZ > 0:
        var xi: int32
        let fx = cellFrac((float32(i) + origin.x) * scale.x + self.origin.x, xi)
        let fadeX = fade(fx)
        let fxm = fx + -1.0'f32
        let a = self.perm[self.perm[xi]]
        let b = self.perm[self.perm[xi + 1]]
        var k = 0'i32
        while true:
          var zi: int32
          let fz = cellFrac((float32(k) + origin.z) * scale.z + self.origin.z, zi)
          let (u1, v1) = flatUV(self.perm[a + zi], fx, fz, true)
          let (u2, v2) = flatUV(self.perm[b + zi], fxm, fz, false)
          let fzm = fz + -1.0'f32
          let (u3, v3) = flatUV(self.perm[a + zi + 1], fx, fzm, false)
          let (u4, v4) = flatUV(self.perm[b + zi + 1], fxm, fzm, false)
          let g1 = v1 + u1
          let o0 = ((u2 - g1) + v2) * fadeX + g1
          let fadeZ = fz * ((fz * fz) * ((fz * 6.0'f32 + -15.0'f32) * fz + 10.0'f32))
          let g3 = v3 + u3
          let t = ((u4 - g3) + v4) * fadeX

          let r = fadeZ * ((g3 - o0) + t) + o0
          buf[row + int(k)] = r * inv + buf[row + int(k)]
          k = k +% 1
          if k == sizeZ: break
      i = i +% 1
      row += stride
      if i == sizeX: break
    return
  if sizeX <= 0:
    return
  var o0, o1, o2, o3: float32
  var lastY = -1'i32
  var base = 0
  var i = 0'i32
  while true:
    if sizeZ > 0 and sizeY > 0:
      var xi: int32
      let fx = cellFrac((float32(i) + origin.x) * scale.x + self.origin.x, xi)
      let fadeX = fade(fx)
      var k = 0'i32
      while true:
        var zi: int32
        let fz = cellFrac((float32(k) + origin.z) * scale.z + self.origin.z, zi)
        let fadeZ = fade(fz)
        let col = base + int(k) * int(sizeY)
        var j = 0'i32
        while true:
          var yi: int32
          let fy = cellFrac((float32(j) + origin.y) * scale.y + self.origin.y, yi)
          let fadeY = fade(fy)

          if j == 0 or yi != lastY:
            self.blendCubeCorners(Vec3(x: fx, y: fy, z: fz), xi, yi, zi, fadeX, o0, o1, o2, o3)
            lastY = yi
          let l = (o1 - o0) * fadeY + o0
          let t = (o3 - o2) * fadeY
          let r = ((o2 - l) + t) * fadeZ + l
          buf[col + int(j)] = r * inv + buf[col + int(j)]
          j = j +% 1
          if j == sizeY: break
        k = k +% 1
        if k == sizeZ: break
      base += int(sizeZ) * int(sizeY)
    i = i +% 1
    if i == sizeX: break

proc hashCode(self: ImprovedNoise): int32 {.impl: "improvednoise_hashCode".} =
  result = 0x1267
  for i in 0 ..< 512:
    result = result *% 0x25 +% self.perm[i]
