import api
import gfx/level/gfxleveltypes

proc construct(self: TextureTessellator, tessellator: Tessellator) {.impl: "texturetessellator_construct".} =
  construct(MemoryTracker(self), "TextureTessellator", nil)
  self.lightDir = Vec3()
  self.color = Color.BLACK
  self.mask = @[]
  self.tessellator = tessellator

proc clampUnit(value: float32): float32 =
  if 1.0'f32 < value: 1.0'f32
  elif value > 0.0'f32: value
  else: 0.0'f32

proc tessellate(self: TextureTessellator, image: MceImageBuffer, a1: int32, a2: int32, a3: int32, a4: int32, a5: bool, a6: bool, a7: bool) {.impl: "texturetessellator_tessellate".} =
  var lit = true
  if feq(self.lightDir.x, 0.0'f32) and feq(self.lightDir.y, 0.0'f32):
    lit = fne(self.lightDir.z, 0.0'f32)
  self.mask.setLen(0)
  let t = self.tessellator
  t.begin(McePrimitiveMode(2), 0)
  var blank: array[4, uint8]
  let width = float32(a3 -% a1)
  let texW = cast[uint32](image.getImageDescription().width)
  let texH = cast[uint32](image.getImageDescription().height)
  var height = 1.0'f32
  if a7:
    height = 0.0625'f32 * width
  let depth = float32(a4 -% a2)
  let du = 1.0'f32 / float32(float64(texW))
  let dv = 1.0'f32 / float32(float64(texH))
  var y0 = Vec3.ZERO.y
  template pixelAt(col, row: int32): ptr UncheckedArray[uint8] =
    cast[ptr UncheckedArray[uint8]](cast[uint](image.get(0)) +
      uint((((cast[uint32](row) mod texH + texH) mod texH) * texW + (cast[uint32](col) mod texW + texW) mod texW) * 4))
  if a1 < a3:
    var x = Vec3.ZERO.x
    let halfU = du * 0.5'f32
    let halfV = 0.5'f32 * dv
    let yTop = y0 + height
    var col = a1
    while true:
      if a2 < a4:
        let u = float32(col -% a1) / width + halfU
        let x1 = x + 1.0'f32
        var z = 0.0'f32
        var i = 0'i32
        while true:
          let pixel = pixelAt(col, a2 +% i)
          if 1 < pixel[3]:
            let v = float32(i) / depth + halfV
            if a5:
              self.addLighting(image, Vec3.NEG_UNIT_Y, cast[ptr uint8](pixel), 0, 0, lit)
              t.vertexUV(x1, y0, z, u, v)
              t.vertexUV(x1, y0, z + 1.0'f32, u, v)
              t.vertexUV(x, y0, z + 1.0'f32, u, v)
              t.vertexUV(x, y0, z, u, v)
              self.mask.add(false)
            if a6:
              self.addLighting(image, Vec3.UNIT_Y, cast[ptr uint8](pixel), 0, 0, lit)
              t.vertexUV(x, yTop, z, u, v)
              t.vertexUV(x, yTop, z + 1.0'f32, u, v)
              t.vertexUV(x1, yTop, z + 1.0'f32, u, v)
              t.vertexUV(x1, yTop, z, u, v)
              self.mask.add(false)
          z = z + 1.0'f32
          i = i +% 1
          if (a2 -% a4) +% i == 0:
            break
      x = x + 1.0'f32
      col = col +% 1
      if col == a3:
        break
    y0 = Vec3.ZERO.y
  if a2 < a4:
    var z = Vec3.ZERO.z
    let yTop = y0 + height
    var row = a2
    while true:
      let z1 = z + 1.0'f32
      if a1 <= a3:
        let v0 = float32(row -% a2) / depth
        let v1 = clampUnit(v0 + dv)
        var x = 0.0'f32
        var n = -1'i32
        var last = cast[ptr UncheckedArray[uint8]](addr blank[0])
        var col = a1
        var previous = true
        while true:
          let pixel = pixelAt(col, row)
          var empty = true
          if a3 != col:
            empty = pixel[3] < 10
          n = n +% 1
          if empty != previous:
            var uA = float32(n) / width
            var uB = clampUnit(uA + du)
            if empty:
              uA = uA - du
              uB = uB - du
              self.addLighting(image, Vec3.UNIT_X, cast[ptr uint8](last), 0, 0, lit)
            else:
              self.addLighting(image, Vec3.NEG_UNIT_X, cast[ptr uint8](pixel), 0, 0, lit)
            t.vertexUV(x, y0, z, uA, v0)
            t.vertexUV(x, y0, z1, uA, v1)
            t.vertexUV(x, yTop, z1, uB, v1)
            t.vertexUV(x, yTop, z, uB, v0)
            self.mask.add(empty)
          x = x + 1.0'f32
          let more = col < a3
          last = pixel
          col = col +% 1
          previous = empty
          if not more:
            break
      z = z1
      row = row +% 1
      if row == a4:
        break
    y0 = Vec3.ZERO.y
  if a1 < a3:
    var x = Vec3.ZERO.x
    let yTop = height + y0
    var col = a1
    while true:
      let x1 = x + 1.0'f32
      if a2 <= a4:
        let u0 = float32(col -% a1) / width
        let u1 = clampUnit(u0 + du)
        var z = 0.0'f32
        var n = -1'i32
        var last = cast[ptr UncheckedArray[uint8]](addr blank[0])
        var row = a2
        var previous = true
        while true:
          let pixel = pixelAt(col, row)
          var empty = true
          if a4 != row:
            empty = pixel[3] < 10
          n = n +% 1
          if empty != previous:
            var vA = float32(n) / depth
            var vB = clampUnit(vA + dv)
            if empty:
              vA = vA - dv
              vB = vB - dv
              self.addLighting(image, Vec3.UNIT_Z, cast[ptr uint8](last), 0, 0, lit)
            else:
              self.addLighting(image, Vec3.NEG_UNIT_Z, cast[ptr uint8](pixel), 0, 0, lit)
            t.vertexUV(x, yTop, z, u0, vB)
            t.vertexUV(x1, yTop, z, u1, vB)
            t.vertexUV(x1, y0, z, u1, u0)
            t.vertexUV(x, y0, z, u0, vA)
            self.mask.add(empty)
          z = z + 1.0'f32
          let more = row < a4
          last = pixel
          row = row +% 1
          previous = empty
          if not more:
            break
      x = x1
      col = col +% 1
      if col == a3:
        break
  t.beginIndices(int32(self.mask.len) *% 6)
  for i in 0 ..< self.mask.len:
    t.quad(uint32(i * 4), self.mask[i])

proc addLighting(self: TextureTessellator, image: MceImageBuffer, a1: Vec3, pixel: ptr uint8, a3: int32, a4: int32, a5: bool) {.impl: "texturetessellator_addLighting".} =
  let p = cast[ptr UncheckedArray[uint8]](pixel)
  let scale = cast[float32](0x3b808081'u32)
  let color = Color(r: float32(p[0]) * scale, g: float32(p[1]) * scale, b: float32(p[2]) * scale, a: float32(p[3]) * scale)
  if a5:
    let shade = (a1.y + 1.0'f32) * 0.275'f32 + 0.75'f32 + (a1.z * a1.z - a1.x * a1.x) * 0.1'f32

    let value = if 1.0'f32 < shade: 1.0'f32 else: maxss(0.0'f32, shade)
    self.tessellator.color(Color(r: value * color.r, g: color.g * value, b: color.b * value, a: color.a))
  else:
    self.tessellator.normal(a1)
    self.tessellator.color(color)

proc `end`(self: TextureTessellator): MceMesh {.impl: "texturetessellator_end".} =
  self.tessellator.`end`(nil, false)

proc getStats(self: TextureTessellator): MemoryTrackerStats {.impl: "texturetessellator_getStats".} =
  MemoryTrackerStats(bytes: int32(((self.mask.len + 31) div 32) * 32), count: 1)

proc destruct(self: TextureTessellator) {.impl: "texturetessellator_destruct".} =
  self.mask = @[]
  MemoryTracker_destruct(self)
