import api

proc construct(self: BeaconContainerManagerController, model: BeaconContainerManagerModel) {.impl: "beaconcontainermanagercontroller_construct".} =
  construct(ContainerManagerController(self), model)
  self.beaconContainerManagerModel = weak(model)

proc destruct(self: BeaconContainerManagerController) {.impl: "beaconcontainermanagercontroller_destruct".} =
  self.beaconContainerManagerModel.reset()
  ContainerManagerController_destruct(self)

proc getButtonStatus(self: BeaconContainerManagerController, name: string): uint8 {.impl: "beaconcontainermanagercontroller_getButtonStatus".} =
  let model = self.beaconContainerManagerModel.lock()
  let id = int32(BeaconContainerManagerController.buttonNameToButtonId(name))
  result = 2
  if model != nil and id != -1 and id < 9:
    result = 0
    if id == 1:
      return
    if id == 0:
      if model.isPaymentAvailable() and model.haveEffectsChanged():
        result = uint8(model.isAnyEffectValid())
    else:
      if model.isSelected(id - 2, 6 < id):
        return 3
      case id - 2
      of 0, 1: result = uint8(model.isTierAvailable(1))
      of 2, 3: result = uint8(model.isTierAvailable(2))
      of 4: result = uint8(model.isTierAvailable(3))
      of 5: result = uint8(model.isTierAvailable(4))
      else:
        if not model.hasPrimarySelection():
          return 2
        result = uint8(model.isTierAvailable(4))
    result = result xor 1

proc buttonNameToButtonId(T: typedesc[BeaconContainerManagerController], name: string): BeaconContainerManagerControllerButtonId {.impl: "beaconcontainermanagercontroller_buttonNameToButtonId".} =
  let id = case name
    of "confirm": 0'i32
    of "cancel": 1'i32
    of "speed": 2'i32
    of "haste": 3'i32
    of "resist": 4'i32
    of "jump": 5'i32
    of "strength": 6'i32
    of "regen": 7'i32
    of "extra": 8'i32
    else: -1'i32
  BeaconContainerManagerControllerButtonId(id)

proc buttonClicked(self: BeaconContainerManagerController, id: BeaconContainerManagerControllerButtonId): bool {.impl: "beaconcontainermanagercontroller_buttonClicked".} =
  let model = self.beaconContainerManagerModel.lock()
  let button = int32(id)
  if model == nil or button == -1:
    return false
  case button
  of 0: model.confirmTransaction()
  of 1:
    result = true
    model.cancelTransaction()
  of 2, 3, 4, 5, 6: model.selectEffect(button - 2, false)
  of 7, 8: model.selectEffect(button - 2, true)
  else: discard

proc getButtonHoverText(self: BeaconContainerManagerController, name: string): string {.impl: "beaconcontainermanagercontroller_getButtonHoverText".} =
  let model = self.beaconContainerManagerModel.lock()
  let id = cast[uint32](int32(BeaconContainerManagerController.buttonNameToButtonId(name)))
  if 8'u32 < id or model == nil:
    return ""
  case int32(id)
  of 0: I18n.get("gui.done")
  of 1: I18n.get("gui.cancel")
  of 2, 3, 4, 5, 6: model.getEffectHoverName(int32(id) - 2, false)
  of 7, 8: model.getEffectHoverName(int32(id) - 2, true)
  else: ""

proc isSecondaryEffect(self: BeaconContainerManagerController, name: string): bool {.impl: "beaconcontainermanagercontroller_isSecondaryEffect".} =
  let model = self.beaconContainerManagerModel.lock()
  let id = cast[uint32](int32(BeaconContainerManagerController.buttonNameToButtonId(name)))
  if id < 9'u32 and model != nil:
    return model.isSecondaryEffect(cast[int32](id) -% 2)
  true

proc handlePlaceAll(self: BeaconContainerManagerController, stack: var ContainerItemStack, name: string, slot: int32) {.impl: "beaconcontainermanagercontroller_handlePlaceAll".} =
  if name == ContainerModel.ContainerEnumNameMap[cenBeaconPayment]:
    ContainerManagerController_handlePlaceOne(self, stack, name, slot)
  else:
    ContainerManagerController_handlePlaceAll(self, stack, name, slot)

proc isBeaconValid(self: BeaconContainerManagerController, distance: float32): bool {.impl: "beaconcontainermanagercontroller_isBeaconValid".} =
  if self.beaconContainerManagerModel.lock() == nil:
    return false
  self.beaconContainerManagerModel.lock().isValid(distance)
