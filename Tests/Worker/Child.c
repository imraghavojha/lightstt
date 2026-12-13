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
    // Cancellation starts as soon as the marker becomes visible. Publishing
    // before fclose could kill this fixture with an empty PID file.
    char *pending = malloc(strlen(marker) + sizeof(".pending"));
    if (!pending) return 5;
    sprintf(pending, "%s.pending", marker);
    FILE *f=fopen(pending,"wx");
    if(!f)return 5;
    if(fprintf(f,"%d\n",getpid()) <= 0 || fclose(f) || link(pending,marker))return 5;
    unlink(pending);
    free(pending);
    if(!strcmp(mode,"crash")){raise(SIGKILL);return 10;}
    if(!strcmp(mode,"ok"))return 0;
    if(!strcmp(mode,"reject"))return 7;
    if(!strcmp(mode,"race")){usleep(8000);return 0;}
    alarm(8);
    for(;;)pause();
}
