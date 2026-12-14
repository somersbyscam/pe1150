import api

proc destruct(self: var ManifestContentItem) {.impl: "manifestcontentitem_destruct".} =
  discard

proc construct(self: var ManifestContentItem, other: ManifestContentItem) {.impl: "manifestcontentitem_construct".} =
  self = other
