import api

proc construct(self: var StructureManager) {.impl: "structuremanager_construct".} =
  self.mutex = SharedMutex()
  self.templates = initHashMap[string, StructureTemplate](10)

proc getOrCreate(self: var StructureManager, name: string): StructureTemplate {.impl: "structuremanager_getOrCreate".} =
  var shared: SharedLock
  construct(shared, self.mutex)
  let id = self.templates.findNode(name)
  if id != 0:
    result = self.templates.nodeVal(id)
  if shared.owns:
    sharedMutexUnlockShared(shared.mutex[])
  if id == 0:
    result = self.readStructure(name)
  if result == nil:
    var unique: UniqueLock
    construct(unique, self.mutex)
    self.templates.emplace(name, newStructureTemplate())
    result = self.templates.nodeVal(self.templates.findNode(name))
    if unique.owns and unique.mutex != nil:
      sharedMutexUnlock(unique.mutex[])

proc get(self: var StructureManager, name: string): StructureTemplate {.impl: "structuremanager_get".} =
  var shared: SharedLock
  construct(shared, self.mutex)
  let id = self.templates.findNode(name)
  if id != 0:
    result = self.templates.nodeVal(id)
  if shared.owns:
    sharedMutexUnlockShared(shared.mutex[])
  if id == 0:
    result = self.readStructure(name)

proc readStructure(self: var StructureManager, name: string): StructureTemplate {.impl: "structuremanager_readStructure".} =
  var unique: UniqueLock
  construct(unique, self.mutex)
  let path = AppPlatform.singleton().getAssetFileFullPath(
    StructureBlockEntity.STRUCTURE_ASSET_FILE_PREFIX & name & StructureBlockEntity.STRUCTURE_FILE_POSTFIX)
  var data = ""
  if GzipUtil.decompressNBTFromAssets(path, data):
    let tmpl = newStructureTemplate()
    if self.load(tmpl, data) and name.len != 0:
      self.templates.emplace(name, tmpl)
      result = self.templates.nodeVal(self.templates.findNode(name))
  if unique.owns and unique.mutex != nil:
    sharedMutexUnlock(unique.mutex[])
    unique.owns = false
proc load(self: var StructureManager, tmpl: StructureTemplate, data: var string): bool {.impl: "structuremanager_load".} =
  let input = BigEndianStringByteInput(idx: 0, size: int32(data.len), buffer: addr data)
  if data.len == 0:
    return false
  input.idx = 1
  if uint8(data[0]) != 10:
    return false

  if int(input.idx) != data.len:
    var count = cast[uint32](input.size -% input.idx)
    if count > 2:
      count = 2
    input.idx = input.idx +% cast[int32](count)
  let tag = newCompoundTag(Tag.NullString)
  CompoundTag_load(tag, input)
  tmpl.load(tag)
  true

proc save(self: var StructureManager, name: string): bool {.impl: "structuremanager_save".} =
  false
