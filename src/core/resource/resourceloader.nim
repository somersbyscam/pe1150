import api

proc destruct(self: ResourceLoader) {.impl: "resourceloader_destruct".} =
  discard

proc isInStreamableLocation(self: ResourceLoader, location: ResourceLocation): bool {.impl: "resourceloader_isInStreamableLocation".} =
  true

proc isInStreamableLocation(self: ResourceLoader, location: ResourceLocation, packs: seq[string]): bool {.impl: "resourceloader_isInStreamableLocationV2".} =
  true

proc getPath(self: ResourceLoader, location: ResourceLocation): string {.impl: "resourceloader_getPath".} =
  self.getPathCallback() & location.path

proc getPath(self: ResourceLoader, location: ResourceLocation, packs: seq[string]): string {.impl: "resourceloader_getPathV2".} =
  ""

proc getPathContainingResource(self: ResourceLoader, location: ResourceLocation): string {.impl: "resourceloader_getPathContainingResource".} =
  self.getPathCallback()

proc getPathContainingResource(self: ResourceLoader, location: ResourceLocation, packs: seq[string]): string {.impl: "resourceloader_getPathContainingResourceV2".} =
  self.getPathCallback()
