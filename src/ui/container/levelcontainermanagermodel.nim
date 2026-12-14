import api
import ui/container/uicontainertypes

proc construct(self: LevelContainerManagerModel, containerId: ContainerID, player: Player, pos: BlockPos, blockEntityType: BlockEntityType) {.impl: "levelcontainermanagermodel_construct".} =
  construct(ContainerManagerModel(self), containerId, player)
  self.blockPos = pos
  self.entityUniqueId = EntityUniqueID(id: -1)
  self.blockEntityType = blockEntityType

proc construct(self: LevelContainerManagerModel, containerId: ContainerID, player: Player, entityId: EntityUniqueID) {.impl: "levelcontainermanagermodel_constructV2".} =
  construct(ContainerManagerModel(self), containerId, player)
  self.entityUniqueId = entityId

proc destruct(self: LevelContainerManagerModel) {.impl: "levelcontainermanagermodel_destruct".} =
  ContainerManagerModel_destruct(self)

proc getEntityUniqueID(self: LevelContainerManagerModel): EntityUniqueID {.impl: "levelcontainermanagermodel_getEntityUniqueID".} =
  self.entityUniqueId

proc getEntityName(self: LevelContainerManagerModel): string {.impl: "levelcontainermanagermodel_getEntityName".} =
  let entity = self.player.getLevel().fetchEntity(self.entityUniqueId, false)
  if entity == nil:
    return ""
  entity.getNameTag()

proc setEntityUniqueID(self: LevelContainerManagerModel, id: EntityUniqueID) {.impl: "levelcontainermanagermodel_setEntityUniqueID".} =
  self.entityUniqueId = id

proc getBlockPos(self: LevelContainerManagerModel): BlockPos {.impl: "levelcontainermanagermodel_getBlockPos".} =
  self.blockPos

proc setBlockPos(self: LevelContainerManagerModel, pos: BlockPos) {.impl: "levelcontainermanagermodel_setBlockPos".} =
  self.blockPos = pos

proc init(self: LevelContainerManagerModel) {.impl: "levelcontainermanagermodel_init".} =
  let self {.cursor.} = self
  self.modelOf(cenLevelEntity).registerPlayerNotificationCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.onBlockSlotChanged(slot, oldItem, newItem))
  let region = self.player.getRegion()
  if self.entityUniqueId.id == -1:
    let blockEntity = region.getBlockEntity(self.blockPos)
    if blockEntity == nil:
      return
    if not blockEntity.isType(self.blockEntityType):
      return
    self.player.refreshContainer(self, self.getItems())
  else:
    if region.getLevel2().fetchEntity(self.entityUniqueId, false) == nil:
      return
    self.player.refreshContainer(self, self.getItems())

proc getBlockEntity(self: LevelContainerManagerModel): BlockEntity {.impl: "levelcontainermanagermodel_getBlockEntity".} =
  let blockEntity = self.player.getRegion().getBlockEntity(self.blockPos)
  if blockEntity == nil or not blockEntity.isType(self.blockEntityType):
    return nil
  blockEntity

proc getItems(self: LevelContainerManagerModel): seq[ItemInstance] {.impl: "levelcontainermanagermodel_getItems".} =
  copyItems(self.modelOf(cenLevelEntity).getItems())

proc setSlot(self: LevelContainerManagerModel, slot: int32, item: ItemInstance) {.impl: "levelcontainermanagermodel_setSlot".} =
  let model = self.modelOf(cenLevelEntity)
  let old = initItemInstance(model.getItem(slot))
  model.networkUpdateItem(slot, old, item)

proc getSlot(self: LevelContainerManagerModel, slot: int32): var ItemInstance {.impl: "levelcontainermanagermodel_getSlot".} =
  self.modelOf(cenLevelEntity).getItem(slot)

proc setData(self: LevelContainerManagerModel, id: int32, value: int32) {.impl: "levelcontainermanagermodel_setData".} =
  discard

proc broadcastChanges(self: LevelContainerManagerModel) {.impl: "levelcontainermanagermodel_broadcastChanges".} =
  discard

proc isValid(self: LevelContainerManagerModel, distance: float32): bool {.impl: "levelcontainermanagermodel_isValid".} =
  if not ContainerManagerModel_isValid(self, distance):
    return false
  let region = self.player.getRegion()
  var sqr: float32
  if self.entityUniqueId.id == -1:
    let blockEntity = region.getBlockEntity(self.blockPos)
    if blockEntity == nil:
      return false
    if not blockEntity.isType(self.blockEntityType):
      return false
    let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
    let center = initVec3(BlockPos(x: half.x +% self.blockPos.x, y: half.y +% self.blockPos.y, z: half.z +% self.blockPos.z))
    sqr = self.player.distanceSqrToBlockPosCenter(initBlockPos(center))
  else:
    let entity = region.getLevel2().fetchEntity(self.entityUniqueId, false)
    if entity == nil:
      return false
    sqr = self.player.distanceSqrToBlockPosCenter(initBlockPos(entity.getPos()))
  not (sqr > distance * distance)

proc getEntity(self: LevelContainerManagerModel): Entity {.impl: "levelcontainermanagermodel_getEntity".} =
  self.player.getLevel().fetchEntity(self.entityUniqueId, false)

proc getContainer(self: LevelContainerManagerModel): Container {.impl: "levelcontainermanagermodel_getContainer".} =
  if self.entityUniqueId.id == -1:
    let blockEntity = self.player.getRegion().getBlockEntity(self.blockPos)
    if blockEntity == nil or not blockEntity.isType(self.blockEntityType):
      return nil
    case self.blockEntityType
    of betFurnace: return FurnaceBlockEntity(blockEntity).container
    of betChest, betEnderChest, betShulkerBox: return ChestBlockEntity(blockEntity).container
    of betBrewingStand: return BrewingStandBlockEntity(blockEntity).container
    of betDispenser, betDropper: return DispenserBlockEntity(blockEntity).container
    of betHopper: return HopperBlockEntity(blockEntity).container
    of betCauldron: return CauldronBlockEntity(blockEntity).container
    else: return nil
  let entity = self.player.getLevel().fetchEntity(self.entityUniqueId, false)
  if entity != nil and entity.getContainerComponent() != nil:
    return entity.getContainerComponent().container
  nil

proc onBlockSlotChanged(self: LevelContainerManagerModel, slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.impl: "levelcontainermanagermodel_onBlockSlotChanged".} =
  self.player.slotChanged(self, slot, oldItem, newItem, false)
