import api

proc construct(self: OnHitSubcomponent) {.impl: "onhitsubcomponent_construct".} = discard

proc destruct(self: OnHitSubcomponent) {.impl: "onhitsubcomponent_destruct".} = discard

proc readfromJSON(self: OnHitSubcomponent, json: var JsonValue) {.impl: "onhitsubcomponent_readfromJSON".} = discard
