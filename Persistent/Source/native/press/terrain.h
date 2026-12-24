// Build only the visual streams of a terrain patch. The index buffers are
// shared with the script path. No access to the scene tree or the height
// collider, and no global scratch storage shared by the streaming workers.
#pragma once
#include "metal.h"

namespace terrain {
constexpr int pitch=1601, side=80, divisions=20;
constexpr float unit=2.5f;
inline int vertex_count(int stride) {
    const int n=side/stride;
    return (n+1)*(n+1)+8*n;
}
inline int patch(const int32_t* key,const float* field,metal::V* v,metal::V* n){
    const int step=key[2], x0=key[0]*side, z0=key[1]*side, size=1+side/step;
    int slot=0;
    for(int j=0;j<size;++j){
        const int row=z0+j*step;
        const float* line=field+row*pitch;
        const float* before=row>0?line-pitch:line;
        const float* after=row<pitch-1?line+pitch:line;
        for(int i=0;i<size;++i){
            const int x=x0+i*step;
            const float dx=line[x-(x>0)]-line[x+(x<pitch-1)];
            const float dz=before[x]-after[x];
            const float len=std::sqrt(dx*dx+25.f+dz*dz);
            if(!std::isfinite(len) || !std::isfinite(line[x]))return -1;
            v[slot]={i*step*unit,line[x],j*step*unit};
            n[slot]={dx/len,5.f/len,dz/len};
            ++slot;
        }
    }
    const auto skirt=[&](int a){
        v[slot]=v[a]-metal::V{0.f,22.f,0.f};
        n[slot++]=n[a];
    };
    const int last=size-1;
    for(int i=0;i<last;i++){skirt(i);skirt(i+1);}
    for(int i=0;i<last;i++){skirt(i*size+last);skirt((i+1)*size+last);}
    for(int i=0;i<last;i++){skirt(size*size-1-i);skirt(size*size-2-i);}
    for(int i=0;i<last;i++){skirt((last-i)*size);skirt((last-i-1)*size);}
    return slot;
}
}
