import api
import game/components/componentstypes

proc load(self: BreakBlockDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "breakblockdefinition_load".} =
  let pos = json["block_pos"]
  if not jsonParseBlockPos(pos, self.blockPos):
    self.blockPosId = json["block_pos_id"].asString("target_block_pos")

proc destruct(self: BreakBlockDefinition) {.impl: "breakblockdefinition_destruct".} =
  BehaviorDefinition_destruct(self)
