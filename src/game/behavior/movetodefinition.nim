import api
import game/components/componentstypes

proc load(self: MoveToDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "movetodefinition_load".} =
  let pos = json["block_pos"]
  if not jsonParseVec3(pos, self.blockPos):
    self.blockPosId = json["block_pos_id"].asString("target_block_pos")

proc destruct(self: MoveToDefinition) {.impl: "movetodefinition_destruct".} =
  BehaviorDefinition_destruct(self)
