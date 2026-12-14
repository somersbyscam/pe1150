import api

proc construct(self: EnderChestContainer) {.impl: "enderchestcontainer_construct".} =
  construct(FillingContainer(self), nil, 27, 0, ctContainer)

proc setActiveChest(self: EnderChestContainer, chest: ChestBlockEntity) {.impl: "enderchestcontainer_setActiveChest".} =
  self.activeChest = chest

proc startOpen(self: EnderChestContainer, player: Player) {.impl: "enderchestcontainer_startOpen".} =
  if self.activeChest != nil:
    self.activeChest.startOpen(player)
  FillingContainer_startOpen(self, player)

proc stopOpen(self: EnderChestContainer, player: Player) {.impl: "enderchestcontainer_stopOpen".} =
  if self.activeChest != nil:
    self.activeChest.stopOpen(player)
  FillingContainer_stopOpen(self, player)
  self.activeChest = nil

proc destruct(self: EnderChestContainer) {.impl: "enderchestcontainer_destruct".} =
  FillingContainer_destruct(self)
