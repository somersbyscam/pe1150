import api

proc parseData(self: DyeableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "dyeabledescription_parseData".} =
  parser.parse(doc, json, self.interactText, "interact_text", "", "The text that will display when interacting with this entity with a dye")

proc destruct(self: DyeableDescription) {.impl: "dyeabledescription_destruct".} = discard
