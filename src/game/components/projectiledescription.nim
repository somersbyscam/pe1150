import api
import game/components/componentstypes

proc construct(self: ProjectileDescription) {.impl: "projectiledescription_construct".} =
  self.offset = Vec3(x: 0'f32, y: 0.5'f32, z: 0'f32)
  self.power = 1.3
  self.knockback = true
  self.unk15 = false
  self.gravity = 0.05
  self.particle = ptIconCrack
  self.onFireTime = 5.0
  self.potionEffect = -1
  self.splashRange = 4.0
  self.filter = EntityType(0x100)
  self.inertia = 0.99
  self.liquidInertia = 0.6
  self.unk64.filter.environment.every.unk4 = 1.0
  self.unk64.filter.environment.every.unk8 = 0x1000000
  self.unk64.filter.environment.any.unk4 = 1.0
  self.unk64.filter.environment.any.unk8 = 0x1000000
  self.shootTarget = true

proc destruct(self: ProjectileDescription) {.impl: "projectiledescription_destruct".} = discard

proc parseData(self: ProjectileDescription, json: var JsonValue, parser: ParserInterface, doc: ptr DocumentationComponent) {.impl: "projectiledescription_parseData".} =
  parser.parse(doc, json, self.gravity, "gravity", 0.05'f32, "The gravity applied to this entity when thrown. The higher the value, the faster the entity falls")
  parser.parse(doc, json, self.particle, "particle", "iconcrack", "Particle to use upon collision")
  parser.parse(doc, json, self.reflectOnHurt, "reflectOnHurt", false, "If true, this entity will be reflected back when hit")
  parser.parse(doc, json, self.destroyOnHurt, "destroyOnHurt", false, "If true, this entity will be destroyed when hit")
  var defaultOffset = Vec3(x: 0'f32, y: 0.5'f32, z: 0'f32)
  parser.parse(doc, json, self.offset, "offset", defaultOffset, "The offset from the entity's anchor where the projectile will spawn")
  parser.parse(doc, json, self.power, "power", 1.3'f32, "Determines the velocity of the projectile")
  parser.parse(doc, json, self.angleOffset, "angleoffset", 0.0'f32, "Determines the angle at which the projectile is thrown")
  parser.parse(doc, json, self.uncertaintyBase, "uncertaintyBase", 0.0'f32, "The base accuracy. Accuracy is determined by the formula uncertaintyBase - difficultyLevel * uncertaintyMultiplier")
  parser.parse(doc, json, self.uncertaintyMultiplier, "uncertaintyMultiplier", 0.0'f32, "Determines how much difficulty affects accuracy. Accuracy is determined by the formula uncertaintyBase - difficultyLevel * uncertaintyMultiplier")
  parser.parse(doc, json, self.critParticleOnHurt, "critParticleOnHurt", false, "If true, the projectile will produce additional particles when a critical hit happens")
  var onHit = json["onHit"]
  if onHit.isObject and not onHit.isNull:
    for name in onHit.getMemberNames():
      let sub = ProjectileFactory.createSubcomponent(onHit[name], name)
      if sub != nil:
        self.onHit.add sub
  self.anchor = ProjectileAnchor(json["anchor"].asInt(0))
  parser.parse(doc, json, self.knockback, "knockback", true, "If true, the projectile will knock back the entity it hits")
  parser.parse(doc, json, self.filter, "filter", "", "Entity Definitions defined here can't be hurt by the projectile")
  parser.parse(doc, json, self.semiRandomDiffDamage, "semirandomdiffdamage", false, "If true, damage will be randomized based on damage and speed")
  parser.parse(doc, json, self.onFireTime, "onFireTime", 5.0'f32, "Time in seconds that the entity hit will be on fire for")
  parser.parse(doc, json, self.catchFire, "catchFire", false, "If true, the entity hit will be set on fire")
  parser.parse(doc, json, self.fireAffectedByGriefing, "fireAffectedByGriefing", false, "If true, whether the projectile causes fire is affected by the mob griefing game rule")
  parser.parse(doc, json, self.potionEffect, "potionEffect", -1, "Defines the effect the arrow will apply to the entity it hits")
  parser.parse(doc, json, self.splashRange, "splashRange", 4.0'f32, "Radius in blocks of the 'splash' effect")
  parser.parse(doc, json, self.splashPotion, "splashPotion", false, "If true, the projectile will be treated like a splash potion")
  parser.parse(doc, json, self.isDangerous, "isdangerous", false, "If true, the projectile will be treated as dangerous to the players")
  parser.parse(doc, json, self.shootTarget, "shoottarget", true, "If true, the projectile will be shot towards the target of the entity firing it")
  parser.parse(doc, json, self.shootSound, "shootSound", "", "The sound that plays when the projectile is shot")
  parser.parse(doc, json, self.hitSound, "hitSound", "", "The sound that plays when the projectile hits something")
  parser.parse(doc, json, self.inertia, "inertia", 0.99'f32, "The fraction of the projectile's speed maintained every frame while traveling in air")
  parser.parse(doc, json, self.liquidInertia, "liquid_inertia", 0.6'f32, "The fraction of the projectile's speed maintained every frame while traveling in water")
  parser.parse(doc, json, self.homing, "homing", false, "If true, the projectile homes in to the nearest entity")
  parser.parse(doc, json, self.shouldBounce, "shouldbounce", false, "If true, the projectile will bounce upon hit")

proc parseProjectileAnchor(self: ProjectileDescription, json: var JsonValue, anchor: var ProjectileAnchor, name: cstring, default: ProjectileAnchor, docText: cstring) {.impl: "projectiledescription_parseProjectileAnchor".} =
  self.anchor = ProjectileAnchor(json["anchor"].asInt(int32(default)))
