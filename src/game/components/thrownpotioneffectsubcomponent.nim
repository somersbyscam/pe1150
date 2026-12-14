import api
import game/components/componentstypes

proc doOnHitEffect(self: ThrownPotionEffectSubcomponent, projectile: ProjectileComponent) {.impl: "thrownpotioneffectsubcomponent_doOnHitEffect".} =
  if projectile.entity.getEntityTypeId() == 0x400056:
    self.effect = int32(cast[int16](ThrownPotion(projectile.entity).getPotionId()))
  SplashPotionEffectSubcomponent_doOnHitEffect(self, projectile)

proc destruct(self: ThrownPotionEffectSubcomponent) {.impl: "thrownpotioneffectsubcomponent_destruct".} = discard
