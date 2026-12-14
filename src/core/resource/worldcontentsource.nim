import api

proc load(self: WorldContentSource) {.impl: "worldcontentsource_load".} =
  self.levels.setLen(0)
  self.levelSource.getLevelList(self.levels)

proc generateItems(self: WorldContentSource): seq[ref ContentItem] {.impl: "worldcontentsource_generateItems".} =
  for summary in self.levels:
    let item = new(WorldContentItem)
    item.unk20 = 4
    item.flags = ContentFlags(0)
    item.source = self
    item.name = summary.name
    item.size = summary.sizeOnDisk
    item.contentType = ContentType(1)
    let levelData = self.levelSource.getLevelData(summary.id)
    item.unk34 = summary.id
    item.lastPlayed = levelData.getLastPlayed()
    item.date = AppPlatform.singleton().getFormattedDateString(item.lastPlayed)
    item.gameType = levelData.getGameType()
    item.iconPath = summary.iconPath
    result.add item

proc deleteContent(self: WorldContentSource, item: ptr ContentItem) {.impl: "worldcontentsource_deleteContent".} =
  self.levelSource.deleteLevel(cast[ptr WorldContentItem](item).unk34)

proc destruct(self: WorldContentSource) {.impl: "worldcontentsource_destruct".} =
  discard
