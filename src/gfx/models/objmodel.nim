import std/strutils
import api
import gfxmodelstypes
import game/commands/commandstypes
import ../render/gfxrendertypes

type
  VertIndices = tuple[v: int32, vt: int32, vn: int32]

const
  objBlank = {' ', '\t'}
  objBlankCr = {' ', '\t', '\r'}
  objTripleEnd = {'/', ' ', '\t', '\r'}

func charAt(s: string, i: int): char =
  if i >= 0 and i < s.len: s[i] else: '\0'

func spanOf(s: string, i: int, accept: set[char]): int =
  var n = i
  while n < s.len and s[n] in accept:
    inc n
  n - i

func spanUntil(s: string, i: int, reject: set[char]): int =
  var n = i
  while n < s.len and s[n] notin reject:
    inc n
  n - i

func tail(s: string, i: int): string =
  if i < s.len: s[i ..< s.len] else: ""

func fixIndex(idx: int32, count: uint32): int32 =
  if idx < 1:
    if idx != 0:
      return cast[int32](count + cast[uint32](idx))
    return 0
  idx - 1

func floatAt(s: seq[float32], i: int): float32 =
  if i >= 0 and i < s.len: s[i] else: 0'f32

func clampUnit(value: float32): float32 =
  result = value
  if 1'f32 < result:
    result = 1'f32
  if not (result >= 0'f32):
    result = 0'f32

func `<`(a, b: VertIndices): bool =
  if a.v != b.v: return a.v < b.v
  if a.vt != b.vt: return a.vt < b.vt
  a.vn < b.vn

proc updateVertex(cache: var SortedMap[VertIndices, uint32], model: var ObjModel, positions, normals, texcoords: seq[float32], colors: seq[uint32], i: VertIndices): uint32 =
  if i in cache:
    return cache.getOrDefault(i)
  let base = int(i.v) * 3
  model.positions.add Vec3(x: floatAt(positions, base), y: floatAt(positions, base + 1), z: floatAt(positions, base + 2))
  if colors.len != 0:
    model.colors.add(if int(i.v) >= 0 and int(i.v) < colors.len: colors[int(i.v)] else: 0'u32)
  if i.vn >= 0:
    let n = int(i.vn) * 3
    model.unk10.add Vec3(x: floatAt(normals, n), y: floatAt(normals, n + 1), z: floatAt(normals, n + 2))
  if i.vt >= 0:
    let t = int(i.vt) * 2
    model.uvs.add Vec2(x: floatAt(texcoords, t), y: floatAt(texcoords, t + 1))
  result = uint32(model.positions.len) - 1'u32
  cache[i] = result

proc loadObjModelImpl(model: var ObjModel, location: ResourceLocation): bool {.exportc: "nb_objmodel_load", raises: [].} =
  var text = ""
  discard Resource.load(location, text)
  var positions: seq[float32]
  var normals: seq[float32]
  var texcoords: seq[float32]
  var colors: seq[uint32]
  var faces: seq[seq[VertIndices]]
  var name = ""
  var scanned = ""
  var pos = 0
  var failed = false
  while not failed and pos < text.len:

    var line = ""
    while true:
      if pos >= text.len:
        break
      let c = text[pos]
      if c == '\n':
        inc pos
        break
      if line.len == 0x4710 - 1:
        failed = true
        break
      line.add c
      inc pos
    let nul = line.find('\0')
    if nul >= 0:
      line.setLen(nul)
    if line.len != 0 and line[^1] == '\n':
      line.setLen(line.len - 1)
    if line.len != 0 and line[^1] == '\r':
      line.setLen(line.len - 1)
    if line.len == 0:
      continue
    var p = spanOf(line, 0, objBlank)
    let head = charAt(line, p)
    let next = charAt(line, p + 1)
    if head == 'f':
      if next == ' ' or next == '\t':
        p = p + 2 + spanOf(line, p + 2, objBlank)
        var face: seq[VertIndices]
        while charAt(line, p) notin {'\0', '\n', '\r'}:
          let normalCount = uint32(normals.len) div 3'u32
          let texcoordCount = uint32(texcoords.len) shr 1
          var v = cAtoi(tail(line, p))
          v = fixIndex(v, uint32(positions.len) div 3'u32)
          var vt = -1'i32
          var vn = -1'i32
          p = p + spanUntil(line, p, objTripleEnd)
          if charAt(line, p) == '/':
            if charAt(line, p + 1) == '/':
              p = p + 2
              vn = fixIndex(cAtoi(tail(line, p)), normalCount)
              p = p + spanUntil(line, p, objTripleEnd)
            else:
              p = p + 1
              vt = fixIndex(cAtoi(tail(line, p)), texcoordCount)
              p = p + spanUntil(line, p, objTripleEnd)
              if charAt(line, p) == '/':
                p = p + 1
                vn = fixIndex(cAtoi(tail(line, p)), normalCount)
                p = p + spanUntil(line, p, objTripleEnd)
          face.add((v: v, vt: vt, vn: vn))
          p = p + spanOf(line, p, objBlankCr)
        faces.add face
    elif head == 'g':
      if next == ' ' or next == '\t':
        var names: seq[string]
        while charAt(line, p) notin {'\0', '\n', '\r'}:

          let skip = spanOf(line, p, objBlank)
          let length = spanUntil(line, p, objBlankCr) - skip
          names.add(if length > 0: line[p + skip ..< p + skip + length] else: "")
          p = p + length
          p = p + spanOf(line, p, objBlankCr)
        if names.len < 2:
          name = ""
        else:
          name = names[1]
    elif head == 'o':
      if next == ' ' or next == '\t':

        var q = p + 2
        while q < line.len and line[q] in {' ', '\t', '\n', '\v', '\f', '\r'}:
          inc q
        var stop = q
        while stop < line.len and line[stop] notin {' ', '\t', '\n', '\v', '\f', '\r'}:
          inc stop
        if stop > q:
          scanned = line[q ..< stop]
        name = scanned
    elif head == 'v':
      if next == ' ' or next == '\t':
        p = p + 2 + spanOf(line, p + 2, objBlank)
        let x = cStrtod(tail(line, p))
        p = p + spanUntil(line, p, objBlankCr)
        p = p + spanOf(line, p, objBlank)
        let y = cStrtod(tail(line, p))
        p = p + spanUntil(line, p, objBlankCr)
        p = p + spanOf(line, p, objBlank)
        let z = cStrtod(tail(line, p))
        positions.add float32(x)
        positions.add float32(y)
        positions.add float32(z)
        p = p + spanUntil(line, p, objBlankCr)
        if charAt(line, p) != '\0':

          p = p + spanOf(line, p, objBlank)
          let r = float32(cStrtod(tail(line, p)))
          p = p + spanUntil(line, p, objBlankCr)
          p = p + spanOf(line, p, objBlank)
          let g = float32(cStrtod(tail(line, p)))
          p = p + spanUntil(line, p, objBlankCr)
          p = p + spanOf(line, p, objBlank)
          let b = float32(cStrtod(tail(line, p)))
          let red = clampUnit(r)
          let green = clampUnit(g)
          let blue = maxss(minss(b, 1'f32), 0'f32)
          colors.add((cast[uint32](cvttss2si32(red * 255'f32)) and 0xff'u32) or
            ((cast[uint32](cvttss2si32(green * 255'f32)) and 0xff'u32) shl 8) or
            (cast[uint32](cvttss2si32(blue * 255'f32)) shl 16) or 0xff000000'u32)
      elif next == 'n':
        let after = charAt(line, p + 2)
        if after == ' ' or after == '\t':
          p = p + 3 + spanOf(line, p + 3, objBlank)
          let x = cStrtod(tail(line, p))
          p = p + spanUntil(line, p, objBlankCr)
          p = p + spanOf(line, p, objBlank)
          let y = cStrtod(tail(line, p))
          p = p + spanUntil(line, p, objBlankCr)
          p = p + spanOf(line, p, objBlank)
          let z = cStrtod(tail(line, p))
          normals.add float32(x)
          normals.add float32(y)
          normals.add float32(z)
      elif next == 't':
        let after = charAt(line, p + 2)
        if after == ' ' or after == '\t':
          p = p + 3 + spanOf(line, p + 3, objBlank)
          let u = float32(cStrtod(tail(line, p)))
          p = p + spanUntil(line, p, objBlankCr)
          p = p + spanOf(line, p, objBlank)
          let v = float32(cStrtod(tail(line, p)))
          texcoords.add clampUnit(u)
          texcoords.add clampUnit(v)
  if faces.len != 0:
    model.name.setLen(0)
    model.positions.setLen(0)
    model.unk10.setLen(0)
    model.uvs.setLen(0)
    model.colors.setLen(0)
    model.unk34.setLen(0)
    var cache: SortedMap[VertIndices, uint32]
    for face in faces:

      let first = face[0]
      var middle: VertIndices = (v: -1'i32, vt: -1'i32, vn: -1'i32)
      var last: VertIndices
      if face.len > 1:
        last = face[1]
      for k in 2 ..< face.len:
        middle = last
        last = face[k]
        let a = updateVertex(cache, model, positions, normals, texcoords, colors, first)
        let b = updateVertex(cache, model, positions, normals, texcoords, colors, middle)
        let c = updateVertex(cache, model, positions, normals, texcoords, colors, last)
        model.unk34.add cast[int32](a)
        model.unk34.add cast[int32](b)
        model.unk34.add cast[int32](c)
    model.name = name
  model.positions.len != 0

proc clear(self: var ObjModel) {.impl: "objmodel_clear".} =
  self.name.setLen(0)
  self.positions.setLen(0)
  self.unk10.setLen(0)
  self.uvs.setLen(0)
  self.colors.setLen(0)
  self.unk34.setLen(0)

proc buildMesh(self: ObjModel, scale: float32): MceMesh {.impl: "objmodel_buildMesh".} =
  let tess = Tessellator.instance
  let floats = int32(self.positions.len * 3)
  tess.begin(McePrimitiveMode(2), floats)
  if floats > 2:
    let count = self.positions.len
    if self.colors.len == 0:
      for i in 0 ..< count:
        let p = self.positions[i]
        tess.vertexUV(p.x * scale, p.y * scale, p.z * scale, self.uvs[i].x, 1.0'f32 - self.uvs[i].y)
    else:
      for i in 0 ..< count:
        tess.colorABGR(cast[int32](self.colors[i]))
        let p = self.positions[i]
        tess.vertexUV(p.x * scale, p.y * scale, p.z * scale, self.uvs[i].x, 1.0'f32 - self.uvs[i].y)
  tess.beginIndices(0)
  let n = self.unk34.len
  if n > 2:
    for i in 0 ..< n div 3:
      tess.triangle(cast[uint32](self.unk34[3 * i]), cast[uint32](self.unk34[3 * i + 1]),
        cast[uint32](self.unk34[3 * i + 2]))
  result = tess.`end`(nil, false)
