import api

proc destruct(self: var ParsedAtlasNodeElement) {.impl: "parsedatlasnodeelement_destruct".} = discard

proc construct(self: var ParsedAtlasNodeElement, other: ParsedAtlasNodeElement) {.impl: "parsedatlasnodeelement_construct".} =
  self = other
