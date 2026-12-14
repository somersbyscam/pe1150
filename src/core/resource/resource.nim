import api
import core/resource/coreresourceutil

proc registerLoader(T: typedesc[Resource], fileSystem: ResourceFileSystem, loader: ResourceLoader) {.impl: "resource_registerLoader".} =
  if int32(fileSystem) notin Resource.mLoaders:
    Resource.mLoaders[int32(fileSystem)] = loader

proc load(T: typedesc[Resource], location: ResourceLocation, output: var string): bool {.impl: "resource_load".} =
  let loader = Resource.mLoaders.getOrDefault(int32(location.fileSystem))
  if loader == nil:
    return false
  loader.load(location, output)

proc getPath(T: typedesc[Resource], location: ResourceLocation): string {.impl: "resource_getPath".} =
  let loader = Resource.mLoaders.getOrDefault(int32(location.fileSystem))
  if loader == nil:
    return ""
  loader.getPath(location)

proc getPathContainingResource(T: typedesc[Resource], location: ResourceLocation): string {.impl: "resource_getPathContainingResource".} =
  let loader = Resource.mLoaders.getOrDefault(int32(location.fileSystem))
  if loader == nil:
    return ""
  loader.getPathContainingResource(location)

proc loadTexture(T: typedesc[Resource], location: ResourceLocation): MceTextureContainer {.impl: "resource_loadTexture".} =
  let loader = Resource.mLoaders.getOrDefault(int32(location.fileSystem))
  if loader == nil:
    discard location.getFullPath()
    return emptyTextureContainer()
  loader.loadTexture(location)

proc loadRawTexture(T: typedesc[Resource], location: ResourceLocation): MceTextureContainer {.impl: "resource_loadRawTexture".} =
  let loader = Resource.mLoaders.getOrDefault(int32(location.fileSystem))
  if loader == nil:
    discard location.getFullPath()
    return emptyTextureContainer()
  loader.loadRawTexture(location)
