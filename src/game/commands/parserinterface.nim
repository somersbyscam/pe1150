import api

proc destruct(self: ParserInterface) {.impl: "parserinterface_destruct".} =
  if ParserInterface.parser == self:
    ParserInterface.parser = nil

proc printWikiFormat(self: ParserInterface) {.impl: "parserinterface_printWikiFormat".} =
  discard

proc printWikiFormatComponent(self: ParserInterface, stream: pointer, component: DocumentationComponent) {.impl: "parserinterface_printWikiFormatComponent".} =
  discard

proc setCurrentId(self: ParserInterface, id: string) {.impl: "parserinterface_setCurrentId".} =
  discard

proc addExample(self: ParserInterface, component: ptr DocumentationComponent) {.impl: "parserinterface_addExample".} =
  discard

proc addComponent(self: ParserInterface, name: cstring, description: cstring): ptr DocumentationComponent {.impl: "parserinterface_addComponent".} =
  nil

proc addProperty(self: ParserInterface, name: cstring, description: cstring): ptr DocumentationComponent {.impl: "parserinterface_addProperty".} =
  nil

proc addAttribute(self: ParserInterface, name: cstring, description: cstring): ptr DocumentationComponent {.impl: "parserinterface_addAttribute".} =
  nil

proc addTrigger(self: ParserInterface, name: cstring, description: cstring): ptr DocumentationComponent {.impl: "parserinterface_addTrigger".} =
  nil

proc addFilter(self: ParserInterface, name: cstring, description: cstring): ptr DocumentationComponent {.impl: "parserinterface_addFilter".} =
  nil

proc getFilters(self: ParserInterface): pointer {.impl: "parserinterface_getFilters".} =
  nil
