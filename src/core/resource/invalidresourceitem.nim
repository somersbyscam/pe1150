import api

proc construct(self: InvalidResourceItem, source: ContentSource) {.impl: "invalidresourceitem_construct".} =
  self.name = ""
  self.description = ""
  self.size = 0
  self.unk20 = 8
  self.flags = ContentFlags(0)
  self.source = source
  self.location.path = ""
  self.location.fileSystem = ResourceFileSystem(0)
  self.location.unk8 = ""
  construct(self.filterGroup)

proc destruct(self: InvalidResourceItem) {.impl: "invalidresourceitem_destruct".} =
  discard
