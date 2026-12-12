#include <malloc/malloc.h>
#include <string.h>
#include <strings.h>
#include <stdlib.h>

// Test-only query. A launch variable alone is not proof of allocator selection.
int probe_zone(void) {
    int code = 0;
    for (unsigned i=0; i<2; i++) {
        void *allocation = malloc(i ? 1024 : 80);
        if (!allocation) abort();
        malloc_zone_t *zone = malloc_zone_from_ptr(allocation);
        const char *name = zone ? malloc_get_zone_name(zone) : NULL;
        int kind = 0;
        if (name) {
            kind = strcasestr(name, "nano") ? 1 : strcasestr(name, "xzone") ? 2 :
                   strcasestr(name, "scalable") ? 3 : 4;
        }
        code = 10 * code + kind;
        free(allocation);
    }
    return code;
}
