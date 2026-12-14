import api

proc parseData(self: CollisionBoxDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "collisionboxdescription_parseData".} =
  parser.parse(doc, json, self.width, "width", 1.0'f32, "Width and Depth of the Collision Box in Blocks")
  parser.parse(doc, json, self.height, "height", 1.0'f32, "Height of the Collision Box in Blocks")
  if self.width < 0.005'f32:
    self.width = 0.005'f32
  if self.height < 0.005'f32:
    self.height = 0.005'f32

proc destruct(self: CollisionBoxDescription) {.impl: "collisionboxdescription_destruct".} = discard
