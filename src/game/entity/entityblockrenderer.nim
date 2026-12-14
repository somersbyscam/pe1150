import api

proc construct(self: var EntityBlockRenderer) {.impl: "entityblockrenderer_construct".} =
  self.chest = ChestBlockEntity.createChestBlockEntity(BlockPos.MIN)
  self.enderChest = EnderChestBlockEntity.createEnderChestBlockEntity(BlockPos.MIN)
  self.shulkerBox = ShulkerBoxBlockEntity.createShulkerBoxBlockEntity(BlockPos.MIN)
  self.trappedChest = ChestBlockEntity.createTrappedChestBlockEntity(BlockPos.MIN)

proc release(p: ptr EntityBlockRenderer) =
  p.trappedChest = nil
  p.shulkerBox = nil
  p.enderChest = nil
  p.chest = nil
  dealloc(p)

proc getInstance(T: typedesc[EntityBlockRenderer]): ptr EntityBlockRenderer {.impl: "entityblockrenderer_getInstance".} =
  if EntityBlockRenderer.instance == nil:
    let made = create(EntityBlockRenderer)
    construct(made[])
    let old = EntityBlockRenderer.instance
    EntityBlockRenderer.instance = made
    if old != nil:
      release(old)
  EntityBlockRenderer.instance

proc destroyInstance(T: typedesc[EntityBlockRenderer]) {.impl: "entityblockrenderer_destroyInstance".} =
  let old = EntityBlockRenderer.instance
  EntityBlockRenderer.instance = nil
  if old != nil:
    release(old)

proc render(self: EntityBlockRenderer, region: BlockSource, blockType: Block, aux: int32, brightness: float32) {.impl: "entityblockrenderer_render".} =
  var target: BlockEntity
  if blockType.getBlockEntityType() == BlockEntityType(0x17):
    target = self.enderChest
  elif blockType.getBlockEntityType() == BlockEntityType(0x19):
    target = self.shulkerBox
  elif Block.mTrappedChest == blockType:
    target = self.trappedChest
  else:
    target = self.chest
  BlockEntityRenderDispatcher.getInstance()[].render(region, target, Vec3.ZERO, uint8(aux and 0xff), false, 0.0'f32,
    MceMaterialPtr.NONE, MceTexturePtr.NONE, 0)
