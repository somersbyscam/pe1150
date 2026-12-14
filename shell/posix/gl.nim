import api
import std/[macros, strutils, os]

const graphicsHeader = currentSourcePath().replace('\\', '/').parentDir / "graphics.h"

when defined(android) and not defined(legacyGles):
  {.passL: "-lGLESv3 -lEGL".}
else:
  {.passL: "-lGLESv2 -lEGL".}

proc eglDisplay*(): pointer {.importc: "eglGetCurrentDisplay", header: "<EGL/egl.h>".}
proc eglSurface*(kind: int32): pointer {.importc: "eglGetCurrentSurface", header: "<EGL/egl.h>".}
proc lookup(name: cstring): pointer {.importc: "eglGetProcAddress", header: "<EGL/egl.h>".}
when defined(android):
  proc swapInterval(display: pointer, interval: int32): uint32 {.importc: "eglSwapInterval", header: "<EGL/egl.h>".}
else:
  proc swapInterval(interval: cint): cint {.importc: "SDL_GL_SetSwapInterval", cdecl.}

macro bindGl(hook: typed): untyped =
  let symbol = newLit("gl" & hook.strVal[4 .. ^5])
  let native = genSym(nskProc, "gles")
  let wrapper = genSym(nskProc, "forwardGl")
  let signature = hook.getTypeImpl[0]
  var params = @[signature[0]]
  var call = newCall(native)
  for i in 1 ..< signature.len:
    let arg = ident("arg" & $i)
    params.add newIdentDefs(arg, signature[i][1])
    call.add arg
  let pragmas = quote do:
    {.importc: `symbol`, header: graphicsHeader, cdecl.}
  result = newStmtList(
    newProc(native, params, newEmptyNode(), pragmas = pragmas),
    newProc(wrapper, params, call),
    newAssignment(hook, wrapper))

var es3: bool

template loadExtension(hook: untyped, enabled: bool, symbol: static string) =
  hook = if enabled: cast[typeof(hook)](lookup(symbol)) else: nil

proc loadExtensions() =
  let version = nbGlGetStringHook(0x1f02)
  es3 = version != nil and ($version).startsWith("OpenGL ES 3.")
  if not es3:
    nbGlRenderbufferStorageMultisampleHook = nil
  when defined(legacyGles): loadExtension(nbGlBlitFramebufferHook, es3, "glBlitFramebuffer")
  when defined(legacyGles): loadExtension(nbGlInvalidateFramebufferHook, es3, "glInvalidateFramebuffer")
  when defined(legacyGles): loadExtension(nbGlRenderbufferStorageMultisampleHook, es3, "glRenderbufferStorageMultisample")
  when defined(legacyGles): loadExtension(nbGlTexStorage2DHook, es3, "glTexStorage2D")
  when defined(legacyGles): loadExtension(nbGlTexSubImage3DHook, es3, "glTexSubImage3D")
  let names = nbGlGetStringHook(0x1f03)
  let extensions = if names == nil: @[] else: ($names).splitWhitespace()
  let ext = "GL_EXT_multisampled_render_to_texture" in extensions
  let img = "GL_IMG_multisampled_render_to_texture" in extensions
  let discardBuffers = "GL_EXT_discard_framebuffer" in extensions
  loadExtension(nbGlDiscardFramebufferExtHook, discardBuffers, "glDiscardFramebufferEXT")
  loadExtension(nbGlFramebufferTexture2DMultisampleExtHook, ext, "glFramebufferTexture2DMultisampleEXT")
  loadExtension(nbGlRenderbufferStorageMultisampleExtHook, ext, "glRenderbufferStorageMultisampleEXT")
  loadExtension(nbGlFramebufferTexture2DMultisampleImgHook, img, "glFramebufferTexture2DMultisampleIMG")
  loadExtension(nbGlRenderbufferStorageMultisampleImgHook, img, "glRenderbufferStorageMultisampleIMG")
  loadExtension(nbGlTexStorage2DMultisampleHook, es3, "glTexStorage2DMultisample")

proc installGlHooks*() =
  nbGladLoadGles2LoaderHook = proc (loader: proc (name: cstring): pointer {.nimcall, raises: [].}): int32 = 1
  nbGladEs30Hook = proc (): bool = es3
  nbGladExtDiscardFramebufferHook = proc (): bool = glHasDiscardFramebufferExt()
  nbGladExtMultisampledRenderToTextureHook = proc (): bool =
    glHasFramebufferTexture2DMultisampleExt() and glHasRenderbufferStorageMultisampleExt()
  nbGladImgMultisampledRenderToTextureHook = proc (): bool =
    glHasFramebufferTexture2DMultisampleImg() and glHasRenderbufferStorageMultisampleImg()
  nbEglGetProcAddressHook = proc (name: cstring): pointer = lookup(name)
  nbEglSwapIntervalHook = proc (display: pointer, interval: int32): bool =
    when defined(android): swapInterval(display, interval) != 0
    else: swapInterval(interval) == 0
  # the activity presents each frame
  nbEglSwapBuffersHook = proc (display, surface: pointer): bool = true
  bindGl nbGlActiveTextureHook
  bindGl nbGlAttachShaderHook
  bindGl nbGlBindBufferHook
  bindGl nbGlBindFramebufferHook
  bindGl nbGlBindRenderbufferHook
  bindGl nbGlBindTextureHook
  bindGl nbGlBlendFuncHook
  bindGl nbGlBlendFuncSeparateHook
  when not defined(legacyGles): bindGl nbGlBlitFramebufferHook
  bindGl nbGlBufferDataHook
  bindGl nbGlBufferSubDataHook
  bindGl nbGlCheckFramebufferStatusHook
  bindGl nbGlClearHook
  bindGl nbGlClearColorHook
  bindGl nbGlClearDepthfHook
  bindGl nbGlClearStencilHook
  bindGl nbGlColorMaskHook
  bindGl nbGlCompileShaderHook
  bindGl nbGlCreateProgramHook
  bindGl nbGlCreateShaderHook
  bindGl nbGlCullFaceHook
  bindGl nbGlDeleteBuffersHook
  bindGl nbGlDeleteFramebuffersHook
  bindGl nbGlDeleteProgramHook
  bindGl nbGlDeleteRenderbuffersHook
  bindGl nbGlDeleteShaderHook
  bindGl nbGlDeleteTexturesHook
  bindGl nbGlDepthFuncHook
  bindGl nbGlDepthMaskHook
  bindGl nbGlDepthRangefHook
  bindGl nbGlDisableHook
  bindGl nbGlDrawArraysHook
  bindGl nbGlDrawElementsHook
  bindGl nbGlEnableHook
  bindGl nbGlEnableVertexAttribArrayHook
  bindGl nbGlFlushHook
  bindGl nbGlFramebufferRenderbufferHook
  bindGl nbGlFramebufferTexture2DHook
  bindGl nbGlGenBuffersHook
  bindGl nbGlGenFramebuffersHook
  bindGl nbGlGenRenderbuffersHook
  bindGl nbGlGenTexturesHook
  bindGl nbGlGetActiveAttribHook
  bindGl nbGlGetActiveUniformHook
  bindGl nbGlGetAttribLocationHook
  bindGl nbGlGetErrorHook
  bindGl nbGlGetIntegervHook
  bindGl nbGlGetProgramInfoLogHook
  bindGl nbGlGetProgramivHook
  bindGl nbGlGetShaderInfoLogHook
  bindGl nbGlGetShaderPrecisionFormatHook
  bindGl nbGlGetShaderivHook
  bindGl nbGlGetStringHook
  bindGl nbGlGetTexParameterivHook
  bindGl nbGlGetUniformLocationHook
  when not defined(legacyGles): bindGl nbGlInvalidateFramebufferHook
  bindGl nbGlIsTextureHook
  bindGl nbGlLinkProgramHook
  bindGl nbGlPixelStoreiHook
  bindGl nbGlPolygonOffsetHook
  bindGl nbGlReadPixelsHook
  bindGl nbGlReleaseShaderCompilerHook
  bindGl nbGlRenderbufferStorageHook
  when not defined(legacyGles): bindGl nbGlRenderbufferStorageMultisampleHook
  bindGl nbGlScissorHook
  bindGl nbGlShaderSourceHook
  bindGl nbGlStencilFuncSeparateHook
  bindGl nbGlStencilMaskHook
  bindGl nbGlStencilOpSeparateHook
  bindGl nbGlTexImage2DHook
  bindGl nbGlTexParameteriHook
  when not defined(legacyGles): bindGl nbGlTexStorage2DHook
  bindGl nbGlTexSubImage2DHook
  when not defined(legacyGles): bindGl nbGlTexSubImage3DHook
  bindGl nbGlUniform1fvHook
  bindGl nbGlUniform1iHook
  bindGl nbGlUniform1ivHook
  bindGl nbGlUniform2fvHook
  bindGl nbGlUniform2ivHook
  bindGl nbGlUniform3fvHook
  bindGl nbGlUniform3ivHook
  bindGl nbGlUniform4fvHook
  bindGl nbGlUniform4ivHook
  bindGl nbGlUniformMatrix2fvHook
  bindGl nbGlUniformMatrix3fvHook
  bindGl nbGlUniformMatrix4fvHook
  bindGl nbGlUseProgramHook
  bindGl nbGlVertexAttribPointerHook
  bindGl nbGlViewportHook
  loadExtensions()
