import api
import ui/container/uicontainertypes

proc construct(self: LevelContainerModel, enumName: ContainerEnumName, size: int32, player: Player, offset: int32, blockEntityType: BlockEntityType, pos: BlockPos) {.impl: "levelcontainermodel_construct".} =
  construct(ContainerModel(self), enumName, size, offset)
  self.player = player
  self.isClientSide = false
  self.blockPos = pos
  self.blockEntityType = blockEntityType
  self.entityUniqueId = EntityUniqueID(id: -1)
  self.isClientSide = player.getRegion().getLevel2().isClientSide()

proc construct(self: LevelContainerModel, enumName: ContainerEnumName, size: int32, player: Player, offset: int32, entityId: EntityUniqueID) {.impl: "levelcontainermodel_constructV2".} =
  construct(ContainerModel(self), enumName, size, offset)
  self.player = player
  self.isClientSide = false
  self.blockEntityType = BlockEntityType(0)
  self.entityUniqueId = entityId
  self.isClientSide = player.getRegion().getLevel2().isClientSide()

proc destruct(self: LevelContainerModel) {.impl: "levelcontainermodel_destruct".} =
  ContainerModel_destruct(self)

proc releaseResources(self: LevelContainerModel) {.impl: "levelcontainermodel_releaseResources".} =
  let container = self.getContainer()
  if container != nil:
    container.removeContentChangeListener(self.asContentListener)

proc getContainer(self: LevelContainerModel): Container {.impl: "levelcontainermodel_getContainer".} =
  if self.entityUniqueId.id == -1:
    if not self.player.isRegionValid():
      return nil
    let blockEntity = self.player.getRegion().getBlockEntity(self.blockPos)
    if blockEntity == nil or not blockEntity.isType(self.blockEntityType):
      return nil
    case self.blockEntityType
    of betFurnace: return FurnaceBlockEntity(blockEntity).container
    of betChest, betShulkerBox: return ChestBlockEntity(blockEntity).container
    of betBrewingStand: return BrewingStandBlockEntity(blockEntity).container
    of betDispenser, betDropper: return DispenserBlockEntity(blockEntity).container
    of betHopper: return HopperBlockEntity(blockEntity).container
    of betCauldron: return CauldronBlockEntity(blockEntity).container
    of betBeacon: return BeaconBlockEntity(blockEntity).container
    of betEnderChest: return self.player.enderChestInventory
    else: return nil
  let entity = self.player.getLevel().fetchEntity(self.entityUniqueId, false)
  if entity != nil and entity.getContainerComponent() != nil:
    return entity.getContainerComponent().container
  nil

proc containerContentChanged(self: LevelContainerModel, slot: int32) {.impl: "levelcontainermodel_containerContentChanged".} =
  let offset = self.containerOffset
  if offset <= slot and slot < self.getContainerSize() + offset:
    let container = self.getContainer()
    if container != nil:
      let fresh = container.getItem(slot)
      let current = self.getItem(slot - self.containerOffset)
      if not fresh.matches(current):
        self.refreshSlot(slot - self.containerOffset)
        if not self.isClientSide:

          self.notifyPlayer(slot - self.containerOffset, self.getItem(slot - self.containerOffset), fresh)

proc refreshSlot(self: LevelContainerModel, slot: int32) {.impl: "levelcontainermodel_refreshSlot".} =
  let container = self.getContainer()
  if container != nil:
    let fresh = initItemInstance(container.getItem(self.containerOffset + slot))
    let current = initItemInstance(self.getItem(slot))
    self.networkUpdateItem(slot, current, fresh)

proc isValid(self: LevelContainerModel): bool {.impl: "levelcontainermodel_isValid".} =
  if self.getContainer() == nil:
    return false
  ContainerModel_isValid(self)

proc getEntity(self: LevelContainerModel): Entity {.impl: "levelcontainermodel_getEntity".} =
  self.player.getLevel().fetchEntity(self.entityUniqueId, false)

proc getBlockEntity(self: LevelContainerModel): BlockEntity {.impl: "levelcontainermodel_getBlockEntity".} =
  if self.player.isRegionValid():
    let blockEntity = self.player.getRegion().getBlockEntity(self.blockPos)
    if blockEntity != nil and blockEntity.isType(self.blockEntityType):
      return blockEntity
  nil

proc postInit(self: LevelContainerModel) {.impl: "levelcontainermodel_postInit".} =
  let container = self.getContainer()
  if container != nil:
    container.addContentChangeListener(self.asContentListener)
  let n = self.getContainerSize()
  for i in 0'i32 ..< n:
    self.refreshSlot(i)

proc refreshContainer(self: LevelContainerModel) {.impl: "levelcontainermodel_refreshContainer".} =
  let n = self.getContainerSize()
  for i in 0'i32 ..< n:
    self.refreshSlot(i)

proc onItemChanged(self: LevelContainerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "levelcontainermodel_onItemChanged".} =
  ContainerModel_onItemChanged(self, slot, oldItem, newItem)
  if not self.isClientSide:
    let container = self.getContainer()
    if container != nil:
      container.setItem(slot + self.containerOffset, newItem)
