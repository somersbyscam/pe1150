import api

proc construct(self: var InvalidPacksFilterGroup) {.impl: "invalidpacksfiltergroup_construct".} =
  self.filters = @[]

proc addFilter(self: var InvalidPacksFilterGroup, packType: PackType): var InvalidPacksFilterGroup {.impl: "invalidpacksfiltergroup_addFilter".} =
  var known = false
  for filter in self.filters:
    if int8(filter) == int8(packType):
      known = true
      break
  if not known:
    self.filters.add packType
  self
