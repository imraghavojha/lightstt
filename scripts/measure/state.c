// Isolate the cost of keeping decoder workspace between requests on a resident model.
#include <whisper.h>
#include <assert.h>
#include <libproc.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <time.h>
#include <unistd.h>

static double ms(clockid_t id) {
    struct timespec t;
    assert(!clock_gettime(id, &t));
    return t.tv_sec * 1000.0 + t.tv_nsec / 1e6;
}
static double footprint(void) {
    struct rusage_info_v6 r = {0};
    assert(!proc_pid_rusage(getpid(), RUSAGE_INFO_V6, (rusage_info_t *)&r));
    return r.ri_phys_footprint / 1048576.;
}
int main(int argc, char **argv) {
    assert(argc == 5);
    FILE *input = fopen(argv[2], "rb");
    assert(input);
    fseek(input, 0, SEEK_END);
    int count = ftell(input) / sizeof(float);
    float *pcm = malloc(count * sizeof(float));
    rewind(input);
    assert(count > 0 && fread(pcm, sizeof(float), count, input) == count);
    fclose(input);
    int recycle = atoi(argv[3]);
    struct whisper_context_params init = whisper_context_default_params();
    init.use_gpu = true;
    init.flash_attn = true;
    struct whisper_context *ctx = whisper_init_from_file_with_params_no_state(argv[1],init);
    assert(ctx);
    struct whisper_full_params p = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
    p.print_progress = p.print_realtime = p.print_timestamps = false;
    p.no_context = true;
    p.suppress_nst = true;
    p.n_threads = 2;
    printf("recycle=%d model_only_MiB=%.3f\n", recycle, footprint());
    struct whisper_state *state = NULL;
    FILE *out = fopen(argv[4], "wb");
    assert(out);
    for (int i=0;i<6;i++) {
        double start = ms(CLOCK_MONOTONIC), cpu = ms(CLOCK_PROCESS_CPUTIME_ID);
        if (!state) state = whisper_init_state(ctx);
        assert(state);
        double setup = ms(CLOCK_MONOTONIC)-start;
        assert(!whisper_full_with_state(ctx,state,p,pcm,count));
        int n = whisper_full_n_segments_from_state(state);
        assert(n>0);
        for (int j=0;j<n;j++) {
            const char *text = whisper_full_get_segment_text_from_state(state,j);
            assert(text && strlen(text));
            fwrite(text,1,strlen(text),out);
        }
        fputc(0,out);
        double inference = ms(CLOCK_MONOTONIC)-start-setup;
        double before = footprint();
        if (recycle) { whisper_free_state(state); state = NULL; }
        cpu = ms(CLOCK_PROCESS_CPUTIME_ID)-cpu;
        printf("recycle=%d request=%d setup_ms=%.2f inference_ms=%.2f total_ms=%.2f cpu_ms=%.2f resident_MiB=%.2f after_MiB=%.2f\n",
               recycle,i,setup,inference,ms(CLOCK_MONOTONIC)-start,cpu,before,footprint());
        fflush(stdout);
    }
    fclose(out);
    if (state) whisper_free_state(state);
    whisper_free(ctx);
    free(pcm);
}
