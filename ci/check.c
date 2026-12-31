#include "tinyasr.h"
#include <stdio.h>
#include <stdlib.h>
#include <math.h>
static void drain(tinyasr_file *f) {
    const char *json;
    while ((json=tinyasr_file_next(f))) puts(json);
}
int main(int argc,char **argv){
    if (argc!=4 || tinyasr_version()!=10) return 1;
    char err[512]={0};
    tinyasr_models *m=tinyasr_load_file(argv[1],argv[2],err,sizeof err);
    if (!m){fprintf(stderr,"%s\n",err);return 2;}
    tinyasr_file *f=tinyasr_file_new(m,"ru",4,err,sizeof err);
    if (!f) return 3;
    FILE *in=fopen(argv[3],"rb");
    if (!in) return 4;
    float samples[3200]; size_t n;
    while ((n=fread(samples,sizeof(float),3200,in))){
        tinyasr_file_push(f,samples,n);drain(f);
    }
    tinyasr_file_finish(f);drain(f);
    fclose(in);tinyasr_file_free(f);tinyasr_free(m);return 0;
}
