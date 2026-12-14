import api
import game/components/componentstypes

proc load(self: RepeatUntilSuccessDefinition, json: JsonValue, factory: BehaviorFactory) {.impl: "repeatuntilsuccessdefinition_load".} =
  let desired = json["desired_max_number_of_attempts"]
  if not jsonParseInt(desired, self.maxNumberOfAttempts):
    self.maxNumberOfAttemptsId = json["max_number_of_attempts_id"].asString("max_number_of_attempts")
  var tree = BehaviorDefinition(self).getTreeDefinition()
  self.child = DecoratorDefinition.decoratorLoadChildBehavior(json, factory, tree)
  destruct(tree)

proc destruct(self: RepeatUntilSuccessDefinition) {.impl: "repeatuntilsuccessdefinition_destruct".} =
  DecoratorDefinition_destruct(self)
