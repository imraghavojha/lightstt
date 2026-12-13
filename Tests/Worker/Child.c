// A test-only substitute for the download binary. It never opens a network connection.
#include <unistd.h>
#include <signal.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
int main(int argc,char **argv) {
    sigset_t mask;
    struct sigaction handler;
    if(sigprocmask(SIG_BLOCK,NULL,&mask) || sigaction(SIGTERM,NULL,&handler))return 6;
    if(sigismember(&mask,SIGTERM))return 8;
    if(handler.sa_handler==SIG_IGN)return 9;
    if(argc==1)return 0;
    if(argc!=3 || strcmp(argv[1],"download-model"))return 3;
    const char *marker=getenv("TEST_MARKER"), *mode=getenv("MODE");
    if(!marker||!mode)return 4;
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
