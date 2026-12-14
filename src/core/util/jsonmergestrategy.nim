import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: JsonMergeStrategy, name: string, root: var JsonValue, preMerge: proc (a0: var JsonValue, a1: JsonValue): bool {.closure, raises: [].}) {.impl: "jsonmergestrategy_construct".} =
  self.name = name
  self.root = addr root
  self.preMerge = preMerge

proc mergeFiles(self: JsonMergeStrategy, files: seq[LoadedResourceData]) {.impl: "jsonmergestrategy_mergeFiles".} =
  if files.len == 0:
    return
  var reader = initJsonReader()
  if reader.parse(files[0].content, self.root[], true):
    for i in 1 ..< files.len:
      var value = jsonNull()
      if reader.parse(files[i].content, value, true):
        self.recursiveMerge(self.root[], value)

proc recursiveMerge(self: JsonMergeStrategy, dest: var JsonValue, src: JsonValue) {.impl: "jsonmergestrategy_recursiveMerge".} =
  if self.preMerge != nil and self.preMerge(dest, src):
    return
  for name, value in jsonMembers(src):
    if not value.isObject or not mget(dest, name).isObject:
      assign(mget(dest, name), value)
    else:
      self.recursiveMerge(mget(dest, name), value)

proc destruct(self: JsonMergeStrategy) {.impl: "jsonmergestrategy_destruct".} =
  discard
