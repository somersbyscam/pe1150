import api
import game/blockentity/blockentitycontainer

proc construct(self: ChalkboardBlockEntity, pos: BlockPos) {.impl: "chalkboardblockentity_construct".} =
  construct(BlockEntity(self), betChalkboard, pos, "Chalkboard")
  self.text = ""
  self.basePos = BlockPos.MIN
  self.size = ChalkboardSize(0)
  self.onGround = false
  self.rendererId = BlockEntityRendererId(9)

proc destruct(self: ChalkboardBlockEntity) {.impl: "chalkboardblockentity_destruct".} =
  self.text = ""
  BlockEntity_destruct(self)

proc save(self: ChalkboardBlockEntity, tag: CompoundTag): bool {.impl: "chalkboardblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  tag.putInt("BaseX", self.basePos.x)
  tag.putInt("BaseY", self.basePos.y)
  tag.putInt("BaseZ", self.basePos.z)
  if self.position.x == self.basePos.x and self.position.y == self.basePos.y and self.position.z == self.basePos.z:
    tag.putString("Text", self.text)
    tag.putInt("Size", int32(uint8(self.size.int32)))
    tag.putBoolean("OnGround", self.onGround)
  true

proc isBaseChalkboard(self: ChalkboardBlockEntity): bool {.impl: "chalkboardblockentity_isBaseChalkboard".} =
  self.position.x == self.basePos.x and self.position.y == self.basePos.y and self.position.z == self.basePos.z

proc getText(self: ChalkboardBlockEntity): string {.impl: "chalkboardblockentity_getText".} =
  self.text

proc load(self: ChalkboardBlockEntity, tag: CompoundTag) {.impl: "chalkboardblockentity_load".} =
  BlockEntity_load(self, tag)
  self.basePos.x = tag.getInt("BaseX")
  self.basePos.y = tag.getInt("BaseY")
  self.basePos.z = tag.getInt("BaseZ")
  if self.position.x == self.basePos.x and self.position.y == self.basePos.y and self.position.z == self.basePos.z:
    self.text = tag.getString("Text")
    self.size = ChalkboardSize(int32(uint8(tag.getInt("Size") and 0xff)))
    self.onGround = tag.getBoolean("OnGround")

proc setText(self: ChalkboardBlockEntity, text: string) {.impl: "chalkboardblockentity_setText".} =
  self.text = text

proc getUpdatePacket(self: ChalkboardBlockEntity, region: BlockSource): Packet {.impl: "chalkboardblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  if not self.save(tag):
    return nil
  updatePacket(self.position, tag)

proc onUpdatePacket(self: ChalkboardBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "chalkboardblockentity_onUpdatePacket".} =
  self.load(tag)

proc getShadowRadius(self: ChalkboardBlockEntity, region: BlockSource): float32 {.impl: "chalkboardblockentity_getShadowRadius".} =
  if region.getBlock(self.position).isType(Block.mSign): 0.2'f32 else: 0.0'f32

proc getRotation(self: ChalkboardBlockEntity, region: BlockSource): uint8 {.impl: "chalkboardblockentity_getRotation".} =
  region.getData(self.position)

proc setOnGround(self: ChalkboardBlockEntity, onGround: bool) {.impl: "chalkboardblockentity_setOnGround".} =
  self.onGround = onGround

proc isOnGround(self: ChalkboardBlockEntity): bool {.impl: "chalkboardblockentity_isOnGround".} =
  self.onGround

proc setChalkboardSize(self: ChalkboardBlockEntity, size: ChalkboardSize) {.impl: "chalkboardblockentity_setChalkboardSize".} =
  self.size = size

proc getChalkboardSize(self: ChalkboardBlockEntity): ChalkboardSize {.impl: "chalkboardblockentity_getChalkboardSize".} =
  self.size

proc getBaseChalkboard(self: ChalkboardBlockEntity, region: BlockSource): ChalkboardBlockEntity {.impl: "chalkboardblockentity_getBaseChalkboard".} =
  let be = region.getBlockEntity(self.basePos)
  if be == nil or be.getType() != betChalkboard:
    return nil
  ChalkboardBlockEntity(be)

proc setBasePos(self: ChalkboardBlockEntity, pos: BlockPos) {.impl: "chalkboardblockentity_setBasePos".} =
  self.basePos = pos

proc calculateAllBlocks(T: typedesc[ChalkboardBlockEntity], pos: BlockPos, size: ChalkboardSize, rotation: int32): seq[BlockPos] {.impl: "chalkboardblockentity_calculateAllBlocks".} =
  let kind = uint8(int32(size))
  var offsets: seq[(int32, int32)]
  var xmul = 0'i32
  var zmul = 0'i32
  if kind == 1:
    offsets = @[(0'i32, 0'i32), (1'i32, 0'i32)]
  elif kind == 2:
    offsets = @[(-1'i32, 0'i32), (0'i32, 0'i32), (1'i32, 0'i32), (-1'i32, 1'i32), (0'i32, 1'i32), (1'i32, 1'i32)]
  else:
    offsets = @[(0'i32, 0'i32)]
  if kind != 0 and uint32(rotation) < 4:
    const xs = [1'i32, 0, -1, 0]
    const zs = [0'i32, 1, 0, -1]
    xmul = xs[rotation]
    zmul = zs[rotation]
  result = newSeqOfCap[BlockPos](offsets.len)
  for offset in offsets:
    result.add BlockPos(x: offset[0] *% xmul +% pos.x, y: pos.y +% offset[1], z: offset[0] *% zmul +% pos.z)

proc getTextCharCount(self: ChalkboardBlockEntity): int32 {.impl: "chalkboardblockentity_getTextCharCount".} =
  self.text.len.int32

proc isBaseEntity(self: ChalkboardBlockEntity): bool {.impl: "chalkboardblockentity_isBaseEntity".} =
  self.basePos.x == self.position.x and self.basePos.y == self.position.y and self.basePos.z == self.position.z

proc getWidth(self: ChalkboardBlockEntity): int32 {.impl: "chalkboardblockentity_getWidth".} =
  if self.size.int32 == 1: 32
  elif self.size.int32 == 2: 48
  else: 16

proc getHeight(self: ChalkboardBlockEntity): int32 {.impl: "chalkboardblockentity_getHeight".} =
  if self.size.int32 == 2: 32 else: 16

proc convertFromEntity(T: typedesc[ChalkboardBlockEntity], region: BlockSource, tag: CompoundTag): BlockEntity {.impl: "chalkboardblockentity_convertFromEntity".} =
  if Block.mChalkboard == nil:
    return nil
  let list = tag.getList("Pos")
  var pos: Vec3
  pos.x = list.getFloat(0)
  pos.y = list.getFloat(1)
  pos.z = list.getFloat(2)
  let kind = tag.getInt("Type")
  let onGround = tag.getBoolean("OnGround")
  let text = tag.getString("Text")
  var rotation = tag.getInt("Rotation")
  let size = uint8(uint32(kind +% 255) and 0xff)
  if size == 0 and not onGround and rotation >= 4:
    rotation = ((rotation +% 1) div 4) mod 4
  if size == 2:
    pos.y = pos.y + -1.0'f32
  ChalkboardBlockEntity.createChalkboard(nil, region, initBlockPos(pos), ChalkboardSize(int32(size)), rotation, onGround, text)

proc createChalkboard(T: typedesc[ChalkboardBlockEntity], owner: Entity, region: BlockSource, pos: BlockPos, size: ChalkboardSize, rotation: int32, onGround: bool, text: string): BlockEntity {.impl: "chalkboardblockentity_createChalkboard".} =
  let blocks = ChalkboardBlockEntity.calculateAllBlocks(pos, size, rotation)
  if blocks.len != 0:
    for p in blocks:
      if not Block.mChalkboard.mayPlace(region, p):
        return nil
      if owner != nil and not region.checkBlockPermissions(owner, p, 6'i8, nil, true):
        return nil
    for p in blocks:
      var board: ChalkboardBlockEntity = nil
      if owner == nil or not owner.getLevel().isClientSide():
        board = ChalkboardBlockEntity()
        construct(board, p)
        board.basePos = pos
        board.onGround = onGround
        board.size = size
        board.text = text
        board.setChanged()
      discard region.setBlockAndData(p, FullBlock(id: Block.mChalkboard.blockId, data: uint8(uint32(rotation) and 0xff)), 2, nil, board)
      let placed = region.getBlockEntity(p)
      if placed != nil:
        ChalkboardBlockEntity(placed).size = size
    for p in blocks:
      region.updateNeighborsAt(p)
  region.getBlockEntity(pos)
