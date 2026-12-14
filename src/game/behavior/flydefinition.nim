import api
import game/components/componentstypes

proc load(self: FlyDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "flydefinition_load".} =
  var value = json["should_be_flying_bool"]
  if not jsonParseBool(value, self.shouldBeFlying):
    self.shouldBeFlyingId = json["should_be_flying_id"].asString("should_be_flying")
  value = json["should_throw_event_if_no_state_change_necessary_bool"]
  if not jsonParseBool(value, self.shouldBeFlying):
    self.shouldThrowEventIfNoStateChangeNecessaryId = json["should_throw_event_if_no_state_change_necessary_id"].asString("should_throw_event_if_no_state_change_necessary")

proc destruct(self: FlyDefinition) {.impl: "flydefinition_destruct".} =
  BehaviorDefinition_destruct(self)
