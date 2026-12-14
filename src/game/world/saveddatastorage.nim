import api

proc construct(self: SavedDataStorage, levelStorage: LevelStorage) {.impl: "saveddatastorage_construct".} =
  self.levelStorage = levelStorage
  self.savedData = initHashMap[string, Unowned[SavedData]](10)

proc load(self: SavedDataStorage, data: SavedData, id: string): bool {.impl: "saveddatastorage_load".} =
  if id in self.savedData:
    return true
  if self.levelStorage == nil:
    return false
  var bytes = self.levelStorage.loadData(id)
  if bytes.len == 0:
    return false
  let input = StringByteInput(idx: 0, size: int32(bytes.len), buffer: addr bytes)
  let tag = NbtIo.read(input)
  let compound = tag.getCompound("data")
  result = compound != nil
  if result:
    data.load(compound)
    self.savedData[id] = unowned(data)

proc set(self: SavedDataStorage, id: string, data: SavedData) {.impl: "saveddatastorage_set".} =
  if data != nil:
    self.savedData[id] = unowned(data)

proc save(self: SavedDataStorage) {.impl: "saveddatastorage_save".} =
  for data in self.savedData.values:
    if data.dirty:
      self.save(data)
      data.dirty = false

proc save(self: SavedDataStorage, data: SavedData) {.impl: "saveddatastorage_saveV2".} =
  if self.levelStorage != nil:
    let inner = newCompoundTag()
    data.save(inner)
    let outer = newCompoundTag()
    outer.putCompound("data", inner)
    self.levelStorage.saveData(data.id, outer)

proc destruct(self: SavedDataStorage) {.impl: "saveddatastorage_destruct".} =
  discard
