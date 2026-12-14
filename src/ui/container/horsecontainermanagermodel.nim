import api
import ui/container/uicontainertypes

proc construct(self: HorseContainerManagerModel, containerId: ContainerID, player: Player, entityId: EntityUniqueID) {.impl: "horsecontainermanagermodel_construct".} =
  construct(LevelContainerManagerModel(self), containerId, player, entityId)
  HorseContainerManagerModel_init(self)

proc destruct(self: HorseContainerManagerModel) {.impl: "horsecontainermanagermodel_destruct".} =
  self.equipModel.reset()
  LevelContainerManagerModel_destruct(self)

proc init(self: HorseContainerManagerModel) {.impl: "horsecontainermanagermodel_init".} =
  let self {.cursor.} = self
  self.setContainerType(ContainerType(0xc))
  self.addContainer(createModel(newInventoryContainerModel(cenHotbar, 9, self.player, 9)))
  self.addContainer(createModel(newInventoryContainerModel(cenInventory, 27, self.player, 18)))
  self.addContainer(createModel(newInventoryContainerModel(cenCombinedHotbarAndInventory, 0x24, self.player, 9)))
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil:
    let equipSlots = entity.getEquipSlots()
    let equip = createModel(newLevelContainerModel(cenHorseEquip, equipSlots, self.player, 0, self.getEntityUniqueID()))
    self.addContainer(equip)
    self.equipModel = weak(ContainerModel(equip))
    let chestSlots = entity.getChestSlots()
    self.addContainer(createModel(newLevelContainerModel(cenLevelEntity, chestSlots, self.player, equipSlots, self.getEntityUniqueID())))
    self.modelOf(cenHorseEquip).registerPlayerNotificationCallback(
      proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
        self.onEquipSlotChanged(slot, oldItem, newItem))
    LevelContainerManagerModel_init(self)
    self.modelOf(cenLevelEntity).registerPlayerNotificationCallback(
      proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
        self.onChestSlotChanged(slot, oldItem, newItem))

proc getEntity(self: HorseContainerManagerModel): Entity {.impl: "horsecontainermanagermodel_getEntity".} =
  self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)

proc setSlot(self: HorseContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "horsecontainermanagermodel_setSlot".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity == nil:
    return
  let equipSlots = entity.getEquipSlots()
  let inventorySize = entity.getInventorySize()
  if slot < equipSlots:
    let model = self.modelOf(cenHorseEquip)
    model.networkUpdateItem(slot, initItemInstance(model.getItem(slot)), item)
  elif slot < inventorySize:
    let model = self.modelOf(cenLevelEntity)
    model.networkUpdateItem(slot - equipSlots, initItemInstance(model.getItem(slot - equipSlots)), item)

proc getSlot(self: HorseContainerManagerModel, slot: int32): var ItemInstance {.impl: "horsecontainermanagermodel_getSlot".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity == nil:
    return ItemInstance.EMPTY_ITEM
  let equipSlots = entity.getEquipSlots()
  let inventorySize = entity.getInventorySize()
  if slot < equipSlots:
    return self.modelOf(cenHorseEquip).getItem(slot)
  if inventorySize <= slot:
    return ItemInstance.EMPTY_ITEM
  self.modelOf(cenLevelEntity).getItem(slot - equipSlots)

proc getItems(self: HorseContainerManagerModel): seq[ItemInstance] {.impl: "horsecontainermanagermodel_getItems".} =
  for item in self.modelOf(cenHorseEquip).getItems():
    result.add initItemInstance(item)
  for item in self.modelOf(cenLevelEntity).getItems():
    result.add initItemInstance(item)

proc onEquipSlotChanged(self: HorseContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "horsecontainermanagermodel_onEquipSlotChanged".} =
  self.player.slotChanged(self, slot, oldItem, newItem, false)

proc onChestSlotChanged(self: HorseContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "horsecontainermanagermodel_onChestSlotChanged".} =
  let entity = self.player.getRegion().getLevel2().fetchEntity(self.getEntityUniqueID(), false)
  if entity != nil:
    self.player.slotChanged(self, entity.getEquipSlots() + slot, oldItem, newItem, false)
