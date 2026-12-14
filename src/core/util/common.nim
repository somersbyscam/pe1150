import api

proc getGameVersionString(T: typedesc[Common]): string {.impl: "common_getGameVersionString".} =
  "v" & Common.getGameVersionStringNet()

proc getGameVersionStringNet(T: typedesc[Common]): string {.impl: "common_getGameVersionStringNet".} =
  "1.1.5"

proc getGameSemVerString(T: typedesc[Common]): string {.impl: "common_getGameSemVerString".} =
  "1.1.5"

proc getGameDevVersionString(T: typedesc[Common]): string {.impl: "common_getGameDevVersionString".} =
  "421465"

proc getBuildDateISOString(T: typedesc[Common]): string {.impl: "common_getBuildDateISOString".} =
  "2017-07-25T05:15:06.4930825Z"
