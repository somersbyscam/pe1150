import api
import game/components/componentstypes

proc destruct(self: RemoveOnHitSubcomponent) {.impl: "RemoveOnHitSubcomponent_destruct".} = discard

proc construct(self: RemoveOnHitSubcomponent) {.impl: "removeonhitsubcomponent_construct".} = discard

proc doOnHitEffect(self: RemoveOnHitSubcomponent, projectile: ProjectileComponent) {.impl: "removeonhitsubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  let hit = entity.getProjectileComponent().hitResult
  if (cast[uint32](ord(hit.kind)) and 0xfffffffe'u32) != 2:
    entity.remove()

proc readfromJSON(self: RemoveOnHitSubcomponent, json: var JsonValue) {.impl: "removeonhitsubcomponent_readfromJSON".} = discard
