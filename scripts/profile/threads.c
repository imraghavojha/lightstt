#include <mach/mach.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

// Self only. Classify main / sample callback / remainder of process without
// retaining or reporting any names, thread identifiers, addresses or stacks.
static _Atomic mach_port_name_t callback;
void markCallback(void) {
    if (!atomic_load_explicit(&callback,memory_order_relaxed))
        atomic_store_explicit(&callback,pthread_mach_thread_np(pthread_self()),memory_order_relaxed);
}
static uint64_t micros(time_value_t v) {return (uint64_t)v.seconds*1000000+v.microseconds;}
void roles(int phase) {
    if(!pthread_main_np()) exit(4);
    task_t me=mach_task_self();
    thread_act_array_t items;
    mach_msg_type_number_t n=0;
    uint64_t times[3]={0};
    unsigned members[3]={0};
    unsigned retired=0;
    if(task_threads(me,&items,&n)!=KERN_SUCCESS)exit(5);
    mach_port_name_t main_thread=pthread_mach_thread_np(pthread_self());
    mach_port_name_t io=atomic_load(&callback);
    for (unsigned i=0; i<n; ++i) {
        thread_basic_info_data_t info;
        mach_msg_type_number_t size=THREAD_BASIC_INFO_COUNT;
        kern_return_t result=thread_info(items[i],THREAD_BASIC_INFO,(thread_info_t)&info,&size);
        if(result==KERN_SUCCESS) {
            int j=items[i]==main_thread?0:items[i]==io?1:2;
            times[j]+=micros(info.user_time)+micros(info.system_time);
            members[j]++;
        } else ++retired;
        mach_port_deallocate(me,items[i]);
    }
    vm_deallocate(me,(vm_address_t)items,n*sizeof(*items));
    if(members[0]!=1 || members[1]!=1) exit(6);
    printf("LAB roles [%d,%llu,%llu,%llu,%u,%u]\n",phase,times[0],times[1],times[2],members[2],retired);
    fflush(stdout);
}
