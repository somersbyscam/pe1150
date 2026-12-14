import gamemath
import api
import game/components/componentstypes

proc construct(self: var ProjectileFactory, level: Level) {.impl: "projectilefactory_construct".} = self.level = level

proc makeArrowEffect(): OnHitSubcomponent =
  let r = ArrowEffectSubcomponent()
  construct(MobEffectSubcomponent(r))
  r

proc makeThrownPotionEffect(): OnHitSubcomponent =
  let r = ThrownPotionEffectSubcomponent()
  construct(SplashPotionEffectSubcomponent(r))
  r

proc initFactory(T: typedesc[ProjectileFactory]) {.impl: "projectilefactory_initFactory".} =
  ProjectileFactory.mSubcomponentMap["impact_damage"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newImpactDamageSubcomponent())
  ProjectileFactory.mSubcomponentMap["stick_in_ground"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newStickInGroundSubcomponent())
  ProjectileFactory.mSubcomponentMap["arrow_effect"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(makeArrowEffect())
  ProjectileFactory.mSubcomponentMap["definition_event"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newEntityDefinitionEventSubcomponent())
  ProjectileFactory.mSubcomponentMap["thrown_potion_effect"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(makeThrownPotionEffect())
  ProjectileFactory.mSubcomponentMap["douse_fire"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newDouseFireSubcomponent())
  ProjectileFactory.mSubcomponentMap["spawn_chance"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newSpawnChanceSubcomponent())
  ProjectileFactory.mSubcomponentMap["remove_on_hit"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newRemoveOnHitSubcomponent())
  ProjectileFactory.mSubcomponentMap["grant_xp"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newGrantXPSubcomponent())
  ProjectileFactory.mSubcomponentMap["teleport_owner"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newTeleportToSubcomponent())
  ProjectileFactory.mSubcomponentMap["mob_effect"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newMobEffectSubcomponent())
  ProjectileFactory.mSubcomponentMap["catch_fire"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newCatchFireSubcomponent())
  ProjectileFactory.mSubcomponentMap["spawn_aoe_cloud"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newSpawnAoECloudSubcomponent())
  ProjectileFactory.mSubcomponentMap["particle_on_hit"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newParticleOnHitSubcomponent())
  ProjectileFactory.mSubcomponentMap["potion_effect"] = proc (): OnHitSubcomponent {.closure, raises: [].} = OnHitSubcomponent(newMobEffectSubcomponent())

proc shootProjectileFromDefinition(self: ProjectileFactory, def: string, shooter: Mob, pos: Vec3): bool {.impl: "projectilefactory_shootProjectileFromDefinition".} =
  if shooter == nil:
    return false
  let created = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(def), shooter,
    shooter.getPos(), shooter.getRotation())
  if created == nil:
    return false
  let projectile = self.level.addEntity(shooter.getRegion(), created)
  projectile.setOwner(shooter.getUniqueID())
  if projectile.getProjectileComponent() == nil:
    return false
  if shooter.getTarget() != nil or not projectile.getProjectileComponent().getShootTarget():
    var originY = shooter.getPos().y
    if int32(projectile.getProjectileComponent().getAnchor()) == 1:
      originY = originY + shooter.getEyeHeight()
    elif int32(projectile.getProjectileComponent().getAnchor()) == 2:
      originY = originY + shooter.height * 0.5'f32
    var dx, targetY, dz: float32
    if projectile.getProjectileComponent().getShootTarget():
      let target = shooter.getTarget()
      dx = target.getPos().x - shooter.getPos().x
      let minY = target.aabb.min.y
      let maxY = target.aabb.max.y
      let tz = target.getPos().z
      let sz = shooter.getPos().z
      targetY = (maxY - minY) * 0.5'f32 + minY
      dz = tz - sz
    else:
      dx = pos.x
      targetY = pos.y + shooter.getPos().y
      dz = pos.z
    let horizontal = sqrt(dz * dz + dx * dx)
    if not (horizontal >= 1.0000000116860974e-07'f32):
      return false
    let dy = targetY - originY
    var radDeg = Math.RADDEG
    var yaw = float32(arctan2(float64(dz), float64(dx))) * radDeg
    let pitch = float32(arctan2(float64(dy), float64(horizontal))) * radDeg
    let sx = shooter.getPos().x
    let zBase = dz / horizontal + shooter.getPos().z
    let offset = projectile.getProjectileComponent().getOffset()
    yaw = yaw + -90'f32
    let spawnPos = Vec3(x: (sx + dx / horizontal) + offset.x, y: originY + offset.y, z: zBase + offset.z)
    projectile.moveTo(spawnPos, Vec2(x: yaw, y: -pitch))
    let gravity = projectile.getProjectileComponent().getGravity()
    let len = sqrt(dz * dz + dy * dy + dx * dx)
    var dir: Vec3
    if len >= 0.0001'f32:
      let inv = 1'f32 / len
      dir = Vec3(x: dx * inv, y: dy * inv, z: dz * inv)
    else:
      dir = Vec3.ZERO
    if gravity < 0'f32 or gravity > 0'f32:
      let power = projectile.getProjectileComponent().getThrowPower()
      let p2 = power * power
      let p4 = p2 * p2
      let gh = gravity * horizontal
      let ghh = horizontal * gh
      let disc = (dy * -2'f32 * p2 - ghh) * gravity + p4
      if disc >= 0'f32:
        let root = sqrt(disc)
        let radDeg64 = float64(radDeg)
        let gh64 = float64(gh)
        let high = float32(arctan2(float64(root + p2), gh64) * radDeg64)
        let low = float32(radDeg64 * arctan2(float64(p2 - root), gh64))
        let angle = if low < high: low else: high
        dir = Vec3.directionFromRotation(Vec2(x: -angle, y: yaw))
      else:
        dir = Vec3.directionFromRotation(Vec2(x: -45'f32, y: yaw))
    let component = projectile.getProjectileComponent()
    let power = projectile.getProjectileComponent().getThrowPower()
    let base = projectile.getProjectileComponent().getUncertaintyBase()
    let difficulty = int32(self.level.getDifficulty())
    let multiplier = projectile.getProjectileComponent().getUncertaintyMultiplier()
    let target = shooter.getTarget()
    component.shoot(dir, power, base - multiplier * float32(difficulty), Vec3.ZERO, target)
  if projectile.getProjectileComponent() != nil:
    let level = self.level
    let region = shooter.getRegion()
    let sound = projectile.getProjectileComponent().getShootSound()
    let soundPos = shooter.getAttachPos(EntityLocation(2))
    level.broadcastSoundEvent(region, sound, soundPos, -1, EntityType(1), false, false)
  projectile.setOwner(shooter.getUniqueID())
  if shooter.getShooterComponent() != nil:
    if shooter.getShooterComponent().getAuxValue() != -1:
      projectile.setAuxValue(shooter.getShooterComponent().getAuxValue())
  true

proc createSubcomponent(T: typedesc[ProjectileFactory], json: var JsonValue, name: string): OnHitSubcomponent {.impl: "projectilefactory_createSubcomponent".} =
  result = nil
  if name in ProjectileFactory.mSubcomponentMap:
    let maker = ProjectileFactory.mSubcomponentMap.getOrDefault(name)
    if maker == nil:
      raiseAssert("bad_function_call")
    result = maker()
    result.readfromJSON(json)
