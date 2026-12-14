import api

proc construct(self: CompositePackSource, sources: seq[PackSource]) {.impl: "compositepacksource_construct".} =
  self.packSources = sources

proc destruct(self: CompositePackSource) {.impl: "compositepacksource_destruct".} =
  discard

proc load(self: CompositePackSource, factory: var PackManifestFactory, entitlements: ptr EntitlementManager): PackSourceReport {.impl: "compositepacksource_load".} =
  for source in self.packSources:
    result.merge(source.load(factory, entitlements))

proc addPackSource(self: CompositePackSource, source: PackSource) {.impl: "compositepacksource_addPackSource".} =
  self.packSources.add source

proc visitOnce(seen: var seq[PackIdVersion], manifest: PackManifest): bool =
  let identity = manifest.getIdentity()
  for known in seen:
    if int8(manifest.getManifestOrigin()) == 3:
      if identity.id.hi == known.id.hi and identity.id.lo == known.id.lo:
        return false
    elif identity == known:
      return false
  seen.add identity
  true

proc forEachPackManifestConst(self: CompositePackSource, callback: proc (a0: PackManifest) {.closure, raises: [].}) {.impl: "compositepacksource_forEachPackManifestConst".} =
  var seen: seq[PackIdVersion]
  let visit = proc (manifest: PackManifest) {.closure, raises: [].} =
    if visitOnce(seen, manifest):
      callback(manifest)
  for source in self.packSources:
    source.forEachPackManifestConst(visit)

proc forEachPackManifest(self: CompositePackSource, callback: proc (a0: PackManifest) {.closure, raises: [].}) {.impl: "compositepacksource_forEachPackManifest".} =
  var seen: seq[PackIdVersion]
  let visit = proc (manifest: PackManifest) {.closure, raises: [].} =
    if visitOnce(seen, manifest):
      callback(manifest)
  for source in self.packSources:
    source.forEachPackManifest(visit)
