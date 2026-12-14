#pragma once
#include <fcntl.h>
#include <errno.h>

#if __ANDROID_API__ < 21
#define posix_fadvise(fd, offset, length, advice) ENOSYS
#endif
