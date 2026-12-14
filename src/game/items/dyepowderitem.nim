import api, itemutil

proc construct(self: DyePowderItem, name: string, id: int32) {.impl: "dyepowderitem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  discard Item_setStackedByData(self, true)
  discard self.setMaxDamage(0)
  self.unk2b = true

proc setIcon(self: DyePowderItem, name: string, index: int32): Item {.impl: "dyepowderitem_setIcon".} =
  discard Item_setIcon(self, name, index)
  self.uvItem = Item.getTextureItem("dye_powder")[]
  self

proc getIcon(self: DyePowderItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "dyepowderitem_getIcon".} =
  var i = 0'i32
  if aux > -1:
    i = aux
  if aux >= 0x10:
    i = 0xf
  firstUv(self.uvItem, i)

proc buildDescriptionName(self: DyePowderItem, inst: ItemInstance): string {.impl: "dyepowderitem_buildDescriptionName".} =
  let aux = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
  var i = 0'i32
  if aux > -1:
    i = aux
  if aux >= 0x10:
    i = 0xf
  I18n.get(self.descriptionId & "." & DyePowderItem.COLOR_DESCS[i] & ".name")

proc dispense(self: DyePowderItem, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "dyepowderitem_dispense".} =
  var item = initItemInstance(container.getItem(slot))
  if cast[int16](uint16(item.getAuxValue() and 0xffff)) != 0xf:
    return false
  let target = initBlockPos(pos)
  if region.getBlock(target).onFertilized(region, target, nil):
    region.getLevel2().broadcastLevelEvent(LevelEvent(1000), initVec3(target), 1000, nil)
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x7d5), initVec3(target), 0, nil)
    item.remove(1)
    container.setItem(slot, item)
  else:
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x3e9), initVec3(target), 0x4b0, nil)
  true

proc useOn(self: DyePowderItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "dyepowderitem_useOn".} =
  let region = entity.getRegion()
  let fb = region.getBlockAndData(pos)
  if cast[int16](uint16(inst.getAuxValue() and 0xffff)) == 0xf:
    let blk = Block.mBlocks[fb.id.value]
    if blk == nil:
      return false
    if not blk.onFertilized(region, pos, entity):
      return false
    if Block.mBlocks[fb.id.value].mayConsumeFertilizer(region):
      entity.useItem(inst)
    region.getLevel2().broadcastLevelEvent(LevelEvent(0x7d5), initVec3(pos), 0, nil)
    return true
  if cast[int16](uint16(inst.getAuxValue() and 0xffff)) != 3:
    return false
  if fb.id.value != Block.mLog.blockId.value:
    return false
  if RotatedPillarBlock.getType(int32(fb.data)) != 3:
    return false
  var target = pos
  case face
  of 0, 1:
    return false
  of 2:
    target.z = target.z - 1
  of 3:
    target.z = target.z + 1
  of 4:
    target.x = target.x - 1
  of 5:
    target.x = target.x + 1
  else:
    discard
  if region.isEmptyBlock(target):
    let data = Block.mCocoa.getPlacementDataValue(entity, target, face, Vec3(x: clickX, y: clickY, z: clickZ), 0)
    discard region.setBlockAndData(target, FullBlock(id: Block.mCocoa.blockId, data: uint8(data and 0xff)), 3, entity)
    entity.useItem(inst)
  true

proc destruct(self: DyePowderItem) {.impl: "dyepowderitem_destruct".} = Item_destruct(self)

proc isDye(self: DyePowderItem): bool {.impl: "dyepowderitem_isDye".} = true
