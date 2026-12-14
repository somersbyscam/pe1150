import api

type InvalidResourceItemData = typeof(default(InvalidResourceItem)[])

proc load(self: InvalidResourceSource) {.impl: "invalidresourcesource_load".} =
  self.invalidPacks = self.repository.getInvalidPacks(self.filterGroup)

proc generateItems(self: InvalidResourceSource): seq[ref ContentItem] {.impl: "invalidresourcesource_generateItems".} =
  for location in self.invalidPacks:
    if McFile.exists(location.path):
      let item = newInvalidResourceItem(self)
      item.name = Util.getFileName(location.path)
      item.contentType = ContentType(0)
      item.flags = ContentFlags(2)
      item.size = uint64(McFile.getSize(location.getFullPath()))
      item.location.path = location.path
      item.location.fileSystem = location.fileSystem
      item.location.unk8 = location.unk8
      item.filterGroup.filters = self.filterGroup.filters
      result.add item

proc deleteContent(self: InvalidResourceSource, item: ptr ContentItem) {.impl: "invalidresourcesource_deleteContent".} =
  let path = cast[ptr InvalidResourceItemData](item).location.getFullPath()
  if McFile.isDirectory(path):
    discard McFile.deleteDirectory(path, true)
  else:
    discard McFile.deleteFile(path)

proc invalidPacksChanged(self: InvalidResourceSource): bool {.impl: "invalidresourcesource_invalidPacksChanged".} =
  let current = self.repository.getInvalidPacks(self.filterGroup)
  if current.len != self.invalidPacks.len:
    return true

  for i in 0 ..< current.len:
    if self.invalidPacks[i].path != current[i].path or int32(self.invalidPacks[i].fileSystem) != int32(current[i].fileSystem):
      return true
  false

proc destruct(self: InvalidResourceSource) {.impl: "invalidresourcesource_destruct".} =
  discard
