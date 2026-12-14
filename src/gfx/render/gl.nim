import api

var immediateModeCache: int32 = -1

proc findMajorMinor(self: var GlVersion): int32 {.impl: "gl_findMajorMinor".} =
  let text = glGetString(0x1f02)
  let version = if text.isNil: "" else: $text
  self.major = 0
  self.minor = 0
  self.unka = false
  var digits = ""
  var state = 0
  var i = 0
  while state <= 3:
    let c = if i < version.len: version[i] else: '\0'
    if state == 0 or state == 2:
      if c in {'0' .. '9'}:
        digits.add c
        inc state
      elif c == '\0':
        break
    else:
      if c in {'0' .. '9'}:
        digits.add c
      else:
        var value = 0'u64
        for d in digits:
          value = min(value * 10 + uint64(ord(d) - ord('0')), 0x7fffffff'u64)
        if state == 1:
          self.major = int32(value)
        else:
          self.minor = int32(value)
        digits = ""
        inc state
        if c != '.':
          state = 5
        if c == '\0':
          break
    inc i

proc getOpenGLVersion(T: typedesc[Gl]): string {.impl: "gl_getOpenGLVersion".} =
  let text = glGetString(0x1f02)
  if text.isNil: "" else: $text

proc parse(T: typedesc[GlVersion]): GlVersion {.impl: "gl_parse".} =
  discard result.findMajorMinor()
  if result.major == 2:
    result.unk8 = 0
  elif result.major > 2:
    if result.minor == 1:
      result.unk8 = 2
    elif result.minor == 0:
      result.unk8 = 1
    elif result.minor > 1:
      result.unk8 = 3

proc isOpenGLES3(T: typedesc[Gl]): bool {.impl: "gl_isOpenGLES3".} =
  if Gl.hardwareOverideOpenGLES3:
    return false
  var version: GlVersion
  discard version.findMajorMinor()
  2 < version.major

proc supportsAnonymousVAO(T: typedesc[Gl]): bool {.impl: "gl_supportsAnonymousVAO".} =
  if immediateModeCache < 0:
    var version: GlVersion
    discard version.findMajorMinor()
    immediateModeCache = int32(version.unka) xor 1
  immediateModeCache == 1

proc supportsImmediateMode(T: typedesc[Gl]): bool {.impl: "gl_supportsImmediateMode".} =
  if immediateModeCache < 0:
    var version: GlVersion
    discard version.findMajorMinor()
    immediateModeCache = int32(version.unka) xor 1
  immediateModeCache == 1

proc getOpenGLVendor(T: typedesc[Gl]): string {.impl: "gl_getOpenGLVendor".} =
  let text = glGetString(0x1f00)
  if text.isNil: "" else: $text

proc getOpenGLRenderer(T: typedesc[Gl]): string {.impl: "gl_getOpenGLRenderer".} =
  let text = glGetString(0x1f01)
  if text.isNil: "" else: $text

proc getOpenGLExtensions(T: typedesc[Gl]): string {.impl: "gl_getOpenGLExtensions".} =
  let text = glGetString(0x1f03)
  if text.isNil: "" else: $text
