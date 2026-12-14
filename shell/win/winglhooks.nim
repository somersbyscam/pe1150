import std/[strutils, tables]
import api
import winbase, winwindow, wingl, wingltrace

type
  GlPresentation* = enum
    gpEs2
    gpEs3
  GlFrameStats* = object
    drawCalls*: int
    vertices*: int
    textureUploads*: int
    bufferUploads*: int

var
  glHookWindow*: ptr Window
  glHookOffscreen*: Offscreen
  glHookStats*: GlFrameStats
  glHookLog*: proc (text: string) {.nimcall, raises: [].}
  glHookSwapInterval*: int32 = -1
  glHookShaderErrors*: int
  presentation: GlPresentation
  versionText, extensionText, vendorText, rendererText: string
  shaderKinds: seq[tuple[shader: uint32, source: string]]

var
  programShaders: seq[tuple[program: uint32, shaders: seq[uint32]]]
  programDraws: seq[tuple[program: uint32, draws: int, vertices: int]]
  currentProgram: uint32

var
  boundBuffers: array[2, uint32]
  bufferSizes: Table[uint32, int]

proc noteBufferData(target: uint32, size: int, data: pointer) {.raises: [].} =
  if target == 0x8892'u32 or target == 0x8893'u32:
    bufferSizes[boundBuffers[int(target - 0x8892'u32)]] = size
    glTraceBufferData(boundBuffers[int(target - 0x8892'u32)], size, data)

proc glHookBufferBytes*(): tuple[buffers: int, bytes: int] =
  for id, size in bufferSizes.pairs:
    inc result.buffers
    result.bytes += size

proc countDraw(count: int32) {.raises: [].} =
  inc glHookStats.drawCalls
  glHookStats.vertices += int(count)
  for item in programDraws.mitems:
    if item.program == currentProgram:
      inc item.draws
      item.vertices += int(count)
      return
  programDraws.add (currentProgram, 1, int(count))

proc glHookProgramReset*() =
  programDraws.setLen(0)

proc shaderLabels(program: uint32): seq[string] {.raises: [].} =
  for entry in programShaders:
    if entry.program == program:
      for shader in entry.shaders:
        for kind in shaderKinds:
          if kind.shader == shader:
            var defines: seq[string]
            var name = ""
            for text in kind.source.split('\n'):
              let s = text.strip()
              if s.startsWith("#define ") and defines.len < 24:
                let word = s.split(' ')[1]
                if word.len > 2 and word == word.toUpperAscii() and word notin defines:
                  defines.add word
              elif s.startsWith("gl_Position") or s.startsWith("gl_FragColor"):
                name = if s.startsWith("gl_Position"): "vertex" else: "fragment"
            result.add (if name.len != 0: name else: "shader") & " " & $shader & " [" & defines.join(" ") & "]"

proc glHookProgramReport*(): seq[string] =
  for item in programDraws:
    var line = "program " & $item.program & ": " & $item.draws & " draws, " & $item.vertices & " vertices"
    for label in shaderLabels(item.program):
      line.add "; " & label
    result.add line
proc note(text: string) {.raises: [].} =
  if glHookLog != nil:
    glHookLog(text)

proc presentsEs3*(): bool = presentation == gpEs3

proc canPresentEs3*(): bool =
  if caps.es:
    return caps.major >= 3
  caps.glslEs3 != 0 and caps.blit and caps.multisample and caps.texStorage and caps.fbo == fkCore

proc esExtensions(): string =
  var names: seq[string]
  if caps.es:
    return caps.extensions.join(" ")
  names.add "GL_OES_rgb8_rgba8"
  names.add "GL_OES_depth24"
  names.add "GL_OES_depth_texture"
  names.add "GL_OES_element_index_uint"
  names.add "GL_OES_standard_derivatives"
  names.add "GL_OES_texture_npot"
  if caps.packedDepthStencil:
    names.add "GL_OES_packed_depth_stencil"
  if caps.anisotropy:
    names.add "GL_EXT_texture_filter_anisotropic"
  if hasExtension("GL_EXT_texture_compression_s3tc"):
    names.add "GL_EXT_texture_compression_s3tc"
  names.join(" ")

proc remapFramebuffer(name: uint32): uint32 {.inline.} =
  if name == 0: glHookOffscreen.fbo else: name

proc renderbufferFormat(format: uint32): uint32 =
  if format == 0x8d62'u32 and not caps.es and not (caps.major > 4 or (caps.major == 4 and caps.minor >= 1)) and
      not hasExtension("GL_ARB_ES2_compatibility"):
    return 0x8051'u32
  format

proc shaderSource(shader: uint32, count: int32, sources: ptr cstring, lengths: ptr int32) {.nimcall, raises: [].} =
  var es3 = false
  let text = translateShader(joinSources(count, sources, lengths), es3)
  var found = false
  for item in shaderKinds.mitems:
    if item.shader == shader:
      item.source = text
      found = true
  if not found:
    shaderKinds.add (shader, text)
  var source = cstring(text)
  var length = int32(text.len)
  wingl.glShaderSource(shader, 1, addr source, addr length)

proc compileShader(shader: uint32) {.nimcall, raises: [].} =
  wingl.glCompileShader(shader)
  var status: int32
  wingl.glGetShaderiv(shader, 0x8b81, addr status)
  if status == 0:
    inc glHookShaderErrors
    var size: int32
    wingl.glGetShaderiv(shader, 0x8b84, addr size)
    var log = newString(max(size, 1))
    wingl.glGetShaderInfoLog(shader, size, addr size, cast[ptr char](addr log[0]))
    log.setLen(max(size, 0))
    var head = ""
    for item in shaderKinds:
      if item.shader == shader:
        head = item.source.substr(0, 400)
    note("gl: shader " & $shader & " does not compile: " & log.strip() & "\n--- source starts\n" & head & "\n---")

proc deleteShader(shader: uint32) {.nimcall, raises: [].} =
  for i in 0 ..< shaderKinds.len:
    if shaderKinds[i].shader == shader:
      shaderKinds.del(i)
      break
  wingl.glDeleteShader(shader)

proc linkProgram(program: uint32) {.nimcall, raises: [].} =
  wingl.glLinkProgram(program)
  var status: int32
  wingl.glGetProgramiv(program, 0x8b82, addr status)
  if status == 0:
    inc glHookShaderErrors
    var size: int32
    wingl.glGetProgramiv(program, 0x8b84, addr size)
    var log = newString(max(size, 1))
    wingl.glGetProgramInfoLog(program, size, addr size, cast[ptr char](addr log[0]))
    log.setLen(max(size, 0))
    note("gl: program " & $program & " does not link: " & log.strip())

proc getString(name: uint32): cstring {.nimcall, raises: [].} =
  case name
  of 0x1f00: cstring(vendorText)
  of 0x1f01: cstring(rendererText)
  of 0x1f02: cstring(versionText)
  of 0x1f03: cstring(extensionText)
  else: wingl.glGetString(name)

proc getIntegerv(pname: uint32, data: ptr int32) {.nimcall, raises: [].} =
  wingl.glGetIntegerv(pname, data)
  if (pname == 0x8ca6'u32 or pname == 0x8caa'u32) and glHookOffscreen.fbo != 0 and cast[uint32](data[]) == glHookOffscreen.fbo:
    data[] = 0

proc getShaderPrecisionFormat(shaderType: uint32, precisionType: uint32, range: ptr int32, precision: ptr int32) {.nimcall, raises: [].} =
  if wingl.glGetShaderPrecisionFormat != nil:
    wingl.glGetShaderPrecisionFormat(shaderType, precisionType, range, precision)
    return

  let r = cast[ptr UncheckedArray[int32]](range)
  if precisionType >= 0x8df3'u32:
    r[0] = 31
    r[1] = 30
    precision[] = 0
  else:
    r[0] = 127
    r[1] = 127
    precision[] = 23

proc swapInterval(display: pointer, interval: int32): bool {.nimcall, raises: [].} =
  if glHookSwapInterval != interval:
    glHookSwapInterval = interval
    if glHookWindow != nil and glHookOffscreen.fbo == 0:
      discard setSwapInterval(glHookWindow[], interval)
  true

proc swapBuffersHook(display: pointer, surface: pointer): bool {.nimcall, raises: [].} =
  if glHookOffscreen.fbo != 0:

    wingl.glFlush()
    return true
  if glHookWindow == nil:
    return false
  swapBuffers(glHookWindow[])

proc installGlHooks*(wanted: GlPresentation) =
  presentation = if wanted == gpEs3 and canPresentEs3(): gpEs3 else: gpEs2
  let es3 = presentation == gpEs3
  desktopTexelAA = es3 or (not caps.es and caps.glslEs3 != 0)
  vendorText = caps.vendor
  rendererText = caps.renderer
  if caps.es:
    versionText = caps.version
    if not es3 and caps.major >= 3:
      versionText = "OpenGL ES 2.0 (" & caps.version & ")"
  else:
    versionText = (if es3: "OpenGL ES 3.0 (OpenGL " else: "OpenGL ES 2.0 (OpenGL ") & caps.version & ")"
  extensionText = esExtensions()
  nbGladLoadGles2LoaderHook = proc (loader: proc (name: cstring): pointer {.nimcall, raises: [].}): int32 {.nimcall, raises: [].} = 1
  nbGladEs30Hook = proc (): bool {.nimcall, raises: [].} = presentation == gpEs3
  nbGladExtDiscardFramebufferHook = proc (): bool {.nimcall, raises: [].} = false
  nbGladExtMultisampledRenderToTextureHook = proc (): bool {.nimcall, raises: [].} = false
  nbGladImgMultisampledRenderToTextureHook = proc (): bool {.nimcall, raises: [].} = false
  nbEglGetProcAddressHook = proc (name: cstring): pointer {.nimcall, raises: [].} = glProc(name)
  nbEglSwapIntervalHook = swapInterval
  nbEglSwapBuffersHook = swapBuffersHook
  nbGlActiveTextureHook = proc (texture: uint32) {.nimcall, raises: [].} = wingl.glActiveTexture(texture)
  nbGlAttachShaderHook = proc (program: uint32, shader: uint32) {.nimcall, raises: [].} =
    var known = false
    for entry in programShaders.mitems:
      if entry.program == program:
        entry.shaders.add shader
        known = true
    if not known:
      programShaders.add (program, @[shader])
    wingl.glAttachShader(program, shader)
  nbGlBindBufferHook = proc (target: uint32, buffer: uint32) {.nimcall, raises: [].} =
    if target == 0x8892'u32 or target == 0x8893'u32:
      boundBuffers[int(target - 0x8892'u32)] = buffer
    wingl.glBindBuffer(target, buffer)
  nbGlBindTextureHook = proc (target: uint32, texture: uint32) {.nimcall, raises: [].} = wingl.glBindTexture(target, texture)
  nbGlBlendFuncHook = proc (sfactor: uint32, dfactor: uint32) {.nimcall, raises: [].} = wingl.glBlendFunc(sfactor, dfactor)
  nbGlBlendFuncSeparateHook = proc (srcRgb: uint32, dstRgb: uint32, srcAlpha: uint32, dstAlpha: uint32) {.nimcall, raises: [].} =
    wingl.glBlendFuncSeparate(srcRgb, dstRgb, srcAlpha, dstAlpha)
  nbGlBufferDataHook = proc (target: uint32, size: int32, data: pointer, usage: uint32) {.nimcall, raises: [].} =
    inc glHookStats.bufferUploads
    noteBufferData(target, int(size), data)
    wingl.glBufferData(target, int(size), data, usage)
  nbGlBufferSubDataHook = proc (target: uint32, offset: int32, size: int32, data: pointer) {.nimcall, raises: [].} =
    inc glHookStats.bufferUploads
    if glTraceAllowed() and (target == 0x8892'u32 or target == 0x8893'u32):
      glTraceBufferSubData(boundBuffers[int(target - 0x8892'u32)], int(offset), int(size), data)
    wingl.glBufferSubData(target, int(offset), int(size), data)
  nbGlClearHook = proc (mask: uint32) {.nimcall, raises: [].} = wingl.glClear(mask)
  nbGlClearColorHook = proc (red: float32, green: float32, blue: float32, alpha: float32) {.nimcall, raises: [].} =
    wingl.glClearColor(red, green, blue, alpha)
  nbGlClearDepthfHook = proc (depth: float32) {.nimcall, raises: [].} =
    if wingl.glClearDepthf != nil: wingl.glClearDepthf(depth) else: wingl.glClearDepth(float64(depth))
  nbGlClearStencilHook = proc (s: int32) {.nimcall, raises: [].} = wingl.glClearStencil(s)
  nbGlColorMaskHook = proc (red: bool, green: bool, blue: bool, alpha: bool) {.nimcall, raises: [].} =
    wingl.glColorMask(GlBool(red), GlBool(green), GlBool(blue), GlBool(alpha))
  nbGlCompileShaderHook = compileShader
  nbGlCreateProgramHook = proc (): uint32 {.nimcall, raises: [].} = wingl.glCreateProgram()
  nbGlCreateShaderHook = proc (shaderType: uint32): uint32 {.nimcall, raises: [].} = wingl.glCreateShader(shaderType)
  nbGlCullFaceHook = proc (mode: uint32) {.nimcall, raises: [].} = wingl.glCullFace(mode)
  nbGlDeleteBuffersHook = proc (n: int32, buffers: ptr uint32) {.nimcall, raises: [].} =
    for i in 0 ..< int(n):
      bufferSizes.del(cast[ptr UncheckedArray[uint32]](buffers)[i])
      glTraceBufferDeleted(cast[ptr UncheckedArray[uint32]](buffers)[i])
    wingl.glDeleteBuffers(n, buffers)
  nbGlDeleteProgramHook = proc (program: uint32) {.nimcall, raises: [].} = wingl.glDeleteProgram(program)
  nbGlDeleteShaderHook = deleteShader
  nbGlDeleteTexturesHook = proc (n: int32, textures: ptr uint32) {.nimcall, raises: [].} = wingl.glDeleteTextures(n, textures)
  nbGlDepthFuncHook = proc (fn: uint32) {.nimcall, raises: [].} = wingl.glDepthFunc(fn)
  nbGlDepthMaskHook = proc (flag: bool) {.nimcall, raises: [].} = wingl.glDepthMask(GlBool(flag))
  nbGlDepthRangefHook = proc (near: float32, far: float32) {.nimcall, raises: [].} =
    if wingl.glDepthRangef != nil: wingl.glDepthRangef(near, far) else: wingl.glDepthRange(float64(near), float64(far))
  nbGlDisableHook = proc (cap: uint32) {.nimcall, raises: [].} = wingl.glDisable(cap)
  nbGlDrawArraysHook = proc (mode: uint32, first: int32, count: int32) {.nimcall, raises: [].} =
    countDraw(count)
    if glTraceOn:
      glTraceDraw(shaderLabels(currentProgram).join(" "), currentProgram, mode, first, count, 0, nil)
    wingl.glDrawArrays(mode, first, count)
  nbGlDrawElementsHook = proc (mode: uint32, count: int32, indexType: uint32, indices: pointer) {.nimcall, raises: [].} =
    countDraw(count)
    if glTraceOn:
      glTraceDraw(shaderLabels(currentProgram).join(" "), currentProgram, mode, 0, count, indexType, indices)
    wingl.glDrawElements(mode, count, indexType, indices)
  nbGlEnableHook = proc (cap: uint32) {.nimcall, raises: [].} = wingl.glEnable(cap)
  nbGlEnableVertexAttribArrayHook = proc (index: uint32) {.nimcall, raises: [].} = wingl.glEnableVertexAttribArray(index)
  nbGlFlushHook = proc () {.nimcall, raises: [].} = wingl.glFlush()
  nbGlGenBuffersHook = proc (n: int32, buffers: ptr uint32) {.nimcall, raises: [].} = wingl.glGenBuffers(n, buffers)
  nbGlGenTexturesHook = proc (n: int32, textures: ptr uint32) {.nimcall, raises: [].} = wingl.glGenTextures(n, textures)
  nbGlGetActiveAttribHook = proc (program: uint32, index: uint32, bufSize: int32, length: ptr int32, size: ptr int32, attribType: ptr uint32, name: ptr char) {.nimcall, raises: [].} =
    wingl.glGetActiveAttrib(program, index, bufSize, length, size, attribType, name)
  nbGlGetActiveUniformHook = proc (program: uint32, index: uint32, bufSize: int32, length: ptr int32, size: ptr int32, uniformType: ptr uint32, name: ptr char) {.nimcall, raises: [].} =
    wingl.glGetActiveUniform(program, index, bufSize, length, size, uniformType, name)
  nbGlGetAttribLocationHook = proc (program: uint32, name: ptr char): int32 {.nimcall, raises: [].} = wingl.glGetAttribLocation(program, name)
  nbGlGetErrorHook = proc (): uint32 {.nimcall, raises: [].} = wingl.glGetError()
  nbGlGetIntegervHook = getIntegerv
  nbGlGetProgramInfoLogHook = proc (program: uint32, bufSize: int32, length: ptr int32, infoLog: ptr char) {.nimcall, raises: [].} =
    wingl.glGetProgramInfoLog(program, bufSize, length, infoLog)
  nbGlGetProgramivHook = proc (program: uint32, pname: uint32, params: ptr int32) {.nimcall, raises: [].} = wingl.glGetProgramiv(program, pname, params)
  nbGlGetShaderInfoLogHook = proc (shader: uint32, bufSize: int32, length: ptr int32, infoLog: ptr char) {.nimcall, raises: [].} =
    wingl.glGetShaderInfoLog(shader, bufSize, length, infoLog)
  nbGlGetShaderPrecisionFormatHook = getShaderPrecisionFormat
  nbGlGetShaderivHook = proc (shader: uint32, pname: uint32, params: ptr int32) {.nimcall, raises: [].} = wingl.glGetShaderiv(shader, pname, params)
  nbGlGetStringHook = getString
  nbGlGetTexParameterivHook = proc (target: uint32, pname: uint32, params: ptr int32) {.nimcall, raises: [].} = wingl.glGetTexParameteriv(target, pname, params)
  nbGlGetUniformLocationHook = proc (program: uint32, name: ptr char): int32 {.nimcall, raises: [].} = wingl.glGetUniformLocation(program, name)
  nbGlIsTextureHook = proc (texture: uint32): bool {.nimcall, raises: [].} = wingl.glIsTexture(texture) != 0
  nbGlLinkProgramHook = linkProgram
  nbGlPixelStoreiHook = proc (pname: uint32, param: int32) {.nimcall, raises: [].} = wingl.glPixelStorei(pname, param)
  nbGlPolygonOffsetHook = proc (factor: float32, units: float32) {.nimcall, raises: [].} = wingl.glPolygonOffset(factor, units)
  nbGlReadPixelsHook = proc (x: int32, y: int32, width: int32, height: int32, format: uint32, pixelType: uint32, pixels: pointer) {.nimcall, raises: [].} =
    wingl.glReadPixels(x, y, width, height, format, pixelType, pixels)
  nbGlReleaseShaderCompilerHook = proc () {.nimcall, raises: [].} =
    if wingl.glReleaseShaderCompiler != nil:
      wingl.glReleaseShaderCompiler()
  nbGlScissorHook = proc (x: int32, y: int32, width: int32, height: int32) {.nimcall, raises: [].} = wingl.glScissor(x, y, width, height)
  nbGlShaderSourceHook = shaderSource
  nbGlStencilFuncSeparateHook = proc (face: uint32, fn: uint32, reference: int32, mask: uint32) {.nimcall, raises: [].} =
    wingl.glStencilFuncSeparate(face, fn, reference, mask)
  nbGlStencilMaskHook = proc (mask: uint32) {.nimcall, raises: [].} = wingl.glStencilMask(mask)
  nbGlStencilOpSeparateHook = proc (face: uint32, sfail: uint32, dpfail: uint32, dppass: uint32) {.nimcall, raises: [].} =
    wingl.glStencilOpSeparate(face, sfail, dpfail, dppass)
  nbGlTexImage2DHook = proc (target: uint32, level: int32, internalformat: int32, width: int32, height: int32, border: int32, format: uint32, pixelType: uint32, pixels: pointer) {.nimcall, raises: [].} =
    inc glHookStats.textureUploads
    wingl.glTexImage2D(target, level, internalformat, width, height, border, format, pixelType, pixels)
  nbGlTexParameteriHook = proc (target: uint32, pname: uint32, param: int32) {.nimcall, raises: [].} = wingl.glTexParameteri(target, pname, param)
  nbGlTexSubImage2DHook = proc (target: uint32, level: int32, xoffset: int32, yoffset: int32, width: int32, height: int32, format: uint32, pixelType: uint32, pixels: pointer) {.nimcall, raises: [].} =
    inc glHookStats.textureUploads
    wingl.glTexSubImage2D(target, level, xoffset, yoffset, width, height, format, pixelType, pixels)
  nbGlUniform1fvHook = proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].} = wingl.glUniform1fv(location, count, value)
  nbGlUniform1iHook = proc (location: int32, v0: int32) {.nimcall, raises: [].} = wingl.glUniform1i(location, v0)
  nbGlUniform1ivHook = proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].} = wingl.glUniform1iv(location, count, value)
  nbGlUniform2fvHook = proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].} = wingl.glUniform2fv(location, count, value)
  nbGlUniform2ivHook = proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].} = wingl.glUniform2iv(location, count, value)
  nbGlUniform3fvHook = proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].} = wingl.glUniform3fv(location, count, value)
  nbGlUniform3ivHook = proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].} = wingl.glUniform3iv(location, count, value)
  nbGlUniform4fvHook = proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].} = wingl.glUniform4fv(location, count, value)
  nbGlUniform4ivHook = proc (location: int32, count: int32, value: pointer) {.nimcall, raises: [].} = wingl.glUniform4iv(location, count, value)
  nbGlUniformMatrix2fvHook = proc (location: int32, count: int32, transpose: bool, value: pointer) {.nimcall, raises: [].} =
    wingl.glUniformMatrix2fv(location, count, GlBool(transpose), value)
  nbGlUniformMatrix3fvHook = proc (location: int32, count: int32, transpose: bool, value: pointer) {.nimcall, raises: [].} =
    wingl.glUniformMatrix3fv(location, count, GlBool(transpose), value)
  nbGlUniformMatrix4fvHook = proc (location: int32, count: int32, transpose: bool, value: pointer) {.nimcall, raises: [].} =
    wingl.glUniformMatrix4fv(location, count, GlBool(transpose), value)
  nbGlUseProgramHook = proc (program: uint32) {.nimcall, raises: [].} =
    currentProgram = program
    wingl.glUseProgram(program)
  nbGlVertexAttribPointerHook = proc (index: uint32, size: int32, attribType: uint32, normalized: bool, stride: int32, offset: pointer) {.nimcall, raises: [].} =
    wingl.glVertexAttribPointer(index, size, attribType, GlBool(normalized), stride, offset)
  nbGlViewportHook = proc (x: int32, y: int32, width: int32, height: int32) {.nimcall, raises: [].} = wingl.glViewport(x, y, width, height)
  if caps.fbo != fkNone:
    nbGlBindFramebufferHook = proc (target: uint32, framebuffer: uint32) {.nimcall, raises: [].} =
      wingl.glBindFramebuffer(target, remapFramebuffer(framebuffer))
    nbGlBindRenderbufferHook = proc (target: uint32, renderbuffer: uint32) {.nimcall, raises: [].} = wingl.glBindRenderbuffer(target, renderbuffer)
    nbGlCheckFramebufferStatusHook = proc (target: uint32): uint32 {.nimcall, raises: [].} = wingl.glCheckFramebufferStatus(target)
    nbGlDeleteFramebuffersHook = proc (n: int32, framebuffers: ptr uint32) {.nimcall, raises: [].} = wingl.glDeleteFramebuffers(n, framebuffers)
    nbGlDeleteRenderbuffersHook = proc (n: int32, renderbuffers: ptr uint32) {.nimcall, raises: [].} = wingl.glDeleteRenderbuffers(n, renderbuffers)
    nbGlFramebufferRenderbufferHook = proc (target: uint32, attachment: uint32, renderbufferTarget: uint32, renderbuffer: uint32) {.nimcall, raises: [].} =
      wingl.glFramebufferRenderbuffer(target, attachment, renderbufferTarget, renderbuffer)
    nbGlFramebufferTexture2DHook = proc (target: uint32, attachment: uint32, textarget: uint32, texture: uint32, level: int32) {.nimcall, raises: [].} =
      wingl.glFramebufferTexture2D(target, attachment, textarget, texture, level)
    nbGlGenFramebuffersHook = proc (n: int32, framebuffers: ptr uint32) {.nimcall, raises: [].} = wingl.glGenFramebuffers(n, framebuffers)
    nbGlGenRenderbuffersHook = proc (n: int32, renderbuffers: ptr uint32) {.nimcall, raises: [].} = wingl.glGenRenderbuffers(n, renderbuffers)
    nbGlRenderbufferStorageHook = proc (target: uint32, internalformat: uint32, width: int32, height: int32) {.nimcall, raises: [].} =
      wingl.glRenderbufferStorage(target, renderbufferFormat(internalformat), width, height)

  if es3 or (not caps.es and caps.fbo == fkCore and caps.blit and caps.multisample):
    nbGlBlitFramebufferHook = proc (srcX0: int32, srcY0: int32, srcX1: int32, srcY1: int32, dstX0: int32, dstY0: int32, dstX1: int32, dstY1: int32, mask: uint32, filter: uint32) {.nimcall, raises: [].} =
      wingl.glBlitFramebuffer(srcX0, srcY0, srcX1, srcY1, dstX0, dstY0, dstX1, dstY1, mask, filter)
    nbGlRenderbufferStorageMultisampleHook = proc (target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32) {.nimcall, raises: [].} =
      wingl.glRenderbufferStorageMultisample(target, samples, renderbufferFormat(internalformat), width, height)
  if es3:
    nbGlTexStorage2DHook = proc (target: uint32, levels: int32, internalformat: uint32, width: int32, height: int32) {.nimcall, raises: [].} =
      wingl.glTexStorage2D(target, levels, internalformat, width, height)
    if wingl.glTexStorage2DMultisample != nil:
      nbGlTexStorage2DMultisampleHook = proc (target: uint32, samples: int32, internalformat: uint32, width: int32, height: int32, fixedSampleLocations: bool) {.nimcall, raises: [].} =
        wingl.glTexStorage2DMultisample(target, samples, internalformat, width, height, GlBool(fixedSampleLocations))
    nbGlTexSubImage3DHook = proc (target: uint32, level: int32, xoffset: int32, yoffset: int32, zoffset: int32, width: int32, height: int32, depth: int32, format: uint32, pixelType: uint32, pixels: pointer) {.nimcall, raises: [].} =
      wingl.glTexSubImage3D(target, level, xoffset, yoffset, zoffset, width, height, depth, format, pixelType, pixels)
    nbGlInvalidateFramebufferHook = proc (target: uint32, numAttachments: int32, attachments: ptr uint32) {.nimcall, raises: [].} =

      if wingl.glInvalidateFramebuffer != nil and glHookOffscreen.fbo == 0:
        wingl.glInvalidateFramebuffer(target, numAttachments, attachments)
  note("gl: " & caps.version & ", " & caps.renderer & ", the game sees " & versionText & ", shaders as " &
    (if caps.es: "they are" else: "#version " & $caps.glsl & (if es3: " and " & $caps.glslEs3 else: "")) & ", framebuffer objects " & $caps.fbo)
