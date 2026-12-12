// Observe this helper only. No other task port or process introspection needed.
// Aggregate paths into fixed tags locally. No filenames, addresses or data leave.
#include <mach/mach.h>
#include <mach/mach_vm.h>
#include <libproc.h>
#include <sys/resource.h>
#include <sys/mman.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum kind {anonymous, framework, weights, cache, temporary, library, external, mapped, kinds};
static int bucket(const char *p, int backed) {
    if (strstr(p, "/Models/") || strstr(p,".mlmodelc/") || strstr(p, ".weights")
        || strstr(p, "weight.bin") || strstr(p, ".espresso")) return weights;
    if (strstr(p, ".framework/") || strstr(p, ".dylib") ||
        strstr(p,"/System/Library/")) return framework;
    if (strstr(p,"/Caches/") || strstr(p,"/com.apple.CoreML") ||
        strstr(p, ".cache") || strstr(p,".mlmodel")) return cache;
    if (strstr(p,"/private/var/") || strstr(p,"/tmp/")) return temporary;
    if (strstr(p,"/Library/") || strstr(p,"/usr/")) return library;
    if (*p) return mapped;
    return backed ? external : anonymous;
}

void lab_regions(int32_t trim) {
    const char *names[kinds] = {"anonymous","framework","weights","cache","temporary","library","external","mapped"};
    typedef struct { uint64_t bytes, resident, dirty, private_pages, reusable, records, ro, advised; } Row;
    Row rows[kinds] = {0};
    mach_vm_address_t addr = 0;
    natural_t depth = 0;
    const uint64_t page = getpagesize();
    int pid = getpid();
    while (1) {
        vm_region_submap_info_data_64_t info = {0};
        mach_msg_type_number_t n = VM_REGION_SUBMAP_INFO_COUNT_64;
        mach_vm_size_t size = 0;
        kern_return_t rc = mach_vm_region_recurse(mach_task_self(), &addr, &size, &depth,
                                    (vm_region_recurse_info_t)&info, &n);
        if (rc == KERN_INVALID_ADDRESS) break;
        if (rc != KERN_SUCCESS || size == 0) abort();
        if (info.is_submap) { depth++; continue; }
        if (info.pages_resident || info.pages_dirtied) {
            char p[PROC_PIDPATHINFO_MAXSIZE] = {0};
            if (info.external_pager) proc_regionfilename(pid, addr, p, sizeof(p));
            int tag = bucket(p, info.external_pager);
            Row *r = &rows[tag];
            r->bytes += size;
            r->resident += info.pages_resident*page;
            r->dirty += info.pages_dirtied*page;
            r->private_pages += info.pages_shared_now_private*page;
            r->reusable += info.pages_reusable*page;
            r->records++;
            if (info.protection == VM_PROT_READ && info.external_pager && !info.pages_dirtied) {
                r->ro += info.pages_resident*page;
                // Optional experiment only on large clean, read-only file mappings.
                // Never unmap, mutate, write back, or use MADV_FREE on live data.
                if (trim && (tag == weights || tag == cache || tag == temporary) &&
                    size >= 1024*1024 && madvise((void*)addr, size, MADV_DONTNEED) == 0)
                    r->advised += info.pages_resident*page;
            }
        }
        if (addr+size <= addr) break;
        addr += size;
    }
    struct rusage_info_v6 ru = {0};
    if (proc_pid_rusage(pid, RUSAGE_INFO_V6, (rusage_info_t*)&ru)) abort();
    struct task_vm_info task = {0};
    mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    if (task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&task, &count) != KERN_SUCCESS) abort();
    const double mb = 1048576.0;
    fprintf(stderr, "MAP {\"total\":[%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f]",
        ru.ri_resident_size/mb, ru.ri_phys_footprint/mb, task.internal/mb, task.external/mb,
        task.compressed/mb, task.reusable/mb, task.resident_size_peak/mb, task.virtual_size/mb);
    for (int i=0;i<kinds;i++) {
        Row r = rows[i];
        if (r.records) fprintf(stderr, ",\"%s\":[%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%llu]",
            names[i], r.resident/mb, r.dirty/mb, r.private_pages/mb, r.reusable/mb,
            r.ro/mb, r.advised/mb, (unsigned long long)r.records);
    }
    fputs("}\n", stderr);
    fflush(stderr);
}
