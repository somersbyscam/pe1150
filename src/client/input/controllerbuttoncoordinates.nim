import api

proc construct(self: var ControllerButtonCoordinates) {.impl: "controllerbuttoncoordinates_construct".} =
  self = default(ControllerButtonCoordinates)

proc fill(self: var ControllerButtonCoordinates, sx: int32, sy: int32, w: int32, h: int32, sw: int32, sh: int32) {.impl: "controllerbuttoncoordinates_fill".} =
  self.sx = sx
  self.sy = sy
  self.w = w
  self.h = h
  self.sw = sw
  self.sh = sh

proc destruct(self: var ControllerButtonCoordinates) {.impl: "controllerbuttoncoordinates_destruct".} =
  discard

proc getSX(self: ControllerButtonCoordinates): int32 {.impl: "controllerbuttoncoordinates_getSX".} =
  self.sx

proc getSY(self: ControllerButtonCoordinates): int32 {.impl: "controllerbuttoncoordinates_getSY".} =
  self.sy

proc getW(self: ControllerButtonCoordinates): int32 {.impl: "controllerbuttoncoordinates_getW".} =
  self.w

proc getH(self: ControllerButtonCoordinates): int32 {.impl: "controllerbuttoncoordinates_getH".} =
  self.h

proc getSW(self: ControllerButtonCoordinates): int32 {.impl: "controllerbuttoncoordinates_getSW".} =
  self.sw

proc getSH(self: ControllerButtonCoordinates): int32 {.impl: "controllerbuttoncoordinates_getSH".} =
  self.sh
