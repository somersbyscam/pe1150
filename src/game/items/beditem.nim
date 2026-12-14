import api, itemutil

proc setIcon(self: BedItem, name: string, index: int32): Item {.impl: "beditem_setIcon".} =
  discard Item_setIcon(self, name, index)
  self.uvItem = Item.getTextureItem(name)[]
  self

proc getIcon(self: BedItem, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "beditem_getIcon".} =
  firstUv(self.uvItem, aux)

proc useOn(self: BedItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "beditem_useOn".} =
  let region = entity.getRegion()
  let footPos = pos.relative(face, 1)
  var headPos = BlockPos(x: 0, y: 0, z: 0)
  let rot = entity.getRotation()
  let f = rot.y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  case (i -% int32(f < float32(i))) and 3
  of 1:
    headPos.x = footPos.x - 1
    headPos.z = footPos.z
  of 2:
    headPos.x = footPos.x
    headPos.z = footPos.z - 1
  of 3:
    headPos.x = footPos.x + 1
    headPos.z = footPos.z
  else:
    headPos.x = footPos.x
    headPos.z = footPos.z + 1
  headPos.y = footPos.y
  let bed = Block.mBed
  let dirState = bed.getBlockState(BlockStateBlockStates(0xc))
  let rot2 = entity.getRotation()
  let f2 = rot2.y * 0.011111111380159855'f32 + 0.5'f32
  let i2 = ftoi(f2)
  discard dirState.getMask()
  let footId = region.getBlockID(footPos)
  let headId = region.getBlockID(headPos)
  if not Block.mBlocks[footId.value].canBeBuiltOver(region, footPos):
    return false
  if not Block.mBlocks[headId.value].canBeBuiltOver(region, headPos):
    return false
  let footMat = region.getMaterial(footPos)
  let headMat = region.getMaterial(headPos)
  var footBlocked = true
  if footMat.isReplaceable():
    footBlocked = footMat.isLiquid()
  if not headMat.isReplaceable():
    return false
  let headLiquid = headMat.isLiquid()
  if footBlocked or headLiquid:
    return false
  if not region.canProvideSupport(BlockPos(x: footPos.x, y: footPos.y - 1, z: footPos.z), 1, BlockSupportType(2)):
    return false
  if not region.canProvideSupport(BlockPos(x: headPos.x, y: headPos.y - 1, z: headPos.z), 1, BlockSupportType(2)):
    return false
  let id = bed.blockId
  let headState = bed.getBlockState(BlockStateBlockStates(0x12))
  let headMask = uint8(headState.getMask() and 0xff)
  let dir = cast[uint32]((i2 -% int32(f2 < float32(i2))) and 3)
  let footData = uint8((dir shl ((dirState.endBit + 1 - dirState.numBits) and 0x1f)) and 0xff)
  discard region.setBlockAndData(footPos, FullBlock(id: id, data: footData), 4, entity)
  if region.getBlockID(footPos).value == id.value:
    let headData = (not headMask and footData) or
      uint8((1'u32 shl ((headState.endBit + 1 - headState.numBits) and 0x1f)) and 0xff)
    discard region.setBlockAndData(headPos, FullBlock(id: id, data: headData), 4, entity)
    region.updateNeighborsAt(footPos)

    var be = region.getBlockEntity(footPos)
    if be != nil:
      if be of BedBlockEntity:
        BedBlockEntity(be).color = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
      be.setChanged()
    be = region.getBlockEntity(headPos)
    if be != nil:
      if be of BedBlockEntity:
        BedBlockEntity(be).color = int32(cast[int16](uint16(inst.getAuxValue() and 0xffff)))
      be.setChanged()
    discard region.setBlockAndData(footPos, FullBlock(id: id, data: footData), 0x13, entity)
    discard region.setBlockAndData(headPos, FullBlock(id: id, data: headData), 0x13, entity)
  region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(5), initVec3(headPos), int32(id.value), EntityType(1), false, false)
  entity.useItem(inst)
  true

proc calculateHeadAndFeetPos(self: BedItem, entity: Entity, headPos: var BlockPos, feetPos: var BlockPos) {.impl: "beditem_calculateHeadAndFeetPos".} =
  let rot = entity.getRotation()
  let f = rot.y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  let dir = (i -% int32(f < float32(i))) and 3
  case dir
  of 1: feetPos = BlockPos(x: headPos.x - 1, y: headPos.y, z: headPos.z)
  of 2: feetPos = BlockPos(x: headPos.x, y: headPos.y, z: headPos.z - 1)
  of 3: feetPos = BlockPos(x: headPos.x + 1, y: headPos.y, z: headPos.z)
  else: feetPos = BlockPos(x: headPos.x, y: headPos.y, z: headPos.z + 1)

proc calculateDir(self: BedItem, entity: Entity): int32 {.impl: "beditem_calculateDir".} =
  let rot = entity.getRotation()
  let f = rot.y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  (i -% int32(f < float32(i))) and 3

proc checkUseOnPermissions(self: BedItem, entity: Entity, inst: var ItemInstance, face: int8, pos: BlockPos): bool {.impl: "beditem_checkUseOnPermissions".} =
  let region = entity.getRegion()
  var other = pos
  let rot = entity.getRotation()
  let f = rot.y * 0.011111111380159855'f32 + 0.5'f32
  let i = ftoi(f)
  case (i -% int32(f < float32(i))) and 3
  of 1: other.x = pos.x - 1
  of 2: other.z = pos.z - 1
  of 3: other.x = pos.x + 1
  else: other.z = pos.z + 1
  let particle = Item.mGenerateDenyParticleEffect
  if not region.checkBlockPermissions(entity, pos, face, addr inst, particle):
    return false
  region.checkBlockPermissions(entity, other, face, addr inst, particle)

proc buildDescriptionName(self: BedItem, inst: ItemInstance): string {.impl: "beditem_buildDescriptionName".} =
  let aux = uint16(inst.getAuxValue() and 0xffff)
  var idx = 0xf - int32(cast[int16](aux))
  if 0xf'u16 < aux:
    idx = 0xf
  I18n.get(self.descriptionId & "." & DyePowderItem.COLOR_DESCS[idx] & ".name")

proc isValidAuxValue(self: BedItem, aux: int32): bool {.impl: "beditem_isValidAuxValue".} = cast[uint32](aux) < 0x10

proc destruct(self: BedItem) {.impl: "beditem_destruct".} = Item_destruct(self)
