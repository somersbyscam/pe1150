import api

proc construct(self: FurnaceContainerManagerController, model: FurnaceContainerManagerModel) {.impl: "furnacecontainermanagercontroller_construct".} =
  construct(ContainerManagerController(self), model)
  self.furnaceContainerManagerModel = weak(model)

proc destruct(self: FurnaceContainerManagerController) {.impl: "furnacecontainermanagercontroller_destruct".} =
  self.furnaceContainerManagerModel.reset()
  ContainerManagerController_destruct(self)

proc handlePlaceAll(self: FurnaceContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "furnacecontainermanagercontroller_handlePlaceAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenFurnaceOutput]:
    stack.item = self.containers.getOrDefault(name).addToStack(slot, stack, takeType0)
  else:
    ContainerManagerController_handlePlaceAll(self, stack, name, slot)

proc handlePlaceOne(self: FurnaceContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "furnacecontainermanagercontroller_handlePlaceOne".} =
  if name == ContainerModel.ContainerEnumNameMap[cenFurnaceOutput]:
    stack.item = self.containers.getOrDefault(name).addToStack(slot, stack, takeType1)
  else:
    ContainerManagerController_handlePlaceOne(self, stack, name, slot)

proc getBurnProgress(self: FurnaceContainerManagerController, scale: int32): int32 {.impl: "furnacecontainermanagercontroller_getBurnProgress".} =
  self.furnaceContainerManagerModel.lock().getBurnProgress(scale)

proc getLitProgress(self: FurnaceContainerManagerController, scale: int32): int32 {.impl: "furnacecontainermanagercontroller_getLitProgress".} =
  self.furnaceContainerManagerModel.lock().getLitProgress(scale)

proc isFurnaceValid(self: FurnaceContainerManagerController, distance: float32): bool {.impl: "furnacecontainermanagercontroller_isFurnaceValid".} =
  if self.furnaceContainerManagerModel.lock() == nil:
    return false
  self.furnaceContainerManagerModel.lock().isFurnaceValid(distance)

proc getOutputName(self: FurnaceContainerManagerController): string {.impl: "furnacecontainermanagercontroller_getOutputName".} =
  self.furnaceContainerManagerModel.lock().getOutputName()

proc getOutputId(self: FurnaceContainerManagerController): int32 {.impl: "furnacecontainermanagercontroller_getOutputId".} =
  self.furnaceContainerManagerModel.lock().getOutputId()

proc xpRewardMultiplier(self: FurnaceContainerManagerController, item: ItemInstance): float32 {.impl: "furnacecontainermanagercontroller_xpRewardMultiplier".} =
  let id = item.getId()
  result = 1.0'f32
  if id != int32(Item.mDiamond.id) and id != int32(Item.mEmerald.id) and id != int32(Item.mGoldIngot.id):
    result = 0.7'f32
    if id != int32(Item.mIronIngot.id) and id != int32(Item.mRedStone.id):
      result = 0.35'f32
      if id != int32(Block.mHardenedClay.blockId.value) and id != int32(Item.mPotatoBaked.id) and
          id != int32(Item.mBeef_cooked.id) and id != int32(Item.mChicken_cooked.id) and
          id != int32(Item.mMutton_cooked.id) and id != int32(Item.mRabbitCooked.id) and
          id != int32(Item.mFish_cooked_cod.id) and id != int32(Item.mFish_cooked_salmon.id):
        if id == int32(Item.mBrick.id):
          result = 0.3'f32
        else:
          result = 0.2'f32
          if id != int32(Item.mDye_powder.id) and id != int32(Item.mNetherQuartz.id):
            if id == int32(Block.mSponge.blockId.value):
              result = 0.15'f32
            elif id == int32(Item.mCoal.id):
              result = if item.getAuxValue() == 1: 0.15'f32 else: 0.1'f32
            elif id == int32(Block.mStoneBrick.blockId.value) or id == int32(Item.mNetherbrick.id) or
                id == int32(Block.mGlass.blockId.value) or id == int32(Item.mIron_nugget.id) or id == 1:
              result = 0.1'f32
            elif id == int32(Item.mGold_nugget.id):
              result = 0.1'f32
            else:
              result = 0.0'f32

proc onItemAcquired(self: FurnaceContainerManagerController, stack: ContainerItemStack, name: string) {.impl: "furnacecontainermanagercontroller_onItemAcquired".} =
  let model = self.furnaceContainerManagerModel.lock()
  if stack.isEmpty():
    return
  if name != ContainerModel.ContainerEnumNameMap[cenFurnaceOutput]:
    return
  let item = stack.getItemInstance()
  let count = uint32(item.count)
  if count == 0:
    return
  let multiplier = self.xpRewardMultiplier(item)
  if 0.0'f32 < multiplier:
    var xp = multiplier * float32(count)
    let truncated = ftoi(xp)
    let rounded = float32(truncated + int32(fne(float32(truncated), xp)))
    if fne(xp, rounded):
      let r = Math.random()
      if rounded - xp <= r:
        xp = xp + 1.0'f32
    model.grantExperience(ftoi(xp))
  model.fireItemSmeltedEvent(item, model.getLastFuelSource())
  model.fireItemAcquiredEvent(item, int32(count))

proc isFurnaceInputCollectionName(self: FurnaceContainerManagerController, name: string): bool {.impl: "furnacecontainermanagercontroller_isFurnaceInputCollectionName".} =
  name == ContainerModel.ContainerEnumNameMap[cenFurnaceFuel] or
    name == ContainerModel.ContainerEnumNameMap[cenFurnaceIngredient]
