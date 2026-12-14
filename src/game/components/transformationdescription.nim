import api
import game/components/componentstypes

proc destruct(self: TransformationDescription) {.impl: "transformationdescription_destruct".} = discard

proc parseData(self: TransformationDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "transformationdescription_parseData".} =
  parser.parse(doc, json, self.beginTransformSound, "begin_transform_sound", "", "Sound to play when the transformation starts")
  parser.parse(doc, json, self.transformationSound, "transformation_sound", "", "Sound to play when the entity is done transforming")
  parser.parse(doc, json, self.into, "into", "", "Entity Definition that this entity will transform into")
  self.into = GlobalScope.entityTypeResolveAlias(self.into, EntityTypeNamespaceRules(1))
  var add = JsonValue(kind: jvNull)
  parser.parse(doc, json, add, "add", "List of components to add to the entity after the transformation")
  parser.parse(doc, add, self.componentGroups, "component_groups", "Names of component groups to add")
  var delay = JsonValue(kind: jvNull)
  parser.parse(doc, json, delay, "delay", "Defines the properties of the delay for the transformation")
  if not delay.isNumeric:
    if not delay.isObject:
      JsonUtil.warningMessage("Expected Number or Object.")
    else:
      var value = 0'f32
      parser.parse(doc, delay, value, "value", 0'f32, "Time in seconds before the entity transforms")
      self.delayTicks = ftoi(value * 20'f32)
      parser.parse(doc, delay, self.blockAssistChance, "block_assist_chance", 0'f32, "Chance that the entity will look for nearby blocks that can speed up the transformation. Value must be between 0.0 and 1.0")
      parser.parse(doc, delay, self.blockRadius, "block_radius", 0, "Distance in Blocks that the entity will search for blocks that can help the transformation")
      parser.parse(doc, delay, self.blockMax, "block_max", 0, "Maximum number of blocks the entity will look for to aid in the transformation. If not defined or set to 0, it will be set to the block radius")
      if self.blockMax < 1:
        self.blockMax = self.blockRadius
      parser.parse(doc, delay, self.blockChance, "block_chance", 0'f32, "Chance that, once a block is found, will help speed up the transformation")
      parser.parse(doc, delay, self.blockTypes, "block_types", "List of blocks that can help the transformation of this entity")
  else:
    self.delayTicks = ftoi(delay.asFloat(0.0'f32) * 20'f32)
