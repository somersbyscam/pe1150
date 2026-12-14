import api
import core/resource/packdata

{.push raises: [].}

const
  builtinPackUuid* = "5d1b6f0e-8a43-4c3c-9b1e-2f6d0a7c41aa"
  builtinPackName = "synonim"

type
  BuiltinPackAccess* = ref object of PackAccessStrategy
    files*: seq[(string, string)]

proc startsWith(s, prefix: string): bool =
  if prefix.len > s.len:
    return false
  for i in 0 ..< prefix.len:
    if s[i] != prefix[i]:
      return false
  true

proc fileIndex(self: BuiltinPackAccess, path: string): int =
  for i in 0 ..< self.files.len:
    if self.files[i][0] == path:
      return i
  -1

proc hasFolder(self: BuiltinPackAccess, path: string): bool =
  for entry in self.files:
    if entry[0].startsWith(path):
      return true
  false

method destruct*(self: BuiltinPackAccess) =
  discard

method getPackSize*(self: BuiltinPackAccess): uint64 =
  for entry in self.files:
    result += uint64(entry[1].len)

method getPackLocation*(self: BuiltinPackAccess): ResourceLocation =
  ResourceLocation(path: builtinPackName, fileSystem: ResourceFileSystem(0), unk8: "")

method getPackName*(self: BuiltinPackAccess): string =
  builtinPackName

method isIncomplete*(self: BuiltinPackAccess): bool =
  false

method isWritable*(self: BuiltinPackAccess): bool =
  false

method hasAsset*(self: BuiltinPackAccess, path: string): bool =
  if path.len != 0 and path[^1] == '/':
    return self.hasFolder(path)
  self.fileIndex(path) >= 0

method getAsset*(self: BuiltinPackAccess, path: string, output: var string): bool =
  let i = self.fileIndex(path)
  output = if i >= 0: self.files[i][1] else: ""
  output.len != 0

method deleteAsset*(self: BuiltinPackAccess, path: string): bool =
  false

method writeAsset*(self: BuiltinPackAccess, path: string, data: string): bool =
  false

method forEachIn*(self: BuiltinPackAccess, path: string, callback: proc (a0: string) {.closure, raises: [].}, recurse: bool) =
  for entry in self.files:
    if entry[0].startsWith(path):
      var nested = false
      for i in path.len ..< entry[0].len:
        if entry[0][i] == '/':
          nested = true
          break
      if recurse or not nested:
        callback(entry[0])

method getStrategyType*(self: BuiltinPackAccess): int32 =
  0

method createSubPack*(self: BuiltinPackAccess, path: string): PackAccessStrategy =
  let sub = BuiltinPackAccess()
  for entry in self.files:
    if entry[0].startsWith(path):
      sub.files.add (entry[0][path.len .. ^1], entry[1])
  sub

method generateAssetSet*(self: BuiltinPackAccess) =
  discard

proc newBuiltinPackAccess*(files: openArray[(string, string)]): BuiltinPackAccess =
  result = BuiltinPackAccess()
  for entry in files:
    result.files.add entry

var builtinPackOwner: ResourcePack

proc builtinResourcePack*(): ResourcePack =
  let access = newBuiltinPackAccess(builtinPackFiles)
  let pack = newResourcePack(access, PackCategory(1), PackOrigin(1), true)
  let manifest = newPackManifest(ManifestType(0))
  var version: SemVersion
  construct(version, 0'u16, 0'u16, 1'u16, "", "", false)
  manifest.identity = initPackIdVersion(MceUUID.fromString(builtinPackUuid), version)
  manifest.name = builtinPackName
  manifest.packType = PackType(1)
  manifest.packCategory = PackCategory(1)
  manifest.packOrigin = PackOrigin(1)
  manifest.hidden = true
  pack.manifest = manifest
  builtinPackOwner = pack
  pack

{.pop.}
