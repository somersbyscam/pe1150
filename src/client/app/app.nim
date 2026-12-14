import api

proc destroy(self: App) {.impl: "app_destroy".} =
  discard

proc loadState(self: App, a0: pointer, a1: int32) {.impl: "app_loadState".} =
  discard

proc saveState(self: App, a0: pointer, a1: ptr int32): int32 {.impl: "app_saveState".} =
  0

proc draw(self: App) {.impl: "app_draw".} =
  discard

proc quit(self: App) {.impl: "app_quit".} =
  self.wantsToQuit = true

proc wantToQuit(self: App): bool {.impl: "app_wantToQuit".} =
  self.wantsToQuit

proc construct(self: App, argc: int32, argv: pointer) {.impl: "app_construct".} =
  construct(AppPlatformListener(self), false)
  self.initialized = false
  self.wantsToQuit = false
  self.context = nil

proc changeContext(self: App, appContext: var AppContext) {.impl: "app_changeContext".} =
  self.context = addr appContext
  AppPlatform_fireAppResumed(AppPlatform.singleton())

proc init(self: App, appContext: var AppContext) {.impl: "app_init".} =
  self.context = addr appContext
  self.init()
  self.initialized = true
  initListener(AppPlatformListener(self), 0'f32)

proc destruct(self: App) {.impl: "app_destruct".} =
  AppPlatformListener_destruct(self)

proc audioEngineOn(self: App) {.impl: "app_audioEngineOn".} =
  discard

proc audioEngineOff(self: App) {.impl: "app_audioEngineOff".} =
  discard

proc muteAudio(self: App) {.impl: "app_muteAudio".} =
  discard

proc unMuteAudio(self: App) {.impl: "app_unMuteAudio".} =
  discard

proc useTouchscreen(self: App): bool {.impl: "app_useTouchscreen".} =
  true

proc setTextboxText(self: App, a0: string) {.impl: "app_setTextboxText".} =
  discard

proc update(self: App) {.impl: "app_update".} =
  discard

proc setUISizeAndScale(self: App, a0: int32, a1: int32, a2: float32) {.impl: "app_setUISizeAndScale".} =
  discard

proc setRenderingSize(self: App, a0: int32, a1: int32) {.impl: "app_setRenderingSize".} =
  discard

proc init(self: App) {.impl: "app_initV2".} =
  discard
