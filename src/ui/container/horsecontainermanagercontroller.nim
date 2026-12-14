import api
import game/entity/entitytypes
import ui/container/uicontainertypes

proc construct(self: HorseContainerManagerController, model: HorseContainerManagerModel) {.impl: "horsecontainermanagercontroller_construct".} =
  construct(LevelContainerManagerController(self), model)
  self.horseContainerManagerModel = weak(model)
  self.equipTabOpen = false
  self.init()

proc init(self: HorseContainerManagerController) {.impl: "horsecontainermanagercontroller_init".} =
  var width, height: int32
  self.getInventoryGridSize(width, height)
  self.equipTabOpen = height == 0 or width == 0

proc destruct(self: HorseContainerManagerController) {.impl: "horsecontainermanagercontroller_destruct".} =
  self.horseContainerManagerModel.reset()
  LevelContainerManagerController_destruct(self)

proc getInventoryGridSize(self: HorseContainerManagerController, width: var int32, height: var int32) {.impl: "horsecontainermanagercontroller_getInventoryGridSize".} =
  width = 0
  height = 0
  if self.horseContainerManagerModel.lock() != nil:
    let entity = self.horseContainerManagerModel.lock().getEntity()
    if entity != nil:
      let slots = entity.getChestSlots()
      if 0 < slots:
        height = 3
        width = slots div 3

proc getChestInventorySize(self: HorseContainerManagerController): int32 {.impl: "horsecontainermanagercontroller_getChestInventorySize".} =
  if self.horseContainerManagerModel.lock() != nil:
    let entity = self.horseContainerManagerModel.lock().getEntity()
    if entity != nil:
      return entity.getChestSlots()

proc getEquipGridSize(self: HorseContainerManagerController, width: var int32, height: var int32) {.impl: "horsecontainermanagercontroller_getEquipGridSize".} =
  width = 0
  height = 0
  if self.horseContainerManagerModel.lock() != nil:
    let entity = self.horseContainerManagerModel.lock().getEntity()
    if entity != nil:
      let slots = entity.getEquipSlots()
      if 0 < slots:
        width = 1
        height = slots

proc getEntityId(self: HorseContainerManagerController): EntityUniqueID {.impl: "horsecontainermanagercontroller_getEntityId".} =
  if self.horseContainerManagerModel.lock() == nil:
    return EntityUniqueID(id: -1)
  self.horseContainerManagerModel.lock().getEntityUniqueID()

proc getEntity(self: HorseContainerManagerController): Entity {.impl: "horsecontainermanagercontroller_getEntity".} =
  if self.horseContainerManagerModel.lock() != nil:
    return self.horseContainerManagerModel.lock().getEntity()

proc isEquipTabOpen(self: HorseContainerManagerController): bool {.impl: "horsecontainermanagercontroller_isEquipTabOpen".} =
  self.equipTabOpen

proc isChestTabOpen(self: HorseContainerManagerController): bool {.impl: "horsecontainermanagercontroller_isChestTabOpen".} =
  not self.equipTabOpen

proc canWearSaddle(self: HorseContainerManagerController): bool {.impl: "horsecontainermanagercontroller_canWearSaddle".} =
  if self.horseContainerManagerModel.lock() == nil:
    return false
  let component = self.horseContainerManagerModel.lock().getEntity().getEquippableComponent()
  if component == nil:
    return false
  component.getSlot(0).len != 0

proc canWearCarpet(self: HorseContainerManagerController): bool {.impl: "horsecontainermanagercontroller_canWearCarpet".} =
  if self.horseContainerManagerModel.lock() == nil:
    return false
  let component = self.horseContainerManagerModel.lock().getEntity().getEquippableComponent()
  if component == nil:
    return false
  for item in component.getSlot(1):
    if item.blockObj != nil and item.blockObj.blockId.value == Block.mWoolCarpet.blockId.value:
      return true
  false

proc canWearArmor(self: HorseContainerManagerController): bool {.impl: "horsecontainermanagercontroller_canWearArmor".} =
  if self.horseContainerManagerModel.lock() == nil:
    return false
  let component = self.horseContainerManagerModel.lock().getEntity().getEquippableComponent()
  if component == nil:
    return false
  component.getSlot(1).len != 0

proc getFriendlyName(self: HorseContainerManagerController): string {.impl: "horsecontainermanagercontroller_getFriendlyName".} =
  if self.horseContainerManagerModel.lock() == nil:
    return ""
  let entity = self.horseContainerManagerModel.lock().getEntity()
  if entity == nil:
    return ""
  if EntityClassTree.isTypeInstanceOf(EntityType(entity.getEntityTypeId()), EntityType(0x205300)):
    result = case Horse(entity).getType()
      of 0: "entity.horse.name"
      of 1: "entity.donkey.name"
      of 2: "entity.mule.name"
      of 3: "entity.undeadhorse.name"
      of 4: "entity.skeletonhorse.name"
      else: ""
  else:
    result = "entity." & GlobalScope.entityTypeToString(EntityType(entity.getEntityTypeId()), EntityTypeNamespaceRules(0)) & ".name"

proc setAcceptedItems(self: HorseContainerManagerController) {.impl: "horsecontainermanagercontroller_setAcceptedItems".} =
  let model = self.horseContainerManagerModel.lock()

  let entity = model.getEntity()
  if entity != nil:
    let saddle = entity.getSlotItems(0)
    let armor = entity.getSlotItems(1)
    let controller = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenHorseEquip])

    let equip = cast[HorseEquipContainerController](controller)
    equip.setSaddleItems(saddle)
    equip.setArmorItems(armor)

proc handlePlaceAll(self: HorseContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "horsecontainermanagercontroller_handlePlaceAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenHorseEquip]:
    ContainerManagerController_handlePlaceOne(self, stack, name, slot)
  else:
    ContainerManagerController_handlePlaceAll(self, stack, name, slot)
