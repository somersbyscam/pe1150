import api

func present*(item: ItemInstance): bool =
  item.valid and item.item != nil and not item.isNull()

proc createModel*[T: ContainerModel](model: T): T =
  model.postInit()
  model

proc modelOf*(manager: ContainerManagerModel, name: ContainerEnumName): ContainerModel =
  manager.containers.getOrDefault(ContainerModel.ContainerEnumNameMap[name])

proc asContentListener*(self: ContainerModel): ptr ContainerContentChangeListener =
  let self {.cursor.} = self

  if self.contentListener.containerContentChanged == nil:
    self.contentListener.containerContentChanged = proc (slot: int32) {.closure, raises: [].} =
      self.containerContentChanged(slot)
  addr self.contentListener

proc asSizeListener*(self: FixedInventoryContainerModel): ptr ContainerSizeChangeListener =
  let self {.cursor.} = self
  if self.sizeChangeListener.containerSizeChanged == nil:
    self.sizeChangeListener.containerSizeChanged = proc (size: int32) {.closure, raises: [].} =
      self.containerSizeChanged(size)
  addr self.sizeChangeListener
