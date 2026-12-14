import api

proc construct(self: var DebugRenderer) {.impl: "debugrenderer_construct".} =
  DebugRenderer.sInstance = addr self
  DebugRenderer.sDebugEntity = nil
  DebugRenderer.sDebugBlockPos = BlockPos.MAX
  DebugRenderer.sDebugBlockEntity = nil
  DebugRenderer.sDebugBlock = nil

proc destruct(self: var DebugRenderer) {.impl: "debugrenderer_destruct".} =
  discard
