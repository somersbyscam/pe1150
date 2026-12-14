import api
import game/components/componentstypes

proc parseData(self: BreedableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "breedabledescription_parseData".} =
  parser.parse(doc, json, self.requireTame, "requireTame", true, "If true, the entities need to be tamed first before they can breed.")
  parser.parse(doc, json, self.extraBabyChance, "extraBabyChance", 0'f32, "Chance that up to 16 babies will spawn between 0.0 and 1.0, where 1.0 is 100%")

  if self.extraBabyChance < 0'f32:
    self.extraBabyChance = 0'f32
  if not (1'f32 >= self.extraBabyChance):
    self.extraBabyChance = 1'f32
  parser.parse(doc, json, self.breedCooldown, "breedCooldown", 60'f32, "Time in seconds before the Entity can breed again")
  if self.breedCooldown < 0'f32:
    self.breedCooldown = 0'f32
  parser.parse(doc, json, self.inheritTamed, "inheritTamed", true, "If true, the babies will be automatically tamed if its parents are")
  parser.parse(doc, json, self.allowSitting, "allowSitting", false, "If true, entities can breed while sitting")
  var mutation = JsonValue(kind: jvNull)
  parser.parse(doc, json, mutation, "mutation_factor", "Determines how likely the babies are to NOT inherit one of their parent's variances. Values are between 0.0 and 1.0, with a higher number meaning more likely to mutate")
  if not mutation.isObject:
    if mutation.isNumeric:
      self.mutationColor = mutation.asFloat(self.mutationColor)
      self.mutationVariant = mutation.asFloat(self.mutationVariant)
      self.mutationExtraVariant = mutation.asFloat(self.mutationExtraVariant)
  else:
    parser.parse(doc, mutation, self.mutationVariant, "variant", 0'f32, "The percentage chance of a mutation on the entity's variant type")
    parser.parse(doc, mutation, self.mutationExtraVariant, "extra_variant", 0'f32, "The percentage chance of a mutation on the entity's extra variant type")
    parser.parse(doc, mutation, self.mutationColor, "color", 0'f32, "The percentage chance of a mutation on the entity's color")
  parser.parse(doc, json, self.breedItems, "breedItems", "The list of items that can be used to get the entity into the 'love' state")
  var breeds = JsonValue(kind: jvNull)
  parser.parse(doc, json, breeds, "breedsWith", "The list of entity definitions that this entity can breed with")
  if not breeds.isObject:
    if breeds.isArray:
      for v in breeds:
        var entry = v
        self.parseBreedTypes(entry, parser, doc)
  else:
    self.parseBreedTypes(breeds, parser, doc)

proc parseBreedTypes(self: BreedableDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "breedabledescription_parseBreedTypes".} =
  var t: BreedableType
  construct(t)
  parser.parse(doc, json, t.mateType, "mateType", "", "The entity definition of this entity's mate")
  parser.parse(doc, json, t.babyType, "babyType", "", "The entity definition of this entity's babies")
  parser.parse(doc, json, t.breedEvent, "breed_event", "Event to run when this entity breeds")
  if t.mateType.len != 0:
    self.breedsWith.add t

proc destruct(self: BreedableDescription) {.impl: "breedabledescription_destruct".} = discard
