import gamemath
import api
import game/components/componentstypes
import game/mobs/gamemobsutil

proc construct(self: ImpactDamageSubcomponent) {.impl: "impactdamagesubcomponent_construct".} =
  self.catchFire = false
  self.damage = FloatRange()
  self.knockback = false
  self.filter = EntityType(1)
  self.semiRandomDiffDamage = false
  self.destroyOnHit = false

proc destruct(self: ImpactDamageSubcomponent) {.impl: "impactdamagesubcomponent_destruct".} = discard

proc readfromJSON(self: ImpactDamageSubcomponent, json: var JsonValue) {.impl: "impactdamagesubcomponent_readfromJSON".} =
  self.catchFire = json["catchFire"].asBool(self.catchFire)
  discard self.damage.parseJson(json["damage"])
  self.knockback = json["knockback"].asBool(self.knockback)
  self.filter = EntityType(GlobalScope.entityTypeFromString(json["filter"].asString(GlobalScope.entityTypeToString(self.filter, EntityTypeNamespaceRules(0)))))
  self.semiRandomDiffDamage = json["semirandomdiffdamage"].asBool(self.semiRandomDiffDamage)
  self.destroyOnHit = json["destroyonhit"].asBool(self.destroyOnHit)

proc doOnHitEffect(self: ImpactDamageSubcomponent, projectile: ProjectileComponent) {.impl: "impactdamagesubcomponent_doOnHitEffect".} =
  let entity = projectile.entity
  let hit = entity.getProjectileComponent().hitResult
  if hit.entity == nil:
    return
  let vx = entity.velocity.x
  let vy = entity.velocity.y
  let vz = entity.velocity.z
  let base = self.damage.getValue(entity.getLevel().getRandom())
  var dmg = base
  if self.semiRandomDiffDamage:
    let speed = sqrt((vz * vz + vx * vx) + vy * vy)
    let doubled = speed + speed
    let gauss = nextGaussian(entity.random)
    let difficulty = float32(int32(entity.getLevel().getDifficulty()))
    dmg = (difficulty * 0.11'f32 + gauss * 0.25'f32) + (doubled + base)
  if entity.getStatusFlag(EntityFlags(0xd)):
    let r = addr entity.getLevel().getRandom()
    let spread = 0.5'f32 * dmg + 2'f32
    let u = float32(float64(r[].genrand_int32()) * 2.3283064365386963e-10)
    dmg = dmg + u * spread
  if projectile.unk64 > 0:
    dmg = dmg * (float32(projectile.unk64) * 0.25'f32 + 1.25'f32)
  if hit.kind != hrtEntity or (int32(self.filter) != 1 and not EntityClassTree.isInstanceOf(hit.entity, self.filter)):
    dmg = 0'f32
  let amount = truncInt32(dmg)
  let owner = entity.getLevel().fetchEntity(entity.getSourceUniqueID(), false)
  var hurt = false
  if owner == nil or (not projectile.unk188 and owner == hit.entity):
    let source = newEntityDamageByEntitySource(entity, EntityDamageCause(3))
    hurt = hit.entity.hurt(source, amount, self.knockback, self.catchFire)
  else:
    let source = newEntityDamageByChildEntitySource(entity, owner, EntityDamageCause(3))
    if entity.isOnFire() and hit.entity.getEntityTypeId() != 0xb26:
      hit.entity.setOnFire(5)
    hurt = hit.entity.hurt(source, amount, self.knockback, self.catchFire)
    if hurt and EntityClassTree.isMob(EntityType(owner.getEntityTypeId())):
      Mob(owner).setLastHurtMob(hit.entity)
  let force = projectile.knockbackForce
  if not (0'f32 >= force):
    let fx = entity.velocity.x
    let fz = entity.velocity.z
    let len = sqrt(fz * fz + fx * fx)
    if len > 0'f32:
      let k = force * 0.6'f32
      let inv = 1'f32 / len
      hit.entity.push(Vec3(x: (fx * k) * inv, y: 0.1'f32, z: (k * fz) * inv))
  if hurt or projectile.potionEffect != -1:
    projectile.shouldBounce = false
    hit.entity.setChainedDamageEffects(true)
    if self.destroyOnHit:
      entity.remove()
    if hurt:
      return
  if projectile.shouldBounce:
    entity.velocity.x = entity.velocity.x * -0.1'f32
    entity.velocity.y = entity.velocity.y * -0.1'f32
    entity.velocity.z = -0.1'f32 * entity.velocity.z
    entity.rot.y = entity.rot.y + 180'f32
    entity.rotPrev.y = 180'f32 + entity.rotPrev.y
    projectile.flightTime = 0
