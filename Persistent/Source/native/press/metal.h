// Linefall body panels. SI coordinates in the unrotated vehicle frame.
// Pure geometry. No objects, physics, files, background work or GPU APIs.
#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>

namespace metal {
struct V {
    float x,y,z;
    V operator+(V a) const {return {x+a.x,y+a.y,z+a.z};}
    V operator-(V a) const {return {x-a.x,y-a.y,z-a.z};}
    V operator*(float f) const {return {x*f,y*f,z*f};}
    float dot(V a) const {return x*a.x+y*a.y+z*a.z;}
    float squared() const {return dot(*this);}
    V cross(V a) const {return {y*a.z-z*a.y,z*a.x-x*a.z,x*a.y-y*a.x};}
};
struct Color {float r,g,b,a;};
struct Fold {V spot,direction;float radius,amount;};
struct Settings {
    V pivot,eye,size;
    float ruined,wear,brace;
    Fold folds[12];
};
static_assert(sizeof(V)==12 && sizeof(Color)==16);
static_assert(sizeof(Fold)==32 && sizeof(Settings)==432);
inline double smooth(double a,double b,double v) {
    const auto x=std::clamp((v-a)/(b-a),0.,1.);
    return x*x*(3.-2.*x);
}
inline V warp(V v,const Fold& b,double roof) {
    const auto q=(v-b.spot).squared();
    if(q>=b.radius*b.radius)return v;
    const auto fade=1.-double(std::sqrt(q))/b.radius;
    const auto crease=std::sin(double(v.dot({12.41f,7.93f,10.73f})))*.071
                     +std::sin(v.z*18.6-v.x*7.92)*.112;
    const auto t=b.amount*fade;
    auto dv=b.direction*b.amount*float(fade)*float(1.+crease);
    dv.y=float(dv.y+(std::abs(b.direction.z)*.295+.127+crease*1.76)*t);
    if(v.y>roof)dv.y=float(dv.y-t*.535);
    return v+dv;
}
inline V brace(V v,V p,V eye) {
    const auto z=std::abs(double(v.z)-eye.z);
    if(z>.967 || v.y<eye.y-.441)return p;
    const auto c=(1.-smooth(.336,.967,z))*smooth(eye.y-.441,eye.y-.134,v.y);
    const auto d=p-v;
    const auto spring=1./std::sqrt(1.+512.*d.squared());
    return v+d*float(1.+(spring-1.)*c);
}
inline V shrink(V p,V size) {
    const auto at=std::abs(double(p.z))/size.z*2.;
    const auto h=smooth(size.y*.506,size.y,p.y);
    const auto end=smooth(.45,.97,at);
    p.y=float(p.y+(end*(.099+.046*std::sin(9.*p.x+4.01*p.z))
                -h*size.y*(.213+.061*std::cos(6.*p.z+2.*p.x))));
    p.x=float(p.x*(1.-end*.178)+h*.073*std::sin(p.z*8.42));
    p.z=float(p.z*(1.-.133*end));
    return p;
}
// Return 0 for an undisturbed patch, 1 for a dent, 2 for chipped paint.
// 'v' and 'n' are private writable Godot arrays supplied by the caller.
inline int press(const Settings& s,int count,int size,int indices,V* v,V* n,
                 const int32_t* ix,Color* chips) {
    int state=0;
    const double top=s.size.y*.71;
    for(int j=0;j<size;++j){
        const V base=s.pivot+v[j];
        V p=base;
        for(int i=0;i<count;++i)p=warp(p,s.folds[i],top);
        if(s.ruined>.5f)p=shrink(p,s.size);
        else if(s.brace>.5f)p=brace(base,p,s.eye);
        const auto d=(p-base).squared();
        if(d>0.f){
            v[j]=p-s.pivot;
            if(!state)state=1;
        }
        if(chips){
            const auto stain=float(smooth(.002,.156,std::sqrt(d)));
            chips[j]={stain,1.f,1.f,1.f};
            if(stain>.018f)state=2;
        }
    }
    // Preserve the authored normals away from any displaced surface.
    if(!state)return 0;
    std::vector<V> smooth_normals(size);
    for(int j=0;j<indices;j+=3){
        const int a=ix?ix[j]:j;
        const int b=ix?ix[j+1]:j+1;
        const int c=ix?ix[j+2]:j+2;
        const auto area=(v[c]-v[a]).cross(v[b]-v[a]);
        smooth_normals[a]=smooth_normals[a]+area;
        smooth_normals[b]=smooth_normals[b]+area;
        smooth_normals[c]=smooth_normals[c]+area;
    }
    for(int j=0;j<size;++j){
        const auto normal=smooth_normals[j];
        const float q=normal.squared();
        // The area vector can almost vanish in a sharp crease. Avoid a
        // lighting pop when an adjacent face passes the 1 cm² cut-off.
        if(q<=.16e-8f)continue;
        V clean=normal*(1.f/std::sqrt(q));
        if(q<1.96e-8f){
            const auto t=float(smooth(.16e-8,1.96e-8,q));
            clean=n[j]+(clean-n[j])*t;
            const auto f=clean.squared();
            if(f<=1.e-10f)continue;
            clean=clean*(1.f/std::sqrt(f));
        }
        n[j]=clean;
    }
    return state;
}
}
