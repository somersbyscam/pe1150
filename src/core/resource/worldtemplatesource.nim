import api

proc load(self: WorldTemplateSource) {.impl: "worldtemplatesource_load".} =
  self.worldTemplateManager[].populateWorldTemplates()

proc generateItems(self: WorldTemplateSource): seq[ref ContentItem] {.impl: "worldtemplatesource_generateItems".} =
  let count = self.worldTemplateManager[].getWorldTemplateSize()
  var index = 0'i32
  while index < count:
    let info = self.worldTemplateManager[].getWorldTemplateAtIndex(index)
    if info.isPremiumLocked() or info.getPackManifest().getPackSize() != 0:
      let item = WorldTemplateContentItem()
      item.unk20 = 0x30
      item.flags = ContentFlags(0)
      item.contentType = ContentType(2)
      item.size = 0
      item.source = self
      item.name = info.getWorldName()
      item.lastModified = info.getPackManifest().getLastModifiedDate()
      item.description = info.getDescription()
      item.size = info.getPackManifest().getPackSize()
      item.manifest = info.getPackManifest()
      item.gameType = info.getPackManifest().getGameType()
      item.iconPath = info.getWorldIconPath()
      result.add item
    index = index + 1

proc deleteContent(self: WorldTemplateSource, item: ptr ContentItem) {.impl: "worldtemplatesource_deleteContent".} =
  let path = cast[ptr ManifestContentItem](item).manifest.getLocation().getFullPath()
  if McFile.isDirectory(path):
    discard McFile.deleteDirectory(path, true)
  else:
    discard McFile.deleteFile(path)

proc destruct(self: WorldTemplateSource) {.impl: "worldtemplatesource_destruct".} =
  discard
