import api

const fileSystemNames = ["InUserPackage", "InAppPackage", "RawPath", "InSettingDir", "InExternalDir", "InServerPackage", "InDataDir", "InUserDir", "InWorldDir"]

proc pathFromString(T: typedesc[ResourceUtil], name: string): ResourceFileSystem {.impl: "resourceutil_pathFromString".} =
  for i in 0 ..< fileSystemNames.len:
    if fileSystemNames[i] == name:
      return ResourceFileSystem(i)
  ResourceFileSystem(9)

proc stringFromPath(T: typedesc[ResourceUtil], fileSystem: ResourceFileSystem): string {.impl: "resourceutil_stringFromPath".} =
  let i = int32(fileSystem)
  if i >= 0 and i < fileSystemNames.len: fileSystemNames[i] else: ""
