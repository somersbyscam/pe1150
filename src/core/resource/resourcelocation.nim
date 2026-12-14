import api
import game/components/componentstypes

proc destruct(self: var ResourceLocation) {.impl: "resourcelocation_destruct".} =
  discard

proc getFullPath(self: ResourceLocation): string {.impl: "resourcelocation_getFullPath".} =
  let loader = Resource.mLoaders.getOrDefault(int32(self.fileSystem))
  if loader == nil:
    return self.path
  loader.getPathCallback() & self.path

proc serialize(self: ResourceLocation, json: var JsonValue) {.impl: "resourcelocation_serialize".} =
  json["fs"] = toJson(int32(self.fileSystem))
  json["path"] = toJson(self.path)

proc deserialize(self: var ResourceLocation, json: JsonValue) {.impl: "resourcelocation_deserialize".} =
  let fs = json["fs"]
  let path = json["path"]
  if not fs.isNull:
    self.fileSystem = ResourceFileSystem(fs.asInt(0))
  if not path.isNull:
    self.path = path.asString("")
