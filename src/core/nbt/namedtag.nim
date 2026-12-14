import api

proc setName(self: NamedTag, name: string) {.impl: "namedtag_setName".} =
  self.name = name

proc getName(self: NamedTag): string {.impl: "namedtag_getName".} =
  self.name

proc destruct(self: NamedTag) {.impl: "namedtag_destruct".} =
  discard
