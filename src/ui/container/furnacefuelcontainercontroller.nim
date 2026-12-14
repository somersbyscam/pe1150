import api

proc construct(self: FurnaceFuelContainerController, model: ContainerModel) {.impl: "furnacefuelcontainercontroller_construct".} =
  construct(ContainerController(self), model, false)

proc destruct(self: FurnaceFuelContainerController) {.impl: "furnacefuelcontainercontroller_destruct".} =
  ContainerController_destruct(self)

proc isItemAllowed(self: FurnaceFuelContainerController, item: ItemInstance): bool {.impl: "furnacefuelcontainercontroller_isItemAllowed".} =
  if FurnaceBlockEntity.isFuel(item):
    return true
  FurnaceFuelContainerController.isBucket(item)

proc isFurnaceFuelItem(T: typedesc[FurnaceFuelContainerController], item: ItemInstance): bool {.impl: "furnacefuelcontainercontroller_isFurnaceFuelItem".} =
  FurnaceBlockEntity.isFuel(item)

proc isBucket(T: typedesc[FurnaceFuelContainerController], item: ItemInstance): bool {.impl: "furnacefuelcontainercontroller_isBucket".} =
  if item.valid and item.item != nil and not item.isNull():
    if item.item == Item.mBucket:
      if int32(cast[int16](item.getAuxValue())) == BucketItem.BUCKET_EMPTY:
        return true
      return int32(cast[int16](item.getAuxValue())) == int32(Block.mFlowingLava.blockId.value)
  false
