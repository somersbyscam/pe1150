import api

proc destruct(self: ContentSource) {.impl: "contentsource_destruct".} =
  discard

proc load(self: ContentSource) {.impl: "contentsource_load".} =
  discard

proc generateItems(self: ContentSource): seq[ref ContentItem] {.impl: "contentsource_generateItems".} =
  @[]

proc save(self: ContentSource) {.impl: "contentsource_save".} =
  discard

proc deleteContent(self: ContentSource, item: ptr ContentItem) {.impl: "contentsource_deleteContent".} =
  discard

proc hasItem(self: ContentSource, item: ptr ContentItem): bool {.impl: "contentsource_hasItem".} =
  for known in self.items:
    if known.contentId == item.contentId:
      return true
  false
