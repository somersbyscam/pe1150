import api
import game/blockentity/blockentitycontainer

proc stringToStructureType(T: typedesc[StructureBlockEntity], name: string): StructureBlockEntityStructureType {.impl: "structureblockentity_stringToStructureType".} =
  case Util.toLower(name)
  of "data": StructureBlockEntityStructureType(0)
  of "save": StructureBlockEntityStructureType(1)
  of "load": StructureBlockEntityStructureType(2)
  of "corner": StructureBlockEntityStructureType(3)
  of "export": StructureBlockEntityStructureType(5)
  else: StructureBlockEntityStructureType(4)

proc structureTypeToLOCString(T: typedesc[StructureBlockEntity], structureType: StructureBlockEntityStructureType): string {.impl: "structureblockentity_structureTypeToLOCString".} =
  let key = case structureType.int32
    of 0: "structure_block.mode.data"
    of 1: "structure_block.mode.save"
    of 2: "structure_block.mode.load"
    of 3: "structure_block.mode.corner"
    of 5: "structure_block.mode.export"
    else:
      raiseAssert "missing structure type name"
  I18n.get(key)

proc construct(self: StructureBlockEntity, pos: BlockPos) {.impl: "structureblockentity_construct".} =
  construct(BlockEntity(self), betStructureBlock, pos, "StructureBlock")
  construct(self.structureData)
  construct(self.tempData)
  self.structureCustomName = ""
  self.rendererId = BlockEntityRendererId(13)
  self.showBoundingBox = false
  self.powered = false
  self.setData(5)
  self.unk60 = true

proc changeStructureType(self: StructureBlockEntity, structureType: StructureBlockEntityStructureType) {.impl: "structureblockentity_changeStructureType".} =
  self.setData(structureType.int32)
  self.setChanged()

proc resetMode(self: StructureBlockEntity) {.impl: "structureblockentity_resetMode".} =
  self.setData(5)
  self.setChanged()

proc getStructureType(self: StructureBlockEntity): StructureBlockEntityStructureType {.impl: "structureblockentity_getStructureType".} =
  StructureBlockEntityStructureType(self.getData())

proc loadStructure(self: StructureBlockEntity, region: BlockSource, pos: BlockPos, redstoneTriggered: bool): bool {.impl: "structureblockentity_loadStructure".} =
  if region.getLevel2().isClientSide():
    return false
  if self.getData() != 2:
    return false
  if self.structureData.structureName.len == 0:
    return false
  let manager = region.getLevel2().getStructureManager()
  let tmpl = manager[].getOrCreate(self.structureData.structureName)
  let known = tmpl.getSize(Rotation(0))
  if known.x == BlockPos.ZERO.x and known.y == BlockPos.ZERO.y:
    var loaded = known.z != BlockPos.ZERO.z
    if not loaded:
      var data = ""
      let path = AppPlatform.singleton().getCurrentStoragePath() & StructureBlockEntity.STRUCTURE_FILE_PREFIX &
        self.structureData.structureName & StructureBlockEntity.STRUCTURE_FILE_POSTFIX
      if not GzipUtil.decompressNBTFromAssets(path, data):
        return false
      loaded = manager[].load(tmpl, data)
    if not loaded:
      return false
  let size = tmpl.getSize(Rotation(0))
  var offset: BlockPos
  if self.structureData.size.x == size.x and self.structureData.size.y == size.y and self.structureData.size.z == size.z:
    offset = self.structureData.offset
  else:
    self.structureData.size = tmpl.getSize(Rotation(0))
    offset = self.structureData.offset
    self.tempData = self.structureData
    if redstoneTriggered:
      return false
  offset.x = offset.x +% pos.x
  offset.y = offset.y +% pos.y
  offset.z = offset.z +% pos.z
  tmpl.placeInWorld(region, offset, self.structureData.settings)
  true

proc resetTempData(self: StructureBlockEntity) {.impl: "structureblockentity_resetTempData".} =
  self.tempData = self.structureData

proc saveStructure(self: StructureBlockEntity, region: BlockSource, pos: BlockPos, redstoneTriggered: bool): bool {.impl: "structureblockentity_saveStructure".} =
  if region.getLevel2().isClientSide():
    return false
  if self.getData() != 1:
    return false
  if self.structureData.structureName.len == 0:
    return false
  let manager = region.getLevel2().getStructureManager()
  let tmpl = manager[].getOrCreate(self.structureData.structureName)
  let origin = BlockPos(x: self.structureData.offset.x +% pos.x, y: self.structureData.offset.y +% pos.y,
    z: self.structureData.offset.z +% pos.z)
  tmpl.fillFromWorld(region, origin, self.structureData.size, not self.structureData.unk20)
  if redstoneTriggered:
    let tag = newCompoundTag(Tag.NullString)
    var data = ""
    let output = BigEndianStringByteOutput(buffer: addr data)
    discard tmpl.save(tag)
    Tag.writeNamedTag(Tag.NullString, tag, output)
    var path = AppPlatform.singleton().getCurrentStoragePath() & StructureBlockEntity.STRUCTURE_FILE_PREFIX
    if not McFile.exists(path) and not McFile.createFolder(path):
      return false
    path.add self.structureData.structureName & StructureBlockEntity.STRUCTURE_FILE_POSTFIX
    let gz = zlibGzopen(path, "wb")
    if gz == nil:
      return false
    let written = zlibGzwrite(gz, if data.len != 0: addr data[0] else: nil, uint32(data.len))
    if written < 0:
      var errnum = 0'i32
      zlibGzerror(gz, errnum)
      if errnum != 0:
        discard zlibGzclose(gz)
        return false
    discard zlibGzclose(gz)
  true

proc load(self: StructureBlockEntity, tag: CompoundTag) {.impl: "structureblockentity_load".} =
  BlockEntity_load(self, tag)
  self.setData(tag.getInt("data"))
  self.structureData.offset.x = tag.getInt("xStructureOffset")
  self.structureData.offset.y = tag.getInt("yStructureOffset")
  self.structureData.offset.z = tag.getInt("zStructureOffset")
  self.structureData.size.x = tag.getInt("xStructureSize")
  self.structureData.size.y = tag.getInt("yStructureSize")
  self.structureData.size.z = tag.getInt("zStructureSize")
  self.structureData.structureName = tag.getString("structureName")
  self.structureData.unk4 = tag.getString("metadata")
  self.structureData.unk20 = tag.getBoolean("ignoreEntities")
  self.structureData.unk22 = tag.getBoolean("includePlayers")
  self.structureData.unk23 = tag.getBoolean("showAir")
  self.structureData.settings.setIntegrity(tag.getFloat("settingsIntegrity"))
  self.structureData.settings.setMirror(cast[Mirror](tag.getInt("settingsMirror")))
  self.structureData.settings.setRotation(cast[Rotation](uint16(tag.getInt("settingsRotation") and 0xffff)))
  self.structureData.settings.setSeed(cast[uint32](tag.getInt("settingsSeed")))
  self.showBoundingBox = tag.getBoolean("showBoundingBox")
  self.powered = tag.getBoolean("isPowered")
  self.resetTempData()
  self.updateCustomName()

proc updateCustomName(self: StructureBlockEntity) {.impl: "structureblockentity_updateCustomName".} =
  let mode = StructureBlockEntity.structureTypeToLOCString(StructureBlockEntityStructureType(self.getData()))
  self.structureCustomName = Util.format("%s: %s", [fmtArg(mode), fmtArg(self.structureData.structureName)])

proc save(self: StructureBlockEntity, tag: CompoundTag): bool {.impl: "structureblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  tag.putInt("data", self.getData())
  tag.putInt("xStructureOffset", self.structureData.offset.x)
  tag.putInt("yStructureOffset", self.structureData.offset.y)
  tag.putInt("zStructureOffset", self.structureData.offset.z)
  tag.putInt("xStructureSize", self.structureData.size.x)
  tag.putInt("yStructureSize", self.structureData.size.y)
  tag.putInt("zStructureSize", self.structureData.size.z)
  tag.putString("structureName", self.structureData.structureName)
  tag.putString("metadata", self.structureData.unk4)
  tag.putBoolean("ignoreEntities", self.structureData.unk20)
  tag.putBoolean("includePlayers", self.structureData.unk22)
  tag.putBoolean("showAir", self.structureData.unk23)
  tag.putFloat("settingsIntegrity", self.structureData.settings.getIntegrity())
  tag.putInt("settingsMirror", int32(self.structureData.settings.getMirror()))
  tag.putInt("settingsRotation", int32(uint16(self.structureData.settings.getRotation())))
  tag.putInt("settingsSeed", cast[int32](self.structureData.settings.getSeed()))
  tag.putBoolean("showBoundingBox", self.showBoundingBox)
  tag.putBoolean("isPowered", self.powered)
  true

proc onChanged(self: StructureBlockEntity, region: BlockSource) {.impl: "structureblockentity_onChanged".} =
  var blk = region.getBlockAndData(self.position)
  blk.data = uint8(self.getData() and 0xff)
  discard region.setBlockAndData(self.position, blk, 0x13, nil)
  self.updateCustomName()

proc detectSize(self: StructureBlockEntity, region: BlockSource): bool {.impl: "structureblockentity_detectSize".} =
  var low = BlockPos(x: self.position.x -% 0x50, y: 0, z: self.position.z -% 0x50)
  var high = BlockPos(x: self.position.x +% 0x50, y: int32(region.maxHeight) -% 1, z: self.position.z +% 0x50)
  var nearby: seq[StructureBlockEntity] = @[]
  var corners: seq[StructureBlockEntity] = @[]
  self.getNearbyStructureBlocks(region, nearby, low, high)
  self.filterRelatedCornerBlocks(corners, nearby)
  if corners.len == 0:
    return false
  let first = if corners.len < 2: self.position else: corners[0].getPosition()
  var minPos = first
  var maxPos = first
  for corner in corners:
    let p = corner.getPosition()
    if p.x < minPos.x: minPos.x = p.x
    elif maxPos.x < p.x: maxPos.x = p.x
    if p.y < minPos.y: minPos.y = p.y
    elif maxPos.y < p.y: maxPos.y = p.y
    if p.z < minPos.z: minPos.z = p.z
    elif maxPos.z < p.z: maxPos.z = p.z
  if maxPos.x -% minPos.x < 2 or maxPos.y -% minPos.y < 2 or maxPos.z -% minPos.z < 2:
    return false
  self.tempData.offset = BlockPos(x: minPos.x +% 1 -% self.position.x, y: minPos.y +% 1 -% self.position.y,
    z: minPos.z +% 1 -% self.position.z)
  self.tempData.size = BlockPos(x: maxPos.x -% minPos.x -% 1, y: maxPos.y -% minPos.y -% 1, z: maxPos.z -% minPos.z -% 1)
  self.setChanged()
  true

proc getNearbyStructureBlocks(self: StructureBlockEntity, region: BlockSource, blocks: var seq[StructureBlockEntity], minPos: var BlockPos, maxPos: var BlockPos) {.impl: "structureblockentity_getNearbyStructureBlocks".} =
  var x = minPos.x
  while x <= maxPos.x:
    var y = minPos.y
    while y <= maxPos.y:
      var z = minPos.z
      while z <= maxPos.z:
        let at = BlockPos(x: x, y: y, z: z)
        let id = region.getBlockID(at)
        if int32(Block.mBlocks[int(id.value)].getBlockEntityType()) == 0x20:
          let be = region.getBlockEntity(at)
          if be != nil and be.getData() == 3:
            blocks.add StructureBlockEntity(be)
        inc z
      inc y
    inc x

proc filterRelatedCornerBlocks(self: StructureBlockEntity, blocks: var seq[StructureBlockEntity], corners: var seq[StructureBlockEntity]) {.impl: "structureblockentity_filterRelatedCornerBlocks".} =
  for candidate in corners:
    if candidate != nil and candidate.getData() == 3:
      if candidate.structureData.structureName == self.structureData.structureName:
        blocks.add candidate

proc calculateEnclosingBoundingBox(self: StructureBlockEntity, blocks: var seq[StructureBlockEntity]): BoundingBox {.impl: "structureblockentity_calculateEnclosingBoundingBox".} =
  let first = if blocks.len < 2: self.position else: blocks[0].getPosition()
  result = BoundingBox(x0: first.x, y0: first.y, z0: first.z, x1: first.x, y1: first.y, z1: first.z)
  for entry in blocks:
    let p = entry.getPosition()
    if p.x < result.x0: result.x0 = p.x
    elif result.x1 < p.x: result.x1 = p.x
    if p.y < result.y0: result.y0 = p.y
    elif result.y1 < p.y: result.y1 = p.y
    if p.z < result.z0: result.z0 = p.z
    elif result.z1 < p.z: result.z1 = p.z

proc acceptTempData(self: StructureBlockEntity) {.impl: "structureblockentity_acceptTempData".} =
  self.structureData = self.tempData
  self.setChanged()

proc setStructureName(self: StructureBlockEntity, name: var string) {.impl: "structureblockentity_setStructureName".} =
  self.tempData.structureName = name
  self.updateCustomName()

proc getStructureName(self: StructureBlockEntity): string {.impl: "structureblockentity_getStructureName".} =
  self.tempData.structureName

proc setMetadataName(self: StructureBlockEntity, name: var string) {.impl: "structureblockentity_setMetadataName".} =
  self.tempData.unk4 = name

proc getMetadataName(self: StructureBlockEntity): string {.impl: "structureblockentity_getMetadataName".} =
  self.tempData.unk4

proc setStructureOffset(self: StructureBlockEntity, offset: BlockPos) {.impl: "structureblockentity_setStructureOffset".} =
  self.tempData.offset = offset
  self.validateOffset()

proc validateOffset(self: StructureBlockEntity) {.impl: "structureblockentity_validateOffset".} =
  var x = min(self.tempData.offset.x, StructureBlockEntity.MAX_STRUCTURE_OFFSET.x)
  var y = min(self.tempData.offset.y, StructureBlockEntity.MAX_STRUCTURE_OFFSET.y)
  var z = min(self.tempData.offset.z, StructureBlockEntity.MAX_STRUCTURE_OFFSET.z)
  x = max(x, StructureBlockEntity.MIN_STRUCTURE_OFFSET.x)
  y = max(y, StructureBlockEntity.MIN_STRUCTURE_OFFSET.y)
  z = max(z, StructureBlockEntity.MIN_STRUCTURE_OFFSET.z)
  self.tempData.offset.x = x
  self.tempData.offset.z = z
  var low = 0'i32 -% self.position.y
  if low <= y:
    low = y
  var high = (0x100'i32 -% self.position.y) -% self.tempData.size.y
  if low <= high:
    high = low
  self.tempData.offset.y = high

proc getStructureOffset(self: StructureBlockEntity): BlockPos {.impl: "structureblockentity_getStructureOffset".} =
  self.tempData.offset

proc setStructureSize(self: StructureBlockEntity, size: BlockPos) {.impl: "structureblockentity_setStructureSize".} =
  self.tempData.size = size
  self.validateSize()

proc validateSize(self: StructureBlockEntity) {.impl: "structureblockentity_validateSize".} =
  var x = min(self.tempData.size.x, StructureBlockEntity.MAX_STRUCTURE_SIZE.x)
  var y = min(self.tempData.size.y, StructureBlockEntity.MAX_STRUCTURE_SIZE.y)
  var z = min(self.tempData.size.z, StructureBlockEntity.MAX_STRUCTURE_SIZE.z)
  x = max(x, StructureBlockEntity.MIN_STRUCTURE_SIZE.x)
  y = max(y, StructureBlockEntity.MIN_STRUCTURE_SIZE.y)
  z = max(z, StructureBlockEntity.MIN_STRUCTURE_SIZE.z)
  self.tempData.size.x = x
  self.tempData.size.z = z
  var high = (0x100'i32 -% self.position.y) -% self.tempData.offset.y
  if y <= high:
    high = y
  self.tempData.size.y = high

proc getStructureSize(self: StructureBlockEntity): BlockPos {.impl: "structureblockentity_getStructureSize".} =
  self.tempData.size

proc setShowBoundingBox(self: StructureBlockEntity, show: bool) {.impl: "structureblockentity_setShowBoundingBox".} =
  self.showBoundingBox = show

proc getShowBoundingBox(self: StructureBlockEntity): bool {.impl: "structureblockentity_getShowBoundingBox".} =
  self.showBoundingBox

proc setPowered(self: StructureBlockEntity, region: BlockSource, pos: BlockPos, powered: bool) {.impl: "structureblockentity_setPowered".} =
  if powered:
    if not self.powered:
      self.powered = false
      if self.getData() == 2:
        discard self.loadStructure(region, pos, false)
      elif self.getData() == 1:
        discard self.saveStructure(region, pos, false)
  elif self.powered:
    self.powered = false

proc trigger(self: StructureBlockEntity, region: BlockSource, pos: BlockPos) {.impl: "structureblockentity_trigger".} =
  if self.getData() == 2:
    discard self.loadStructure(region, pos, false)
  elif self.getData() == 1:
    discard self.saveStructure(region, pos, false)

proc setShowAir(self: StructureBlockEntity, show: bool) {.impl: "structureblockentity_setShowAir".} =
  self.tempData.unk23 = show

proc getShowAir(self: StructureBlockEntity): bool {.impl: "structureblockentity_getShowAir".} =
  self.tempData.unk23

proc setIncludeEntities(self: StructureBlockEntity, includeEntities: bool) {.impl: "structureblockentity_setIncludeEntities".} =
  self.tempData.unk20 = not includeEntities

proc getIncludeEntities(self: StructureBlockEntity): bool {.impl: "structureblockentity_getIncludeEntities".} =
  not self.tempData.unk20

proc setIgnoreBlocks(self: StructureBlockEntity, ignore: bool) {.impl: "structureblockentity_setIgnoreBlocks".} =
  self.tempData.unk21 = ignore

proc getIgnoreBlocks(self: StructureBlockEntity): bool {.impl: "structureblockentity_getIgnoreBlocks".} =
  self.tempData.unk21

proc setIncludePlayers(self: StructureBlockEntity, includePlayers: bool) {.impl: "structureblockentity_setIncludePlayers".} =
  self.tempData.unk22 = includePlayers

proc getIncludePlayers(self: StructureBlockEntity): bool {.impl: "structureblockentity_getIncludePlayers".} =
  self.tempData.unk22

proc setStructureSettings(self: StructureBlockEntity, settings: StructureSettings) {.impl: "structureblockentity_setStructureSettings".} =
  self.tempData.settings = settings
  self.updateCustomName()

proc getStructureSettings(self: StructureBlockEntity): StructureSettings {.impl: "structureblockentity_getStructureSettings".} =
  self.tempData.settings

proc getStructureData(self: StructureBlockEntity): StructureEditorData {.impl: "structureblockentity_getStructureData".} =
  self.structureData

proc setStructureData(self: StructureBlockEntity, data: StructureEditorData) {.impl: "structureblockentity_setStructureData".} =
  self.structureData = data
  self.tempData = self.structureData
  self.setChanged()

proc getCustomName(self: StructureBlockEntity): string {.impl: "structureblockentity_getCustomName".} =
  self.structureCustomName

proc destruct(self: StructureBlockEntity) {.impl: "structureblockentity_destruct".} =
  self.structureCustomName = ""
  BlockEntity_destruct(self)
