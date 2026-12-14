import api

proc destruct(self: ClassroomModeNetworkHandler) {.impl: "classroommodenetworkhandler_destruct".} =
  discard

proc allowIncomingPacketId(self: ClassroomModeNetworkHandler, id: NetworkIdentifier, packetId: int32): bool {.impl: "classroommodenetworkhandler_allowIncomingPacketId".} =
  true

proc onWebsocketRequest(self: ClassroomModeNetworkHandler, a0: string, a1: string, a2: proc () {.closure, raises: [].}) {.impl: "classroommodenetworkhandler_onWebsocketRequest".} =
  discard
