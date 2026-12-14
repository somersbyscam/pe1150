import api

proc construct(self: AchievementScreenController, model: MinecraftScreenModel) {.impl: "achievementscreencontroller_construct".} =
  construct(MinecraftScreenController(self), model)
  self.unk1c8 = false
  self.registerBindings()

proc registerEventHandlers(self: AchievementScreenController) {.impl: "achievementscreencontroller_registerEventHandlers".} =
  discard

proc registerBindings(self: AchievementScreenController) {.impl: "achievementscreencontroller_registerBindings".} =
  discard

proc destruct(self: AchievementScreenController) {.impl: "achievementscreencontroller_destruct".} =
  self.unk1b4 = ""
  self.unk1b8 = ""
  self.unk1bc = ""
  self.unk1c0 = ""
  self.unk1a8.setLen(0)
  MinecraftScreenController_destruct(self)

proc onOpen(self: AchievementScreenController) {.impl: "achievementscreencontroller_onOpen".} =
  self.getAchievementData()
  ScreenController_onOpen(self)

proc getAchievementData(self: AchievementScreenController) {.impl: "achievementscreencontroller_getAchievementData".} =
  discard

proc tick(self: AchievementScreenController): uint32 {.impl: "achievementscreencontroller_tick".} =
  if not self.unk1c8:
    if self.model.isAchievementDataCached():
      self.getAchievementData()
      return 1
  0

proc getButtonBDescription(self: AchievementScreenController): string {.impl: "achievementscreencontroller_getButtonBDescription".} =
  "controller.buttonTip.back"
