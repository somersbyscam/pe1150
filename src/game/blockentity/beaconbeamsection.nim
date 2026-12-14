import api

proc construct(self: var BeaconBeamSection) {.impl: "beaconbeamsection_construct".} =
  self.height = 0
  self.color = Color.WHITE
