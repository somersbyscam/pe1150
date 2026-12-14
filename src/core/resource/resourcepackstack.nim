import api
import core/resource/coreresourceutil
import game/components/componentstypes
import core/util/jsontext

proc copyLoadingReport(self: ResourcePackStack, repository: ResourcePackRepository) =
  let report = repository.getPackLoadingReport()
  if report != nil:
    self.loadingReport = cloneSourceReport(report[])

proc construct(self: ResourcePackStack, packs: seq[ResourcePack], repository: ResourcePackRepository) {.impl: "resourcepackstack_construct".} =
  self.stack = @[]
  self.loadingReport = nil
  for pack in packs:
    ResourcePackStack.populateDependencies(self.stack, pack, repository, false)
  self.copyLoadingReport(repository)

proc add(self: ResourcePackStack, pack: ResourcePack, repository: ResourcePackRepository, isDependent: bool) {.impl: "resourcepackstack_add".} =
  ResourcePackStack.populateDependencies(self.stack, pack, repository, isDependent)

proc construct(self: ResourcePackStack, identities: seq[PackIdVersion], repository: ResourcePackRepository) {.impl: "resourcepackstack_constructV2".} =
  self.stack = @[]
  self.loadingReport = nil
  for identity in identities:
    let pack = repository.getResourcePackForPackId(identity)
    if pack != nil:
      self.stack.add PackPair(pack: pack, unk4: false, report: newPackReport())
  self.copyLoadingReport(repository)

proc destruct(self: ResourcePackStack) {.impl: "resourcepackstack_destruct".} =
  discard

proc populateDependencies(T: typedesc[ResourcePackStack], stack: var seq[PackPair], pack: ResourcePack, repository: ResourcePackRepository, isDependent: bool) {.impl: "resourcepackstack_populateDependencies".} =
  for pair in stack:
    if pair.pack == pack:
      return
  stack.add PackPair(pack: pack, unk4: isDependent, report: newPackReport())
  for identity in pack.getManifest().getDependentPackIdentities():
    let dependency = repository.getResourcePackForPackId(identity)
    if dependency == nil:
      pack.setError()
    else:
      ResourcePackStack.populateDependencies(stack, dependency, repository, true)

proc deserialize(T: typedesc[ResourcePackStack], stream: pointer, repository: ResourcePackRepository): ResourcePackStack {.impl: "resourcepackstack_deserialize".} =
  result = ResourcePackStack()
  let text = readTextStream(stream)
  var root = jsonNull()
  if jsonParse(text, root, true) and root.isArray:
    for entry in root:
      var identity: PackIdVersion
      construct(identity)
      if ResourceHelper.deserializePackStackEntry(entry, identity, PackManifestFactory.MANIFEST_PACK_UUID_UPGRADE_SALT):
        let pack = repository.getResourcePackSatisfiesPackId(identity, true)
        if pack != nil:
          ResourcePackStack.populateDependencies(result.stack, pack, repository, false)

proc serialize(self: ResourcePackStack, stream: pointer) {.impl: "resourcepackstack_serialize".} =
  if fstreamRdstate(stream) != 0:
    return
  var root = jsonNull()
  for pair in self.stack:
    var entry = jsonNull()
    ResourceHelper.serializePackStackEntry(initPackIdVersion(pair.pack.getPackId(), pair.pack.getVersion()), entry)
    root.append(entry)
  let text = jsonWriteStyledStream(root, "\t")
  fstreamWrite(stream, text)

  fstreamClose(stream)

proc loadAllVersionsOf(self: ResourcePackStack, location: ResourceLocation): seq[string] {.impl: "resourcepackstack_loadAllVersionsOf".} =
  for i in countdown(self.stack.len - 1, 0):
    let pack = self.stack[i].pack
    if pack.hasResource(location.path):
      var content = ""
      discard pack.getResource(location.path, content)
      result.add content

proc loadAllVersionsOf(self: ResourcePackStack, location: ResourceLocation, strategy: ResourcePackMergeStrategy): bool {.impl: "resourcepackstack_loadAllVersionsOfV2".} =
  var files: seq[LoadedResourceData]
  for i in countdown(self.stack.len - 1, 0):
    let pack = self.stack[i].pack
    if pack.hasResource(location.path):
      files.add LoadedResourceData(packIndex: int32(i), content: "")
      discard pack.getResource(location.path, files[^1].content)
  strategy.mergeFiles(files)
  files.len != 0

proc getSplitStacks(self: ResourcePackStack, a0: ResourcePackStack, a1: ResourcePackStack) {.impl: "resourcepackstack_getSplitStacks".} =
  for pair in self.stack:
    var copy = pair
    copy.report = newPackReport()
    copy.report[] = pair.report[]
    if int8(pair.pack.getManifest().getPackType()) == 2:
      a1.stack.add copy
    else:
      a0.stack.add copy

proc getStack(self: ResourcePackStack): seq[ResourcePack] {.impl: "resourcepackstack_getStack".} =
  for pair in self.stack:
    result.add pair.pack

proc getStackWithoutDependencies(self: ResourcePackStack): seq[ResourcePack] {.impl: "resourcepackstack_getStackWithoutDependencies".} =
  for pair in self.stack:
    if not pair.unk4:
      result.add pair.pack

proc getStackAsIdentities(self: ResourcePackStack): seq[PackIdVersion] {.impl: "resourcepackstack_getStackAsIdentities".} =
  for pair in self.stack:
    result.add pair.pack.getManifest().getIdentity()

proc getLoadingReport(self: ResourcePackStack): ref PackSourceReport {.impl: "resourcepackstack_getLoadingReport".} =
  self.loadingReport

proc clearPackReports(self: ResourcePackStack) {.impl: "resourcepackstack_clearPackReports".} =
  for pair in self.stack:
    pair.report.clear()

proc mergePackReports(self: ResourcePackStack, reports: var seq[PackReport]) {.impl: "resourcepackstack_mergePackReports".} =
  for i in 0 ..< self.stack.len:
    self.stack[i].report.merge(reports[i])

proc removeDuplicates(self: ResourcePackStack) {.impl: "resourcepackstack_removeDuplicates".} =
  var i = self.stack.len - 1
  while i >= 0:
    var earlier = false
    for j in 0 ..< i:
      if self.stack[j].pack == self.stack[i].pack:
        earlier = true
        break
    if earlier:
      self.stack.delete(i)
    dec i
