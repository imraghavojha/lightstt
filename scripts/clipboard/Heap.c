// Count allocator storage independently of task footprint in this disposable app.
#include <malloc/malloc.h>
#include <stdint.h>

void board_heap(uint64_t *usage) {
    malloc_statistics_t totals = {0};
    malloc_zone_statistics(NULL, &totals);
    usage[0] = totals.blocks_in_use;
    usage[1] = totals.size_in_use;
    usage[2] = totals.size_allocated;
}
