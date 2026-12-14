import api

proc construct(self: var EntityInteraction, noCapture: bool) {.impl: "entityinteraction_construct".} =
  self.interactText = ""
  self.interaction = nil
  self.noCapture = noCapture

proc interact(self: var EntityInteraction) {.impl: "entityinteraction_interact".} =
  if self.interaction != nil:
    self.interaction()

proc setInteractText(self: var EntityInteraction, text: string) {.impl: "entityinteraction_setInteractText".} = self.interactText = text

proc getInteractText(self: EntityInteraction): string {.impl: "entityinteraction_getInteractText".} = self.interactText

proc capture(self: var EntityInteraction, fn: proc () {.closure, raises: [].}) {.impl: "entityinteraction_capture".} = self.interaction = fn

proc shouldCapture(self: EntityInteraction): bool {.impl: "entityinteraction_shouldCapture".} = not self.noCapture
