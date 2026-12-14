import api

proc send_Windows_Linux_360NoVDP(T: typedesc[RakNetRNS2_Windows_Linux_360], a0: int32, a1: ptr RakNetRNS2_SendParameters, a2: cstring, a3: uint32): int32 {.impl: "raknetrns2windowslinux360_sendWindowsLinux360NoVDP".} =
  let proto = int32(a1.systemAddress.getIPPROTO())
  while true:
    var previous = -1'i32
    if 0 < a1.ttl:
      var length = 4'u32
      if libcGetsockopt(a0, proto, 2, addr previous, length) != -1:
        var ttl = a1.ttl
        discard libcSetsockopt(a0, proto, 2, addr ttl, 4)
    let addrLength = if rakAddrU16(a1.systemAddress, 0) == 2: 0x10'u32 else: 0x1c'u32
    let sent = libcSendto(a0, a1.data, uint32(a1.length), 0, addr a1.systemAddress.address[0], addrLength)
    if sent < 0:
      break
    if previous != -1:
      discard libcSetsockopt(a0, proto, 2, addr previous, 4)
    if sent != 0:
      return sent
  let code = libcErrno()
  let log = RakNet.rakDebugLogCallback
  if not log.isNil:

    let text = "sendto failed with code " & libcStrerror(code) & " (" & $code & ") for char " & $int32(cast[int8](a1.data[])) & " and length " & $a1.length & ".\n"
    discard log("%s", [fmtArg(text)])
  -code
