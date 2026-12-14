import api

proc construct(self: LeaveLevelScreen, game: MinecraftGame, client: ClientInstance) {.impl: "leavelevelscreen_construct".} =
  construct(Screen(self), game, client)
  self.tickCount = 0
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.common, "ui_cubemap")
  self.textures = @[]
  self.unkac = (client.getHoloInput().holographicMode() and 0xff) != 0
  self.unkad = false

proc destruct(self: LeaveLevelScreen) {.impl: "leavelevelscreen_destruct".} =
  for texture in self.textures:
    texture.destruct()
  self.textures = @[]
  self.material.destruct()
  Screen_destruct(self)

proc init(self: LeaveLevelScreen) {.impl: "leavelevelscreen_init".} =
  var hosting = 1'i32
  if not self.minecraftGame.isHostingLocalDedicatedServer():
    hosting = 0
  self.unkb0 = hosting xor 1
  self.client.getLocalPlayer().setLeavingLevel(true)
  self.client.getGameRenderer().unk274 = false
  if not self.unkac:
    self.unkad = true
    self.client.setClientPlayMode(ClientPlayMode(7))
  else:
    self.client.getGameRenderer().unk264 = 0.0'f32
    self.client.getGameRenderer().unk268 = 1.0'f32
    if not self.client.isLivingroomMode():
      self.client.setClientPlayMode(ClientPlayMode(7))
    else:
      self.client.setClientPlayMode(ClientPlayMode(8))

proc renderGameBehind(self: LeaveLevelScreen): bool {.impl: "leavelevelscreen_renderGameBehind".} =
  true

proc render(self: LeaveLevelScreen, context: var ScreenContext) {.impl: "leavelevelscreen_render".} =
  if not self.unkac:
    self.screenSetupCleanup.setupScreen(context)
    context.renderContext[].clearColorBuffer(Color(r: 0.0'f32, g: 0.0'f32, b: 0.0'f32, a: 1.0'f32))
    self.screenSetupCleanup.cleanupScreen(context)

proc renderOnlyWhenTopMost(self: LeaveLevelScreen): bool {.impl: "leavelevelscreen_renderOnlyWhenTopMost".} =
  false

proc tick(self: LeaveLevelScreen) {.impl: "leavelevelscreen_tick".} =
  let ticks = self.tickCount
  self.tickCount = ticks + 1
  if not self.unkad:
    let renderer = self.client.getGameRenderer()
    if zfEq(renderer.unk264, renderer.unk268):
      self.client.getLocalPlayer().setLeavingLevel(false)
      self.client.setClientPlayMode(ClientPlayMode(0))
      self.minecraftGame.leaveGame(true)
      self.client.getGameRenderer().unk274 = true
      self.client.getScreenChooser().setStartMenuScreen()
      self.client.getScreenChooser().pushPlayScreen(PlayScreenDefaultTab(self.unkb0))
      self.client.getGameRenderer().unk268 = 0.0'f32
  elif 0 < ticks:
    self.client.setClientPlayMode(ClientPlayMode(0))
    self.minecraftGame.leaveGame(true)
    self.client.getGameRenderer().unk274 = true
    self.client.getScreenChooser().setStartMenuScreen()
    self.client.getScreenChooser().pushPlayScreen(PlayScreenDefaultTab(self.unkb0))

proc leaveGame(self: LeaveLevelScreen) {.impl: "leavelevelscreen_leaveGame".} =
  self.client.setClientPlayMode(ClientPlayMode(0))
  self.minecraftGame.leaveGame(true)
  self.client.getGameRenderer().unk274 = true
  self.client.getScreenChooser().setStartMenuScreen()
  self.client.getScreenChooser().pushPlayScreen(PlayScreenDefaultTab(self.unkb0))

proc isPauseScreen(self: LeaveLevelScreen): bool {.impl: "leavelevelscreen_isPauseScreen".} =
  true

proc isShowingMenu(self: LeaveLevelScreen): bool {.impl: "leavelevelscreen_isShowingMenu".} =
  false

proc getScreenName(self: LeaveLevelScreen): string {.impl: "leavelevelscreen_getScreenName".} =
  "leave_level_screen"

proc getScreenNameW(self: LeaveLevelScreen): seq[uint32] {.impl: "leavelevelscreen_getScreenNameW".} =
  for c in "leave_level_screen":
    result.add uint32(c)
