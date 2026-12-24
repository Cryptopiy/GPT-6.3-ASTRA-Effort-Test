#pragma once
#include <array>
#include <vector>
namespace rw {
struct V {
    float x=0,y=0,z=0;
    V operator+(V b) const {return {x+b.x,y+b.y,z+b.z};}
    V operator-(V b) const {return {x-b.x,y-b.y,z-b.z};}
    V operator*(float s) const {return {x*s,y*s,z*s};}
    float dot(V b) const {return x*b.x+y*b.y+z*b.z;}
    float norm() const;
    V limited(float cap) const;
};
struct Node { V origin, x, v, previous; float inv_mass=0; };
struct Beam {
    int a,b;
    float length, rest, stiffness, yield, failure;
    float lambda=0;
    bool longitudinal=false;
};
struct Contact {
    V p, axis;
    float speed, mass, half_width, half_height, travel=0, age=0;
    int face;
    struct Sample {int node; float weight;};
    std::vector<Sample> patch;
};
class Lattice {
    static constexpr int N=195;
    std::array<Node,N> nodes{};
    std::vector<Beam> beams;
    std::vector<Contact> contacts;
    float mass=0, width=0, length=0, low=0, plastic_work=0;
    void init(const float*);
    void link(int,int,float,bool);
    void pulse(const float*);
    void integrate(float,V,V);
    std::vector<float> values() const;
    std::vector<float> save() const;
    void restore(const float*,int);
public:
    // 0 build, 1 advance, 2 load contact, 3 checkpoint, 4 restore,
    // 5 read, 6 straighten, 7 change curb weight.
    std::vector<float> run(int op,const float *data,int size);
};
}
