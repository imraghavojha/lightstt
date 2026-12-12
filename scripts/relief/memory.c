// Summarize this disposable process only. Never collect names, paths,
// mapped bytes, addresses, stack traces or hardware identifiers.
#include <mach/mach.h>
#include <mach/mach_vm.h>
#include <mach/vm_statistics.h>
#include <malloc/malloc.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <libproc.h>
#include <sys/resource.h>

enum {unknown, mallocs, stacks, swift, objc, cg, layer, appkit, image, dispatch, external, other, groups};
static unsigned group(unsigned tag, int file) {
    if (file) return external;
    if (tag == VM_MEMORY_MALLOC || tag == VM_MEMORY_MALLOC_SMALL ||
        tag == VM_MEMORY_MALLOC_LARGE || tag == VM_MEMORY_MALLOC_TINY ||
        tag == VM_MEMORY_MALLOC_NANO || tag == VM_MEMORY_MALLOC_MEDIUM) return mallocs;
    if (tag == VM_MEMORY_STACK) return stacks;
    if (tag == VM_MEMORY_SWIFT_RUNTIME || tag == VM_MEMORY_SWIFT_METADATA) return swift;
    if (tag == VM_MEMORY_OBJC_DISPATCHERS) return objc;
    if (tag == VM_MEMORY_COREGRAPHICS || tag == VM_MEMORY_CGIMAGE ||
        tag == VM_MEMORY_COREGRAPHICS_DATA) return cg;
    if (tag == VM_MEMORY_LAYERKIT) return layer;
    if (tag == VM_MEMORY_APPKIT) return appkit;
    if (tag == VM_MEMORY_DYLIB || tag == VM_MEMORY_DYLD) return image;
    if (tag == VM_MEMORY_LIBDISPATCH) return dispatch;
    return tag == 0 ? unknown : other;
}

void regions(int stage) {
    task_t me = mach_task_self();
    struct rusage_info_v6 stats = {0};
    if (proc_pid_rusage(getpid(), RUSAGE_INFO_V6, (rusage_info_t *)&stats)) exit(12);
    malloc_statistics_t zones = {0};
    malloc_zone_statistics(NULL,&zones);
    task_vm_info_data_t task = {0};
    mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    if (task_info(me,TASK_VM_INFO,(task_info_t)&task,&count) != KERN_SUCCESS) exit(13);
    uint64_t resident[groups] = {0}, dirty[groups] = {0}, hidden[256] = {0};
    mach_vm_address_t address=0;
    mach_vm_size_t size;
    natural_t depth=0;
    unsigned visited=0;
    for (;;) {
        vm_region_submap_info_data_64_t info={0};
        count=VM_REGION_SUBMAP_INFO_COUNT_64;
        kern_return_t result=mach_vm_region_recurse(me,&address,&size,&depth,
                                                    (vm_region_recurse_info_t)&info,&count);
        if (result == KERN_INVALID_ADDRESS) break;
        if (result != KERN_SUCCESS || size == 0 || visited++ >= 200000) exit(14);
        if (info.is_submap) { depth++; continue; }
        unsigned k = group(info.user_tag,info.external_pager);
        resident[k] += info.pages_resident;
        dirty[k] += info.pages_dirtied;
        if (k == other && info.user_tag < 256) hidden[info.user_tag] += info.pages_dirtied;
        if (address + size <= address) break;
        address += size;
    }
    printf("LAB heap [%d,%llu,%llu,%llu,%llu,%llu,%llu,%llu,%u,%zu,%zu,%u,%u",stage,
       (unsigned long long)stats.ri_phys_footprint,(unsigned long long)stats.ri_lifetime_max_phys_footprint,
       (unsigned long long)stats.ri_resident_size,(unsigned long long)task.internal,
       (unsigned long long)task.external,(unsigned long long)task.reusable,
       (unsigned long long)task.compressed,zones.blocks_in_use,zones.size_in_use,zones.size_allocated,
       (unsigned)vm_page_size,visited);
    for(unsigned i=0;i<groups;i++) printf(",%llu",(unsigned long long)resident[i]);
    for(unsigned i=0;i<groups;i++) printf(",%llu",(unsigned long long)dirty[i]);
    for(unsigned i=0;i<256;i++) if (hidden[i] >= 4) printf(",%u,%llu",i,(unsigned long long)hidden[i]);
    printf("]\n");
    fflush(stdout);
}
unsigned long long trim(void) {
    return (unsigned long long) malloc_zone_pressure_relief(NULL, 0);
}
