import api

proc construct(self: var AttributeBuffInfo, kind: AttributeBuffType) {.impl: "attributebuffinfo_construct".} =
  self.kind = kind
  self.source = EntityUniqueID(id: -1)
