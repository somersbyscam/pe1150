import api
import gamemath
import game/components/componentstypes

proc construct(self: var LookAtComponent, mob: Mob) {.impl: "lookatcomponent_construct".} =
  self.mob = mob
  self.setTarget = false
  self.searchRadius = 32.0
  self.allowInvulnerable = false

proc initFromDefinition(self: var LookAtComponent) {.impl: "lookatcomponent_initFromDefinition".} =
  let desc = self.mob.description.lookAt
  self.setTarget = desc.setTarget
  self.searchRadius = desc.searchRadius
  self.allowInvulnerable = desc.allowInvulnerable
  self.cooldown = 0

proc tick(self: var LookAtComponent) {.impl: "lookatcomponent_tick".} =
  if self.cooldown > 0:
    self.cooldown = self.cooldown - 1
    return
  if self.setTarget and self.mob.getTarget() != nil:
    return
  if self.mob.description.lookAt == nil:
    return
  let radius = self.searchRadius
  let box = self.mob.aabb.grow(Vec3(x: radius, y: radius, z: radius))
  let list = self.mob.getRegion().getEntities(self.mob, box)[]
  let desc = self.mob.description.lookAt
  for other in list:
    if self.isLookingAtMe(other):
      var params: VariantParameterList
      params.setMobParameter("self", self.mob)
      params.setParameter("other", other)
      if self.mob.getTarget() != nil:
        params.setParameter("target", self.mob.getTarget())
      if desc.filter.evaluate(other, params):
        if self.setTarget and self.mob.canAttack(other, false):
          self.mob.setTarget(other)
        let seconds = self.mob.description.lookAt.lookCooldown.getValue(self.mob.random)
        self.cooldown = truncInt32(seconds * 20'f32)
        let mob = self.mob
        let descriptor = mob.description
        var empty: VariantParameterList
        discard descriptor[].executeTrigger(mob, descriptor.lookAt.lookEvent, empty)

proc isLookingAtMe(self: var LookAtComponent, other: Entity): bool {.impl: "lookatcomponent_isLookingAtMe".} =
  let view = other.getViewVector(1'f32)
  let viewLen = sqrt(view.z * view.z + view.x * view.x + view.y * view.y)
  var look: Vec3
  if viewLen >= 0.0001'f32:
    let inv = 1'f32 / viewLen
    look = Vec3(x: view.x * inv, y: view.y * inv, z: view.z * inv)
  else:
    look = Vec3.ZERO
  let dx = self.mob.pos.x - other.pos.x
  let baseY = self.mob.aabb.min.y
  let myHead = self.mob.getHeadHeight()
  let otherY = other.pos.y
  let otherHead = other.getHeadHeight()
  let dy = ((baseY + myHead) - otherY) - otherHead
  let mob = self.mob
  let dz = mob.pos.z - other.pos.z
  let dist = sqrt(dz * dz + dx * dx + dy * dy)
  var dir: Vec3
  if dist >= 0.0001'f32:
    let inv = 1'f32 / dist
    dir = Vec3(x: dx * inv, y: dy * inv, z: dz * inv)
  else:
    dir = Vec3.ZERO
  let dot = dir.z * look.z + dir.x * look.x + dir.y * look.y
  if float64(dot) > -0.025 / float64(dist) + 1.0:
    mob.canSee(other)
  else:
    false
