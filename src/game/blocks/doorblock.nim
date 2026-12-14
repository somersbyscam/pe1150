import api
import game/blocks/blockstypes
import game/blocks/blockstypes

proc doorItemId(self: DoorBlock): int32 =
  if self.isType(Block.mWoodenDoor):
    return int32(Item.mDoor_wood.id)
  if self.isType(Block.mIronDoor):
    return int32(Item.mDoor_iron.id)
  if self.isType(Block.mWoodenDoorAcacia):
    return int32(Item.mDoor_acacia.id)
  if self.isType(Block.mWoodenDoorBirch):
    return int32(Item.mDoor_birch.id)
  if self.isType(Block.mWoodenDoorDarkOak):
    return int32(Item.mDoor_darkoak.id)
  if self.isType(Block.mWoodenDoorJungle):
    return int32(Item.mDoor_jungle.id)
  if self.isType(Block.mWoodenDoorSpruce):
    return int32(Item.mDoor_spruce.id)
  0
proc construct(self: DoorBlock, name: string, id: int32, material: Material, doorType: DoorBlockDoorType) {.impl: "doorblock_construct".} =
  construct(Block(self), name, id, material)
  self.doorType = doorType
  Block_setVisualShape(self, Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 1'f32, z: 1'f32))
  self.setSolid(false)
  self.renderLayer = BlockRenderLayer(9)
  self.properties = BlockProperty(0x2000400)
  self.setTicking(true)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc isUpper(self: DoorBlock, aux: uint8): bool {.impl: "doorblock_isUpper".} =
  self.getBlockState(BlockStateBlockStates(0xb)).getBool(aux)

proc hasRightHinge(self: DoorBlock, region: BlockSource, pos: BlockPos): bool {.impl: "doorblock_hasRightHinge".} =
  var lower = region.getData(pos)
  var upper = 0'u8
  if not self.getBlockState(BlockStateBlockStates(0xb)).getBool(lower):
    upper = region.getData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  else:
    upper = lower
    lower = region.getData(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  self.getBlockState(BlockStateBlockStates(10)).getBool(upper)

proc getDoorData(self: DoorBlock, region: BlockSource, pos: BlockPos, lower: var uint8, upper: var uint8) {.impl: "doorblock_getDoorData".} =
  lower = region.getData(pos)
  if not self.getBlockState(BlockStateBlockStates(0xb)).getBool(lower):
    upper = region.getData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  else:
    upper = lower
    lower = region.getData(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))

proc getVariant(self: DoorBlock, aux: int32): int32 {.impl: "doorblock_getVariant".} =
  int32(self.doorType)

proc getDoorThickness(self: DoorBlock): float32 {.impl: "doorblock_getDoorThickness".} =
  0.1875

proc getVisualShape(self: DoorBlock, region: BlockSource, pos: BlockPos, bufferAABB: var AABB, isClipping: bool): AABB {.impl: "doorblock_getVisualShape".} =
  let dir = self.getDir(region, pos)
  let toggled = self.isToggled(region, pos)
  let hinge = int32(self.hasRightHinge(region, pos))
  var side = 0'i32
  var open = 0'i32
  case dir
  of 0:
    side = hinge * 2
    open = 3
  of 1:
    side = hinge * 2 + 1
    open = 0
  of 2:
    side = int32(hinge == 0) * 2
    open = 1
  of 3:
    side = int32(hinge == 0) * 2 + 1
    open = 2
  else:
    bufferAABB.set(0'f32, 0'f32, 0'f32, 1'f32, 2'f32, 1'f32)
    open = 3
  if dir in 0 .. 3:
    if toggled:
      open = side
    bufferAABB.set(0'f32, 0'f32, 0'f32, 1'f32, 2'f32, 1'f32)
  case open
  of 2:
    bufferAABB.set(0'f32, 0'f32, 0.8175'f32, 1'f32, 1'f32, 1'f32)
  of 1:
    bufferAABB.set(0.8175'f32, 0'f32, 0'f32, 1'f32, 1'f32, 1'f32)
  of 0:
    bufferAABB.set(0'f32, 0'f32, 0'f32, 1'f32, 1'f32, 0.1825'f32)
  else:
    bufferAABB.set(0'f32, 0'f32, 0'f32, 0.1825'f32, 1'f32, 1'f32)
  bufferAABB.max.y = bufferAABB.max.y - Block.SIZE_OFFSET
  bufferAABB

proc getBlockedDirection(self: DoorBlock, region: BlockSource, pos: BlockPos): int8 {.impl: "doorblock_getBlockedDirection".} =
  let dir = self.getDir(region, pos)
  let toggled = self.isToggled(region, pos)
  let hinge = int8(self.hasRightHinge(region, pos))
  case dir
  of 0:
    if not toggled: 3'i8 else: hinge * 2
  of 1:
    var v = if hinge == 0: 1'i8 else: 3'i8
    if not toggled:
      v = 0
    v
  of 2:
    if not toggled: 1'i8 else: int8(hinge == 0) * 2
  of 3:
    var v = if hinge == 0: 3'i8 else: 1'i8
    if not toggled:
      v = 2
    v
  else:
    -1'i8

proc use(self: DoorBlock, player: Player, pos: BlockPos): bool {.impl: "doorblock_use".} =
  if not self.material.isType(MaterialType(4)):
    let region = player.getRegion()
    self.setToggled(region, pos, not self.isToggled(region, pos), player)
  true

proc isToggled(self: DoorBlock, region: BlockSource, pos: BlockPos): bool {.impl: "doorblock_isToggled".} =
  var data = region.getData(pos)
  if self.getBlockState(BlockStateBlockStates(0xb)).getBool(data):
    data = region.getData(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  self.getBlockState(BlockStateBlockStates(0x1a)).getBool(data)

proc setToggled(self: DoorBlock, region: BlockSource, pos: BlockPos, toggled: bool, mob: Mob) {.impl: "doorblock_setToggled".} =
  var data = region.getData(pos)
  var upperData = data
  let st = self.getBlockState(BlockStateBlockStates(0xb))
  if not st.getBool(data):
    upperData = region.getData(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  else:
    data = region.getData(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  let current = self.isToggled(region, pos)
  if toggled xor current:
    var lowerPos = pos
    var upperPos = pos
    if not st.getBool(region.getData(pos)):
      upperPos = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
    else:
      lowerPos = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
    let tst = self.getBlockState(BlockStateBlockStates(0x1a))
    let newData = (not uint8(tst.getMask() and 0xff) and data) or uint8((uint32(not current) shl ((tst.endBit + 1'u32 - tst.numBits) and 0x1f)) and 0xff)
    discard region.setBlockAndData(lowerPos, self.blockId, newData, 3, mob)
    region.fireBlockChanged(upperPos, FullBlock(id: self.blockId, data: upperData), FullBlock(id: self.blockId, data: 0), 3, mob)
    region.updateNeighborsAtExceptFromFacing(upperPos, upperPos, 0)
    region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x3eb), initVec3(pos), 0, nil)
    var secondPos = BlockPos(x: 0, y: 0, z: 0)
    discard self.getSecondPart(region, pos, secondPos)
    var buf = initAABB()
    let first = self.getAABB(region, pos, buf, 0, false, 0)
    let second = self.getAABB(region, secondPos, buf, 0, false, 0)
    let merged = first.merge(second)
    for e in region.getEntities(nil, merged)[]:
      e.onOnewayCollision(merged)

proc getDir(self: DoorBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "doorblock_getDir".} =
  var data = region.getData(pos)
  if self.getBlockState(BlockStateBlockStates(0xb)).getBool(data):
    data = region.getData(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0xc)), data))

proc getDoorPosition(self: DoorBlock, region: BlockSource, pos: BlockPos, lowerPos: var BlockPos, upperPos: var BlockPos) {.impl: "doorblock_getDoorPosition".} =
  if not self.getBlockState(BlockStateBlockStates(0xb)).getBool(region.getData(pos)):
    lowerPos = pos
    upperPos = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  else:
    lowerPos = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
    upperPos = pos

proc neighborChanged(self: DoorBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "doorblock_neighborChanged".} =
  let data = region.getData(pos)
  if not self.getBlockState(BlockStateBlockStates(0xb)).getBool(data):
    if region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value != self.blockId.value:
      discard region.removeBlock(pos)
      region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32((uint32(data) shl 8) or uint32(self.blockId.value)), nil)
    if not region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(1)):
      self.spawnResources(region, pos, int32(data), 1'f32, 0)
      discard region.removeBlock(pos)
      if region.getBlockID(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)).value == self.blockId.value:
        discard region.removeBlock(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  else:
    if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value != self.blockId.value:
      discard region.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)
      region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32((uint32(data) shl 8) or uint32(self.blockId.value)), nil)

proc onRedstoneUpdate(self: DoorBlock, region: BlockSource, pos: BlockPos, strength: int32, isFirstTime: bool) {.impl: "doorblock_onRedstoneUpdate".} =
  if not region.getLevel2().isClientSide() and not isFirstTime:
    let circuit = region.getDimension2().getCircuitSystem()
    let toggled = self.isToggled(region, pos)
    var a = 0'i32
    var b = 0'i32
    if not self.getBlockState(BlockStateBlockStates(0xb)).getBool(region.getData(pos)):
      a = circuit[].getStrength(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
      b = strength
    else:
      b = circuit[].getStrength(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
      a = strength
    let powered = 0 < b or 0 < a
    if toggled != powered:
      self.setToggled(region, pos, powered, nil)

proc getResource(self: DoorBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "doorblock_getResource".} =
  self.doorItemId()

proc asItemInstance(self: DoorBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "doorblock_asItemInstance".} =
  initItemInstance(self.doorItemId(), 1, 0)

proc getSilkTouchItemInstance(self: DoorBlock, aux: uint8): ItemInstance {.impl: "doorblock_getSilkTouchItemInstance".} =
  initItemInstance(self.doorItemId(), 1, 0)

proc mayPlace(self: DoorBlock, region: BlockSource, pos: BlockPos): bool {.impl: "doorblock_mayPlace".} =
  if pos.y < int32(region.maxHeight) - 1:
    if not region.canProvideSupport(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z), 1, BlockSupportType(1)):
      return false
    if not Block_mayPlace(self, region, pos):
      return false
    return Block_mayPlace(self, region, BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  false

proc onLoaded(self: DoorBlock, region: BlockSource, pos: BlockPos) {.impl: "doorblock_onLoaded".} =
  if not region.getLevel2().isClientSide():
    let system = region.getDimension2().getCircuitSystem()
    let c = createCircuit(system, pos, region, 0'i8, ConsumerComponent, newConsumerComponent(), 0x43534343'u64)
    if c != nil:
      let toggled = self.isToggled(region, pos)
      let data = region.getData(pos)
      let p = if not stateBool(self, 0xb, data): BlockPos(x: pos.x, y: pos.y + 1, z: pos.z) else: BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
      let s = system[].getStrength(p)
      var v = Redstone.SIGNAL_MIN
      if toggled:
        v = Redstone.SIGNAL_MAX
      if 0 < s:
        v = Redstone.SIGNAL_MAX
      c.setStrength(v)
      c.acceptHalfPulse = true

proc onPlace(self: DoorBlock, region: BlockSource, pos: BlockPos) {.impl: "doorblock_onPlace".} =
  Block_onPlace(self, region, pos)
  self.onLoaded(region, pos)

proc getSecondPart(self: DoorBlock, region: BlockSource, pos: BlockPos, outPos: var BlockPos): bool {.impl: "doorblock_getSecondPart".} =
  let step = if self.getBlockState(BlockStateBlockStates(0xb)).getBool(region.getData(pos)): -1'i32 else: 1'i32
  outPos = BlockPos(x: pos.x, y: pos.y + step, z: pos.z)
  region.getBlockID(outPos).value == self.blockId.value

proc shouldFlipTexture(self: DoorBlock, region: BlockSource, pos: BlockPos, face: int8): bool {.impl: "doorblock_shouldFlipTexture".} =
  var dir = self.getDir(region, pos)
  let toggled = self.isToggled(region, pos)
  let hinge = self.hasRightHinge(region, pos)
  if toggled:
    dir = if not hinge: dir + 1 else: dir - 1
  var m = dir mod 4
  if m < 0:
    m = m + 4
  var flip = false
  case m
  of 0:
    flip = face == 3 or face == 5
  of 1, 2:
    flip = (cast[uint8](face) - 3'u8) < 2'u8
  of 3:
    flip = face == 4 or face == 2
  else:
    discard
  hinge xor toggled xor flip

proc isInteractiveBlock(self: DoorBlock): bool {.impl: "doorblock_isInteractiveBlock".} =
  true

proc canBeSilkTouched(self: DoorBlock): bool {.impl: "doorblock_canBeSilkTouched".} =
  false

proc checkIsPathable(self: DoorBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "doorblock_checkIsPathable".} =
  if lastPathPos.x - pathPos.x != 0 or lastPathPos.y != pathPos.y or lastPathPos.z != pathPos.z:
    let wanted = Direction.getDirection(float32(lastPathPos.x - pathPos.x), float32(lastPathPos.z - pathPos.z))
    let region = entity.getRegion()
    let dir = self.getDir(region, pathPos)
    let toggled = self.isToggled(region, pathPos)
    let hinge = int8(self.hasRightHinge(region, pathPos))
    var blocked = -1'i8
    case dir
    of 0:
      blocked = if not toggled: 3'i8 else: hinge * 2
    of 1:
      let v = if hinge == 0: 1'i8 else: 3'i8
      blocked = if toggled: v else: 0'i8
    of 2:
      blocked = if not toggled: 1'i8 else: int8(hinge == 0) * 2
    of 3:
      var v = if hinge == 0: 3'i8 else: 1'i8
      if not toggled:
        v = 2
      blocked = v
    else:
      discard
    return blocked != wanted
  true

proc getDoorFacing(T: typedesc[DoorBlock], direction: int32): int32 {.impl: "doorblock_getDoorFacing".} =
  if uint32(direction - 2) < 4:
    int32((0x20103'u32 shr (uint32(direction - 2) * 8)) and 0xff)
  else:
    0xff

proc tick(self: DoorBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "doorblock_tick".} =
  Block_tick(self, region, pos, random)
  if region.getBlockID(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).value != self.blockId.value:
    if self.material.isType(MaterialType(2)):
      region.getLevel2().getVillages().submitFindVillageQuery(pos)

proc destruct(self: DoorBlock) {.impl: "doorblock_destruct".} =
  Block_destruct(self)

proc isWaterBlocking(self: DoorBlock): bool {.impl: "doorblock_isWaterBlocking".} =
  true
