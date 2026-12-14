import api

proc construct(self: InGameRealityTransitionScreen, game: MinecraftGame, client: ClientInstance) {.impl: "ingamerealitytransitionscreen_construct".} =
  construct(InGameRealityModeScreen(self), game, client)

proc destruct(self: InGameRealityTransitionScreen) {.impl: "ingamerealitytransitionscreen_destruct".} =
  InGameRealityModeScreen_destruct(self)

proc tick(self: InGameRealityTransitionScreen, a0: int32, a1: int32) {.impl: "ingamerealitytransitionscreen_tick".} =
  InGameRealityModeScreen_tick(self, a0, a1)
  self.updateTransition()

proc updateTransition(self: InGameRealityTransitionScreen) {.impl: "ingamerealitytransitionscreen_updateTransition".} =
  self.prevTransitionFactor = self.transitionFactor
  if self.client.getRealityModeToggleTriggered():
    if self.transitionFactor <= 0.0'f32 or 1.0'f32 <= self.transitionFactor:
      if self.transitionTarget <= 0.99'f32:
        self.transitionTarget = 1.0'f32
      else:
        self.transitionTarget = 0.0'f32
    self.client.setRealityModeToggleTriggered(false)
  let target = self.transitionTarget
  var current = self.transitionFactor
  if fne(current, target):
    var settled = false
    if not (current > target):
      current = current + 0.025'f32
      self.transitionFactor = current
      settled = not (current > target)
    else:
      current = current + (-0.025'f32)
      self.transitionFactor = current
      settled = target <= current
    if not settled:
      self.transitionFactor = target
  let level = 0.999'f32
  var livingRoom = false
  if not self.client.getOptions().getVRLivingRoomMode():
    if level > self.transitionFactor:
      return
    self.client.setRealityModeFrameFactor(1.0'f32)
    livingRoom = true
  else:
    if not self.client.getOptions().getVRLivingRoomMode():
      return
    if not (0.001'f32 >= self.transitionFactor):
      return
    self.client.setRealityModeFrameFactor(0.0'f32)
  self.client.getOptions().setVRLivingRoomMode(livingRoom)
  self.client.getScreenChooser().setGameplayScreen()
  if self.client.getHoloInput().pauseIsDesired():
    self.client.getScreenChooser().pushPauseScreen()

proc getScreenName(self: InGameRealityTransitionScreen): string {.impl: "ingamerealitytransitionscreen_getScreenName".} =
  "in_game_reality_transition_screen"

proc getScreenNameW(self: InGameRealityTransitionScreen): seq[uint32] {.impl: "ingamerealitytransitionscreen_getScreenNameW".} =
  for c in "in_game_reality_transition_screen":
    result.add uint32(c)

proc init(self: InGameRealityTransitionScreen, width: int32, height: int32) {.impl: "ingamerealitytransitionscreen_init".} =
  InGameRealityModeScreen_init(self, width, height)
  if self.client.getRealityModeToggleTriggered():
    var current: float32
    var target: float32
    if not self.client.getOptions().getVRLivingRoomMode():
      self.client.setRealityModeFrameFactor(0.0'f32)
      current = 0.0'f32
      target = 1.0'f32
    else:
      self.client.setRealityModeFrameFactor(1.0'f32)
      current = 1.0'f32
      target = 0.0'f32
    self.transitionTarget = target
    self.transitionFactor = current
    self.prevTransitionFactor = current
    self.cutoutFade = current
    self.client.setRealityModeToggleTriggered(false)

proc shouldPushHUD(self: InGameRealityTransitionScreen): bool {.impl: "ingamerealitytransitionscreen_shouldPushHUD".} =
  false

proc checkForTransitionToggle(self: InGameRealityTransitionScreen): bool {.impl: "ingamerealitytransitionscreen_checkForTransitionToggle".} =
  false
