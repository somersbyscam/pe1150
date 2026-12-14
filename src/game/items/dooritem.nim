import api

proc construct(self: DoorItem, name: string, id: int32, material: Material, doorType: DoorBlockDoorType) {.impl: "dooritem_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.doorType = doorType
  self.maxDamage = 0
  self.maxStackSize = 64

proc useOn(self: DoorItem, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "dooritem_useOn".} =
  var target = pos
  let region = entity.getRegion()
  if not region.getBlock(target).canBeBuiltOver(region, target):
    target.y = target.y + 1
    if cast[uint8](face) != 1:
      return false
  var blk: Block
  case cast[uint32](int32(self.doorType))
  of 0: blk = Block.mWoodenDoor
  of 1: blk = Block.mWoodenDoorSpruce
  of 2: blk = Block.mWoodenDoorBirch
  of 3: blk = Block.mWoodenDoorJungle
  of 4: blk = Block.mWoodenDoorAcacia
  of 5: blk = Block.mWoodenDoorDarkOak
  of 6: blk = Block.mIronDoor
  else:
    return false
  if not blk.mayPlace(region, target):
    return false
  let f = (entity.rot.y + 180.0'f32) * 0.011111111380159855'f32 + -0.5'f32
  let i = ftoi(f)
  let dir = (i -% int32(float32(i) > f)) and 3
  DoorItem.place(region, target.x, target.y, target.z, dir, blk)
  entity.useItem(inst)
  region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(5), initVec3(target), int32(blk.blockId.value), EntityType(1), false, false)
  true

proc place(T: typedesc[DoorItem], region: BlockSource, x: int32, y: int32, z: int32, dir: int32, blk: Block) {.impl: "dooritem_place".} =
  var dz = int32(dir == 0)
  var dx = 0'i32
  if dir == 1:
    dx = -1
  if dir == 2:
    dz = -1
  if dir == 3:
    dx = 1
  let leftLow = region.isSolidBlockingBlock(x - dx, y, z - dz)
  let leftHigh = region.isSolidBlockingBlock(x - dx, y + 1, z - dz)
  let rightLow = region.isSolidBlockingBlock(x + dx, y, z + dz)
  let rightHigh = region.isSolidBlockingBlock(x + dx, y + 1, z + dz)
  var leftNotDoor = false
  if region.getBlockID(x - dx, y, z - dz).value != blk.blockId.value:
    leftNotDoor = region.getBlockID(x - dx, y + 1, z - dz).value != blk.blockId.value
  var compare = true
  if region.getBlockID(x + dx, y, z + dz).value != blk.blockId.value:
    let rightIsDoor = region.getBlockID(x + dx, y + 1, z + dz).value == blk.blockId.value
    compare = leftNotDoor or rightIsDoor
  var hinge = 1'u32
  if compare:
    hinge = uint32((uint32(leftLow) + uint32(leftHigh)) < (uint32(rightLow) + uint32(rightHigh)))
  let dirState = Block.mIronDoor.getBlockState(BlockStateBlockStates(0xc))
  let lower = uint8((cast[uint32](dir) shl ((dirState.endBit + 1'u32 - dirState.numBits) and 0x1f)) and 0xff)
  discard region.setBlockAndData(x, y, z, blk.blockId, lower, 2)
  let upperState = Block.mIronDoor.getBlockState(BlockStateBlockStates(0xb))
  let upperBit = 1'u32 shl ((upperState.endBit + 1'u32 - upperState.numBits) and 0x1f)
  let hingeState = Block.mIronDoor.getBlockState(BlockStateBlockStates(0xa))
  let hingeBits = hinge shl ((hingeState.endBit + 1'u32 - hingeState.numBits) and 0x1f)
  let upper = uint8((((not hingeState.getMask()) and upperBit) or hingeBits) and 0xff)
  discard region.setBlockAndData(x, y + 1, z, blk.blockId, upper, 2)
  let chunk = region.getChunk(initChunkPos(BlockPos(x: x, y: y, z: z)))
  if chunk != nil:
    if region.shouldFireEvents(chunk):
      region.updateNeighborsAt(BlockPos(x: x, y: y, z: z))
      region.updateNeighborsAt(BlockPos(x: x, y: y + 1, z: z))

proc destruct(self: DoorItem) {.impl: "dooritem_destruct".} = Item_destruct(self)
