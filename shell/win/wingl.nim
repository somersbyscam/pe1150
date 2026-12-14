import std/strutils
import winbase, winwindow

type
  GlBool* = uint8
  FboKind* = enum
    fkNone, fkExt, fkCore
  GlCaps* = object
    es*: bool
    major*, minor*: int32
    glsl*: int32
    glslEs3*: int32
    version*, vendor*, renderer*: string
    extensions*: seq[string]
    fbo*: FboKind
    packedDepthStencil*: bool
    blit*: bool
    multisample*: bool
    texStorage*: bool
    invalidate*: bool
    npot*: bool
    anisotropy*: bool
    maxTextureSize*: int32
  Offscreen* = object
    fbo*: uint32
    color*: uint32
    depth*: uint32
    width*, height*: int32

{.pragma: gl, stdcall, raises: [], gcsafe.}
var
  glActiveTexture*: proc (texture: uint32) {.gl.}
  glAttachShader*: proc (program, shader: uint32) {.gl.}
  glBindBuffer*: proc (target, buffer: uint32) {.gl.}
  glBindFramebuffer*: proc (target, framebuffer: uint32) {.gl.}
  glBindRenderbuffer*: proc (target, renderbuffer: uint32) {.gl.}
  glBindTexture*: proc (target, texture: uint32) {.gl.}
  glBlendFunc*: proc (sfactor, dfactor: uint32) {.gl.}
  glBlendFuncSeparate*: proc (srcRgb, dstRgb, srcAlpha, dstAlpha: uint32) {.gl.}
  glBlitFramebuffer*: proc (sx0, sy0, sx1, sy1, dx0, dy0, dx1, dy1: int32, mask, filter: uint32) {.gl.}
  glBufferData*: proc (target: uint32, size: int, data: pointer, usage: uint32) {.gl.}
  glBufferSubData*: proc (target: uint32, offset: int, size: int, data: pointer) {.gl.}
  glCheckFramebufferStatus*: proc (target: uint32): uint32 {.gl.}
  glClear*: proc (mask: uint32) {.gl.}
  glClearColor*: proc (r, g, b, a: float32) {.gl.}
  glClearDepth*: proc (depth: float64) {.gl.}
  glClearDepthf*: proc (depth: float32) {.gl.}
  glClearStencil*: proc (s: int32) {.gl.}
  glColorMask*: proc (r, g, b, a: GlBool) {.gl.}
  glCompileShader*: proc (shader: uint32) {.gl.}
  glCreateProgram*: proc (): uint32 {.gl.}
  glCreateShader*: proc (kind: uint32): uint32 {.gl.}
  glCullFace*: proc (mode: uint32) {.gl.}
  glDeleteBuffers*: proc (n: int32, names: ptr uint32) {.gl.}
  glDeleteFramebuffers*: proc (n: int32, names: ptr uint32) {.gl.}
  glDeleteProgram*: proc (program: uint32) {.gl.}
  glDeleteRenderbuffers*: proc (n: int32, names: ptr uint32) {.gl.}
  glDeleteShader*: proc (shader: uint32) {.gl.}
  glDeleteTextures*: proc (n: int32, names: ptr uint32) {.gl.}
  glDepthFunc*: proc (fn: uint32) {.gl.}
  glDepthMask*: proc (flag: GlBool) {.gl.}
  glDepthRange*: proc (near, far: float64) {.gl.}
  glDepthRangef*: proc (near, far: float32) {.gl.}
  glDisable*: proc (cap: uint32) {.gl.}
  glDrawArrays*: proc (mode: uint32, first, count: int32) {.gl.}
  glDrawElements*: proc (mode: uint32, count: int32, kind: uint32, indices: pointer) {.gl.}
  glEnable*: proc (cap: uint32) {.gl.}
  glEnableVertexAttribArray*: proc (index: uint32) {.gl.}
  glFinish*: proc () {.gl.}
  glFlush*: proc () {.gl.}
  glFramebufferRenderbuffer*: proc (target, attachment, renderbufferTarget, renderbuffer: uint32) {.gl.}
  glFramebufferTexture2D*: proc (target, attachment, textarget, texture: uint32, level: int32) {.gl.}
  glGenBuffers*: proc (n: int32, names: ptr uint32) {.gl.}
  glGenFramebuffers*: proc (n: int32, names: ptr uint32) {.gl.}
  glGenRenderbuffers*: proc (n: int32, names: ptr uint32) {.gl.}
  glGenTextures*: proc (n: int32, names: ptr uint32) {.gl.}
  glGetActiveAttrib*: proc (program, index: uint32, bufSize: int32, length, size: ptr int32, kind: ptr uint32, name: ptr char) {.gl.}
  glGetActiveUniform*: proc (program, index: uint32, bufSize: int32, length, size: ptr int32, kind: ptr uint32, name: ptr char) {.gl.}
  glGetAttribLocation*: proc (program: uint32, name: ptr char): int32 {.gl.}
  glGetError*: proc (): uint32 {.gl.}
  glGetIntegerv*: proc (pname: uint32, data: ptr int32) {.gl.}
  glGetProgramInfoLog*: proc (program: uint32, bufSize: int32, length: ptr int32, log: ptr char) {.gl.}
  glGetProgramiv*: proc (program, pname: uint32, params: ptr int32) {.gl.}
  glGetShaderInfoLog*: proc (shader: uint32, bufSize: int32, length: ptr int32, log: ptr char) {.gl.}
  glGetShaderPrecisionFormat*: proc (shaderType, precisionType: uint32, range, precision: ptr int32) {.gl.}
  glGetShaderiv*: proc (shader, pname: uint32, params: ptr int32) {.gl.}
  glGetString*: proc (name: uint32): cstring {.gl.}
  glGetStringi*: proc (name, index: uint32): cstring {.gl.}
  glGetTexParameteriv*: proc (target, pname: uint32, params: ptr int32) {.gl.}
  glGetUniformLocation*: proc (program: uint32, name: ptr char): int32 {.gl.}
  glInvalidateFramebuffer*: proc (target: uint32, count: int32, attachments: ptr uint32) {.gl.}
  glIsTexture*: proc (texture: uint32): GlBool {.gl.}
  glLinkProgram*: proc (program: uint32) {.gl.}
  glPixelStorei*: proc (pname: uint32, param: int32) {.gl.}
  glPolygonOffset*: proc (factor, units: float32) {.gl.}
  glReadPixels*: proc (x, y, width, height: int32, format, kind: uint32, pixels: pointer) {.gl.}
  glReleaseShaderCompiler*: proc () {.gl.}
  glRenderbufferStorage*: proc (target, internalformat: uint32, width, height: int32) {.gl.}
  glRenderbufferStorageMultisample*: proc (target: uint32, samples: int32, internalformat: uint32, width, height: int32) {.gl.}
  glScissor*: proc (x, y, width, height: int32) {.gl.}
  glShaderSource*: proc (shader: uint32, count: int32, sources: ptr cstring, lengths: ptr int32) {.gl.}
  glStencilFuncSeparate*: proc (face, fn: uint32, reference: int32, mask: uint32) {.gl.}
  glStencilMask*: proc (mask: uint32) {.gl.}
  glStencilOpSeparate*: proc (face, sfail, dpfail, dppass: uint32) {.gl.}
  glTexImage2D*: proc (target: uint32, level, internalformat, width, height, border: int32, format, kind: uint32, pixels: pointer) {.gl.}
  glTexParameteri*: proc (target, pname: uint32, param: int32) {.gl.}
  glTexStorage2D*: proc (target: uint32, levels: int32, internalformat: uint32, width, height: int32) {.gl.}
  glTexStorage2DMultisample*: proc (target: uint32, samples: int32, internalformat: uint32, width, height: int32, fixedLocations: GlBool) {.gl.}
  glTexSubImage2D*: proc (target: uint32, level, xoffset, yoffset, width, height: int32, format, kind: uint32, pixels: pointer) {.gl.}
  glTexSubImage3D*: proc (target: uint32, level, xoffset, yoffset, zoffset, width, height, depth: int32, format, kind: uint32, pixels: pointer) {.gl.}
  glUniform1fv*: proc (location, count: int32, value: pointer) {.gl.}
  glUniform1i*: proc (location, v0: int32) {.gl.}
  glUniform1iv*: proc (location, count: int32, value: pointer) {.gl.}
  glUniform2fv*: proc (location, count: int32, value: pointer) {.gl.}
  glUniform2iv*: proc (location, count: int32, value: pointer) {.gl.}
  glUniform3fv*: proc (location, count: int32, value: pointer) {.gl.}
  glUniform3iv*: proc (location, count: int32, value: pointer) {.gl.}
  glUniform4fv*: proc (location, count: int32, value: pointer) {.gl.}
  glUniform4iv*: proc (location, count: int32, value: pointer) {.gl.}
  glUniformMatrix2fv*: proc (location, count: int32, transpose: GlBool, value: pointer) {.gl.}
  glUniformMatrix3fv*: proc (location, count: int32, transpose: GlBool, value: pointer) {.gl.}
  glUniformMatrix4fv*: proc (location, count: int32, transpose: GlBool, value: pointer) {.gl.}
  glUseProgram*: proc (program: uint32) {.gl.}
  glVertexAttribPointer*: proc (index: uint32, size: int32, kind: uint32, normalized: GlBool, stride: int32, offset: pointer) {.gl.}
  glViewport*: proc (x, y, width, height: int32) {.gl.}

var
  caps*: GlCaps
  opengl32: Handle

proc glProc*(name: cstring): pointer {.raises: [].} =
  result = wglGetProcAddress(name)
  let value = cast[int](result)
  if value >= -1 and value <= 3:
    if opengl32 == nil:
      opengl32 = loadLibraryA("opengl32.dll")
    result = getProcAddress(opengl32, name)

template load(target: untyped, name: string) =
  target = cast[typeof(target)](glProc(name))

proc hasExtension*(name: string): bool {.raises: [].} =
  name in caps.extensions

proc parseVersion(text: string, major, minor: var int32) =
  var i = 0
  while i < text.len and text[i] notin {'0' .. '9'}:
    inc i
  while i < text.len and text[i] in {'0' .. '9'}:
    major = major * 10 + int32(ord(text[i]) - ord('0'))
    inc i
  if i < text.len and text[i] == '.':
    inc i
    while i < text.len and text[i] in {'0' .. '9'}:
      minor = minor * 10 + int32(ord(text[i]) - ord('0'))
      inc i

proc loadGl*(profile: GlProfile): string =
  caps = GlCaps(es: profile == gpEs)
  load(glGetString, "glGetString")
  load(glGetIntegerv, "glGetIntegerv")
  load(glGetError, "glGetError")
  if glGetString == nil or glGetIntegerv == nil:
    return "no opengl entry points"
  let version = glGetString(0x1f02)
  if version == nil:
    return "no current opengl context"
  caps.version = $version
  caps.vendor = $glGetString(0x1f00)
  caps.renderer = $glGetString(0x1f01)
  parseVersion(caps.version, caps.major, caps.minor)
  load(glGetStringi, "glGetStringi")
  let list = glGetString(0x1f03)
  if list != nil:
    caps.extensions = ($list).splitWhitespace()
  elif glGetStringi != nil:
    var count: int32
    glGetIntegerv(0x821d, addr count)
    for i in 0 ..< count:
      caps.extensions.add $glGetStringi(0x1f03, uint32(i))
  if not caps.es and caps.major < 2:
    return "opengl 2.0 is needed, the driver has " & caps.version
  load(glActiveTexture, "glActiveTexture")
  load(glAttachShader, "glAttachShader")
  load(glBindBuffer, "glBindBuffer")
  load(glBindTexture, "glBindTexture")
  load(glBlendFunc, "glBlendFunc")
  load(glBlendFuncSeparate, "glBlendFuncSeparate")
  load(glBufferData, "glBufferData")
  load(glBufferSubData, "glBufferSubData")
  load(glClear, "glClear")
  load(glClearColor, "glClearColor")
  load(glClearDepth, "glClearDepth")
  load(glClearDepthf, "glClearDepthf")
  load(glClearStencil, "glClearStencil")
  load(glColorMask, "glColorMask")
  load(glCompileShader, "glCompileShader")
  load(glCreateProgram, "glCreateProgram")
  load(glCreateShader, "glCreateShader")
  load(glCullFace, "glCullFace")
  load(glDeleteBuffers, "glDeleteBuffers")
  load(glDeleteProgram, "glDeleteProgram")
  load(glDeleteShader, "glDeleteShader")
  load(glDeleteTextures, "glDeleteTextures")
  load(glDepthFunc, "glDepthFunc")
  load(glDepthMask, "glDepthMask")
  load(glDepthRange, "glDepthRange")
  load(glDepthRangef, "glDepthRangef")
  load(glDisable, "glDisable")
  load(glDrawArrays, "glDrawArrays")
  load(glDrawElements, "glDrawElements")
  load(glEnable, "glEnable")
  load(glEnableVertexAttribArray, "glEnableVertexAttribArray")
  load(glFinish, "glFinish")
  load(glFlush, "glFlush")
  load(glGenBuffers, "glGenBuffers")
  load(glGenTextures, "glGenTextures")
  load(glGetActiveAttrib, "glGetActiveAttrib")
  load(glGetActiveUniform, "glGetActiveUniform")
  load(glGetAttribLocation, "glGetAttribLocation")
  load(glGetProgramInfoLog, "glGetProgramInfoLog")
  load(glGetProgramiv, "glGetProgramiv")
  load(glGetShaderInfoLog, "glGetShaderInfoLog")
  load(glGetShaderPrecisionFormat, "glGetShaderPrecisionFormat")
  load(glGetShaderiv, "glGetShaderiv")
  load(glGetTexParameteriv, "glGetTexParameteriv")
  load(glGetUniformLocation, "glGetUniformLocation")
  load(glIsTexture, "glIsTexture")
  load(glLinkProgram, "glLinkProgram")
  load(glPixelStorei, "glPixelStorei")
  load(glPolygonOffset, "glPolygonOffset")
  load(glReadPixels, "glReadPixels")
  load(glReleaseShaderCompiler, "glReleaseShaderCompiler")
  load(glScissor, "glScissor")
  load(glShaderSource, "glShaderSource")
  load(glStencilFuncSeparate, "glStencilFuncSeparate")
  load(glStencilMask, "glStencilMask")
  load(glStencilOpSeparate, "glStencilOpSeparate")
  load(glTexImage2D, "glTexImage2D")
  load(glTexParameteri, "glTexParameteri")
  load(glTexSubImage2D, "glTexSubImage2D")
  load(glTexSubImage3D, "glTexSubImage3D")
  load(glUniform1fv, "glUniform1fv")
  load(glUniform1i, "glUniform1i")
  load(glUniform1iv, "glUniform1iv")
  load(glUniform2fv, "glUniform2fv")
  load(glUniform2iv, "glUniform2iv")
  load(glUniform3fv, "glUniform3fv")
  load(glUniform3iv, "glUniform3iv")
  load(glUniform4fv, "glUniform4fv")
  load(glUniform4iv, "glUniform4iv")
  load(glUniformMatrix2fv, "glUniformMatrix2fv")
  load(glUniformMatrix3fv, "glUniformMatrix3fv")
  load(glUniformMatrix4fv, "glUniformMatrix4fv")
  load(glUseProgram, "glUseProgram")
  load(glVertexAttribPointer, "glVertexAttribPointer")
  load(glViewport, "glViewport")
  if glCreateShader == nil or glBindBuffer == nil or glVertexAttribPointer == nil or glStencilOpSeparate == nil:
    return "the entry points of opengl 2.0 are missing"

  if caps.es or caps.major >= 3 or hasExtension("GL_ARB_framebuffer_object"):
    caps.fbo = fkCore
    load(glBindFramebuffer, "glBindFramebuffer")
    load(glBindRenderbuffer, "glBindRenderbuffer")
    load(glCheckFramebufferStatus, "glCheckFramebufferStatus")
    load(glDeleteFramebuffers, "glDeleteFramebuffers")
    load(glDeleteRenderbuffers, "glDeleteRenderbuffers")
    load(glFramebufferRenderbuffer, "glFramebufferRenderbuffer")
    load(glFramebufferTexture2D, "glFramebufferTexture2D")
    load(glGenFramebuffers, "glGenFramebuffers")
    load(glGenRenderbuffers, "glGenRenderbuffers")
    load(glRenderbufferStorage, "glRenderbufferStorage")
    load(glBlitFramebuffer, "glBlitFramebuffer")
    load(glRenderbufferStorageMultisample, "glRenderbufferStorageMultisample")
    caps.packedDepthStencil = not caps.es or caps.major >= 3 or hasExtension("GL_OES_packed_depth_stencil")
    caps.blit = glBlitFramebuffer != nil
    caps.multisample = glRenderbufferStorageMultisample != nil
  elif hasExtension("GL_EXT_framebuffer_object"):
    caps.fbo = fkExt
    load(glBindFramebuffer, "glBindFramebufferEXT")
    load(glBindRenderbuffer, "glBindRenderbufferEXT")
    load(glCheckFramebufferStatus, "glCheckFramebufferStatusEXT")
    load(glDeleteFramebuffers, "glDeleteFramebuffersEXT")
    load(glDeleteRenderbuffers, "glDeleteRenderbuffersEXT")
    load(glFramebufferRenderbuffer, "glFramebufferRenderbufferEXT")
    load(glFramebufferTexture2D, "glFramebufferTexture2DEXT")
    load(glGenFramebuffers, "glGenFramebuffersEXT")
    load(glGenRenderbuffers, "glGenRenderbuffersEXT")
    load(glRenderbufferStorage, "glRenderbufferStorageEXT")
    caps.packedDepthStencil = hasExtension("GL_EXT_packed_depth_stencil")
    if hasExtension("GL_EXT_framebuffer_blit"):
      load(glBlitFramebuffer, "glBlitFramebufferEXT")
      caps.blit = glBlitFramebuffer != nil
    if hasExtension("GL_EXT_framebuffer_multisample"):
      load(glRenderbufferStorageMultisample, "glRenderbufferStorageMultisampleEXT")
      caps.multisample = glRenderbufferStorageMultisample != nil
  if caps.fbo != fkNone and (glBindFramebuffer == nil or glFramebufferTexture2D == nil):
    caps.fbo = fkNone
  if caps.es and caps.major >= 3 or not caps.es and (caps.major > 4 or caps.major == 4 and caps.minor >= 2) or
      hasExtension("GL_ARB_texture_storage"):
    load(glTexStorage2D, "glTexStorage2D")
    caps.texStorage = glTexStorage2D != nil
  load(glTexStorage2DMultisample, "glTexStorage2DMultisample")
  if caps.es and caps.major >= 3 or not caps.es and (caps.major > 4 or caps.major == 4 and caps.minor >= 3) or
      hasExtension("GL_ARB_invalidate_subdata"):
    load(glInvalidateFramebuffer, "glInvalidateFramebuffer")
    caps.invalidate = glInvalidateFramebuffer != nil
  caps.npot = caps.es and caps.major >= 3 or not caps.es
  caps.anisotropy = hasExtension("GL_EXT_texture_filter_anisotropic")
  glGetIntegerv(0xd33, addr caps.maxTextureSize)
  if not caps.es:

    if caps.major >= 3:
      caps.glsl = 130
    elif caps.minor >= 1:
      caps.glsl = 120
    else:
      caps.glsl = 110
    if caps.major > 3 or caps.major == 3 and caps.minor >= 3:
      caps.glslEs3 = 330
  ""

proc joinSources*(count: int32, sources: ptr cstring, lengths: ptr int32): string {.raises: [].} =
  let texts = cast[ptr UncheckedArray[cstring]](sources)
  let sizes = cast[ptr UncheckedArray[int32]](lengths)
  for i in 0 ..< int(count):
    if texts[i] == nil:
      continue
    let size = if lengths != nil and sizes[i] >= 0: int(sizes[i]) else: texts[i].len
    let start = result.len
    result.setLen(start + size)
    if size > 0:
      copyMem(addr result[start], texts[i], size)

proc blankPrecisionStatements(text: var string) {.raises: [].} =
  var i = 0
  var lineStart = true
  while i < text.len:
    let c = text[i]
    if c == '/' and i + 1 < text.len and text[i + 1] == '/':
      while i < text.len and text[i] != '\n':
        inc i
      continue
    if c == '/' and i + 1 < text.len and text[i + 1] == '*':
      i += 2
      while i + 1 < text.len and not (text[i] == '*' and text[i + 1] == '/'):
        inc i
      i += 2
      continue
    if c == '\n':
      lineStart = true
      inc i
      continue
    if c in {' ', '\t', '\r'}:
      inc i
      continue
    if lineStart and c == 'p' and text.continuesWith("precision", i) and i + 9 < text.len and text[i + 9] in {' ', '\t'}:
      var stop = i
      while stop < text.len and text[stop] notin {';', '\n'}:
        inc stop
      if stop < text.len and text[stop] == ';':
        for k in i .. stop:
          text[k] = ' '
        i = stop + 1
        continue
    lineStart = c in {';', '{', '}'}
    inc i

proc translateShader*(source: string, es3: var bool): string {.raises: [].} =
  es3 = false
  if caps.es or caps.glsl == 0:
    return source

  var i = 0
  while i < source.len and source[i] in {' ', '\t', '\r', '\n'}:
    inc i
  if not source.continuesWith("#version", i):

    result = (if caps.glsl >= 130: "#version 130\n" else: "#version " & $caps.glsl & "\n#define highp\n#define mediump\n#define lowp\n#line 1\n") & source
    if caps.glsl < 130:
      blankPrecisionStatements(result)
    return
  var lineEnd = i
  while lineEnd < source.len and source[lineEnd] != '\n':
    inc lineEnd
  let directive = source.substr(i, lineEnd - 1)
  let rest = source.substr(min(lineEnd + 1, source.len))
  es3 = directive.contains("300")
  if es3:

    return "#version " & $(if caps.glslEs3 != 0: caps.glslEs3 else: 330) & "\n" & rest
  if caps.glsl >= 130:
    return "#version 130\n" & rest
  result = "#version " & $caps.glsl & "\n#define highp\n#define mediump\n#define lowp\n#line 2\n" & rest
  blankPrecisionStatements(result)

proc resizeOffscreen*(target: var Offscreen, width, height: int32) {.raises: [].} =
  if target.fbo == 0 or width <= 0 or height <= 0 or (width == target.width and height == target.height):
    return
  var texture, renderbuffer: int32
  glGetIntegerv(0x8069, addr texture)
  glGetIntegerv(0x8ca7, addr renderbuffer)
  glBindTexture(0xde1, target.color)
  glTexImage2D(0xde1, 0, 0x1908, width, height, 0, 0x1908, 0x1401, nil)
  glBindTexture(0xde1, cast[uint32](texture))
  glBindRenderbuffer(0x8d41, target.depth)
  glRenderbufferStorage(0x8d41, (if caps.packedDepthStencil: 0x88f0'u32 else: 0x81a5'u32), width, height)
  glBindRenderbuffer(0x8d41, cast[uint32](renderbuffer))
  target.width = width
  target.height = height

proc createOffscreen*(target: var Offscreen, width, height: int32): string {.raises: [].} =
  if caps.fbo == fkNone:
    return "the driver has no framebuffer objects"
  target.width = width
  target.height = height
  var previous: int32
  glGetIntegerv(0x8ca6, addr previous)
  glGenFramebuffers(1, addr target.fbo)
  glBindFramebuffer(0x8d40, target.fbo)
  glGenTextures(1, addr target.color)
  glBindTexture(0xde1, target.color)
  glTexParameteri(0xde1, 0x2801, 0x2600)
  glTexParameteri(0xde1, 0x2800, 0x2600)
  glTexParameteri(0xde1, 0x2802, 0x812f)
  glTexParameteri(0xde1, 0x2803, 0x812f)
  glTexImage2D(0xde1, 0, 0x1908, width, height, 0, 0x1908, 0x1401, nil)
  glBindTexture(0xde1, 0)
  glFramebufferTexture2D(0x8d40, 0x8ce0, 0xde1, target.color, 0)
  glGenRenderbuffers(1, addr target.depth)
  glBindRenderbuffer(0x8d41, target.depth)
  if caps.packedDepthStencil:
    glRenderbufferStorage(0x8d41, 0x88f0, width, height)
    glFramebufferRenderbuffer(0x8d40, 0x8d00, 0x8d41, target.depth)
    glFramebufferRenderbuffer(0x8d40, 0x8d20, 0x8d41, target.depth)
  else:
    glRenderbufferStorage(0x8d41, 0x81a5, width, height)
    glFramebufferRenderbuffer(0x8d40, 0x8d00, 0x8d41, target.depth)
  glBindRenderbuffer(0x8d41, 0)
  let status = glCheckFramebufferStatus(0x8d40)
  glBindFramebuffer(0x8d40, cast[uint32](previous))
  if status != 0x8cd5:
    return "the framebuffer of the run is not complete: 0x" & toHex(status, 4)
  ""

proc destroyOffscreen*(target: var Offscreen) {.raises: [].} =
  if target.fbo != 0:
    glDeleteFramebuffers(1, addr target.fbo)
    glDeleteTextures(1, addr target.color)
    glDeleteRenderbuffers(1, addr target.depth)
  target = Offscreen()
