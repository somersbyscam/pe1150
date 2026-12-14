import api

proc construct(self: var AdventureSettings) {.impl: "adventuresettings_construct".} =
  self.noPvM = false
  self.noMvP = false
  self.immutableWorld = false
  self.showNameTags = false
  self.autoJump = true
