import api
import game/components/componentstypes

proc load(self: MoveDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "movedefinition_load".} =
  var value = json["desired_direction"]
  if not jsonParseString(value, self.direction):
    self.directionId = json["direction_id"].asString("direction")
  value = json["desired_second_direction"]
  if not jsonParseString(value, self.secondDirection):
    self.secondDirectionId = json["second_direction_id"].asString("second_direction")
  value = json["max_number_of_ticks"]
  if not jsonParseString(value, self.direction):
    self.numberOfTicksId = json["number_of_ticks_id"].asString("number_of_ticks")

proc destruct(self: MoveDefinition) {.impl: "movedefinition_destruct".} =
  BehaviorDefinition_destruct(self)
