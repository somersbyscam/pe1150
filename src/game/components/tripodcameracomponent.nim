import api
import game/components/componentstypes

proc construct(self: var TripodCameraComponent, entity: Entity) {.impl: "tripodcameracomponent_construct".} = self.entity = entity

proc readAdditionalSaveData(self: var TripodCameraComponent, tag: CompoundTag) {.impl: "tripodcameracomponent_readAdditionalSaveData".} = discard

proc addAdditionalSaveData(self: var TripodCameraComponent, tag: CompoundTag) {.impl: "tripodcameracomponent_addAdditionalSaveData".} = discard

proc getInteraction(self: var TripodCameraComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "tripodcameracomponent_getInteraction".} =
  if interaction.shouldCapture():
    let camera = TripodCamera(self.entity)
    let who = player
    interaction.capture(proc () {.closure, raises: [].} =
      discard camera.interactWithPlayer(who))
  interaction.setInteractText("action.interact.takepicture")
  true
