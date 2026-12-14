import api

proc asManifest*(item: ptr ContentItem): ptr ManifestContentItem {.inline, raises: [].} =
  cast[ptr ManifestContentItem](item)

proc asPack*(item: ptr ContentItem): PackContentItem {.inline, raises: [].} =
  cast[PackContentItem](item)

proc asInvalid*(item: ptr ContentItem): InvalidResourceItem {.inline, raises: [].} =
  cast[InvalidResourceItem](item)

proc asWorld*(item: ptr ContentItem): ptr WorldContentItem {.inline, raises: [].} =
  cast[ptr WorldContentItem](item)

proc asWorldTemplate*(item: ptr ContentItem): WorldTemplateContentItem {.inline, raises: [].} =
  cast[WorldTemplateContentItem](item)

proc asItem*(item: PackContentItem): ptr ContentItem {.inline, raises: [].} =
  cast[ptr ContentItem](item)
