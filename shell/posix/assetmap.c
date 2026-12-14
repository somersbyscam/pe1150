#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>
#include <stdint.h>

void *synonim_map_asset(const char *path, int64_t *size) {
    static unsigned char empty;
    struct stat info;
    void *data = NULL;
    int fd = open(path, O_RDONLY | O_CLOEXEC | O_NOFOLLOW);
    if (fd < 0) return NULL;
    if (fstat(fd, &info) == 0 && S_ISREG(info.st_mode) &&
        info.st_size >= 0 && info.st_size <= INT32_MAX) {
        *size = info.st_size;
        data = *size ? mmap(NULL, *size, PROT_READ, MAP_PRIVATE, fd, 0) : &empty;
    }
    close(fd);
    return data == MAP_FAILED ? NULL : data;
}

void synonim_unmap_asset(void *data, int64_t size) {
    if (size) munmap(data, size);
}
