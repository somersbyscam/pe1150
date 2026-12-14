import api
import game/components/componentstypes

proc load(self: FindBlockDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "findblockdefinition_load".} =
  let name = json["block_name"]
  if not jsonParseString(name, self.blockName):
    self.blockNameId = json["block_name_id"].asString("target_block_name")

proc destruct(self: FindBlockDefinition) {.impl: "findblockdefinition_destruct".} =
  BehaviorDefinition_destruct(self)
