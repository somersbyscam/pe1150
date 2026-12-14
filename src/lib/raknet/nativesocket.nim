import api

proc domainNameToIP_Berkley_IPV4And6(T: typedesc[RakNet], a0: cstring, a1: ptr char) {.impl: "raknetraknetsocket2berkleynativeclient_domainNameToIPBerkleyIPV4And6".} =
  let dst = cast[ptr UncheckedArray[char]](a1)
  var entries: seq[LibcAddrInfo]
  let status = libcGetaddrinfoHints(a0, nil, 0, 0, 2, 0, entries)
  if status == 0 and entries.len > 0:
    let found = entries[0]
    if found.family == 2:
      let text = $found.address[4] & "." & $found.address[5] & "." & $found.address[6] & "." & $found.address[7]
      for i in 0 ..< text.len:
        dst[i] = text[i]
      dst[text.len] = '\0'
    else:
      var host = ""

      discard libcGetnameinfo(unsafeAddr found.address[0], 0x1c, 1, 2, host)
  else:
    dst[0] = '\0'

proc domainNameToIP_Berkley_IPV4(T: typedesc[RakNet], a0: cstring, a1: ptr char) {.impl: "raknetraknetsocket2berkleynativeclient_domainNameToIPBerkleyIPV4".} =
  let dst = cast[ptr UncheckedArray[char]](a1)
  var address = 0'u32
  if libcGethostbyname(a0, address):
    let text = $(address and 0xff) & "." & $((address shr 8) and 0xff) & "." & $((address shr 16) and 0xff) & "." & $(address shr 24)
    for i in 0 ..< text.len:
      dst[i] = text[i]
    dst[text.len] = '\0'
  else:
    for i in 0 ..< 0x41:
      dst[i] = '\0'

proc domainNameToIP_Berkley(T: typedesc[RakNet], a0: cstring, a1: ptr char) {.impl: "raknetraknetsocket2berkleynativeclient_domainNameToIPBerkley".} =
  RakNet.domainNameToIP_Berkley_IPV4And6(a0, a1)
