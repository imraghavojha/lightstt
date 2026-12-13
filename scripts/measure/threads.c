// Evaluate only scheduling. Keep context, model, samples and decoding identical.
#include <whisper.h>
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <sys/sysctl.h>

static double ms(clockid_t clock) {
    struct timespec t;
    assert(clock_gettime(clock, &t) == 0);
    return t.tv_sec * 1000.0 + t.tv_nsec / 1e6;
}

int main(int argc, char **argv) {
    assert(argc >= 3);
    FILE *input = fopen(argv[2], "rb");
    assert(input);
    fseek(input, 0, SEEK_END);
    int count = ftell(input) / sizeof(float);
    rewind(input);
    float *pcm = malloc(count * sizeof(float));
    assert(count > 0 && fread(pcm, sizeof(float), count, input) == count);
    fclose(input);

    struct whisper_context_params init = whisper_context_default_params();
    init.use_gpu = true;
    init.flash_attn = true;
    struct whisper_context *context = whisper_init_from_file_with_params(argv[1], init);
    assert(context);
    struct whisper_full_params params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
    params.print_progress = params.print_realtime = params.print_timestamps = false;
    params.no_context = true;
    params.suppress_nst = true;
    int cores = 0;
    size_t length = sizeof(cores);
    if (!sysctlbyname("hw.perflevel0.physicalcpu", &cores, &length, NULL, 0) && cores > 0)
        params.n_threads = cores;
    int original = params.n_threads;
    int options[] = {original, 1, 2, 3};
    char reference[4096] = {0};
    printf("original=%d\n", original);
    for (int round = 0; round < 4; ++round) {
        for (int i = 0; i < 4; ++i) {
            params.n_threads = options[(i + round) % 4];
            double wall = ms(CLOCK_MONOTONIC), cpu = ms(CLOCK_PROCESS_CPUTIME_ID);
            assert(!whisper_full(context, params, pcm, count));
            cpu = ms(CLOCK_PROCESS_CPUTIME_ID) - cpu;
            wall = ms(CLOCK_MONOTONIC) - wall;
            char result[4096] = {0};
            for (int s = 0; s < whisper_full_n_segments(context); ++s) {
                const char *part = whisper_full_get_segment_text(context, s);
                assert(part && strlen(part) + strlen(result) < sizeof(result));
                strcat(result, part);
            }
            assert(result[0]);
            if (argc > 3) {
                // Only generated, public fixtures use this mode. Return word positions,
                // never the contents of the result.
                char *words[] = {"the", "quick", "brown", "fox", "jumps", "over", "lazy", "dog"};
                for (char *word = strtok(result, " .,!?\n"); word; word = strtok(NULL, " .,!?\n")) {
                    int j = 0;
                    while (j < 8 && strcasecmp(word, words[j])) ++j;
                    printf("%d", j);
                }
                puts("");
                whisper_free(context);
                free(pcm);
                return 0;
            }
            if (!reference[0]) strcpy(reference, result);
            printf("threads=%d round=%d cpu_ms=%.2f wall_ms=%.2f identical=%d\n",
                   params.n_threads, round, cpu, wall, !strcmp(reference, result));
            fflush(stdout);
            assert(!strcmp(reference, result));
        }
    }
    whisper_free(context);
    free(pcm);
}
