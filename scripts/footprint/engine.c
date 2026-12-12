// Disposable, opt-in probe of this process after a completed operation.
// Classify external mappings in place. Never report a path, object ID,
// address, model data or anything from another process.
#include <sys/resource.h>
#include <sys/param.h>
#include <mach/mach.h>
#include <mach/mach_vm.h>
#include <mach/vm_statistics.h>
#include <malloc/malloc.h>
#include <libproc.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

enum {weights, models, mlcache, appcache, systemFiles, otherFiles, missing, small, internal, groups};
static unsigned group(mach_vm_address_t address, mach_vm_size_t length,int file) {
    if (!file) return internal;
    if (length < 1048576) return small;
    char path[MAXPATHLEN+1] = {0};
    if(proc_regionfilename(getpid(),address,path,MAXPATHLEN)<=0) return missing;
    if(strstr(path,"/LightTTS/Models/"))
        return strstr(path,"/weights/")? weights : models;
    if(strstr(path,"CoreML")||strstr(path,"coreml")||strstr(path,".mlmodel")||strstr(path,"/E5RT/"))return mlcache;
    if(strstr(path,"/Caches/")||strstr(path,"/private/var/"))return appcache;
    if(!strncmp(path,"/System/",8)||!strncmp(path,"/usr/",5)||strstr(path,"/dyld/")) return systemFiles;
    return otherFiles;
}
#define MAXLARGE 4096
typedef struct {
    unsigned group;
    uint64_t object;
    uint64_t pages;
} Object;
typedef struct {uint64_t pages,dirty,biggest,byobject,size; unsigned count,distinct;} Total;
static Object objects[MAXLARGE];
void footprint(int stage) {
    task_t me = mach_task_self();
    struct rusage_info_v6 usage = {0};
    if(proc_pid_rusage(getpid(),RUSAGE_INFO_V6,(rusage_info_t *)&usage)) exit(3);
    malloc_statistics_t heap = {0};
    malloc_zone_statistics(NULL,&heap);
    task_vm_info_data_t task = {0};
    mach_msg_type_number_t count=TASK_VM_INFO_COUNT;
    if(task_info(me,TASK_VM_INFO,(task_info_t)&task,&count)!=KERN_SUCCESS) exit(4);
    Total totals[groups]={0};
    mach_vm_address_t address=0;
    mach_vm_size_t size;
    natural_t depth=0;
    unsigned visited=0, distinct=0;
    for(;;){
        vm_region_submap_info_data_64_t info={0};
        count=VM_REGION_SUBMAP_INFO_COUNT_64;
        kern_return_t status=mach_vm_region_recurse(me,&address,&size,&depth,
                                                    (vm_region_recurse_info_t)&info,&count);
        if(status==KERN_INVALID_ADDRESS)break;
        if(status!=KERN_SUCCESS || !size || visited++>200000)exit(5);
        if(info.is_submap){depth++;continue;}
        if(info.pages_resident) {
            unsigned k=group(address,size,info.external_pager);
            Total *t=&totals[k];
            t->count++;
            t->pages+=info.pages_resident;
            t->size+=size;
            t->dirty+=info.pages_dirtied;
            if(t->biggest<info.pages_resident)t->biggest=info.pages_resident;
            if(k<small && info.object_id) {
                unsigned j;
                for(j=0;j<distinct;j++) if(objects[j].object==info.object_id && objects[j].group==k)break;
                if(j==distinct) {
                    if(distinct==MAXLARGE)exit(6);
                    objects[distinct++]=(Object){k,info.object_id,0};
                    t->distinct++;
                }
                if(objects[j].pages<info.pages_resident) {
                    t->byobject+=info.pages_resident-objects[j].pages;
                    objects[j].pages=info.pages_resident;
                }
            }
        }
        if(address+size<=address)break;
        address+=size;
    }
    memset(objects,0,sizeof(objects));
    fprintf(stderr,"REGION [%d,%u,%u,%llu,%llu,%llu,%llu,%llu,%llu,%llu,%zu,%zu,%llu,%llu",
        stage,(unsigned)vm_page_size,visited,usage.ri_resident_size,usage.ri_phys_footprint,
        usage.ri_lifetime_max_phys_footprint,task.internal,task.external,task.compressed,task.reusable,
        heap.size_in_use,heap.size_allocated,usage.ri_pageins,task.resident_size);
    for(unsigned i=0;i<groups;i++) {
        Total t=totals[i];
        fprintf(stderr,",[%u,%u,%llu,%llu,%llu,%llu,%llu]",t.count,t.distinct,t.size,t.pages,
                t.dirty,t.biggest,t.byobject);
    }
    fprintf(stderr,"]\n");
    fflush(stderr);
}
