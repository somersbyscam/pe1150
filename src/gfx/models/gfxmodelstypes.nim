import api
import gamemath

template mthTable*(i: int32): float32 =
  Math.mSin[int(i and 0xffff)]

template mthSin*(x: float32): float32 =
  mthTable(ftoi(x * Math.mSinScale))

template mthCos*(x: float32): float32 =
  mthTable(ftoi(x * Math.mSinScale + 16384.0'f32))

template mthPi*(): float32 =
  Math.PI

template mthRadDeg*(): float32 =
  Math.RADDEG

template mthSinScale*(): float32 =
  Math.mSinScale

template vec3Zero*(): Vec3 =
  Vec3.ZERO

template tessInstance*(): Tessellator =
  Tessellator.instance

template worldStack*(): var MatrixStack =
  MatrixStack.World
func v3*(x, y, z: float32): Vec3 = Vec3(x: x, y: y, z: z)

proc glmRotate*(m: var Matrix, angle: float32, ax, ay, az: float32) {.raises: [].} =
  let a = angle * Math.DEGRAD
  let c = cos(a)
  let s = sin(a)
  var inv = 1.0'f32 / sqrt(az * az + ax * ax + ay * ay)
  let x = ax * inv
  let y = ay * inv
  let z = inv * az
  let t = 1.0'f32 - c
  let tx = x * t
  let ty = y * t
  let r01 = tx * y + z * s
  let r10 = ty * x - z * s
  let tz = t * z
  let r02 = tx * z - y * s
  let r20 = x * tz + y * s
  let r12 = ty * z + s * x
  let r21 = y * tz - s * x
  let r00 = tx * x + c
  let r11 = ty * y + c
  let r22 = tz * z + c
  let o = m.m
  for i in 0 .. 3:
    m.m[i] = r02 * o[8 + i] + r00 * o[i] + r01 * o[4 + i]
    m.m[4 + i] = r12 * o[8 + i] + r10 * o[i] + r11 * o[4 + i]
    m.m[8 + i] = r22 * o[8 + i] + r20 * o[i] + r21 * o[4 + i]

proc matScale*(m: var Matrix, s: float32) {.raises: [].} =
  for i in 0 .. 11:
    m.m[i] = m.m[i] * s

proc matScale*(m: var Matrix, x, y, z: float32) {.raises: [].} =
  for i in 0 .. 3:
    m.m[i] = m.m[i] * x
    m.m[4 + i] = m.m[4 + i] * y
    m.m[8 + i] = m.m[8 + i] * z

proc matTranslate*(m: var Matrix, x, y, z: float32) {.raises: [].} =
  for i in 0 .. 3:
    m.m[12 + i] = z * m.m[8 + i] + x * m.m[i] + m.m[12 + i] + y * m.m[4 + i]

proc setGuiShaderConstants*() {.raises: [].} =
  template f4(c: untyped, a, b, d, e: float32) =
    let p = cast[ptr UncheckedArray[float32]](c.data)
    p[0] = a
    p[1] = b
    p[2] = d
    p[3] = e
    c.dirty = true
  let g = MceGlobalConstantBuffers.instance
  let white = Color.WHITE
  let black = Color.BLACK
  f4(g.entityConstants.tileLightColor, white.r, white.g, white.b, white.a)
  f4(g.entityConstants.overlayColor, 0.0'f32, 0.0'f32, 0.0'f32, 0.0'f32)
  f4(g.entityConstants.changeColor, white.r, white.g, white.b, white.a)
  f4(g.entityConstants.glintColor, black.r, black.g, black.b, black.a)
  g.entityConstants.sync(MceRenderContextImmediate.get()[])
  cast[ptr UncheckedArray[float32]](g.perFrameConstants.farChunksDistance.data)[0] = 1000.0'f32
  g.perFrameConstants.farChunksDistance.dirty = true
  cast[ptr UncheckedArray[float32]](g.perFrameConstants.time.data)[0] = 0.0'f32
  g.perFrameConstants.time.dirty = true
  let view = cast[ptr UncheckedArray[float32]](g.perFrameConstants.viewPos.data)
  view[0] = 0.0'f32
  view[1] = 0.0'f32
  view[2] = 0.0'f32
  g.perFrameConstants.viewPos.dirty = true
  cast[ptr UncheckedArray[float32]](g.perFrameConstants.renderDistance.data)[0] = 100.0'f32
  g.perFrameConstants.renderDistance.dirty = true
  f4(g.perFrameConstants.fogColor, white.r, white.g, white.b, white.a)
  let fog = cast[ptr UncheckedArray[float32]](g.perFrameConstants.fogControl.data)
  fog[0] = 0.0'f32
  fog[1] = 999.0'f32
  g.perFrameConstants.fogControl.dirty = true
  g.perFrameConstants.sync(MceRenderContextImmediate.get()[])

proc assignTexPart*(part: var ModelPart, x, y, texWidth, texHeight: int32) {.raises: [].} =
  var tmp: ModelPart
  construct(tmp, x, y, texWidth, texHeight)
  discard part.assign(tmp)
  destruct(tmp)
