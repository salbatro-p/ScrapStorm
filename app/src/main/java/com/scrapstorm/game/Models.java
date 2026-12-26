package com.scrapstorm.game;
import android.content.res.AssetManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.opengl.*;
import java.io.*;
import java.nio.*;
import java.util.*;

class Models {
  static class Mesh { FloatBuffer data; int count,tex,vbo; float[] lo={1e9f,1e9f,1e9f},hi={-1e9f,-1e9f,-1e9f};
    float size(int a){return Math.max(.01f,hi[a]-lo[a]);} }
  final Map<String,Mesh> all=new TreeMap<>(),space=new TreeMap<>(),dungeon=new TreeMap<>(),factory=new TreeMap<>(),station=new TreeMap<>(),furniture=new TreeMap<>(),scrap=new TreeMap<>();
  final List<Mesh> spooky=new ArrayList<>();
  int prog,tex,uM,uF,uT,aP,aT,aS;
  final float[] model=new float[16],mvp=new float[16];

  List<Mesh> find(String key){
    List<Mesh> r=new ArrayList<>();
    for(Map.Entry<String,Mesh> e:all.entrySet()) if(e.getKey().contains(key)) r.add(e.getValue());
    return r;
  }
  List<Mesh> findSpace(String key){
    List<Mesh> r=new ArrayList<>();
    for(Map.Entry<String,Mesh> e:space.entrySet()) if(e.getKey().contains(key)) r.add(e.getValue());
    return r;
  }
  static int texture(AssetManager am,String path) throws IOException{
    Bitmap bm=BitmapFactory.decodeStream(am.open(path)); int[] id=new int[1];
    GLES20.glGenTextures(1,id,0); GLES20.glBindTexture(GLES20.GL_TEXTURE_2D,id[0]);
    GLUtils.texImage2D(GLES20.GL_TEXTURE_2D,0,bm,0); bm.recycle();
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_MIN_FILTER,GLES20.GL_LINEAR);
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_MAG_FILTER,GLES20.GL_LINEAR);
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_WRAP_S,GLES20.GL_CLAMP_TO_EDGE);
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_WRAP_T,GLES20.GL_CLAMP_TO_EDGE);
    return id[0];
  }
  void load(AssetManager am){
    try{
      if(all.isEmpty()) for(String f:am.list("city")) if(f.toLowerCase(Locale.ROOT).endsWith(".obj")) all.put(f.toLowerCase(Locale.ROOT),parse(am.open("city/"+f)));
      int t=texture(am,"city/atlas.png"); for(Mesh m:all.values())m.tex=t;
    }catch(IOException e){all.clear();}
    try{
      if(spooky.isEmpty()) for(String f:am.list("spooky")){
        String n=f.toLowerCase(Locale.ROOT);
        if(n.endsWith(".obj")&&n.matches(".*(tree|grave|lantern|pumpkin|crypt|skull|coffin|shrine|fence|candle|bone|plaque|post|ribcage).*")) spooky.add(parse(am.open("spooky/"+f)));
      }
      int t=texture(am,"spooky/atlas.png"); for(Mesh m:spooky)m.tex=t;
    }catch(IOException e){spooky.clear();}
    try{
      if(space.isEmpty()) for(String f:am.list("space")) if(f.toLowerCase(Locale.ROOT).endsWith(".obj")) space.put(f.toLowerCase(Locale.ROOT),parse(am.open("space/"+f)));
      int t=texture(am,"space/atlas.png"); for(Mesh m:space.values())m.tex=t;
    }catch(IOException e){space.clear();}
    try{
      if(dungeon.isEmpty()) for(String f:am.list("dungeon")) if(f.toLowerCase(Locale.ROOT).endsWith(".obj")) dungeon.put(f.toLowerCase(Locale.ROOT),parse(am.open("dungeon/"+f)));
      int t=texture(am,"dungeon/atlas.png"); for(Mesh m:dungeon.values())m.tex=t;
    }catch(IOException e){dungeon.clear();}
    loadDir(am,"factory",factory); loadDir(am,"station",station); loadDir(am,"furniture",furniture); loadDir(am,"scrap",scrap);
    prog=GLES20.glCreateProgram();
    shader(GLES20.GL_VERTEX_SHADER,"uniform mat4 m;attribute vec3 p;attribute vec2 t;attribute float s;varying vec2 uv;varying float v,f;"
      +"void main(){gl_Position=m*vec4(p,1.0);uv=t;v=s;f=clamp((gl_Position.w-15.0)/75.0,0.0,0.9);}");
    shader(GLES20.GL_FRAGMENT_SHADER,"precision mediump float;uniform sampler2D x;uniform vec3 fog;uniform vec4 lamp;uniform vec3 tint;varying vec2 uv;varying float v,f;"
      +"void main(){float L=mix(1.0,1.0-smoothstep(lamp.z*0.3,lamp.z,distance(gl_FragCoord.xy,lamp.xy)),lamp.w);vec3 o=mix(texture2D(x,uv).rgb*v*tint,fog,f)*(0.05+0.95*L);o=mix(o,o*o*(3.0-2.0*o),0.45);gl_FragColor=vec4(o,1.0);}");
    GLES20.glLinkProgram(prog);
    aP=GLES20.glGetAttribLocation(prog,"p"); aT=GLES20.glGetAttribLocation(prog,"t"); aS=GLES20.glGetAttribLocation(prog,"s");
    uM=GLES20.glGetUniformLocation(prog,"m"); uF=GLES20.glGetUniformLocation(prog,"fog"); uT=GLES20.glGetUniformLocation(prog,"tint");
    // VBO upload: static geometry lives on GPU, no per-frame client buffer upload
    java.util.List<Mesh> allM=new ArrayList<>(); allM.addAll(all.values()); allM.addAll(space.values()); allM.addAll(dungeon.values()); allM.addAll(factory.values()); allM.addAll(station.values()); allM.addAll(furniture.values()); allM.addAll(scrap.values()); allM.addAll(spooky);
    int[] ids=new int[allM.size()]; GLES20.glGenBuffers(ids.length,ids,0);
    for(int i=0;i<allM.size();i++){Mesh me=allM.get(i); me.vbo=ids[i]; me.data.position(0);
      GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER,me.vbo);
      GLES20.glBufferData(GLES20.GL_ARRAY_BUFFER,me.count*24,me.data,GLES20.GL_STATIC_DRAW);}
    GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER,0);
  }
  void loadDir(AssetManager am,String dir,Map<String,Mesh> out){
    try{
      if(out.isEmpty()) for(String f:am.list(dir)) if(f.toLowerCase(Locale.ROOT).endsWith(".obj")) out.put(f.toLowerCase(Locale.ROOT),parse(am.open(dir+"/"+f)));
      int t=texture(am,dir+"/atlas.png"); for(Mesh m:out.values())m.tex=t;
    }catch(Exception e){out.clear();}
  }
  List<Mesh> findIn(Map<String,Mesh> map,String key){
    List<Mesh> r=new ArrayList<>();
    for(Map.Entry<String,Mesh> e:map.entrySet()) if(e.getKey().contains(key)) r.add(e.getValue());
    return r;
  }
  // ---- Merged static geometry: many placed meshes -> one VBO per texture (1 draw call each) ----
  static class Batch{int tex,vbo,count;}
  static class Inst{Mesh mesh;float x,y,z,deg,sx,sy,sz;
    Inst(Mesh m,float x,float y,float z,float deg,float sx,float sy,float sz){mesh=m;this.x=x;this.y=y;this.z=z;this.deg=deg;this.sx=sx;this.sy=sy;this.sz=sz;}}
  List<Batch> buildBatches(List<Inst> insts){
    Map<Integer,List<Float>> byTex=new HashMap<>();
    for(Inst in:insts){
      Mesh me=in.mesh; if(me==null||me.data==null)continue;
      List<Float> out=byTex.computeIfAbsent(me.tex,k->new ArrayList<>());
      double rad=Math.toRadians(in.deg),cos=Math.cos(rad),sin=Math.sin(rad);
      float cx=(me.lo[0]+me.hi[0])/2,cz=(me.lo[2]+me.hi[2])/2;
      FloatBuffer d=me.data;
      for(int i=0;i<me.count;i++){
        float lx=(d.get(i*6)-cx)*in.sx,ly=(d.get(i*6+1)-me.lo[1])*in.sy,lz=(d.get(i*6+2)-cz)*in.sz;
        out.add((float)(in.x+lx*cos+lz*sin)); out.add(in.y+ly); out.add((float)(in.z-lx*sin+lz*cos));
        out.add(d.get(i*6+3)); out.add(d.get(i*6+4)); out.add(d.get(i*6+5));
      }
    }
    List<Batch> batches=new ArrayList<>();
    for(Map.Entry<Integer,List<Float>> e:byTex.entrySet()){
      List<Float> f=e.getValue(); if(f.isEmpty())continue;
      FloatBuffer buf=ByteBuffer.allocateDirect(f.size()*4).order(ByteOrder.nativeOrder()).asFloatBuffer();
      for(float v:f)buf.put(v); buf.position(0);
      Batch b=new Batch(); b.tex=e.getKey(); b.count=f.size()/6;
      int[] id=new int[1]; GLES20.glGenBuffers(1,id,0); b.vbo=id[0];
      GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER,b.vbo);
      GLES20.glBufferData(GLES20.GL_ARRAY_BUFFER,f.size()*4,buf,GLES20.GL_STATIC_DRAW);
      batches.add(b);
    }
    GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER,0);
    return batches;
  }
  void freeBatches(List<Batch> batches){
    if(batches==null)return;
    for(Batch b:batches) if(b.vbo!=0)GLES20.glDeleteBuffers(1,new int[]{b.vbo},0);
    batches.clear();
  }
  void drawBatch(Batch b,float[] vp){
    GLES20.glUniformMatrix4fv(uM,1,false,vp,0); GLES20.glBindTexture(GLES20.GL_TEXTURE_2D,b.tex);
    GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER,b.vbo);
    GLES20.glVertexAttribPointer(aP,3,GLES20.GL_FLOAT,false,24,0);
    GLES20.glVertexAttribPointer(aT,2,GLES20.GL_FLOAT,false,24,12);
    GLES20.glVertexAttribPointer(aS,1,GLES20.GL_FLOAT,false,24,20);
    GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,b.count);
    GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER,0);
  }
  void shader(int type,String src){int s=GLES20.glCreateShader(type);GLES20.glShaderSource(s,src);GLES20.glCompileShader(s);GLES20.glAttachShader(prog,s);}

  static int index(String s,List<float[]> l){int i=Integer.parseInt(s);return i<0?l.size()+i:i-1;}
  static Mesh parse(InputStream in) throws IOException {
    List<float[]> v=new ArrayList<>(),t=new ArrayList<>(),n=new ArrayList<>(),out=new ArrayList<>();
    Mesh m=new Mesh();
    BufferedReader r=new BufferedReader(new InputStreamReader(in));
    for(String line;(line=r.readLine())!=null;){
      String[] p=line.trim().split("\\s+");
      if(p[0].equals("v")||p[0].equals("vt")||p[0].equals("vn")){
        float[] a=new float[3]; for(int i=1;i<p.length&&i<4;i++)a[i-1]=Float.parseFloat(p[i]);
        (p[0].equals("v")?v:p[0].equals("vt")?t:n).add(a);
      } else if(p[0].equals("f")) for(int i=2;i<p.length-1;i++) for(int k:new int[]{1,i,i+1}){
        String[] x=p[k].split("/");
        float[] a=v.get(index(x[0],v));
        float[] uv=x.length>1&&!x[1].isEmpty()?t.get(index(x[1],t)):new float[3];
        float[] q=x.length>2?n.get(index(x[2],n)):new float[]{0,1,0};
        float shade=.55f+.45f*Math.max(0,q[0]*.4f+q[1]*.8f+q[2]*.45f);
        out.add(new float[]{a[0],a[1],a[2],uv[0],1-uv[1],shade});
        for(int j=0;j<3;j++){m.lo[j]=Math.min(m.lo[j],a[j]);m.hi[j]=Math.max(m.hi[j],a[j]);}
      }
    }
    r.close();
    m.count=out.size();
    m.data=ByteBuffer.allocateDirect(m.count*24).order(ByteOrder.nativeOrder()).asFloatBuffer();
    for(float[] f:out)m.data.put(f);
    return m;
  }
  void begin(float red,float green,float blue,float[] lamp){
    GLES20.glUseProgram(prog); GLES20.glBindTexture(GLES20.GL_TEXTURE_2D,tex); GLES20.glUniform3f(uF,red,green,blue); GLES20.glUniform3f(uT,1,1,1); GLES20.glUniform4fv(GLES20.glGetUniformLocation(prog,"lamp"),1,lamp,0);
    for(int i=0;i<8;i++)GLES20.glDisableVertexAttribArray(i);
    GLES20.glEnableVertexAttribArray(aP);GLES20.glEnableVertexAttribArray(aT);GLES20.glEnableVertexAttribArray(aS);
  }
  void end(){GLES20.glDisableVertexAttribArray(aP);GLES20.glDisableVertexAttribArray(aT);GLES20.glDisableVertexAttribArray(aS);}
  void draw(Mesh me,float[] vp,float x,float y,float z,float deg,float sx,float sy,float sz){
    Matrix.setIdentityM(model,0); Matrix.translateM(model,0,x,y,z); Matrix.rotateM(model,0,deg,0,1,0); Matrix.scaleM(model,0,sx,sy,sz);
    Matrix.translateM(model,0,-(me.lo[0]+me.hi[0])/2,-me.lo[1],-(me.lo[2]+me.hi[2])/2);
    Matrix.multiplyMM(mvp,0,vp,0,model,0); GLES20.glUniformMatrix4fv(uM,1,false,mvp,0); GLES20.glBindTexture(GLES20.GL_TEXTURE_2D,me.tex);
    if(me.vbo!=0){GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER,me.vbo);
      GLES20.glVertexAttribPointer(aP,3,GLES20.GL_FLOAT,false,24,0);
      GLES20.glVertexAttribPointer(aT,2,GLES20.GL_FLOAT,false,24,12);
      GLES20.glVertexAttribPointer(aS,1,GLES20.GL_FLOAT,false,24,20);
      GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,me.count);
      GLES20.glBindBuffer(GLES20.GL_ARRAY_BUFFER,0);}
    else{me.data.position(0);GLES20.glVertexAttribPointer(aP,3,GLES20.GL_FLOAT,false,24,me.data);
      me.data.position(3);GLES20.glVertexAttribPointer(aT,2,GLES20.GL_FLOAT,false,24,me.data);
      me.data.position(5);GLES20.glVertexAttribPointer(aS,1,GLES20.GL_FLOAT,false,24,me.data);
      GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,me.count);}
  }
}
