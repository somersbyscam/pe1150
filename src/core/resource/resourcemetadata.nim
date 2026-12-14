import api

proc destruct(self: var ResourceMetadata) {.impl: "resourcemetadata_destruct".} =
  discard

proc construct(self: var ResourceMetadata) {.impl: "resourcemetadata_construct".} =
  self.authors = @[]
  self.url = ""
  self.license = ""

proc construct(self: var ResourceMetadata, other: ResourceMetadata) {.impl: "resourcemetadata_constructV2".} =
  self = other
