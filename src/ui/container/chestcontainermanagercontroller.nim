import api

proc construct(self: ChestContainerManagerController, model: ChestContainerManagerModel) {.impl: "chestcontainermanagercontroller_construct".} =
  construct(LevelContainerManagerController(self), model)
  self.chestContainerManagerModel = weak(model)
  self.setupCallbacks()

proc setupCallbacks(self: ChestContainerManagerController) {.impl: "chestcontainermanagercontroller_setupCallbacks".} =
  let self {.cursor.} = self
  let model = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenLevelEntity]).getContainerModel()
  model.registerOnContainerChangedCallback(
    proc (slot: int32, oldItem: ItemInstance, newItem: ItemInstance) {.closure, raises: [].} =
      self.calculateFullCobblestoneAchievement())

proc destruct(self: ChestContainerManagerController) {.impl: "chestcontainermanagercontroller_destruct".} =
  self.chestContainerManagerModel.reset()
  LevelContainerManagerController_destruct(self)

proc closeContainers(self: ChestContainerManagerController) {.impl: "chestcontainermanagercontroller_closeContainers".} =
  if self.chestContainerManagerModel.lock() != nil:
    self.chestContainerManagerModel.lock().closeContainer()
  ContainerManagerController_closeContainers(self)

proc calculateFullCobblestoneAchievement(self: ChestContainerManagerController) {.impl: "chestcontainermanagercontroller_calculateFullCobblestoneAchievement".} =
  let model = self.chestContainerManagerModel.lock()
  let container = self.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[cenLevelEntity]).getContainerModel()
  if container.getItemCount(int32(Block.mCobblestone.blockId.value)) > 0x6bf:
    model.fireFullCobbleStoneEvent()

proc onItemAcquired(self: ChestContainerManagerController, stack: ContainerItemStack, name: string) {.impl: "chestcontainermanagercontroller_onItemAcquired".} =
  let model = self.chestContainerManagerModel.lock()
  if not stack.isEmpty():
    if name == ContainerModel.ContainerEnumNameMap[cenLevelEntity]:
      model.fireItemAcquiredEvent(stack.item, int32(stack.item.count))
