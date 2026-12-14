import gamemath
import api

staticinit 183:
  Tessellator.instance = newTessellator(nil)

proc glmRotate(m: array[16, float32], angle: float32, axis: Vec3): array[16, float32] =
  let a = angle * 0.017453292'f32
  let c = cos(a)
  let s = sin(a)
  var x = axis.x
  var y = axis.y
  var z = axis.z
  let inv = 1.0'f32 / sqrt(z * z + x * x + y * y)
  x = x * inv
  y = y * inv
  z = inv * z
  var t = 1.0'f32 - c
  let tx = x * t
  let ty = y * t
  let r01 = tx * y + z * s
  let r10 = ty * x - z * s
  t = t * z
  let r02 = tx * z - y * s
  let r20 = x * t + y * s
  let r12 = ty * z + s * x
  let r21 = y * t - s * x
  let r00 = tx * x + c
  let r11 = ty * y + c
  let r22 = t * z + c
  for i in 0 .. 3:
    result[i] = r02 * m[8 + i] + r00 * m[i] + r01 * m[4 + i]
    result[4 + i] = r12 * m[8 + i] + r10 * m[i] + r11 * m[4 + i]
    result[8 + i] = r22 * m[8 + i] + r20 * m[i] + r21 * m[4 + i]
    result[12 + i] = m[12 + i]

proc glmMul(a, b: array[16, float32]): array[16, float32] =
  for col in 0 .. 3:
    for row in 0 .. 3:

      result[col * 4 + row] = (b[col * 4 + 2] * a[8 + row] + b[col * 4] * a[row]) + b[col * 4 + 3] * a[12 + row] +
        b[col * 4 + 1] * a[4 + row]

proc toFloat16(f: float32): uint16 =
  let bits = cast[uint32](f)
  var h = uint16(bits shr 16) and 0x8000'u16
  let e = (bits shr 23) and 0xff
  var m = bits and 0x7fffff
  var d = int32(e) - 0x70
  if e <= 0x70:
    if d > -0xb:
      let v = (m or 0x800000'u32) shr ((0x71'u32 - e) and 0x1f)
      var w = v + 0x2000
      if (v and 0x1000) == 0:
        w = v
      h = h or uint16(w shr 13)
  elif d == 0x8f:
    if m == 0:
      h = h or 0x7c00
    else:
      h = uint16(m shr 13) or h or uint16(ord((m shr 13) == 0)) or 0x7c00
  else:
    if (bits and 0x1000) != 0:
      m = m + 0x2000
      if (m and 0x800000'u32) != 0:
        m = 0
        d = int32(e) - 0x6f
    if d < 0x1f:
      h = uint16((m shr 13) and 0xffff) or uint16((d shl 10) and 0xffff) or h
    else:
      h = h or 0x7c00
  h

proc clampUV(u, v: float32): Vec2 =
  let cu = if 1.0'f32 < u: 1.0'f32 else: maxss(u, 0.0'f32)

  let cv = if 1.0'f32 < v: 1.0'f32 else: maxss(0.0'f32, v)
  Vec2(x: cu, y: cv)

proc dataStart(self: Tessellator): ptr uint8 =
  if self.indices.len == 0: nil else: addr self.indices[0]

proc at(p: ptr uint8, off: int): ptr uint8 =
  cast[ptr uint8](cast[uint](p) + uint(off))

proc setTilt(self: Tessellator) =
  var m: array[16, float32]
  m[0] = 1.0'f32
  m[5] = cast[float32](0xbf5db3d7'u32)
  m[6] = cast[float32](0xbeffffff'u32)
  m[9] = cast[float32](0x3effffff'u32)
  m[10] = cast[float32](0xbf5db3d7'u32)
  m[15] = 1.0'f32
  self.tiltMatrix = glmRotate(m, 45.0'f32, Vec3(x: 0.0'f32, y: 1.0'f32, z: 0.0'f32))

proc construct(self: var TessellatorCurrentVertexPointers, data: ptr uint8, format: MceVertexFormat) {.impl: "tessellator_construct".} =
  self.pos = at(data, int(format.getFieldOffset(MceVertexField(0))))
  self.color = nil
  self.normal = nil
  if format.hasField(MceVertexField(1)):
    self.color = at(data, int(format.getFieldOffset(MceVertexField(1))))
  if format.hasField(MceVertexField(2)):
    self.normal = at(data, int(format.getFieldOffset(MceVertexField(2))))
  self.uv0 = nil
  if format.hasField(MceVertexField(3)):
    self.uv0 = at(data, int(format.getFieldOffset(MceVertexField(3))))
  self.uv1 = nil
  if format.hasField(MceVertexField(4)):
    self.uv1 = at(data, int(format.getFieldOffset(MceVertexField(4))))
  self.uv2 = nil
  if format.hasField(MceVertexField(5)):
    self.uv2 = at(data, int(format.getFieldOffset(MceVertexField(5))))

proc nextVertex(self: var TessellatorCurrentVertexPointers) {.impl: "tessellator_nextVertex".} =
  let size = int(self.format[].getVertexSize())
  self.pos = at(self.pos, size)
  if self.color != nil: self.color = at(self.color, size)
  if self.normal != nil: self.normal = at(self.normal, size)
  if self.uv0 != nil: self.uv0 = at(self.uv0, size)
  if self.uv1 != nil: self.uv1 = at(self.uv1, size)
  if self.uv2 != nil: self.uv2 = at(self.uv2, size)

proc construct(self: Tessellator, parent: MemoryTracker) {.impl: "tessellator_constructV2".} =
  construct(MemoryTracker(self), "Tessellator", parent)
  self.current = TessellatorCurrentVertexPointers()
  self.indices = @[]
  self.hasIndices = false
  self.indexSize = 0
  self.indexCount = 0
  construct(self.vertexFormat)
  self.reservedVertices = 0
  self.offset = Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32)
  self.scale3 = Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32)
  self.scale2 = Vec2(x: 1.0'f32, y: 1.0'f32)
  self.unk68 = 1.0'f32
  self.color = 0
  self.quadFacing = 6
  self.unk90 = @[]
  self.unk9c = 0
  self.unka0 = 0
  self.tilted = false
  self.noColor = false
  self.voidBeginEnd = false
  self.forceIntercept = false
  self.intercept = nil
  self.vertexCount = 0
  self.unk100 = 0
  self.tessellating = false
  self.primitiveMode = 0
  self.setTilt()

proc destruct(self: Tessellator) {.impl: "tessellator_destruct".} =
  self.intercept = nil
  self.unk90 = @[]
  self.indices = @[]
  MemoryTracker_destruct(self)

proc init(T: typedesc[Tessellator]) {.impl: "tessellator_init".} =
  discard

proc clear(self: Tessellator) {.impl: "tessellator_clear".} =
  self.unk100 = 0
  self.indexCount = 0
  self.vertexCount = 0
  self.voidBeginEnd = false
  self.tessellating = false
  self.hasIndices = false
  self.indices.setLen(0)
  self.current.pos = nil
  self.current.color = nil
  self.current.normal = nil
  self.vertexFormat = MceVertexFormat.EMPTY

proc cancel(self: Tessellator) {.impl: "tessellator_cancel".} =
  self.tessellating = false

proc begin(self: Tessellator, mode: McePrimitiveMode, reservedVertices: int32) {.impl: "tessellator_begin".} =
  if not self.tessellating and not self.voidBeginEnd:
    self.clear()
    self.primitiveMode = uint8(ord(mode))
    self.noColor = false
    self.tessellating = true
    if self.forceIntercept:
      self.vertexFormat.disableHalfFloats()
    self.vertexFormat.enableField(MceVertexField(0))
    self.indexSize = 0
    self.indexCount = 0
    self.reservedVertices = reservedVertices
    self.unka0 = 0
    self.unk9c = 0
    self.unk90.setLen(0)

proc begin(self: Tessellator, reservedVertices: int32) {.impl: "tessellator_beginV2".} =
  self.begin(McePrimitiveMode(1), reservedVertices)

proc setUV(self: Tessellator, index: int, u, v: float32) =
  self.uvs[index] = clampUV(u, v)
  if self.current.pos == nil:
    self.vertexFormat.enableField(MceVertexField(int32(index + 3)))

proc tex(self: Tessellator, uv: Vec2, index: int32) {.impl: "tessellator_tex".} =
  self.uvs[index] = clampUV(uv.x, uv.y)
  if self.current.pos == nil:
    self.vertexFormat.enableField(MceVertexField(int32(uint32(index + 3) and 0xff)))

proc tex(self: Tessellator, uv: Vec2) {.impl: "tessellator_texV2".} =
  self.setUV(0, uv.x, uv.y)

proc tex1(self: Tessellator, uv: Vec2) {.impl: "tessellator_tex1".} =
  self.setUV(1, uv.x, uv.y)

proc tex2(self: Tessellator, uv: Vec2) {.impl: "tessellator_tex2".} =
  self.setUV(2, uv.x, uv.y)

proc tex(self: Tessellator, u: float32, v: float32) {.impl: "tessellator_texV3".} =
  self.setUV(0, u, v)

proc tex1(self: Tessellator, u: float32, v: float32) {.impl: "tessellator_tex1V2".} =
  self.setUV(1, u, v)

proc tex2(self: Tessellator, u: float32, v: float32) {.impl: "tessellator_tex2V2".} =
  self.setUV(2, u, v)

proc getColor(self: Tessellator): int32 {.impl: "tessellator_getColor".} =
  cast[int32](self.color)

proc getVertexFormat(self: Tessellator): MceVertexFormat {.impl: "tessellator_getVertexFormat".} =
  self.vertexFormat

proc isTessellating(self: Tessellator): bool {.impl: "tessellator_isTessellating".} =
  self.tessellating

proc setColor(self: Tessellator, c: uint32) =
  self.color = c
  if self.current.pos == nil:
    self.vertexFormat.enableField(MceVertexField(1))

proc color(self: Tessellator, c: Color) {.impl: "tessellator_color".} =
  if not self.noColor:
    self.setColor((uint32(ftoi(c.b * 255.0'f32) and 0xff) shl 16) or
      (cast[uint32](ftoi(c.a * 255.0'f32)) shl 24) or
      uint32(ftoi(255.0'f32 * c.r) and 0xff) or
      (uint32(ftoi(c.g * 255.0'f32) and 0xff) shl 8))

proc color(self: Tessellator, r: uint8, g: uint8, b: uint8, a: uint8) {.impl: "tessellator_colorV2".} =
  if not self.noColor:
    self.setColor(uint32(r) or (uint32(g) shl 8) or (uint32(b) shl 16) or (uint32(a) shl 24))

proc color(self: Tessellator, r: float32, g: float32, b: float32, a: float32) {.impl: "tessellator_colorV3".} =
  if not self.noColor:
    self.setColor(uint32(ftoi(255.0'f32 * r) and 0xff) or
      (uint32(ftoi(g * 255.0'f32) and 0xff) shl 8) or
      (uint32(ftoi(b * 255.0'f32) and 0xff) shl 16) or
      (cast[uint32](ftoi(a * 255.0'f32)) shl 24))

proc clampByte(v: int32): uint32 =
  if v >= 0x100: 0xff'u32
  elif v > -1: uint32(v) and 0xff
  else: 0'u32

proc color(self: Tessellator, r: int32, g: int32, b: int32, a: int32) {.impl: "tessellator_colorV4".} =
  if not self.noColor:
    self.setColor(clampByte(r) or (clampByte(b) shl 16) or (clampByte(a) shl 24) or (clampByte(g) shl 8))

proc color(self: Tessellator, rgb: int32) {.impl: "tessellator_colorV5".} =
  if not self.noColor:
    let c = cast[uint32](rgb)
    self.setColor((c and 0xff00) or (c shl 16) or ((c shr 16) and 0xff) or 0xff000000'u32)

proc colorABGR(self: Tessellator, abgr: int32) {.impl: "tessellator_colorABGR".} =
  if not self.noColor:
    self.setColor(cast[uint32](abgr))

proc color(self: Tessellator, rgb: int32, alpha: int32) {.impl: "tessellator_colorV6".} =
  if not self.noColor:
    let c = cast[uint32](rgb)
    self.setColor((c and 0xff00) or ((c shr 16) and 0xff) or ((c and 0xff) shl 16) or (clampByte(alpha) shl 24))

proc vertexUV(self: Tessellator, x: float32, y: float32, z: float32, u: float32, v: float32) {.impl: "tessellator_vertexUV".} =
  self.setUV(0, u, v)
  self.vertex(x, y, z)

proc putU16(p: ptr uint8, index: int, v: uint16) =
  cast[ptr UncheckedArray[uint16]](p)[index] = v

proc putF32(p: ptr uint8, index: int, v: float32) =
  cast[ptr UncheckedArray[float32]](p)[index] = v

proc packUV(v: float32): uint16 =
  uint16(ftoi(ceil(v)) and 0xffff)

proc vertex(self: Tessellator, x: float32, y: float32, z: float32) {.impl: "tessellator_vertex".} =
  let device = MceRenderDevice.instance
  if cast[uint32](self.unk100) == device[].getMaxVertexCount():
    return
  inc self.unk100
  let before = self.dataStart()
  if self.reservedVertices != 0:

    self.reservedVertices = 0
  let size = int(self.vertexFormat.getVertexSize())
  self.indices.setLen(size * int(self.vertexCount + 1))
  let start = self.dataStart()
  if self.current.pos == nil or before != start:
    self.current = initTessellatorCurrentVertexPointers(at(start, size * int(self.vertexCount)), self.vertexFormat)
    self.current.format = addr self.vertexFormat
  else:
    self.current.nextVertex()
  var px = x
  var py = y
  var pz = z
  if self.tilted:
    let m = self.tiltMatrix
    px = m[8] * z + m[0] * x + m[4] * y + m[12]
    py = m[9] * z + m[1] * x + m[5] * y + m[13]
    pz = z * m[10] + x * m[2] + y * m[6] + m[14]

  let ox = (px * self.scale3.x + self.offset.x) * self.scale2.x
  let oy = (py * self.scale3.x + self.offset.y) * self.scale2.y
  let oz = pz * self.scale3.x + self.offset.z
  if not device[].checkFeatureSupport(MceRenderFeature(8)) or self.vertexFormat.halfFloatsDisabled():
    putF32(self.current.pos, 0, ox)
    putF32(self.current.pos, 1, oy)
    putF32(self.current.pos, 2, oz)
  else:
    putU16(self.current.pos, 0, toFloat16(ox))
    putU16(self.current.pos, 1, toFloat16(oy))
    putU16(self.current.pos, 2, toFloat16(oz))
    putU16(self.current.pos, 3, toFloat16(1.0'f32))
  if self.current.uv0 != nil:
    putU16(self.current.uv0, 0, packUV(self.uvs[0].x * 65535.0'f32))
    putU16(self.current.uv0, 1, packUV(65535.0'f32 * self.uvs[0].y))
  if self.current.uv1 != nil:
    putU16(self.current.uv1, 0, packUV(self.uvs[1].x * 65535.0'f32))
    putU16(self.current.uv1, 1, packUV(65535.0'f32 * self.uvs[1].y))
  if self.current.uv2 != nil:
    putU16(self.current.uv2, 0, packUV(self.uvs[2].x * 65535.0'f32))
    putU16(self.current.uv2, 1, packUV(65535.0'f32 * self.uvs[2].y))
  if self.current.color != nil:
    cast[ptr uint32](self.current.color)[] = self.color
  if self.current.normal != nil:
    cast[ptr array[4, int8]](self.current.normal)[] = self.normal
  inc self.vertexCount
  if self.unk9c == 3:
    self.unk9c = 0
    self.unk90.add(cast[uint8](self.quadFacing))
    self.quadFacing = 6
    inc self.unka0
  else:
    inc self.unk9c

proc vertexUV(self: Tessellator, pos: Vec3, u: float32, v: float32) {.impl: "tessellator_vertexUVV2".} =
  self.setUV(0, u, v)
  self.vertex(pos.x, pos.y, pos.z)

proc vertex(self: Tessellator, pos: Vec3) {.impl: "tessellator_vertexV2".} =
  self.vertex(pos.x, pos.y, pos.z)

proc scale2d(self: Tessellator, x: float32, y: float32) {.impl: "tessellator_scale2d".} =
  self.scale2.x = self.scale2.x * x
  self.scale2.y = self.scale2.y * y

proc scale3d(self: Tessellator, x: float32, y: float32, z: float32) {.impl: "tessellator_scale3d".} =
  self.scale3.x = self.scale3.x * x
  self.scale3.y = self.scale3.y * y
  self.scale3.z = self.scale3.z * z

proc resetScale(self: Tessellator) {.impl: "tessellator_resetScale".} =
  self.scale2.y = 1.0'f32
  self.scale3 = Vec3(x: 1.0'f32, y: 1.0'f32, z: 1.0'f32)
  self.scale2.x = 1.0'f32

proc beginIndices(self: Tessellator, reserved: int32) {.impl: "tessellator_beginIndices".} =
  self.hasIndices = true
  self.indexSize = int32(ord(cast[uint32](self.vertexCount) > 0xffff'u32)) * 2 + 2

proc getVertexCount(self: Tessellator): int32 {.impl: "tessellator_getVertexCount".} =
  self.vertexCount

proc allocateIndices(self: Tessellator, count: int32): ptr uint8 {.impl: "tessellator_allocateIndices".} =
  let n = int(self.indexSize * count)
  self.indices.setLen(self.indices.len + n)
  if self.indices.len == 0:
    return nil
  at(addr self.indices[0], self.indices.len - n)

proc putIndices(self: Tessellator, a, b, c: uint32) =
  let p = self.allocateIndices(3)
  if self.indexSize == 4:
    let q = cast[ptr UncheckedArray[uint32]](p)
    q[0] = a
    q[1] = b
    q[2] = c
  elif self.indexSize == 2:
    let q = cast[ptr UncheckedArray[uint16]](p)
    q[0] = uint16(a and 0xffff)
    q[1] = uint16(b and 0xffff)
    q[2] = uint16(c and 0xffff)
  elif self.indexSize == 1:
    let q = cast[ptr UncheckedArray[uint8]](p)
    q[0] = uint8(a and 0xff)
    q[1] = uint8(b and 0xff)
    q[2] = uint8(c and 0xff)
  self.indexCount += 3

proc triangle(self: Tessellator, a: uint32, b: uint32, c: uint32) {.impl: "tessellator_triangle".} =
  self.putIndices(a, b, c)

proc quad(self: Tessellator, a: uint32, b: uint32, c: uint32, d: uint32) {.impl: "tessellator_quad".} =
  self.putIndices(a, b, c)
  self.putIndices(d, a, c)

proc quad(self: Tessellator, first: uint32, flip: bool) {.impl: "tessellator_quadV2".} =
  if flip:
    self.quad(first + 3, first + 2, first + 1, first)
  else:
    self.quad(first, first + 1, first + 2, first + 3)

proc quad(self: Tessellator, flip: bool) {.impl: "tessellator_quadV3".} =
  let n = cast[uint32](self.unk100)
  if flip:
    self.quad(n - 1, n - 2, n - 3, n - 4)
  else:
    self.quad(n - 4, n - 3, n - 2, n - 1)

proc quadFacing(self: Tessellator, facing: int8) {.impl: "tessellator_quadFacing".} =
  if self.unk9c == 0:
    self.quadFacing = facing

proc noColor(self: Tessellator) {.impl: "tessellator_noColor".} =
  self.noColor = true

proc forceTessellateIntercept(self: Tessellator): bool {.impl: "tessellator_forceTessellateIntercept".} =
  self.forceIntercept

proc setTessellateIntercept(self: Tessellator, fn: proc (a0: Tessellator, a1: MceMaterialPtr, a2: MceTexturePtr) {.closure, raises: [].}) {.impl: "tessellator_setTessellateIntercept".} =
  self.forceIntercept = true
  self.intercept = fn

proc overrideTessellateIntercept(self: Tessellator, fn: proc (a0: Tessellator, a1: MceMaterialPtr, a2: MceTexturePtr) {.closure, raises: [].}) {.impl: "tessellator_overrideTessellateIntercept".} =
  self.intercept = fn

proc resetTessellateIntercept(self: Tessellator) {.impl: "tessellator_resetTessellateIntercept".} =
  self.forceIntercept = false
  self.intercept = nil

proc packNormal(v: float32): int8 =
  cast[int8](uint8(ftoi(ceil(v)) and 0xff))

proc normal(self: Tessellator, x: float32, y: float32, z: float32) {.impl: "tessellator_normal".} =
  self.normal[0] = packNormal(x * 127.0'f32)
  self.normal[1] = packNormal(y * 127.0'f32)
  self.normal[2] = packNormal(127.0'f32 * z)
  self.normal[3] = 0
  if self.current.pos == nil:
    self.vertexFormat.enableField(MceVertexField(2))

proc normal(self: Tessellator, n: Vec3) {.impl: "tessellator_normalV2".} =
  self.normal(n.x, n.y, n.z)

proc getOffset(self: Tessellator): Vec3 {.impl: "tessellator_getOffset".} =
  self.offset

proc setOffset(self: Tessellator, x: float32, y: float32, z: float32) {.impl: "tessellator_setOffset".} =
  self.offset.x = x
  self.offset.y = y
  self.offset.z = z

proc addOffset(self: Tessellator, x: float32, y: float32, z: float32) {.impl: "tessellator_addOffset".} =
  self.offset.x = self.offset.x + x
  self.offset.y = self.offset.y + y
  self.offset.z = self.offset.z + z

proc setOffset(self: Tessellator, offset: Vec3) {.impl: "tessellator_setOffsetV2".} =
  self.offset = offset

proc addOffset(self: Tessellator, offset: Vec3) {.impl: "tessellator_addOffsetV2".} =
  self.offset.x = self.offset.x + offset.x
  self.offset.y = self.offset.y + offset.y
  self.offset.z = self.offset.z + offset.z

proc rotationMatrix(angle: float32, axis: Vec3): array[16, float32] =
  var ident: array[16, float32]
  ident[0] = 1.0'f32
  ident[5] = 1.0'f32
  ident[10] = 1.0'f32
  ident[15] = 1.0'f32
  let a = angle * 0.017453292'f32
  let c = cos(a)
  let s = sin(a)
  var x = axis.x
  var y = axis.y
  var z = axis.z
  let inv = 1.0'f32 / sqrt(z * z + x * x + y * y)
  x = x * inv
  y = y * inv
  z = inv * z
  var t = 1.0'f32 - c
  let tx = x * t
  let ty = y * t
  t = t * z
  result[0] = tx * x + c
  result[1] = tx * y + z * s
  result[2] = tx * z - y * s
  result[4] = ty * x - z * s
  result[5] = ty * y + c
  result[6] = ty * z + s * x
  result[8] = x * t + y * s
  result[9] = y * t - s * x
  result[10] = t * z + c
  result[15] = 1.0'f32

proc setRotationOffset(self: Tessellator, angle: float32, axis: Vec3) {.impl: "tessellator_setRotationOffset".} =
  self.tiltMatrix = rotationMatrix(angle, axis)

proc addRotationOffset(self: Tessellator, angle: float32, axis: Vec3) {.impl: "tessellator_addRotationOffset".} =
  self.tiltMatrix = glmMul(rotationMatrix(angle, axis), self.tiltMatrix)

proc `end`(self: Tessellator, name: cstring, temporary: bool): MceMesh {.impl: "tessellator_end".} =
  if self.tessellating and not self.voidBeginEnd:
    if self.vertexCount == 0 or self.current.pos == nil:
      self.tessellating = false
    else:
      if not self.forceIntercept:
        var mesh = initMceMesh(self.vertexFormat, cast[uint32](self.vertexCount), cast[uint32](self.indexCount),
          uint8(self.indexSize and 0xff), McePrimitiveMode(self.primitiveMode), self.dataStart(), temporary)
        if not temporary:
          self.clear()
        result = initMceMesh(mesh)
        destruct(mesh)
        return
      self.clear()
  initMceMesh()

proc triggerIntercept(self: Tessellator, material: MceMaterialPtr, texture: MceTexturePtr) {.impl: "tessellator_triggerIntercept".} =
  if self.forceIntercept and self.intercept != nil:
    self.intercept(self, material, texture)
  self.clear()

proc draw(self: Tessellator, material: MceMaterialPtr) {.impl: "tessellator_draw".} =
  if self.tessellating and not self.voidBeginEnd:
    if self.vertexCount != 0:
      var mesh = self.`end`(nil, true)
      mesh.render(material, 0, 0)
      destruct(mesh)
    self.clear()

proc draw(self: Tessellator, material: MceMaterialPtr, texture: MceTexturePtr) {.impl: "tessellator_drawV2".} =
  if self.tessellating and not self.voidBeginEnd:
    if self.vertexCount != 0:
      var mesh = self.`end`(nil, true)
      mesh.render(material, texture, 0, 0)
      destruct(mesh)
    self.clear()

proc draw(self: Tessellator, material: MceMaterialPtr, texture0: MceTexturePtr, texture1: MceTexturePtr) {.impl: "tessellator_drawV3".} =
  if self.tessellating and not self.voidBeginEnd:
    if self.vertexCount != 0:
      var mesh = self.`end`(nil, true)
      mesh.render(material, texture0, texture1, 0, 0)
      destruct(mesh)
    self.clear()

proc voidBeginAndEndCalls(self: Tessellator, value: bool) {.impl: "tessellator_voidBeginAndEndCalls".} =
  self.voidBeginEnd = value

proc enableColor(self: Tessellator) {.impl: "tessellator_enableColor".} =
  self.noColor = false

proc tilt(self: Tessellator) {.impl: "tessellator_tilt".} =
  self.tilted = true

proc resetTilt(self: Tessellator) {.impl: "tessellator_resetTilt".} =
  self.tilted = false
  self.setTilt()

proc getStats(self: Tessellator): MemoryTrackerStats {.impl: "tessellator_getStats".} =
  MemoryTrackerStats(bytes: int32(self.indices.len) +% 0x108, count: 1)

proc getByteSize(self: Tessellator): int32 {.impl: "tessellator_getByteSize".} =
  int32(self.indices.len)

proc trim(self: Tessellator) {.impl: "tessellator_trim".} =
  self.indices = @[]

proc getPolygonCount(self: Tessellator): int32 {.impl: "tessellator_getPolygonCount".} =
  var n = self.indexCount
  if n == 0:
    n = self.vertexCount
  case self.primitiveMode
  of 1: (n div 4) * 2
  of 2: n div 3
  of 3: n - 2
  of 4: n div 2
  of 5: n - 1
  else: 0
