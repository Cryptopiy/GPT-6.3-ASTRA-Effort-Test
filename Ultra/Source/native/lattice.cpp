// Ridgeway. Co-rotating nodal frame. SI units, +Y up, nose along -Z.
// Global momentum and contact detection belong to Jolt. The reduced mass
// below excites only the internal modes, never a second rigid-body impulse.
#include "lattice.h"
#include <algorithm>
#include <cmath>
namespace rw {
static constexpr int index(int x,int y,int z){return x+5*y+15*z;}
static float sq(float x){return x*x;}
static float clamp(float x,float a,float b){return std::min(b,std::max(a,x));}
float V::norm() const {return std::sqrt(dot(*this));}
V V::limited(float cap) const {return dot(*this)>cap*cap?*this*(cap/norm()):*this;}
static void add(std::vector<float>& out,V v){out.push_back(v.x);out.push_back(v.y);out.push_back(v.z);}
static V read3(const float* p){return {p[0],p[1],p[2]};}

void Lattice::link(int i,int j,float weight,bool axial) {
    V a=nodes[i].x,b=nodes[j].x;
    float l=(a-b).norm(), t=std::abs(a.z+b.z)/length;
    const bool cage=t<.45f;
    const bool rail=(i/5%3==0 && j/5%3==0);
    // Rigid sills and passenger cell, softer front and rear crush boxes.
    float ea=(cage?315000.f:112000.f)*weight*(rail?1.35f:1.f);
    float elastic=cage?.068f:.044f;
    float fail=(cage?.53f:.35f)*(rail?1.25f:1.f);
    beams.push_back({i,j,l,l,ea/l,elastic,fail,0,axial});
}
void Lattice::init(const float* p){
    mass=p[0]; width=p[1]; length=p[2]; low=p[3];
    beams.clear(); contacts.clear(); plastic_work=0;
    float weight=0;
    for(int z=0;z<13;++z)for(int y=0;y<3;++y)for(int x=0;x<5;++x){
        Node& n=nodes[index(x,y,z)];
        n.origin=n.x={(x-2)*width*.24f,low+(p[4+z]-low)*.5f*y,(z-6)*length*(.95f/12)};
        n.v={};
        float w=y==0?1.44f:y==1?1.08f:.66f;
        if(z>=4 && z<=8) w*=1.14f;
        weight+=w;
        // The central tunnel and crossmember fix the six rigid modes to
        // Jolt's moving reference. No outer rail or roof attachment is pinned.
        bool fixed=(y==0 && z>=5 && z<=7 && x>=1 && x<=3) || (y==1 && z==6 && x==2);
        n.inv_mass=fixed?0:1/w;
    }
    for(auto& n:nodes)n.inv_mass*=weight/mass;
    for(int z=0;z<13;++z)for(int y=0;y<3;++y)for(int x=0;x<5;++x){
        int i=index(x,y,z);
        for(int c=0;c<=1;++c)for(int b=-1;b<=1;++b)for(int a=-1;a<=1;++a){
            if(x+a<0||x+a>4||y+b<0||y+b>2||z+c>12) continue;
            int j=index(x+a,y+b,z+c);
            if(i>=j) continue;
            int order=std::abs(a)+std::abs(b)+c;
            // Perimeter rails, paired shear braces and diagonal trusses.
            link(i,j,order==1?1.f:(order==2?.43f:.205f),order==1);
        }
        if(z<11 && (x==0||x==4||y==0))link(i,i+30,.27f,false);
        if(y==0 && (x==0||x==4))link(i,i+10,.22f,false);
    }
}

void Lattice::pulse(const float* p) {
    if(contacts.size()>=4)return;
    Contact c{};
    c.p=read3(p); c.axis=read3(p+3);
    float d=c.axis.norm();
    if(d<.5f)return;
    c.axis=c.axis*(1/d);
    c.speed=clamp(p[6],0,62); c.face=int(p[7]);
    c.half_width=clamp(p[8],0,3); c.half_height=clamp(p[9],0,1.4f);
    // A contact patch has finite supporting area. A post loads fewer rails
    // than a barrier. Closing speed already includes the other body's inertia.
    c.mass=mass*clamp(.27f+.09f*c.half_width,.27f,.44f);
    if(c.face==4) c.mass*=.72f;
    float outer=1e5f;
    for(int i=0;i<N;++i) {
        int x=i%5,y=i/5%3,z=i/15;
        if(c.face==0?z!=0:c.face==1?z!=12:c.face==2?x!=0:c.face==3?x!=4:y!=2)continue;
        V rel=nodes[i].x-c.p;
        float u=c.face<2?rel.x:rel.z, v=c.face==4?rel.x:rel.y;
        float r=sq(std::max(0.f,std::abs(u)-c.half_width)/.49f)
               +sq(std::max(0.f,std::abs(v)-c.half_height)/.40f);
        if(r>4.f)continue;
        float w=std::exp(-1.28f*r);
        c.patch.push_back({i,w});
        if(w>.08f)outer=std::min(outer,rel.dot(c.axis));
    }
    if(outer>100)return;
    c.p=c.p+c.axis*outer;
    contacts.push_back(std::move(c));
}

void Lattice::integrate(float h,V accel,V angular){
    const float ih=1.f/h;
    // In the body frame abrupt deceleration loads the contact patch through
    // a unilateral spring/dashpot. Its finite momentum is spent as the beams
    // bend, flow and fail. No prescribed dent depth or final vertex position.
    for(auto& c:contacts){
        c.age+=h;
        c.travel+=h*c.speed;
        float total=0;
        for(auto s:c.patch) {
            Node& n=nodes[s.node];
            float gap=c.travel-(n.x-c.p).dot(c.axis);
            if(gap<=0)continue;
            float rel=c.speed-n.v.dot(c.axis);
            float impulse=std::max(0.f,h*s.weight*(540000.f*gap+1900.f*rel));
            impulse=std::min(impulse,std::max(0.f,(rel+.48f*gap*ih)/std::max(.001f,n.inv_mass)));
            n.v=n.v+c.axis*(impulse*n.inv_mass);
            total+=impulse;
        }
        c.speed-=total/c.mass;
    }
    contacts.erase(std::remove_if(contacts.begin(),contacts.end(),[](const Contact& c){
        return c.speed<=.10f || c.age>.135f;
    }),contacts.end());
    for(Node& n:nodes) {
        if(!n.inv_mass)continue;
        V r=n.origin;
        V alpha={angular.y*r.z-angular.z*r.y,angular.z*r.x-angular.x*r.z,angular.x*r.y-angular.y*r.x};
        n.previous=n.x;
        n.v=(n.v-(accel+alpha)*h).limited(68.f);
        n.x=n.x+n.v*h;
    }
    for(auto& b:beams){
        if(b.rest<=0)continue;
        b.lambda=0;
        V d=nodes[b.b].x-nodes[b.a].x;
        float len=d.norm(), strain=(len-b.rest)/b.length;
        // Plastic flow changes the *stress-free length* only outside the
        // elastic band. Tensile failure and shear buckling remove constraints.
        float permanent=std::abs(b.rest/b.length-1);
        if(strain>b.failure || (len>b.length*(1.f+b.failure) && strain>.025f)
            || (!b.longitudinal && len<.27f*b.length && permanent>.39f)){
            plastic_work+=.5f*b.stiffness*sq(len-b.rest);
            b.rest=-1;
            continue;
        }
        const float limit=b.yield*(1.f+.48f*permanent)*(strain>0?1.27f:1.f);
        const float excess=std::abs(strain)-limit;
        if(excess>0) {
            const float change=std::copysign(excess*b.length*std::min(.90f,h*405.f),strain);
            const float target=clamp(b.rest+change,(b.longitudinal?.235f:.32f)*b.length,1.55f*b.length);
            plastic_work+=b.stiffness*std::abs((target-b.rest)*(len-b.rest));
            b.rest=target;
        }
    }
    // Contact between adjacent layers of the folded sheet. A torn brace
    // no longer supports tension, but metal cannot pass through the next
    // crossmember. Keep a small residual gap in the co-rotating frame.
    auto separate=[&](int i,int j,float V::*axis) {
        Node& a=nodes[i]; Node& b=nodes[j];
        float gap=(b.origin.*axis-a.origin.*axis)*.19f;
        float error=gap-(b.x.*axis-a.x.*axis);
        float w=a.inv_mass+b.inv_mass;
        if(error<=0||w<=0)return;
        a.x.*axis-=error*a.inv_mass/w;
        b.x.*axis+=error*b.inv_mass/w;
    };
    // Extended PBD. Multipliers live for one sub-step. Reverse each sweep
    // to avoid a systematic left/right steering bias after a centred impact.
    for(int k=0;k<4;++k){
        for(size_t j=0;j<beams.size();++j){
            Beam& b=beams[(k&1)?beams.size()-1-j:j];
            if(b.rest<=0)continue;
            Node& a=nodes[b.a];Node& c=nodes[b.b];
            V d=c.x-a.x;
            float l=d.norm(); if(l<.0001f)continue;
            float alpha=ih*ih/b.stiffness;
            float dl=(b.rest-l-alpha*b.lambda)/(a.inv_mass+c.inv_mass+alpha);
            b.lambda+=dl;
            V corr=d*(dl/l);
            a.x=a.x-corr*a.inv_mass;
            c.x=c.x+corr*c.inv_mass;
        }
        for(int u=0;u<N;++u){
            int i=k%2?N-1-u:u;
            if(i%5<4)separate(i,i+1,&V::x);
            if(i/5%3<2)separate(i,i+5,&V::y);
            if(i<N-15)separate(i,i+15,&V::z);
        }
    }
    for(auto& n:nodes) {
        if(!n.inv_mass)continue;
        // Safety stops on travel keep fractured outer panels on their side
        // of the central cell even in repeat impacts against narrow objects.
        auto r=n.origin;
        V d=n.x-r;
        float depth=.16f+std::abs(r.z)*.42f;
        n.x.x=r.x+clamp(d.x,-.24f-.49f*std::abs(r.x),.24f+.49f*std::abs(r.x));
        n.x.x=clamp(n.x.x,-width*.62f,width*.62f);
        n.x.z=r.z+clamp(d.z,-depth,depth);
        n.x.z=clamp(n.x.z,-length*.51f,length*.51f);
        n.x.y=clamp(n.x.y,low*.57f,r.y+.42f);
        n.v=((n.x-n.previous)*ih).limited(63.f)*(1.f-14.f*h);
    }
}
std::vector<float> Lattice::values() const {
    std::vector<float> out(6,0);
    out.reserve(6+3*N+beams.size());
    out[3]=plastic_work;
    out[5]=float(contacts.size());
    for(const auto& n:nodes){
        out[0]=std::max(out[0],(n.x-n.origin).norm());
        out[4]=std::max(out[4],n.v.norm());
        add(out,n.x);
    }
    for(const auto& b:beams){
        float strain=b.rest<=0?-2:b.rest/b.length-1;
        if(b.rest<=0)out[1]+=1;
        else if(std::abs(strain)>=.02f)out[2]+=1;
        out.push_back(strain);
    }
    return out;
}
std::vector<float> Lattice::save() const {
    std::vector<float> out;
    out.reserve(2+N*6+beams.size()+contacts.size()*150);
    out.push_back(plastic_work);
    for(const auto& n:nodes){add(out,n.x);add(out,n.v);}
    for(const auto& b:beams)out.push_back(b.rest);
    out.push_back(float(contacts.size()));
    for(const auto& c:contacts){
        add(out,c.p);add(out,c.axis);
        out.insert(out.end(),{c.speed,c.mass,c.travel,c.age,float(c.patch.size())});
        for(auto s:c.patch){out.push_back(float(s.node));out.push_back(s.weight);}
    }
    return out;
}
void Lattice::restore(const float* p,int count){
    const float* end=p+count;
    if(count<int(2+N*6+beams.size()))return;
    for(int i=0;i<count;++i)if(!std::isfinite(p[i]))return;
    plastic_work=*p++;
    for(auto& n:nodes){n.x=read3(p);n.v=read3(p+3);p+=6;}
    for(auto& b:beams)b.rest=*p++;
    contacts.clear();
    float num=*p++;
    for(int i=0;i<num && i<4 && end-p>=11;i++) {
        Contact c{};
        c.p=read3(p); c.axis=read3(p+3);
        c.speed=p[6]; c.mass=p[7]; c.travel=p[8]; c.age=p[9];
        float n=p[10]; p+=11;
        if(c.mass<=0 || n>N || n*2>end-p)return;
        for(int j=0;j<n && end-p>=2;j++,p+=2) {
            if(p[0]<0 || p[0]>=N)return;
            c.patch.push_back({int(p[0]),p[1]});
        }
        contacts.push_back(std::move(c));
    }
}
std::vector<float> Lattice::run(int op,const float* p,int count) {
    if(count<0||(!p&&count))return {};
    if(op==0){
        if(count!=17 || p[0]<100||p[1]<1||p[2]<1)return {};
        for(int i=0;i<count;++i)if(!std::isfinite(p[i])|| (i>=4 && p[i]<=p[3]))return {};
        init(p);
        std::vector<float> topology;
        for(auto& b:beams){topology.push_back(float(b.a));topology.push_back(float(b.b));}
        return topology;
    }
    if(mass<=0)return {};
    if(op==1 && count==7){
        float dt=clamp(p[0],.0001f,.033334f);
        int sub=std::max(1,int(std::ceil(dt*480-.0001f)));
        for(int k=0;k<sub;++k)integrate(dt/sub,read3(p+1).limited(34),read3(p+4).limited(19));
    }else if(op==2 && count==10){
        pulse(p);return {};
    }else if(op==3)return save();
    else if(op==4 && count>0)restore(p,count);
    else if(op==6){
        contacts.clear(); plastic_work=0;
        for(auto& n:nodes){n.x=n.origin;n.v={};}
        for(auto& b:beams)b.rest=b.length;
    }else if(op==7 && count==1 && p[0]>100 && p[0]<10000){
        for(auto& n:nodes)n.inv_mass*=mass/p[0];
        mass=p[0];return {};
    }
    return values();
}
}
