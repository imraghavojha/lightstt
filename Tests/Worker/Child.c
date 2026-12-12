// A test-only substitute for the download binary. It never opens a network connection.
#include <unistd.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc,char **argv) {
    if(argc!=3 || strcmp(argv[1],"download-model"))return 3;
    const char *marker=getenv("TEST_MARKER"), *mode=getenv("MODE");
    if(!marker||!mode)return 4;
    sigset_t mask;sigemptyset(&mask);sigprocmask(SIG_SETMASK,&mask,NULL);
    if(!strcmp(mode,"ignore"))signal(SIGTERM,SIG_IGN);
    FILE *f=fopen(marker,"wx");
    if(!f)return 5;
    fprintf(f,"%d\n",getpid());fclose(f);
    if(!strcmp(mode,"ok"))return 0;
    if(!strcmp(mode,"reject"))return 7;
    if(!strcmp(mode,"race")){usleep(8000);return 0;}
    alarm(8);
    for(;;)pause();
}
