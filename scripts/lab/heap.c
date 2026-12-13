// Snapshot aggregate allocation statistics in this fixture process only.
#include <malloc/malloc.h>
#include <stdio.h>

void growth_snapshot(void) {
    malloc_statistics_t heap = {0};
    malloc_zone_statistics(NULL, &heap);
    printf("HEAP %u %llu %llu\n", heap.blocks_in_use,
           (unsigned long long)heap.size_in_use, (unsigned long long)heap.size_allocated);
}
