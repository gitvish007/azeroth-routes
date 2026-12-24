// Render the add-on's north-up walkable meshes as relief maps, offline.
// Build with c++ -O3 -std=c++17 tools/render-interiors.cpp -o render-interiors
// Run ./render-interiors mesh-directory output-directory [map-floor ...]
// FloorArt.lua stores the SAME projection used for the terrain, pins and routes.
#include <algorithm>
#include <array>
#include <climits>
#include <cmath>
#include <cstdint>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <map>
#include <stdexcept>
#include <string>
#include <vector>
namespace fs = std::filesystem;
using namespace std;

constexpr int W=1024, H=512, S=2, NX=W*S, NY=H*S;
constexpr float VW=990, VH=580, pad=21;
struct V { float x,y,z; };
struct Face { V v[6]; float type; };
struct Pt { float x,y; };
struct Color {
    float r,g,b;
    Color operator*(float a)const {return {r*a,g*a,b*a};}
    Color operator+(Color c) const {return {r+c.r,g+c.g,b+c.b};}
};
const Color warm{1,.84,.61}, white{1,1,1};
struct Style {const char* name; Color low, high, rim, cliff;};
const Style ember = {"Ember",{129,74,49},{221,159,90},{255,211,129},{104,54,34}};
const Style keep  = {"Keep", {83,93,117},{199,183,151},{255,225,157},{53,60,86}};
const Style grove = {"Grove",{66,99,84},{203,186,112},{239,226,150},{35,72,67}};
const Style arcane= {"Arcane",{95,80,144},{197,170,205},{255,227,167},{60,48,102}};
Style style(int id,int fi) {
    switch(id) {
        case 389: case 409: case 249: case 229: case 230: case 469:
        case 540: case 542: case 543: case 544: case 565: return ember;
        case 43: case 47: case 48: case 109: case 209: case 269:
        case 309: case 349: case 429: case 534: case 545: case 546:
        case 547: case 548: case 553: case 560: case 568: return grove;
        case 532: return fi>=5?arcane:keep;
        case 509: case 531: case 550: case 552: case 554: case 555:
        case 556: case 557: case 558: case 580: case 585: return arcane;
        default: return keep;
    }
}
float sat(float t){return clamp(t,0.f,1.f);}
template<class T> T mix(T a,T b,float t){return a*(1-t)+b*t;}
float smooth(float t){ t=sat(t); return t*t*(3-2*t); }
float rand2(int x,int y) {
    uint32_t v=uint32_t(x)*0x9e3779b9U + uint32_t(y)*0x85ebca6bU;
    v^=v>>16; v*=0x7feb352dU; v^=v>>15; v*=0x846ca68bU; v^=v>>16;
    return (v>>8)*(1.f/16777216);
}
float noise(float x,float y,float period){
    x/=period; y/=period;
    int i=floor(x),j=floor(y);
    float fx=smooth(x-i), fy=smooth(y-j);
    return mix(mix(rand2(i,j),rand2(i+1,j),fx),mix(rand2(i,j+1),rand2(i+1,j+1),fx),fy)-.5f;
}
// Broken rock and molten fissures share a warped cellular field.
float fracture(float x,float y,float radius,float &facet) {
    int u=floor(x/radius),v=floor(y/radius);
    float dist=1e6f, next=1e6f;
    facet=0;
    for(int j=v-1;j<=v+1;j++) for(int i=u-1;i<=u+1;i++){
        float dx=x-radius*(i+.12f+.76f*rand2(i,j));
        float dy=y-radius*(j+.12f+.76f*rand2(j,i+47));
        float d=dx*dx+dy*dy;
        if(d<dist) {next=dist; dist=d; facet=rand2(i+7,j)-.5f;}
        else if(d<next) next=d;
    }
    return sqrt(next)-sqrt(dist);
}
struct Raster {
    vector<float> z=vector<float>(NX*NY,-1e7f);
    vector<int> mat=vector<int>(NX*NY,0);
    void triangle(V a, V b, V c, int type) {
        auto edge=[](V p,V q,float x,float y) {return (q.x-p.x)*(y-p.y)-(q.y-p.y)*(x-p.x);};
        float area=edge(a,b,c.x,c.y);
        if(abs(area)<1e-6) return;
        int y0=max(0,int(min({a.y,b.y,c.y}))), y1=min(NY-1,int(max({a.y,b.y,c.y})));
        int x0=max(0,int(min({a.x,b.x,c.x}))), x1=min(NX-1,int(max({a.x,b.x,c.x})));
        for(int y=y0;y<=y1;y++) for(int x=x0;x<=x1;x++){
            float u=edge(b,c,x+.5f,y+.5f)/area;
            float v=edge(c,a,x+.5f,y+.5f)/area;
            float w=1-u-v;
            if(min({u,v,w})<-.0001f) continue;
            float h=a.z*u+b.z*v+c.z*w;
            int i=y*NX+x;
            if(h>z[i]) {z[i]=h; mat[i]=type;}
        }
    }
    // Distance to a material edge, in display units. The empty side
    // supplies drop shadows while the inside produces the bevel.
    vector<float> distance(int kind) const {
        vector<float> d(NX*NY);
        for(int i=0;i<NX*NY;i++)
            d[i]=(kind==-1 ? mat[i]!=1 : mat[i]==kind) ? 0 : 200;
        const float step=1.f/S;
        for(int dir:{1,-1}){
            int start=dir==1?NX+1:NX*(NY-1)-2;
            for(int k=0;k<NX*(NY-2)-2;k++){
                int p=start+k*dir, q=p-NX*dir;
                if(d[p]>0) d[p]=min({d[p],d[p-dir]+step,d[q]+step,
                     min(d[q-1],d[q+1])+(step*1.4142f)});
            }
        }
        return d;
    }
};
struct Crop { float left,top,scale; };
struct Bounds {
    float x1=1e4f,y1=1e4f,x2=-1e4f,y2=-1e4f;
    void include(float x,float y){
        x1=min(x1,x); x2=max(x2,x); y1=min(y1,y); y2=max(y2,y);
    }
    Crop fit()const{
        float k=min((VW-2*pad)/(x2-x1),(VH-2*pad)/(y2-y1));
        return {(VW-(x2+x1)*k)*.5f,(VH-(y2+y1)*k)*.5f,k};
    }
};
void check(bool ok,const string& msg){ if(!ok)throw runtime_error(msg); }
struct Floor {
    int id, fi;
    float size;
    Bounds bounds;
    vector<Pt> markers;
    vector<Face> faces;
    explicit Floor(const fs::path& path) {
        ifstream f(path,ios::binary);
        auto read=[&](auto& v){f.read((char*)&v,sizeof v);};
        int count=0;
        read(id); read(fi); read(size); read(count);
        check(f && count>0 && count<1000000 && size>0,"invalid mesh");
        faces.resize(count);
        for(auto& face:faces){
            read(face);
            for(auto& v:face.v) bounds.include(v.x,v.y);
        }
        read(count);
        check(f && count>=0 && count<1000000,"invalid landmarks");
        for(int i=0;i<count;i++){
            Pt p; read(p); bounds.include(p.x,p.y); markers.push_back(p);
        }
        check(bool(f),"truncated mesh "+path.string());
    }
};

using Pixel=array<unsigned char,4>;
unsigned char channel(float a){return (unsigned char)clamp(a+.5f,0.f,255.f);}
void writeTexture(const fs::path& path,const vector<Pixel>& pixels,int w,int h){
    ofstream out(path,ios::binary);
    unsigned char header[18]={0,0,2};
    header[12]=w&255; header[13]=w>>8; header[14]=h&255; header[15]=h>>8;
    header[16]=32; header[17]=8;
    out.write((char*)header,18);
    for(int y=h-1;y>=0;y--) out.write((char*)&pixels[y*w],4*w);
    check(bool(out),"could not write "+path.string());
}

void render(const Floor& f,const Crop& proj,const Style& s,const fs::path& path,ostream& lua){
    Raster r;
    for(auto face:f.faces){
        for(auto& p:face.v){
            p.x=(p.x*proj.scale+proj.left)*NX/VW;
            p.y=(p.y*proj.scale+proj.top)*NY/VH;
        }
        for(int j=2;j<6;j++) r.triangle(face.v[0],face.v[j-1],face.v[j],int(face.type));
    }
    // Keep cartographic details off terrain and away from route nodes.
    auto clear=[&](float x,float y,float w,float h){
        if(x<0 || y<0 || x+w>=VW || y+h>=VH) return false;
        for(int j=y*NY/VH;j<(y+h)*NY/VH;j++)
            for(int i=x*NX/VW;i<(x+w)*NX/VW;i++) if(r.mat[j*NX+i]) return false;
        for(auto p:f.markers){
            float u=p.x*proj.scale+proj.left, v=p.y*proj.scale+proj.top;
            if(u>x-14 && u<x+w+14 && v>y-14 && v<y+h+14) return false;
        }
        return true;
    };
    // The first landmark is the entrance on floors with a portal.
    float label=0;
    if(!f.markers.empty()){
        float x=proj.left+f.markers[0].x*proj.scale, y=proj.top+f.markers[0].y*proj.scale;
        float outward=x<VW/2?-1:1;
        for(float dir:{outward,-outward}){
            for(int d=90;d<=175;d+=5){
                float u=x+dir*d;
                if(clear(u-51,y-17,102,34) && (u<845 || y>115) && (u>185 || y<500)){
                    label=u;
                    break;
                }
            }
            if(label) break;
        }
    }
    lua<<", "<<(clear(886,0,103,105)?"true":"false")
       <<", "<<(clear(0,508,162,71)?"true":"false")<<", "<<label<<"},\n";
    vector<float> levels;
    for(int i=0;i<NX*NY;i++) if(r.mat[i]==1) levels.push_back(r.z[i]);
    check(!levels.empty(),"no walkways");
    sort(levels.begin(),levels.end());
    float low=levels[levels.size()/32], high=levels[levels.size()*31/32];
    float relief=1/max(12.f,high-low);
    bool masonry=s.name==arcane.name || s.name==keep.name || f.id==543 || f.id==540;
    auto outer=r.distance(1), inner=r.distance(-1), empty=r.distance(0);
    auto lava=r.distance(4), water=r.distance(8);
    vector<Pixel> pixels(W*H);
    for(int y=0;y<H;y++) for(int x=0;x<W;x++){
        int center=y*S*NX+x*S;
        if(y<4 || x<2 || x>=W-2 || y>=H-4 || min({outer[center],lava[center],water[center]})>31) continue;
        float px=x+f.id*17, py=y+f.fi*103;
        float grain=rand2(int(px),int(py))-.5f;
        float a=noise(px,py,46), b=noise(px,py,17), c=noise(px,py,7), d=noise(px,py,3);
        float facet;
        float crack=fracture(px+7*b+2*d,py+6*c+1.5f*d,12+4*a,facet);
        float rock=29*a+18*b+17*c+11*d+10*grain+14*facet;
        if(masonry){
            // Stagger the individual blocks; leave irregular patches of wear.
            float row=(py+1.2f*c)/8.5f;
            float col=(px+1.3f*d+8*int(row))/16;
            float joint=min((row-floor(row))*8.5f,(col-floor(col))*16);
            float seams=(joint<.72f ? -22 : joint<1.5f ? 9 : 0);
            rock=.8f*rock+(seams+13*(rand2(floor(col),floor(row))-.5f))*(.74f+b*.55f);
        }
        float fissure=clamp(1.6f-crack,0.f,1.f);
        Color sum{}; float total=0;
        for(int j=0;j<S;j++) for(int k=0;k<S;k++){
            int i=center+j*NX+k;
            int m=r.mat[i];
            Color col{}; float alpha=1;
            if(m==1){
                float h=sat((r.z[i]-low)*relief);
                // The relief comes from the original 3D triangles. Light
                // from northwest, with short shadows under higher decks.
                auto height=[&](int q){
                    return r.mat[q]==1 ? clamp((r.z[q]-r.z[i])*proj.scale/f.size,-6.f,6.f) : 0.f;
                };
                float slope=height(i+4*NX+3)-height(i-4*NX-3);
                float occlusion=max({0.f,height(i-7*NX-4),height(i-3*NX-2)});
                float bevel=clamp((inner[i+NX+1]-inner[i-NX-1])*.6f,-1.f,1.f);
                float edge=sat(1-inner[i]/3.4f);
                float light=slope*6-occlusion*6+bevel*(33*edge+4);
                float joint=10*fissure*(1+1.5f*c);
                float contour=abs(fmod(abs(r.z[i]),5.f)-2.5f);
                col=mix(s.low,s.high,.18f+.74f*h)+warm*(rock+light-joint-22*edge-6*sat(1-6*contour));
                if(inner[i]<1.05f) col=mix(col,s.rim,.52f+.28f*bevel);
                if(lava[i]<13) col=col+Color{78,17,-9}*expf(-lava[i]*.24f);
                if(water[i]<7) col=col+Color{-15,18,25}*expf(-water[i]*.31f);
            } else if(m==4){
                float heat=sat(.42f+b*.59f+c*.48f+grain*.1f+.49f*fissure);
                float shore=expf(-outer[i]*.42f);
                col=mix(Color{137,29,9},Color{255,83,6},heat*1.16f);
                col=col+Color{42,128,38}*sat(2.5f*(heat-.6f)+shore);
                if(empty[i]<1.5f) col=col*.63f;
            } else if(m==8){
                float ripple=noise(px+5*d,py*4+c*7,8);
                col=mix(Color{14,57,87},Color{45,158,166},sat(.44f+a+.7f*b+.35f*ripple));
                col=col+Color{54,69,63}*(expf(-outer[i]*.42f)+.45f*sat(ripple*3-.72f))+white*(grain*6);
            } else {
                float dist=min({outer[i],water[i],lava[i]});
                float rim=dist-1.6f*b-1.1f*c-.7f*grain;
                float shifted=min({outer[i-6*NX-2],water[i-6*NX-2],lava[i-6*NX-2]});
                float bank=1-smooth((rim-5-1.8f*facet)/2.6f);
                float shadow=1-smooth(shifted/23);
                col=s.cliff*(.48f+.34f*bank)+warm*(rock*1.08f-20*fissure);
                float bevel=clamp((outer[i-NX-1]-outer[i+NX+1])*.5f,-1.f,1.f);
                col=col*clamp(1+bevel*.76f,.25f,1.75f);
                if(dist<1.3f) col=Color{34,21,18};
                if(rim>4 && rim<5) col=col+s.rim*(.14f+.11f*bevel);
                col=mix(Color{8,6,10},col,bank);
                if(lava[i]<18) col=col+Color{115,33,4}*expf(-lava[i]*.15f);
                alpha=max(bank,max(.88f*shadow,.76f*(1-smooth(dist/24))));
            }
            sum=sum+col*alpha;
            total+=alpha;
        }
        if(total<.05f) continue;
        sum=sum*(1/total);
        pixels[y*W+x]={channel(sum.b),channel(sum.g),channel(sum.r),channel(total*255/(S*S))};
    }
    writeTexture(path,pixels,W,H);
}

int main(int argc,char** argv){
    if(argc<3){cerr<<"Expected a mesh directory and an output directory\n";return 1;}
    fs::path source=argv[1], out=argv[2];
    fs::create_directories(out/"Interiors");
    map<int,map<int,fs::path>> files;
    for(auto& f:fs::directory_iterator(source)){
        if(f.path().extension()!=".mesh") continue;
        auto key=f.path().stem().string();
        if(argc>3 && find(argv+3,argv+argc,key)==argv+argc) continue;
        files[stoi(key)][stoi(key.substr(key.find('-')+1))]=f.path();
    }
    check(files.size()>0,"no meshes");
    ofstream lua(out/"FloorArt.lua");
    lua<<"-- Generated by tools/render-interiors.cpp. Project normalized coordinates\n"
          "-- onto the 990 x 580 map as offset + position * scale.\n"
          "-- Per floor: x, y, scale, scene, compass, scale bar, entrance label X.\n"
          "AzerothRouteFloorArt = {\n";
    lua.precision(5);
    lua<<fixed;
    for(const auto& [id,group]:files){
        lua<<"    ["<<id<<"] = {\n";
        for(const auto& [fi,filename]:group){
            Floor f(filename);
            auto fit=f.bounds.fit();
            auto s=style(id,fi);
            lua<<"        ["<<fi<<"] = {"<<fit.left<<", "<<fit.top<<", "<<fit.scale
               <<", \""<<s.name<<"\"";
            auto dst=out/"Interiors"/(filename.stem().string()+".tga");
            render(f,fit,s,dst,lua);
        }
        lua<<"    },\n";
    }
    lua<<"}\n";
}
