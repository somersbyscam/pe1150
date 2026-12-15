import api
import game/components/componentstypes
import ui/core/uicoretypes
import core/util/jsontext
import std/algorithm

proc construct(self: var UIDefRepository) {.impl: "uidefrepository_construct".} = self.namespaces.clear()

proc resetReports(packStack: ResourcePackStack, reports: var seq[PackReport]) =
  reports.setLen(0)
  for i in 0 ..< packStack.stack.len:
    reports.add newPackReport()

type DefinitionIndex = object
  first: Table[(string, string), int]
  next: seq[int]

proc indexDefinitions(entries: seq[UIDefRepositoryDefEntry]): DefinitionIndex =
  result.next.setLen(entries.len)
  # preserve the first unvisited definition for duplicate names
  for i in countdown(entries.high, 0):
    let key = (entries[i].namespace, entries[i].name)
    result.next[i] = result.first.getOrDefault(key, -1)
    result.first[key] = i

proc resolveEntry(entry: var UIDefRepositoryDefEntry, entries: var seq[UIDefRepositoryDefEntry], lookup: DefinitionIndex) =
  var chain = @[entry.index]
  var curNs = entry.baseNamespace
  var curName = entry.baseName
  while true:
    var found = lookup.first.getOrDefault((curNs, curName), -1)
    while found >= 0 and int32(found) in chain:
      found = lookup.next[found]
    if found < 0: break
    chain.add int32(found)
    curNs = entries[found].baseNamespace
    curName = entries[found].baseName
  var merged = entries[chain[^1]].json
  chain.setLen(chain.len - 1)
  while chain.len != 0:
    let src = unsafeAddr entries[chain[^1]].json
    chain.setLen(chain.len - 1)
    for (member, value) in jsonMembers(src[]):
      if not isNull(value):
        assign(jsonMut(merged, member)[], value)
  merged.comments = entry.json.comments
  entry.json = move(merged)

proc loadDefsList(self: var UIDefRepository, location: ResourceLocation, packStack: ResourcePackStack, reports: var seq[PackReport]) {.impl: "uidefrepository_loadDefsList".} =
  self.namespaces.clear()
  resetReports(packStack, reports)
  var entries: seq[UIDefRepositoryDefEntry]
  UIDefRepository.collectAllDefEntries(location, packStack, entries, reports)
  let lookup = indexDefinitions(entries)
  for i in 0 ..< entries.len:
    if entries[i].baseName.len != 0:
      resolveEntry(entries[i], entries, lookup)
  for i in 0 ..< entries.len:
    let ns = self.addNamespace(entries[i].namespace)
    if entries[i].name notin ns.defs:
      ns.defs[entries[i].name] = entries[i].json

proc collectAllDefEntries(T: typedesc[UIDefRepository], location: ResourceLocation, packStack: ResourcePackStack, entries: var seq[UIDefRepositoryDefEntry], reports: var seq[PackReport]) {.impl: "uidefrepository_collectAllDefEntries".} =
  let versions = packStack.loadAllVersionsOf(location)
  var root: JsonValue
  let nullValue = default(JsonValue)
  var files: seq[string]
  for v in versions:
    if not jsonParse(v, root, true):
      discard location.getFullPath()
    else:
      let defs = jsonGet(root, "ui_defs")
      for item in defs[].items:
        files.add asString(item, "")
  files.sort()
  var uniq: seq[string]
  for f in files:
    if uniq.len == 0 or uniq[^1] != f:
      uniq.add f
  var index = 0'i32
  for f in uniq:
    var json: JsonValue
    let strategy = newUIResourcePackMergeStrategy(f, json, reports)
    let loaded = packStack.loadAllVersionsOf(ResourceLocation(path: f), strategy)
    if loaded and not isNull(json):
      var nsValue = nullValue
      if isMember(json, "namespace"):
        nsValue = jsonGet(json, "namespace")[]
      var ns: string
      if isNull(nsValue):
        ns = "_root"
      else:
        ns = asString(nsValue, "")
      for (member, value) in jsonMembers(json):
        if not isNull(value):
          var name, baseNs, baseName: string
          UIResolvedDef.parseName(member, name, baseNs, baseName, nil)
          if baseNs.len == 0:
            baseNs = ns
          entries.add UIDefRepositoryDefEntry(index: index, namespace: ns, name: name,
            baseNamespace: baseNs, baseName: baseName, json: value)
          inc index

proc resolveReferences(self: var UIDefRepository, entry: var UIDefRepositoryDefEntry, entries: var seq[UIDefRepositoryDefEntry]) {.impl: "uidefrepository_resolveReferences".} =
  let lookup = indexDefinitions(entries)
  resolveEntry(entry, entries, lookup)

proc addNamespace(self: var UIDefRepository, name: string): ptr UIDefNamespace {.impl: "uidefrepository_addNamespace".} =
  if name notin self.namespaces:
    self.namespaces[name] = initUIDefNamespace(name)
  result = self.namespaces.getPtr(name)

proc findDef(self: UIDefRepository, namespace: string, name: string): ptr JsonValue {.impl: "uidefrepository_findDef".} =
  result = jsonNullPtr()
  let ns = self.namespaces.getPtr(namespace)
  if ns != nil:
    let found = ns.defs.getPtr(name)
    if found != nil:
      result = found

proc validateDefEntries(self: var UIDefRepository, location: ResourceLocation, packStack: ResourcePackStack, reports: var seq[PackReport]) {.impl: "uidefrepository_validateDefEntries".} =
  resetReports(packStack, reports)
  var entries: seq[UIDefRepositoryDefEntry]
  UIDefRepository.collectAllDefEntries(location, packStack, entries, reports)

proc destruct(self: var UIDefRepositoryDefEntry) {.impl: "uidefrepository_destruct".} = discard

proc traverseTree(self: var UIDefRepository, namespace: string, name: string, def: var JsonValue, visitor: proc (a0: string, a1: string, a2: string, a3: var JsonValue): ptr JsonValue {.closure, raises: [].}) {.impl: "uidefrepository_traverseTree".} =
  if isObject(def):
    for member in getMemberNames(def):
      let child = visitor(namespace, name, member, def)
      self.traverseTree(namespace, member, child[], visitor)
  elif isArray(def):
    for item in def.mitems:
      self.traverseTree(namespace, "", item, visitor)

proc construct(self: var UIDefRepositoryDefEntry, other: UIDefRepositoryDefEntry) {.impl: "uidefrepository_constructV2".} = self = other

proc construct2(self: var UIDefRepositoryDefEntry, other: UIDefRepositoryDefEntry) {.impl: "uidefrepository_construct2".} = self = other
