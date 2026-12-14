import std/[strutils, os, tables]
import wingl

{.pragma: gl, stdcall, raises: [], gcsafe.}
var
  glTraceOn*: bool
  glTraceLines*: seq[string]
  glTraceTextureName*: proc (texture: uint32): string {.nimcall, raises: [].}
  draws: int
  loaded: bool
  glGetUniformfv: proc (program: uint32, location: int32, params: pointer) {.gl.}
  glGetUniformiv: proc (program: uint32, location: int32, params: pointer) {.gl.}
  glGetVertexAttribiv: proc (index, pname: uint32, params: ptr int32) {.gl.}
  glGetVertexAttribPointerv: proc (index, pname: uint32, value: ptr pointer) {.gl.}
  buffers: Table[uint32, seq[uint8]]
  glGetTexLevelParameteriv: proc (target: uint32, level: int32, pname: uint32, params: ptr int32) {.gl.}
  glIsEnabled: proc (cap: uint32): GlBool {.gl.}

let allowed = existsEnv("NB_GL_TRACE")

proc glTraceAllowed*(): bool {.raises: [].} =
  allowed

proc glTraceBufferData*(buffer: uint32, size: int, data: pointer) {.raises: [].} =
  if not allowed or buffer == 0 or size < 0:
    return
  var copy = newSeq[uint8](size)
  if data != nil and size > 0:
    copyMem(addr copy[0], data, size)
  buffers[buffer] = move(copy)

proc glTraceBufferSubData*(buffer: uint32, offset, size: int, data: pointer) {.raises: [].} =
  if not allowed or data == nil or size <= 0 or offset < 0:
    return
  buffers.withValue(buffer, copy):
    if offset + size <= copy[].len:
      copyMem(addr copy[][offset], data, size)

proc glTraceBufferDeleted*(buffer: uint32) {.raises: [].} =
  if allowed:
    buffers.del(buffer)

proc copyOf(buffer: int32): ptr seq[uint8] {.raises: [].} =
  buffers.withValue(cast[uint32](buffer), copy):
    return addr copy[]

proc glTraceStart*() =
  if not glTraceAllowed():
    return
  if not loaded:
    loaded = true
    glGetUniformfv = cast[typeof(glGetUniformfv)](glProc("glGetUniformfv"))
    glGetUniformiv = cast[typeof(glGetUniformiv)](glProc("glGetUniformiv"))
    glGetVertexAttribiv = cast[typeof(glGetVertexAttribiv)](glProc("glGetVertexAttribiv"))
    glGetVertexAttribPointerv = cast[typeof(glGetVertexAttribPointerv)](glProc("glGetVertexAttribPointerv"))

    glGetTexLevelParameteriv = cast[typeof(glGetTexLevelParameteriv)](glProc("glGetTexLevelParameteriv"))
    glIsEnabled = cast[typeof(glIsEnabled)](glProc("glIsEnabled"))
  glTraceLines.setLen(0)
  draws = 0
  glTraceOn = glGetUniformfv != nil and glGetVertexAttribiv != nil and glIsEnabled != nil

proc glTraceStop*(): seq[string] =
  glTraceOn = false
  result = move(glTraceLines)
  glTraceLines = @[]

proc number(v: float32): string {.raises: [].} =
  result = formatFloat(float64(v), ffDecimal, 4)
  result.trimZeros()

proc integer(pname: uint32): int32 {.raises: [].} =
  glGetIntegerv(pname, addr result)

proc hex(v: int32): string {.raises: [].} =
  "0x" & toHex(v, 4)

proc components(kind: uint32): tuple[count: int, floats: bool, sampler: bool] {.raises: [].} =
  case kind
  of 0x1406: (1, true, false)
  of 0x8b50: (2, true, false)
  of 0x8b51: (3, true, false)
  of 0x8b52: (4, true, false)
  of 0x8b5a: (4, true, false)
  of 0x8b5b: (9, true, false)
  of 0x8b5c: (16, true, false)
  of 0x1404, 0x8b56: (1, false, false)
  of 0x8b53, 0x8b57: (2, false, false)
  of 0x8b54, 0x8b58: (3, false, false)
  of 0x8b55, 0x8b59: (4, false, false)
  of 0x8b5e, 0x8b60, 0x8b5f, 0x8b62: (1, false, true)
  else: (0, false, false)

proc textureLine(unit: int32): string {.raises: [].} =
  let active = integer(0x84e0)
  glActiveTexture(0x84c0'u32 + uint32(unit))
  let texture = integer(0x8069)
  result = "unit " & $unit & " texture " & $texture
  if texture != 0:
    var w, h, wrapS, wrapT, minFilter, magFilter: int32
    if glGetTexLevelParameteriv != nil:
      glGetTexLevelParameteriv(0xde1, 0, 0x1000, addr w)
      glGetTexLevelParameteriv(0xde1, 0, 0x1001, addr h)
    glGetTexParameteriv(0xde1, 0x2802, addr wrapS)
    glGetTexParameteriv(0xde1, 0x2803, addr wrapT)
    glGetTexParameteriv(0xde1, 0x2801, addr minFilter)
    glGetTexParameteriv(0xde1, 0x2800, addr magFilter)
    result.add " " & $w & "x" & $h & " wrap " & hex(wrapS) & " " & hex(wrapT) & " min " & hex(minFilter) & " mag " & hex(magFilter)
    if glTraceTextureName != nil:
      result.add " " & glTraceTextureName(cast[uint32](texture))
  glActiveTexture(cast[uint32](active))

proc uniformLines(program: uint32) {.raises: [].} =
  var count: int32
  glGetProgramiv(program, 0x8b86, addr count)
  for i in 0 ..< count:
    var name = newString(128)
    var length, size: int32
    var kind: uint32
    glGetActiveUniform(program, uint32(i), 127, addr length, addr size, addr kind, cast[ptr char](addr name[0]))
    name.setLen(max(length, 0))
    let shape = components(kind)
    let base = if name.endsWith("[0]"): name.substr(0, name.len - 4) else: name
    for element in 0 ..< min(int(size), 4):
      let full = if size > 1: base & "[" & $element & "]" else: name
      let location = glGetUniformLocation(program, cast[ptr char](cstring(full)))
      var line = "  uniform " & full & " " & hex(cast[int32](kind)) & " ="
      if location < 0 or shape.count == 0:
        line.add " ?"
      elif shape.floats:
        var values: array[16, float32]
        glGetUniformfv(program, location, addr values[0])
        for k in 0 ..< shape.count:
          line.add " " & number(values[k])
      else:
        var values: array[4, int32]
        glGetUniformiv(program, location, addr values[0])
        for k in 0 ..< shape.count:
          line.add " " & $values[k]
        if shape.sampler:
          line.add " -> " & textureLine(values[0])
      glTraceLines.add line

proc stateLine(): string {.raises: [].} =
  var mask: array[4, int32]
  glGetIntegerv(0xc23, addr mask[0])
  var viewport: array[4, int32]
  glGetIntegerv(0xba2, addr viewport[0])
  result = "  state framebuffer " & $integer(0x8ca6) & " viewport " & $viewport[0] & " " & $viewport[1] & " " & $viewport[2] & " " & $viewport[3] &
    " blend " & $glIsEnabled(0xbe2) & " (" & hex(integer(0x80c9)) & " " & hex(integer(0x80c8)) & " " & hex(integer(0x80cb)) & " " &
    hex(integer(0x80ca)) & ") depth test " & $glIsEnabled(0xb71) & " func " & hex(integer(0xb74)) & " write " & $integer(0xb72) &
    " cull " & $glIsEnabled(0xb44) & " " & hex(integer(0xb45)) & " front " & hex(integer(0xb46)) & " stencil " & $glIsEnabled(0xb90) &
    " scissor " & $glIsEnabled(0xc11) & " offset " & $glIsEnabled(0x8037) & " a2c " & $glIsEnabled(0x809e) & " colour mask " &
    $mask[0] & $mask[1] & $mask[2] & $mask[3]

proc typeSize(kind: int32): int {.raises: [].} =
  case kind
  of 0x1400, 0x1401: 1
  of 0x1402, 0x1403, 0x140b: 2
  else: 4

proc component(data: ptr UncheckedArray[uint8], kind: int32, normalized: bool): float32 {.raises: [].} =
  case kind
  of 0x1400:
    let v = cast[ptr int8](data)[]
    if normalized: max(float32(v) / 127'f32, -1'f32) else: float32(v)
  of 0x1401:
    if normalized: float32(data[0]) / 255'f32 else: float32(data[0])
  of 0x1402:
    let v = cast[ptr int16](data)[]
    if normalized: max(float32(v) / 32767'f32, -1'f32) else: float32(v)
  of 0x1403:
    let v = cast[ptr uint16](data)[]
    if normalized: float32(v) / 65535'f32 else: float32(v)
  of 0x1406:
    cast[ptr float32](data)[]
  else:
    float32(cast[ptr int32](data)[])

proc attributeLines(program: uint32, first, last: int) {.raises: [].} =
  var count: int32
  glGetProgramiv(program, 0x8b89, addr count)
  for i in 0 ..< count:
    var name = newString(128)
    var length, size: int32
    var kind: uint32
    glGetActiveAttrib(program, uint32(i), 127, addr length, addr size, addr kind, cast[ptr char](addr name[0]))
    name.setLen(max(length, 0))
    let location = glGetAttribLocation(program, cast[ptr char](cstring(name)))
    if location < 0:
      continue
    var enabled, width, stride, dataKind, normalized, buffer: int32
    var offset: pointer
    glGetVertexAttribiv(uint32(location), 0x8622, addr enabled)
    glGetVertexAttribiv(uint32(location), 0x8623, addr width)
    glGetVertexAttribiv(uint32(location), 0x8624, addr stride)
    glGetVertexAttribiv(uint32(location), 0x8625, addr dataKind)
    glGetVertexAttribiv(uint32(location), 0x886a, addr normalized)
    glGetVertexAttribiv(uint32(location), 0x889f, addr buffer)
    glGetVertexAttribPointerv(uint32(location), 0x8645, addr offset)
    var line = "  attribute " & name & " location " & $location & " enabled " & $enabled & " size " & $width & " type " & hex(dataKind) &
      " normalized " & $normalized & " stride " & $stride & " offset " & $cast[int](offset) & " buffer " & $buffer
    let data = copyOf(buffer)
    if enabled != 0 and stride > 0 and last >= first and dataKind != 0x8d9f and dataKind != 0x8368 and data != nil:
      let step = typeSize(dataKind)
      let start = cast[int](offset) + first * int(stride)
      let total = (last - first) * int(stride) + step * int(width)
      if start >= 0 and start + total <= data[].len:
        var low, high, head: array[4, float32]
        for v in 0 .. last - first:
          for c in 0 ..< min(int(width), 4):
            let value = component(cast[ptr UncheckedArray[uint8]](addr data[][start + v * int(stride) + c * step]), dataKind, normalized != 0)
            if v == 0:
              low[c] = value
              high[c] = value
              head[c] = value
            else:
              low[c] = min(low[c], value)
              high[c] = max(high[c], value)
        line.add ", first"
        for c in 0 ..< min(int(width), 4):
          line.add " " & number(head[c])
        line.add ", min"
        for c in 0 ..< min(int(width), 4):
          line.add " " & number(low[c])
        line.add ", max"
        for c in 0 ..< min(int(width), 4):
          line.add " " & number(high[c])
      else:
        line.add ", outside of its buffer of " & $data[].len & " bytes"
    glTraceLines.add line

proc glTraceDraw*(label: string, program: uint32, mode: uint32, first, count: int32, indexKind: uint32, indices: pointer) {.raises: [].} =
  inc draws
  var line = "draw " & $draws & ": mode " & $mode & " count " & $count
  var low = int(first)
  var high = int(first) + int(count) - 1
  if indexKind != 0:
    let elementBuffer = integer(0x8895)
    line.add " indexed " & hex(cast[int32](indexKind)) & " offset " & $cast[int](indices) & " buffer " & $elementBuffer
    low = 0
    high = -1
    let data = copyOf(elementBuffer)
    if data != nil and count > 0:
      let step = if indexKind == 0x1401: 1 elif indexKind == 0x1403: 2 else: 4
      let start = cast[int](indices)
      let total = int(count) * step
      if start >= 0 and start + total <= data[].len:
        low = high(int32)
        for i in 0 ..< int(count):
          let at = start + i * step
          let index = if step == 1: int(data[][at]) elif step == 2: int(cast[ptr uint16](addr data[][at])[]) else: int(cast[ptr uint32](addr data[][at])[])
          low = min(low, index)
          high = max(high, index)
        line.add " vertices " & $low & " .. " & $high
  else:
    line.add " first " & $first
  glTraceLines.add line & " program " & $program & " " & label
  glTraceLines.add stateLine()
  uniformLines(program)
  attributeLines(program, low, min(high, low + 65535))
