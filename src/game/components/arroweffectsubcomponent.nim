import api
import game/components/componentstypes

proc doOnHitEffect(self: ArrowEffectSubcomponent, projectile: ProjectileComponent) {.impl: "arroweffectsubcomponent_doOnHitEffect".} =
  if projectile.entity.getEntityTypeId() == 0x400050:
    let potion = Potion.getPotion(Arrow(projectile.entity).getAuxValue() - 1)
    if potion == nil:
      return
    let effect = MobEffect.getById(potion[].getMobEffectId())
    if effect != nil:
      let inst = potion[].getMobEffect()[]
      let hit = projectile.hitResult
      if hit.kind == hrtEntity:
        if EntityClassTree.isMob(EntityType(hit.entity.getEntityTypeId())) and
            not Mob(hit.entity).canBeAffectedByArrow(inst):
          return
      self.effect = effect.getResourceName()
      self.durationEasy = inst.getDuration() div 8
      self.durationNormal = inst.getDuration() div 8
      self.durationHard = inst.getDuration() div 8
      self.amplifier = inst.getAmplifier()
  MobEffectSubcomponent_doOnHitEffect(self, projectile)

proc destruct(self: ArrowEffectSubcomponent) {.impl: "arroweffectsubcomponent_destruct".} = discard
