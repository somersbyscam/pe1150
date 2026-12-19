import api

proc writeUuid*(s: BinaryStream, v: MceUUID) {.raises: [].} =
  s.writeUnsignedInt64(v.hi)
  s.writeUnsignedInt64(v.lo)

proc getUuid*(s: ReadOnlyBinaryStream): MceUUID {.raises: [].} =
  result.hi = s.getUnsignedInt64()
  result.lo = s.getUnsignedInt64()

proc writeUniqueId*(s: BinaryStream, v: EntityUniqueID) {.raises: [].} =
  s.writeVarInt64(v.id)

proc getUniqueId*(s: ReadOnlyBinaryStream): EntityUniqueID {.raises: [].} =
  result.id = s.getVarInt64()

proc writeRuntimeId*(s: BinaryStream, v: EntityRuntimeID) {.raises: [].} =
  s.writeUnsignedVarInt64(v.id)

proc getRuntimeId*(s: ReadOnlyBinaryStream): EntityRuntimeID {.raises: [].} =
  result.id = s.getUnsignedVarInt64()

proc writeVec2*(s: BinaryStream, v: Vec2) {.raises: [].} =
  s.writeFloat(v.x)
  s.writeFloat(v.y)

proc getVec2*(s: ReadOnlyBinaryStream): Vec2 {.raises: [].} =
  result.x = s.getFloat()
  result.y = s.getFloat()

proc writeVec3*(s: BinaryStream, v: Vec3) {.raises: [].} =
  s.writeFloat(v.x)
  s.writeFloat(v.y)
  s.writeFloat(v.z)

proc getVec3*(s: ReadOnlyBinaryStream): Vec3 {.raises: [].} =
  result.x = s.getFloat()
  result.y = s.getFloat()
  result.z = s.getFloat()

proc writeChunkPos*(s: BinaryStream, v: ChunkPos) {.raises: [].} =
  s.writeVarInt(v.x)
  s.writeVarInt(v.z)

proc getChunkPos*(s: ReadOnlyBinaryStream): ChunkPos {.raises: [].} =
  result.x = s.getVarInt()
  result.z = s.getVarInt()

proc writeNetBlockPos*(s: BinaryStream, v: BlockPos) {.raises: [].} =
  s.writeVarInt(v.x)
  s.writeUnsignedVarInt(cast[uint32](v.y))
  s.writeVarInt(v.z)

proc getNetBlockPos*(s: ReadOnlyBinaryStream): BlockPos {.raises: [].} =
  result.x = s.getVarInt()
  result.y = cast[int32](s.getUnsignedVarInt())
  result.z = s.getVarInt()

proc writeBlockPos*(s: BinaryStream, v: BlockPos) {.raises: [].} =
  s.writeVarInt(v.x)
  s.writeVarInt(v.y)
  s.writeVarInt(v.z)

proc getBlockPos*(s: ReadOnlyBinaryStream): BlockPos {.raises: [].} =
  result.x = s.getVarInt()
  result.y = s.getVarInt()
  result.z = s.getVarInt()

template listFits*(n: uint32, elemSize: uint32): bool =
  n < (0xffffffff'u32 div elemSize) + 1

template skipToEnd*(s: ReadOnlyBinaryStream) =
  s.readPos = uint32(s.buffer[].len)

proc bytesLeft*(s: ReadOnlyBinaryStream): uint32 {.raises: [].} =
  uint32(s.buffer[].len) - s.readPos

proc getListCount*(s: ReadOnlyBinaryStream): uint32 {.raises: [].} =
  # every element takes at least one byte, a longer list cannot be real
  result = s.getUnsignedVarInt()
  if result > s.bytesLeft():
    s.skipToEnd()
    result = 0

proc writeEntityLink*(s: BinaryStream, v: EntityLink) {.raises: [].} =
  s.writeVarInt64(v.a.id)
  s.writeVarInt64(v.b.id)
  s.writeByte(v.kind)
  s.writeBool(v.immediate)

proc getEntityLink*(s: ReadOnlyBinaryStream): EntityLink {.raises: [].} =
  result.a.id = s.getVarInt64()
  result.b.id = s.getVarInt64()
  result.kind = s.getByte()
  result.immediate = s.getBool()

proc writeItem*(s: BinaryStream, item: ItemInstance) {.raises: [].} =
  let id = item.getId()
  let aux = cast[int16](item.getAuxValue() and 0xffff)
  if id < 1 or not item.valid:
    s.writeByte(0)
  else:
    s.writeVarInt(id)
    s.writeVarInt((int32(aux) shl 8) or int32(item.count))
    let output = BinaryDataOutput(stream: s)
    Item.mItems[id].writeUserData(item, output)

proc getItem*(s: ReadOnlyBinaryStream): ItemInstance {.raises: [].} =
  var id = s.getVarInt()
  var packed = 0'i32
  var aux = 0'i16
  if id < 1:
    id = 0
  else:
    packed = s.getVarInt()
    aux = cast[int16]((packed shr 8) and 0xffff)
  let input = BinaryDataInput(stream: s)
  var tmp = initItemInstance(id, packed and 0xff, int32(aux))
  if not tmp.valid:
    return initItemInstance()
  if cast[uint32](id - 1) < 0x1ff'u32:
    let it = Item.mItems[id]
    if it.isNil:
      let dummy = newItem("", 0)
      Item_readUserData(dummy, tmp, input)
      return initItemInstance()
    it.readUserData(tmp, input)
  elif id != 0:
    let dummy = newItem("", 0)
    Item_readUserData(dummy, tmp, input)
    return initItemInstance()
  result = initItemInstance(tmp)

proc writeDataItem*(s: BinaryStream, item: DataItem) {.raises: [].} =
  s.writeUnsignedVarInt(uint32(item.id))
  s.writeUnsignedVarInt(uint32(ord(item.kind)))
  case ord(item.kind)
  of 0: s.writeByte(cast[uint8](DataItemInt8(item).data))
  of 1: s.writeSignedShort(DataItemShort(item).data)
  of 2: s.writeVarInt(DataItemInt(item).data)
  of 3: s.writeFloat(DataItemFloat(item).data)
  of 4: s.writeString(DataItemString(item).data)
  of 5: s.writeItem(DataItemSlot(item).data)
  of 6: s.writeBlockPos(DataItemPos(item).data)
  of 7: s.writeVarInt64(DataItemInt64(item).data)
  of 8: s.writeVec3(DataItemVec3(item).data)
  else: discard

proc getDataItem*(s: ReadOnlyBinaryStream): DataItem {.raises: [].} =
  let id = uint16(s.getUnsignedVarInt() and 0xffff)
  let kind = s.getUnsignedVarInt() and 0xff
  case kind
  of 0:
    let v = s.getByte()
    result = DataItemInt8(kind: DataItemType(0), id: id, dirty: true, data: cast[int8](v))
  of 1:
    let v = s.getSignedShort()
    result = DataItemShort(kind: DataItemType(1), id: id, dirty: true, data: v)
  of 2:
    let v = s.getVarInt()
    result = DataItemInt(kind: DataItemType(2), id: id, dirty: true, data: v)
  of 3:
    let v = s.getFloat()
    result = DataItemFloat(kind: DataItemType(3), id: id, dirty: true, data: v)
  of 4:
    let v = s.getString()
    result = DataItemString(kind: DataItemType(4), id: id, dirty: true, data: v)
  of 5:
    let v = s.getItem()
    result = DataItemSlot(kind: DataItemType(5), id: id, dirty: true, data: initItemInstance(v))
  of 6:
    let v = s.getBlockPos()
    result = DataItemPos(kind: DataItemType(6), id: id, dirty: true, data: v)
  of 7:
    let v = s.getVarInt64()
    result = DataItemInt64(kind: DataItemType(7), id: id, dirty: true, data: v)
  of 8:
    let v = s.getVec3()
    result = DataItemVec3(kind: DataItemType(8), id: id, dirty: true, data: v)
  else:
    result = nil

proc writeDataItems*(s: BinaryStream, items: seq[DataItem]) {.raises: [].} =
  var n = 0'u32
  for it in items:
    if not it.isNil:
      inc n
  s.writeUnsignedVarInt(n)
  for it in items:
    if not it.isNil:
      s.writeDataItem(it)

proc getDataItems*(s: ReadOnlyBinaryStream): seq[DataItem] {.raises: [].} =
  var n = s.getListCount()
  while n != 0:
    let it = s.getDataItem()
    if not it.isNil:
      result.add it
    dec n

proc writeMoveData*(s: BinaryStream, d: MoveEntityPacketData) {.raises: [].} =
  s.writeUnsignedVarInt64(d.runtimeId.id)
  s.writeFloat(d.pos.x)
  s.writeFloat(d.pos.y)
  s.writeFloat(d.pos.z)
  s.writeByte(cast[uint8](d.pitch))
  s.writeByte(cast[uint8](d.yHeadRot))
  s.writeByte(cast[uint8](d.yaw))
  s.writeBool(d.onGround)
  s.writeBool(d.teleported)

proc getMoveData*(s: ReadOnlyBinaryStream): MoveEntityPacketData {.raises: [].} =
  result.runtimeId.id = s.getUnsignedVarInt64()
  result.pos.x = s.getFloat()
  result.pos.y = s.getFloat()
  result.pos.z = s.getFloat()
  result.pitch = cast[int8](s.getByte())
  result.yHeadRot = cast[int8](s.getByte())
  result.yaw = cast[int8](s.getByte())
  result.onGround = s.getBool()
  result.teleported = s.getBool()

proc writeGameRulesData*(s: BinaryStream, d: GameRulesChangedPacketData) {.raises: [].} =
  s.writeUnsignedVarInt(uint32(d.rules.len))
  for r in d.rules:
    s.writeString(r.name)
    let kind = uint32(ord(r.rule.getType())) and 0xff
    s.writeUnsignedVarInt(kind)
    if kind == 3:
      s.writeFloat(r.rule.getFloat())
    elif kind == 2:
      s.writeVarInt(r.rule.getInt())
    elif kind == 1:
      s.writeBool(r.rule.getBool())

proc getGameRulesData*(s: ReadOnlyBinaryStream): GameRulesChangedPacketData {.raises: [].} =
  var n = s.getListCount()
  if not listFits(n, 12):
    s.skipToEnd()
    return
  while n != 0:
    var rule = initGameRule()
    let name = s.getString()
    let kind = s.getUnsignedVarInt() and 0xff
    rule.resetType(cast[GameRuleType](uint8(kind)))
    if kind == 1:
      rule.setBool(s.getBool())
    elif kind == 2:
      rule.setInt(s.getVarInt())
    elif kind == 3:
      rule.setFloat(s.getFloat())
    result.rules.add GameRulesChangedPacketDataNamedRule(name: name, rule: rule)
    dec n

proc writeLevelSettings*(s: BinaryStream, ls: LevelSettings) {.raises: [].} =
  s.writeVarInt(cast[int32](ls.getSeed()))
  s.writeVarInt(int32(ord(ls.getDimension())))
  s.writeVarInt(int32(ls.getGenerator()))
  s.writeVarInt(int32(ls.getGameType()))
  s.writeVarInt(int32(ls.getGameDifficulty()))
  s.writeNetBlockPos(ls.getDefaultSpawn())
  s.writeBool(ls.hasAchievementsDisabled())
  s.writeVarInt(ls.getTime())
  s.writeBool(ls.isEduWorld())
  s.writeFloat(ls.getRainLevel())
  s.writeFloat(ls.getLightningLevel())
  s.writeBool(ls.hasCommandsEnabled())
  s.writeBool(ls.isTexturepacksRequired())
  let packet = ls.getGameRules().createAllGameRulesPacket()
  s.writeGameRulesData(packet.data)

proc getLevelSettings*(s: ReadOnlyBinaryStream): LevelSettings {.raises: [].} =
  var rules = initGameRules()
  let seed = s.getVarInt()
  let dimension = s.getVarInt()
  let generator = s.getVarInt()
  let gameType = s.getVarInt()
  let difficulty = s.getVarInt()
  let spawn = s.getNetBlockPos()
  let achievementsDisabled = s.getBool()
  let time = s.getVarInt()
  let edu = s.getBool()
  let rain = s.getFloat()
  let lightning = s.getFloat()
  let commands = s.getBool()
  let texturepacks = s.getBool()
  let data = s.getGameRulesData()
  rules.deserializeRules(data)
  result = initLevelSettings(cast[uint32](seed), GameType(gameType), Difficulty(difficulty),
    cast[DimensionId](dimension), GeneratorType(generator), spawn, achievementsDisabled, time, edu,
    rain, lightning, true, true, true, commands, texturepacks, rules)

proc writeCommandOrigin*(s: BinaryStream, d: CommandOriginData) {.raises: [].} =
  let kind = uint32(ord(d.kind)) and 0xff
  s.writeUnsignedVarInt(kind)
  s.writeString(d.requestId)
  case kind
  of 0, 4, 3, 7:
    s.writeVarInt64(d.entityId.id)
  of 8:
    s.writeCommandOrigin(d.origin[])
    s.writeCommandOrigin(d.outputReceiver[])
    s.writeVarInt(cast[int32](cast[uint64](d.entityId.id) and 0xffffffff'u64))
    s.writeVarInt(cast[int32](cast[uint64](d.entityId.id) shr 32))
    s.writeVarInt(d.unk18)
  else: discard

proc getCommandOrigin*(s: ReadOnlyBinaryStream, depth = 0): CommandOriginData {.raises: [].} =
  result = initCommandOriginData()
  let kind = s.getUnsignedVarInt() and 0xff
  result.kind = cast[CommandOriginType](kind)
  result.requestId = s.getString()
  case kind
  of 0, 4, 3, 7:
    result.entityId.id = s.getVarInt64()
  of 8:
    # every wrapped origin is another level of recursion
    if depth >= 16:
      result.kind = cast[CommandOriginType](0xff)
      return
    let a = s.getCommandOrigin(depth + 1)
    var ra: ref CommandOriginData
    new(ra)
    ra[] = initCommandOriginData(a)
    result.origin = ra
    let b = s.getCommandOrigin(depth + 1)
    var rb: ref CommandOriginData
    new(rb)
    rb[] = initCommandOriginData(b)
    result.outputReceiver = rb
    let x = cast[uint32](s.getVarInt())
    let y = cast[uint32](s.getVarInt())
    result.entityId.id = cast[int64](uint64(x) or (uint64(y) shl 32))
    result.unk18 = s.getVarInt()
  else: discard

proc writeStructureSettings*(s: BinaryStream, d: StructureSettings) {.raises: [].} =
  s.writeFloat(d.getIntegrity())
  s.writeUnsignedVarInt(d.getSeed())
  s.writeUnsignedVarInt(uint32(ord(d.getMirror())))
  s.writeUnsignedVarInt(uint32(ord(d.getRotation())))
  s.writeBool(d.isIgnoreEntities())
  s.writeBool(d.isIgnoreStructureBlocks())
  let box = d.getBoundingBoxConst()
  s.writeVarInt(box.x0)
  s.writeVarInt(box.y0)
  s.writeVarInt(box.z0)
  s.writeVarInt(box.x1)
  s.writeVarInt(box.y1)
  s.writeVarInt(box.z1)

proc getStructureSettings*(s: ReadOnlyBinaryStream): StructureSettings {.raises: [].} =
  result = initStructureSettings()
  result.setIntegrity(s.getFloat())
  result.setSeed(s.getUnsignedVarInt())
  result.setMirror(cast[Mirror](s.getUnsignedVarInt()))
  result.setRotation(cast[Rotation](uint16(s.getUnsignedVarInt() and 0xffff)))
  result.setIgnoreEntities(s.getBool())
  result.ignoreStructureBlocks(s.getBool())
  var box: BoundingBox
  box.x0 = s.getVarInt()
  box.y0 = s.getVarInt()
  box.z0 = s.getVarInt()
  box.x1 = s.getVarInt()
  box.y1 = s.getVarInt()
  box.z1 = s.getVarInt()
  result.setBoundingBox(box)

proc writeStructureEditorData*(s: BinaryStream, d: StructureEditorData) {.raises: [].} =
  s.writeString(d.structureName)
  s.writeString(d.unk4)
  s.writeNetBlockPos(d.offset)
  s.writeNetBlockPos(d.size)
  s.writeBool(d.unk20)
  s.writeBool(d.unk21)
  s.writeBool(d.unk22)
  s.writeBool(d.unk23)
  s.writeStructureSettings(d.settings)

proc getStructureEditorData*(s: ReadOnlyBinaryStream): StructureEditorData {.raises: [].} =
  result = initStructureEditorData()
  result.structureName = s.getString()
  result.unk4 = s.getString()
  result.offset = s.getNetBlockPos()
  result.size = s.getNetBlockPos()
  result.unk20 = s.getBool()
  result.unk21 = s.getBool()
  result.unk22 = s.getBool()
  result.unk23 = s.getBool()
  result.settings = s.getStructureSettings()
