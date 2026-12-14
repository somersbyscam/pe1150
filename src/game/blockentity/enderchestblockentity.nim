import api

proc construct(self: EnderChestBlockEntity, `type`: BlockEntityType, id: string, rendererId: BlockEntityRendererId, pos: BlockPos) {.impl: "enderchestblockentity_construct".} =
  construct(ChestBlockEntity(self), `type`, id, rendererId, pos, false)
  self.rendererId = rendererId
  self.isGlobalChest = true

proc destruct(self: EnderChestBlockEntity) {.impl: "enderchestblockentity_destruct".} =
  ChestBlockEntity_destruct(self)

proc createEnderChestBlockEntity(T: typedesc[EnderChestBlockEntity], pos: BlockPos): EnderChestBlockEntity {.impl: "enderchestblockentity_createEnderChestBlockEntity".} =
  newEnderChestBlockEntity(betEnderChest, "EnderChest", BlockEntityRendererId(0xc), pos)

proc getName(self: EnderChestBlockEntity): string {.impl: "enderchestblockentity_getName".} =
  "container.enderchest"

proc canPushInItem(self: EnderChestBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "enderchestblockentity_canPushInItem".} =
  false

proc canPullOutItem(self: EnderChestBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "enderchestblockentity_canPullOutItem".} =
  false
