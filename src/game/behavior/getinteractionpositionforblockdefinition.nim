import api
import game/components/componentstypes

proc load(self: GetInteractionPositionForBlockDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "getinteractionpositionforblockdefinition_load".} =
  var value = json["target_block_pos"]
  if not jsonParseBlockPos(value, self.targetBlockPos):
    self.targetBlockPosId = json["target_block_pos_id"].asString("target_block_pos")
  value = json["anchor_block_pos"]
  if not jsonParseBlockPos(value, self.anchorBlockPos):
    self.anchorBlockPosId = json["anchor_block_pos_id"].asString("anchor_block_pos")
  value = json["facing_string"]
  if not jsonParseString(value, self.facingString):
    self.facingStringId = json["facing_string_id"].asString("facing_string")
  value = json["max_search_distance"]
  if not jsonParseInt(value, self.maxSearchDistance):
    self.maxSearchDistanceId = json["max_search_distance_id"].asString("max_search_distance")

proc destruct(self: GetInteractionPositionForBlockDefinition) {.impl: "getinteractionpositionforblockdefinition_destruct".} =
  BehaviorDefinition_destruct(self)
