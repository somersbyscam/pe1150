import api

proc tick(self: BaseScreen, a0: int32, a1: int32) {.impl: "basescreen_tick".} =
  discard

proc construct(self: BaseScreen) {.impl: "basescreen_construct".} =
  self.screenSetupCleanup = nil

proc destruct(self: BaseScreen) {.impl: "basescreen_destruct".} =
  self.screenSetupCleanup = nil

proc setScreenSetupCleanup(self: BaseScreen, strategy: AbstractScreenSetupCleanupStrategy) {.impl: "basescreen_setScreenSetupCleanup".} =
  self.screenSetupCleanup = strategy

proc setupForRendering(self: BaseScreen, context: var ScreenContext) {.impl: "basescreen_setupForRendering".} =
  if self.screenSetupCleanup != nil:
    self.screenSetupCleanup.setupScreen(context)

proc cleanupForRendering(self: BaseScreen, context: var ScreenContext) {.impl: "basescreen_cleanupForRendering".} =
  if self.screenSetupCleanup != nil:
    self.screenSetupCleanup.cleanupScreen(context)

proc toGUICoordinate(self: BaseScreen, x: int32, y: int32, guiX: var int32, guiY: var int32) {.impl: "basescreen_toGUICoordinate".} =
  discard

proc getEyeRenderingMode(self: BaseScreen): int32 {.impl: "basescreen_getEyeRenderingMode".} =
  self.screenSetupCleanup.getEyeRenderingMode()

proc getScreenName(self: BaseScreen): string {.impl: "basescreen_getScreenName".} =
  "base_screen"

proc getScreenNameW(self: BaseScreen): seq[uint32] {.impl: "basescreen_getScreenNameW".} =
  for c in "base_screen":
    result.add uint32(c)
