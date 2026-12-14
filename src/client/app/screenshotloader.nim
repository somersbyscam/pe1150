import api

proc construct(self: ScreenshotLoader, game: MinecraftGame) {.impl: "screenshotloader_construct".} =
  construct(AppResourceLoader(self), proc (): string {.closure, raises: [].} = Util.EMPTY_STRING)
  self.game = game

proc screenshotLocation(self: ScreenshotLoader, location: ResourceLocation, found: var bool): ResourceLocation =
  let level = self.game.getPrimaryClientInstance().getServerData().getLevel()
  found = level != nil
  if found:
    result = ResourceLocation(path: level.getScreenshotsFolder() & location.path, fileSystem: location.fileSystem)

proc load(self: ScreenshotLoader, resourceLocation: ResourceLocation, a1: var string): bool {.impl: "screenshotloader_load".} =
  var found = false
  let location = self.screenshotLocation(resourceLocation, found)
  if not found:
    return false
  AppResourceLoader_load(self, location, a1)

proc loadTexture(self: ScreenshotLoader, location: ResourceLocation): MceTextureContainer {.impl: "screenshotloader_loadTexture".} =
  var found = false
  let target = self.screenshotLocation(location, found)
  if not found:
    return MceTextureContainer(description: MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8)))
  AppResourceLoader_loadTexture(self, target)

proc loadRawTexture(self: ScreenshotLoader, location: ResourceLocation): MceTextureContainer {.impl: "screenshotloader_loadRawTexture".} =
  var found = false
  let target = self.screenshotLocation(location, found)
  if not found:
    return MceTextureContainer(description: MceTextureDescription(arraySize: 1, mipCount: 1, sampleDescription: MceSampleDescription(count: 1), bindFlags: MceBindFlagsBit(8)))
  AppResourceLoader_loadRawTexture(self, target)

proc destruct(self: ScreenshotLoader) {.impl: "screenshotloader_destruct".} =
  AppResourceLoader_destruct(self)
