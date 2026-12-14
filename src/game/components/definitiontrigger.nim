import api

proc construct(self: var DefinitionTrigger, other: DefinitionTrigger) {.impl: "definitiontrigger_construct".} = self = other

proc canTrigger(self: DefinitionTrigger, entity: Entity, params: VariantParameterList): bool {.impl: "definitiontrigger_canTrigger".} = self.filter.evaluate(entity, params)
