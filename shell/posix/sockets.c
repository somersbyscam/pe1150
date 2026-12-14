#include <arpa/inet.h>
#include <errno.h>
#include <net/if.h>
#include <netdb.h>
#include <stdint.h>
#include <string.h>
#include <sys/ioctl.h>
#include <sys/select.h>
#include <sys/socket.h>
#include <unistd.h>

struct game_ifreq {
    char name[16];
    struct sockaddr_in address;
};

struct game_ifconf {
    int32_t length;
    struct game_ifreq *items;
};

static int read_interfaces(int fd, struct ifreq *requests, int capacity) {
    struct ifconf conf = {0};
    conf.ifc_len = capacity * sizeof(*requests);
    conf.ifc_req = requests;
    if (ioctl(fd, SIOCGIFCONF, &conf) < 0) return -1;
    return conf.ifc_len / sizeof(*requests);
}

int synInterfaces(uint32_t *addresses, uint32_t *broadcasts, int capacity) {
    struct ifreq requests[64];
    int fd = socket(AF_INET, SOCK_DGRAM, 0);
    if (fd < 0) return 0;
    int count = read_interfaces(fd, requests, 64);
    int written = 0;
    for (int i = 0; i < count && written < capacity; ++i) {
        struct ifreq *req = &requests[i];
        if (req->ifr_addr.sa_family != AF_INET) continue;
        uint32_t address = ((struct sockaddr_in *)&req->ifr_addr)->sin_addr.s_addr;
        if (ioctl(fd, SIOCGIFFLAGS, req) || !(req->ifr_flags & IFF_UP)) continue;
        if (ioctl(fd, SIOCGIFNETMASK, req)) continue;
        uint32_t mask = ((struct sockaddr_in *)&req->ifr_netmask)->sin_addr.s_addr;
        addresses[written] = address;
        broadcasts[written++] = address | ~mask;
    }
    close(fd);
    return written;
}

int synSocketIoctl(int fd, uint32_t request, void *arg) {
    if (!arg) {
        errno = EFAULT;
        return -1;
    }
    if (request == SIOCGIFCONF) {
        struct game_ifconf *conf = arg;
        struct ifreq requests[64];
        if (conf->length < 0 || !conf->items) {
            errno = EINVAL;
            return -1;
        }
        int count = read_interfaces(fd, requests, 64);
        if (count < 0) return -1;
        int room = conf->length / sizeof(*conf->items);
        if (count > room) count = room;
        for (int i = 0; i < count; ++i) {
            memcpy(conf->items[i].name, requests[i].ifr_name, IFNAMSIZ);
            memcpy(&conf->items[i].address, &requests[i].ifr_addr, sizeof(struct sockaddr_in));
        }
        conf->length = count * sizeof(*conf->items);
        return 0;
    }
    if (request == SIOCGIFNETMASK) {
        struct game_ifreq *item = arg;
        struct ifreq req = {0};
        memcpy(req.ifr_name, item->name, IFNAMSIZ);
        if (ioctl(fd, request, &req) < 0) return -1;
        memcpy(&item->address, &req.ifr_netmask, sizeof(item->address));
        return 0;
    }
    errno = EINVAL;
    return -1;
}

int synSocketOption(int fd, int level, int option, const void *data, uint32_t length) {
    if (data && level == SOL_SOCKET) {
        if ((option == SO_RCVTIMEO || option == SO_SNDTIMEO) && length == 8) {
            int32_t fields[2];
            memcpy(fields, data, sizeof(fields));
            struct timeval tv = {fields[0], fields[1]};
            return setsockopt(fd, level, option, &tv, sizeof(tv));
        }
        if (option == SO_LINGER && length == 4) {
            struct linger linger = {0};
            memcpy(&linger.l_onoff, data, 4);
            return setsockopt(fd, level, option, &linger, sizeof(linger));
        }
    }
    return setsockopt(fd, level, option, data, length);
}

int synSocketSelect(int count, void *readBits, void *writeBits, void *exceptBits,
                    int32_t *seconds, int32_t *microseconds) {
    if (count < 0 || count > FD_SETSIZE) {
        errno = EINVAL;
        return -1;
    }
    fd_set r, w, e;
    if (readBits) memcpy(&r, readBits, sizeof(r));
    if (writeBits) memcpy(&w, writeBits, sizeof(w));
    if (exceptBits) memcpy(&e, exceptBits, sizeof(e));
    struct timeval tv = {*seconds, *microseconds};
    int status = select(count, readBits ? &r : NULL, writeBits ? &w : NULL,
                        exceptBits ? &e : NULL, &tv);
    if (status >= 0) {
        if (readBits) memcpy(readBits, &r, sizeof(r));
        if (writeBits) memcpy(writeBits, &w, sizeof(w));
        if (exceptBits) memcpy(exceptBits, &e, sizeof(e));
    }
    *seconds = tv.tv_sec;
    *microseconds = tv.tv_usec;
    return status;
}

int synHostAddress(const char *name, uint32_t *address) {
    struct addrinfo hints = {0}, *list;
    hints.ai_family = AF_INET;
    hints.ai_socktype = SOCK_DGRAM;
    if (getaddrinfo(name, NULL, &hints, &list)) return 0;
    if (!list) return 0;
    *address = ((struct sockaddr_in *)list->ai_addr)->sin_addr.s_addr;
    freeaddrinfo(list);
    return 1;
}
