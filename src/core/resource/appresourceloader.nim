import api

proc construct(self: AppResourceLoader, getPath: proc (): string {.closure, raises: [].}) {.impl: "appresourceloader_construct".} =
  self.getPathCallback = getPath

proc load(self: AppResourceLoader, location: ResourceLocation, output: var string): bool {.impl: "appresourceloader_load".} =
  output = AppPlatform.singleton().readAssetFile(self.getPathCallback() & location.path)
  output.len != 0

proc load(self: AppResourceLoader, location: ResourceLocation, output: var string, packs: seq[string]): bool {.impl: "appresourceloader_loadV2".} =
  let base = self.getPath(location)
  for suffix in packs:
    let candidate = base & suffix
    if McFile.exists(candidate):
      output = AppPlatform.singleton().readAssetFile(candidate)
      return output.len != 0
  false

proc loadAllVersionsOf(self: AppResourceLoader, location: ResourceLocation): seq[string] {.impl: "appresourceloader_loadAllVersionsOf".} =
  var output = ""
  if self.load(location, output):
    result.add output

proc loadTexture(self: AppResourceLoader, location: ResourceLocation): MceTextureContainer {.impl: "appresourceloader_loadTexture".} =
  AppPlatform.singleton().loadTexture(self.getPathCallback() & location.path)

proc loadRawTexture(self: AppResourceLoader, location: ResourceLocation): MceTextureContainer {.impl: "appresourceloader_loadRawTexture".} =
  AppPlatform.singleton().loadRawTexture(self.getPathCallback() & location.path)

proc destruct(self: AppResourceLoader) {.impl: "appresourceloader_destruct".} =
  discard
