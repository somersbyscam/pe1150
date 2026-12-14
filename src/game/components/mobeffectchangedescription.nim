import api
import game/components/componentstypes

proc parseData(self: MobEffectChangeDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "mobeffectchangedescription_parseData".} =
  var list = JsonValue(kind: jvNull)
  parser.parse(doc, json, list, "add_effects", "List of effects to add to this entity after adding this component")
  if not list.isNull and list.isArray:
    for v in list:
      var e: MobEffectInstance
      construct(e)
      parser.parse(doc, v, e, "effect", "Effect to add to this entity. Includes 'duration' in seconds, 'amplifier' level, 'ambient' if it is to be considered an ambient effect, and 'visible' if the effect should be visible")
      self.addEffects.add e
  parser.parse(doc, json, self.removeEffects, "remove_effects", "List of names of effects to be removed from this entity after adding this component")

proc destruct(self: MobEffectChangeDescription) {.impl: "mobeffectchangedescription_destruct".} = discard
