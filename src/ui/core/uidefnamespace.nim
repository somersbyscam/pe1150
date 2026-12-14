import api
import game/components/componentstypes
import ui/core/uicoretypes

proc destruct(self: var UIDefNamespace) {.impl: "uidefnamespace_destruct".} = discard

proc construct(self: var UIDefNamespace, name: string) {.impl: "uidefnamespace_construct".} = self.name = name

proc addDefToNamespace(self: var UIDefNamespace, name: string, def: var JsonValue) {.impl: "uidefnamespace_addDefToNamespace".} =
  if name notin self.defs:
    self.defs[name] = def

proc findDefInNamespace(self: UIDefNamespace, name: string): ptr JsonValue {.impl: "uidefnamespace_findDefInNamespace".} =
  result = jsonNullPtr()
  let found = self.defs.getPtr(name)
  if found != nil:
    result = found
