import gamemath
import api

proc nextUnit(random: var Random): float32 =
  float32(float64(random.genrand_int32()) * 2.3283064365386963e-10)

proc sinTable(angle: float32): float32 =
  Math.mSin[ftoi(angle) and 0xffff]

proc buildStarsMesh(T: typedesc[PrefabMeshGenerator]): MceMesh {.impl: "prefabmeshgenerator_buildStarsMesh".} =
  var random: Random
  random.seed = 0x2a5a
  random.mt[0] = 0x2a5a
  for i in 1 .. 397:
    random.mt[i] = ((random.mt[i - 1] shr 30) xor random.mt[i - 1]) * 0x6c078965'u32 + uint32(i)
  random.mti = 0x270
  random.haveNextNextGaussian = false
  random.nextNextGaussian = 0.0'f32
  random.initedIdx = 0x18e
  let t = Tessellator.instance
  t.begin(6000)
  let scale = Math.mSinScale
  let rollScale = (scale + scale) * Math.PI
  for i in 0 ..< 1500:
    var x = random.nextUnit()
    x = x + -1.0'f32 + x
    var y = random.nextUnit()
    y = y + -1.0'f32 + y
    var z = random.nextUnit()
    z = z + -1.0'f32 + z
    let sizeRoll = random.genrand_int32()
    let d = z * z + x * x + y * y

    if not (d >= 1.0'f32) and 0.01'f32 < d:
      let size = float32(float64(sizeRoll) * 2.3283064365386963e-10) * 0.1'f32 + 0.15'f32
      let alpha = random.nextUnit() * 0.3'f32 + 0.7'f32
      t.color(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: alpha))
      let inv = 1.0'f32 / sqrt(d)
      x = x * inv
      z = inv * z
      let px = x * 100.0'f32
      let py = y * inv * 100.0'f32
      let pz = 100.0'f32 * z
      let yaw = float32(arctan2(float64(x), float64(z)))
      let sinA = sinTable(yaw * scale)
      let cosA = sinTable(yaw * scale + 16384.0'f32)
      let pitch = float32(arctan2(float64(sqrt(z * z + x * x)), float64(y * inv)))
      let sinB = sinTable(pitch * scale)
      let cosB = sinTable(pitch * scale + 16384.0'f32)
      let roll = random.nextUnit() * rollScale
      let sinR = sinTable(roll)
      let cosR = sinTable(roll + 16384.0'f32)
      let neg = -size
      var a = (cosR - sinR) * neg
      var b = neg * (cosR + sinR)
      var c = cosB * a
      t.vertex((px - b * cosA) - sinA * c, a * sinB + py, (b * sinA + pz) - c * cosA)
      a = cosR * neg - sinR * size
      b = cosR * size + sinR * neg
      c = cosB * a
      t.vertex((px - b * cosA) - sinA * c, a * sinB + py, (b * sinA + pz) - c * cosA)
      a = (cosR - sinR) * size
      b = (cosR + sinR) * size
      c = cosB * a
      t.vertex((px - b * cosA) - sinA * c, a * sinB + py, (b * sinA + pz) - c * cosA)
      a = cosR * size - sinR * neg
      b = sinR * size + cosR * neg
      c = a * cosB
      t.vertex((px - b * cosA) - sinA * c, sinB * a + py, (b * sinA + pz) - c * cosA)
  t.`end`(nil, false)

proc buildSkyMesh(T: typedesc[PrefabMeshGenerator]): MceMesh {.impl: "prefabmeshgenerator_buildSkyMesh".} =
  let t = Tessellator.instance
  t.begin(McePrimitiveMode(2), 0xc)
  t.color(Color.BLACK)
  t.vertex(0.0'f32, 0.0'f32, 0.0'f32)
  for i in 0'i32 .. 10:
    let angle = float32(i) * 0.1'f32 * Math.TAU
    let c = cos(angle)
    let s = sin(angle)
    t.color(Color.WHITE)
    t.vertex(c, 0.0'f32, s)
  t.beginIndices(0)
  for i in 1'u32 .. 9'u32:
    t.triangle(0, i, i + 1)
  t.triangle(0, 10, 1)
  t.triangle(0, 0xb, 2)
  t.`end`(nil, false)

proc buildShadowVolume(T: typedesc[PrefabMeshGenerator]): MceMesh {.impl: "prefabmeshgenerator_buildShadowVolume".} =
  let t = Tessellator.instance
  t.begin(McePrimitiveMode(2), 0x1c)
  t.vertex(0.25'f32, -3.0'f32, 0.0'f32)
  t.vertex(0.75'f32, 0.01'f32, 0.0'f32)
  for i in 1'i32 .. 13:
    let angle = float32(i) * 0.07692308'f32 * Math.TAU
    let c = cos(angle)
    let s = sin(angle)
    t.vertex(c * 0.25'f32, -3.0'f32, s * -0.25'f32)
    t.vertex(c * 0.75'f32, 0.01'f32, s * -0.75'f32)
  t.beginIndices(0)
  var k = 3'u32
  while k != 0x1d:
    t.triangle(k - 3, k - 2, k - 1)
    t.triangle(k - 2, k, k - 1)
    t.triangle(k - 1, 0, k - 3)
    t.triangle(1, k, k - 2)
    k = k + 2
  t.`end`(nil, false)

proc buildShadowOverlay(T: typedesc[PrefabMeshGenerator]): MceMesh {.impl: "prefabmeshgenerator_buildShadowOverlay".} =
  let t = Tessellator.instance
  t.begin(McePrimitiveMode(2), 8)
  t.color(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 0.0'f32))
  t.vertex(-50.0'f32, 2.0'f32, -50.0'f32)
  t.vertex(50.0'f32, 2.0'f32, -50.0'f32)
  t.vertex(50.0'f32, 2.0'f32, 50.0'f32)
  t.vertex(-50.0'f32, 2.0'f32, 50.0'f32)
  t.color(Color.WHITE)
  t.vertex(-50.0'f32, -2.0'f32, -50.0'f32)
  t.vertex(50.0'f32, -2.0'f32, -50.0'f32)
  t.vertex(50.0'f32, -2.0'f32, 50.0'f32)
  t.vertex(-50.0'f32, -2.0'f32, 50.0'f32)
  t.beginIndices(0)
  t.triangle(0, 4, 1)
  t.triangle(4, 5, 1)
  t.triangle(1, 5, 2)
  t.triangle(5, 6, 2)
  t.triangle(2, 6, 3)
  t.triangle(6, 7, 3)
  t.triangle(3, 7, 0)
  t.triangle(7, 4, 0)
  t.quad(4'u32, false)
  t.`end`(nil, false)

proc buildUnitCube(T: typedesc[PrefabMeshGenerator]): MceMesh {.impl: "prefabmeshgenerator_buildUnitCube".} =
  let t = Tessellator.instance
  PrefabMeshGenerator.tessellateUnitCube(t)
  t.`end`(nil, false)

proc tessellateUnitCube(T: typedesc[PrefabMeshGenerator], tessellator: Tessellator) {.impl: "prefabmeshgenerator_tessellateUnitCube".} =
  let t = tessellator
  t.begin(0x18)
  t.color(Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 0.5'f32))
  t.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, 1.0'f32, 1.0'f32)
  t.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, 1.0'f32, 0.0'f32)
  t.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, 0.0'f32, 0.0'f32)
  t.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, 0.0'f32, 1.0'f32)
  t.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, 1.0'f32, 1.0'f32)
  t.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, 0.0'f32, 1.0'f32)
  t.vertexUV(0.5'f32, 0.5'f32, 0.5'f32, 0.0'f32, 0.0'f32)
  t.vertexUV(-0.5'f32, 0.5'f32, 0.5'f32, 1.0'f32, 0.0'f32)
  t.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, 1.0'f32, 1.0'f32)
  t.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, 0.0'f32, 1.0'f32)
  t.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, 0.0'f32, 0.0'f32)
  t.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, 1.0'f32, 0.0'f32)
  t.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, 1.0'f32, 1.0'f32)
  t.vertexUV(-0.5'f32, 0.5'f32, 0.5'f32, 1.0'f32, 0.0'f32)
  t.vertexUV(0.5'f32, 0.5'f32, 0.5'f32, 0.0'f32, 0.0'f32)
  t.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, 0.0'f32, 1.0'f32)
  t.vertexUV(-0.5'f32, -0.5'f32, -0.5'f32, 1.0'f32, 1.0'f32)
  t.vertexUV(-0.5'f32, -0.5'f32, 0.5'f32, 1.0'f32, 0.0'f32)
  t.vertexUV(-0.5'f32, 0.5'f32, 0.5'f32, 0.0'f32, 0.0'f32)
  t.vertexUV(-0.5'f32, 0.5'f32, -0.5'f32, 0.0'f32, 1.0'f32)
  t.vertexUV(0.5'f32, -0.5'f32, -0.5'f32, 1.0'f32, 1.0'f32)
  t.vertexUV(0.5'f32, 0.5'f32, -0.5'f32, 0.0'f32, 1.0'f32)
  t.vertexUV(0.5'f32, 0.5'f32, 0.5'f32, 0.0'f32, 0.0'f32)
  t.vertexUV(0.5'f32, -0.5'f32, 0.5'f32, 1.0'f32, 0.0'f32)

proc buildSunAndMoonQuad(T: typedesc[PrefabMeshGenerator], a0: bool, a1: int32): MceMesh {.impl: "prefabmeshgenerator_buildSunAndMoonQuad".} =
  let t = Tessellator.instance
  var u0, v0, u1, v1: float32
  if a0:
    v0 = 0.0'f32
    v1 = 1.0'f32
    u0 = 0.0'f32
    u1 = 1.0'f32
  else:
    let biased = a1 +% cast[int32](cast[uint32](ashr(a1, 31)) shr 30)
    let row = ashr(biased, 2)
    let even = cast[int32](cast[uint32](row -% ashr(biased, 31)) and 0xfffffffe'u32)
    u0 = float32(a1 mod 4) * 0.25'f32
    v0 = float32(row -% even) * 0.5'f32
    u1 = float32(a1 +% 1 +% (a1 div 4) *% -4) * 0.25'f32
    v1 = float32((row +% 1) -% even) * 0.5'f32
  t.begin(4)
  t.vertexUV(-0.5'f32, 0.0'f32, -0.5'f32, u1, v0)
  t.vertexUV(0.5'f32, 0.0'f32, -0.5'f32, u0, v0)
  t.vertexUV(0.5'f32, 0.0'f32, 0.5'f32, u0, v1)
  t.vertexUV(-0.5'f32, 0.0'f32, 0.5'f32, u1, v1)
  t.`end`(nil, false)
