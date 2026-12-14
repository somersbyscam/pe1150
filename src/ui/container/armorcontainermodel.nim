import api

proc construct(self: ArmorContainerModel, enumName: ContainerEnumName, size: int32, player: Player) {.impl: "armorcontainermodel_construct".} =
  construct(ContainerModel(self), enumName, size, 0)
  self.player = player

proc destruct(self: ArmorContainerModel) {.impl: "armorcontainermodel_destruct".} =
  ContainerModel_destruct(self)

proc containerContentChanged(self: ArmorContainerModel, slot: int32) {.impl: "armorcontainermodel_containerContentChanged".} =
  ContainerModel_containerContentChanged(self, slot)
  if slot >= 0 and slot < self.getContainerSize():
    self.setItem(slot, self.player.getArmor(ArmorSlot(slot))[])

proc refreshSlot(self: ArmorContainerModel, slot: int32) {.impl: "armorcontainermodel_refreshSlot".} =
  if slot >= 0 and slot < self.getContainerSize():
    self.setItem(slot, self.player.getArmor(ArmorSlot(slot))[])

proc isValid(self: ArmorContainerModel): bool {.impl: "armorcontainermodel_isValid".} =
  self.player.isAlive() and not self.player.isRemoved()

proc postInit(self: ArmorContainerModel) {.impl: "armorcontainermodel_postInit".} =
  let n = self.getContainerSize()
  for i in 0'i32 ..< n:
    self.setItem(i, self.player.getArmor(ArmorSlot(i))[])

proc refreshContainer(self: ArmorContainerModel) {.impl: "armorcontainermodel_refreshContainer".} =
  let n = self.getContainerSize()
  for i in 0'i32 ..< n:
    self.setItem(i, self.player.getArmor(ArmorSlot(i))[])

proc onItemChanged(self: ArmorContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "armorcontainermodel_onItemChanged".} =
  self.player.setArmor(ArmorSlot(slot), newItem)
