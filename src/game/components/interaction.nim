import api

proc destruct(self: var Interaction) {.impl: "interaction_destruct".} = discard

proc construct(self: var Interaction) {.impl: "interaction_construct".} =
  self.cooldown = 0
  self.swing = false
  self.useItem = false
  self.interactText = ""
  self.addItemsTable = ""
  self.spawnItemsTable = ""
  self.onInteract.filter.environment.every.unk4 = 1.0
  self.onInteract.filter.environment.every.unk8 = 0x1000000
  self.onInteract.filter.environment.any.unk4 = 1.0
  self.onInteract.filter.environment.any.unk8 = 0x1000000

proc construct(self: var Interaction, other: Interaction) {.impl: "interaction_constructV2".} = self = other
