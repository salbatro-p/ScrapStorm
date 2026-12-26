package com.scrapstorm.game;
import android.content.res.AssetManager;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.opengl.*;
import java.io.*;
import java.nio.*;
import java.util.*;
import org.json.*;

/* Animated GLB character with CPU skinning. */
class Actor {
  static class Part { float[] pos,wt,data,ibm,jm; int[] jt,bones; FloatBuffer buf; ShortBuffer idx; int n; }
  static class Chan { int node,path,mul; float[] in,out; }
  final List<Part> parts=new ArrayList<>();
  final List<Chan> walk=new ArrayList<>(),idle=new ArrayList<>();
  float[] rest,local,global; int[] parent,order; float walkLen=1,idleLen=1,minY,height=1; int tex; float posedAt=Float.NaN;
  final float[] model=new float[16],mvp=new float[16],tmp=new float[16];

  static float[] read(JSONObject g,ByteBuffer b,int bin,int a) throws JSONException {
    JSONObject ac=g.getJSONArray("accessors").getJSONObject(a),v=g.getJSONArray("bufferViews").getJSONObject(ac.getInt("bufferView"));
    int ct=ac.getInt("componentType"),n=ac.getInt("count"); String ty=ac.getString("type");
    int k=ty.equals("SCALAR")?1:ty.equals("VEC2")?2:ty.equals("VEC3")?3:ty.equals("VEC4")?4:16;
    int cs=ct==5126||ct==5125?4:ct==5123||ct==5122?2:1,stride=v.optInt("byteStride",k*cs),off=bin+v.optInt("byteOffset",0)+ac.optInt("byteOffset",0);
    boolean norm=ac.optBoolean("normalized"); float[] out=new float[n*k];
    for(int i=0;i<n;i++)for(int c=0;c<k;c++){
      int p=off+i*stride+c*cs; float x;
      if(ct==5126)x=b.getFloat(p); else if(ct==5125)x=b.getInt(p); else if(ct==5123)x=b.getShort(p)&0xffff;
      else if(ct==5121)x=b.get(p)&0xff; else if(ct==5122)x=b.getShort(p); else x=b.get(p);
      out[i*k+c]=norm?x/(ct==5121?255f:ct==5123?65535f:ct==5122?32767f:127f):x;
    }
    return out;
  }
  static int pick(JSONArray an,String... keys) throws JSONException {
    for(String k:keys)for(int i=0;i<an.length();i++)if(an.getJSONObject(i).optString("name").equalsIgnoreCase(k))return i;
    for(String k:keys)for(int i=0;i<an.length();i++)if(an.getJSONObject(i).optString("name").toLowerCase(Locale.ROOT).contains(k))return i;
    return -1;
  }
  static float channels(JSONObject g,ByteBuffer b,int bin,JSONObject an,List<Chan> out) throws JSONException {
    float len=.1f; JSONArray cs=an.getJSONArray("channels"),ss=an.getJSONArray("samplers");
    for(int i=0;i<cs.length();i++){
      JSONObject c=cs.getJSONObject(i),tg=c.getJSONObject("target"),s=ss.getJSONObject(c.getInt("sampler"));
      String pa=tg.getString("path"); if(pa.equals("weights")||!tg.has("node"))continue;
      Chan h=new Chan(); h.node=tg.getInt("node"); h.path=pa.equals("translation")?0:pa.equals("rotation")?1:2;
      h.mul=s.optString("interpolation").equals("CUBICSPLINE")?3:1;
      h.in=read(g,b,bin,s.getInt("input")); h.out=read(g,b,bin,s.getInt("output"));
      len=Math.max(len,h.in[h.in.length-1]); out.add(h);
    }
    return len;
  }
  static byte[] bytes(AssetManager am,String path) throws IOException {
    InputStream in=am.open(path); ByteArrayOutputStream o=new ByteArrayOutputStream(); byte[] t=new byte[65536];
    for(int r;(r=in.read(t))>0;)o.write(t,0,r); in.close(); return o.toByteArray();
  }
  static Actor load(AssetManager am,String path) throws Exception {
    byte[] all=bytes(am,path); JSONObject g; int bin=0;
    if(path.toLowerCase(Locale.ROOT).endsWith(".glb")){
      int jl=ByteBuffer.wrap(all).order(ByteOrder.LITTLE_ENDIAN).getInt(12); bin=20+jl+8; g=new JSONObject(new String(all,20,jl,"UTF-8"));
    } else {
      g=new JSONObject(new String(all,"UTF-8")); all=bytes(am,"actors/"+g.getJSONArray("buffers").getJSONObject(0).getString("uri"));
    }
    ByteBuffer b=ByteBuffer.wrap(all).order(ByteOrder.LITTLE_ENDIAN);
    Actor a=new Actor(); JSONArray nodes=g.getJSONArray("nodes"); int nn=nodes.length();
    a.rest=new float[nn*10]; a.local=new float[nn*10]; a.global=new float[nn*16]; a.parent=new int[nn]; a.order=new int[nn];
    Arrays.fill(a.parent,-1);
    String[] keys={"translation","rotation","scale"}; int[] at0={0,3,7};
    for(int i=0;i<nn;i++){
      JSONObject nd=nodes.getJSONObject(i); float[] d={0,0,0,0,0,0,1,1,1,1};
      for(int k=0;k<3;k++){JSONArray v=nd.optJSONArray(keys[k]); if(v!=null)for(int j=0;j<v.length();j++)d[at0[k]+j]=(float)v.getDouble(j);}
      System.arraycopy(d,0,a.rest,i*10,10);
      JSONArray ch=nd.optJSONArray("children"); if(ch!=null)for(int j=0;j<ch.length();j++)a.parent[ch.getInt(j)]=i;
    }
    int m=0; for(int i=0;i<nn;i++)if(a.parent[i]<0)a.order[m++]=i;
    for(int h=0;h<m;h++)for(int i=0;i<nn;i++)if(a.parent[i]==a.order[h])a.order[m++]=i;
    for(int i=0;i<nn;i++){
      JSONObject nd=nodes.getJSONObject(i);
      if(!nd.has("mesh")||nd.optString("name").toLowerCase(Locale.ROOT).matches(".*(sword|shield|axe|staff|wand|bow|knife|dagger|blade|book|mug|quiver|arrow|throwable).*"))continue;
      JSONArray prims=g.getJSONArray("meshes").getJSONObject(nd.getInt("mesh")).getJSONArray("primitives");
      for(int q=0;q<prims.length();q++){
        JSONObject pr=prims.getJSONObject(q),at=pr.getJSONObject("attributes");
        Part p=new Part(); p.pos=read(g,b,bin,at.getInt("POSITION")); p.n=p.pos.length/3;
        float[] uv=read(g,b,bin,at.getInt("TEXCOORD_0")),nm=read(g,b,bin,at.getInt("NORMAL"));
        if(nd.has("skin")&&at.has("JOINTS_0")){
          JSONObject sk=g.getJSONArray("skins").getJSONObject(nd.getInt("skin")); JSONArray js=sk.getJSONArray("joints");
          p.bones=new int[js.length()]; for(int j=0;j<p.bones.length;j++)p.bones[j]=js.getInt(j);
          p.ibm=read(g,b,bin,sk.getInt("inverseBindMatrices"));
          float[] jj=read(g,b,bin,at.getInt("JOINTS_0")); p.jt=new int[jj.length]; for(int j=0;j<jj.length;j++)p.jt[j]=(int)jj[j];
          p.wt=read(g,b,bin,at.getInt("WEIGHTS_0"));
        } else {
          p.bones=new int[]{i}; p.ibm=new float[16]; Matrix.setIdentityM(p.ibm,0);
          p.jt=new int[p.n*4]; p.wt=new float[p.n*4]; for(int j=0;j<p.n;j++)p.wt[j*4]=1;
        }
        p.jm=new float[p.bones.length*16]; p.data=new float[p.n*6];
        for(int j=0;j<p.n;j++){p.data[j*6+3]=uv[j*2];p.data[j*6+4]=uv[j*2+1];p.data[j*6+5]=.62f+.38f*Math.max(0,nm[j*3]*.4f+nm[j*3+1]*.8f+nm[j*3+2]*.45f);}
        p.buf=ByteBuffer.allocateDirect(p.n*24).order(ByteOrder.nativeOrder()).asFloatBuffer();
        float[] ix=read(g,b,bin,pr.getInt("indices"));
        p.idx=ByteBuffer.allocateDirect(ix.length*2).order(ByteOrder.nativeOrder()).asShortBuffer();
        for(float x:ix)p.idx.put((short)x); p.idx.position(0);
        a.parts.add(p);
      }
    }
    JSONArray an=g.optJSONArray("animations");
    if(an!=null){
      int w=pick(an,"walking_d_skeletons","walking_a","walk"),d=pick(an,"idle");
      if(w>=0)a.walkLen=channels(g,b,bin,an.getJSONObject(w),a.walk);
      if(d>=0)a.idleLen=channels(g,b,bin,an.getJSONObject(d),a.idle);
    }
    a.pose(false,0); float lo=1e9f,hi=-1e9f;
    for(Part p:a.parts)for(int j=0;j<p.n;j++){lo=Math.min(lo,p.data[j*6+1]);hi=Math.max(hi,p.data[j*6+1]);}
    a.minY=lo; a.height=Math.max(.1f,hi-lo);
    JSONObject img=g.getJSONArray("images").getJSONObject(0); Bitmap bm;
    if(img.has("bufferView")){
      JSONObject v=g.getJSONArray("bufferViews").getJSONObject(img.getInt("bufferView"));
      bm=BitmapFactory.decodeByteArray(all,bin+v.optInt("byteOffset",0),v.getInt("byteLength"));
    } else bm=BitmapFactory.decodeStream(am.open("actors/"+img.getString("uri")));
    int[] id=new int[1]; GLES20.glGenTextures(1,id,0); GLES20.glBindTexture(GLES20.GL_TEXTURE_2D,id[0]);
    GLUtils.texImage2D(GLES20.GL_TEXTURE_2D,0,bm,0); bm.recycle();
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_MIN_FILTER,GLES20.GL_LINEAR);
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_MAG_FILTER,GLES20.GL_LINEAR);
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_WRAP_S,GLES20.GL_CLAMP_TO_EDGE);
    GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D,GLES20.GL_TEXTURE_WRAP_T,GLES20.GL_CLAMP_TO_EDGE);
    a.tex=id[0]; return a;
  }
  static void trs(float[] m,float[] p,int o){
    float x=p[o+3],y=p[o+4],z=p[o+5],w=p[o+6],sx=p[o+7],sy=p[o+8],sz=p[o+9];
    m[0]=(1-2*(y*y+z*z))*sx; m[1]=2*(x*y+z*w)*sx; m[2]=2*(x*z-y*w)*sx; m[3]=0;
    m[4]=2*(x*y-z*w)*sy; m[5]=(1-2*(x*x+z*z))*sy; m[6]=2*(y*z+x*w)*sy; m[7]=0;
    m[8]=2*(x*z+y*w)*sz; m[9]=2*(y*z-x*w)*sz; m[10]=(1-2*(x*x+y*y))*sz; m[11]=0;
    m[12]=p[o]; m[13]=p[o+1]; m[14]=p[o+2]; m[15]=1;
  }
  void pose(boolean moving,float time){
    System.arraycopy(rest,0,local,0,rest.length);
    float t=time%(moving?walkLen:idleLen);
    for(Chan c:moving?walk:idle){
      int i=0,last=c.in.length-1; while(i<last-1&&c.in[i+1]<t)i++;
      int j=Math.min(i+1,last);
      float f=c.in[j]>c.in[i]?Math.max(0,Math.min(1,(t-c.in[i])/(c.in[j]-c.in[i]))):0,sign=1;
      int k=c.path==1?4:3,off=c.node*10+(c.path==0?0:c.path==1?3:7),p=(i*c.mul+c.mul/2)*k,q=(j*c.mul+c.mul/2)*k;
      if(k==4){float dot=0;for(int e=0;e<4;e++)dot+=c.out[p+e]*c.out[q+e];if(dot<0)sign=-1;}
      for(int e=0;e<k;e++)local[off+e]=c.out[p+e]*(1-f)+c.out[q+e]*sign*f;
      if(k==4){float len=0;for(int e=0;e<4;e++)len+=local[off+e]*local[off+e];len=(float)Math.sqrt(len);for(int e=0;e<4;e++)local[off+e]/=len;}
    }
    for(int n:order){
      trs(tmp,local,n*10);
      if(parent[n]<0)System.arraycopy(tmp,0,global,n*16,16); else Matrix.multiplyMM(global,n*16,global,parent[n]*16,tmp,0);
    }
    for(Part p:parts)skin(p);
  }
  void skin(Part p){
    for(int k=0;k<p.bones.length;k++)Matrix.multiplyMM(p.jm,k*16,global,p.bones[k]*16,p.ibm,k*16);
    float[] m=p.jm,s=p.pos,d=p.data;
    for(int v=0;v<p.n;v++){
      float x=s[v*3],y=s[v*3+1],z=s[v*3+2],rx=0,ry=0,rz=0;
      for(int e=0;e<4;e++){
        float w=p.wt[v*4+e]; if(w==0)continue; int o=p.jt[v*4+e]*16;
        rx+=w*(m[o]*x+m[o+4]*y+m[o+8]*z+m[o+12]); ry+=w*(m[o+1]*x+m[o+5]*y+m[o+9]*z+m[o+13]); rz+=w*(m[o+2]*x+m[o+6]*y+m[o+10]*z+m[o+14]);
      }
      d[v*6]=rx; d[v*6+1]=ry; d[v*6+2]=rz;
    }
    p.buf.position(0); p.buf.put(d);
  }
  void draw(Models mo,float[] vp,float x,float y,float z,float size,float deg,boolean moving,float time,float[] tint){
    float qt=(float)Math.floor(time*20)/20f; float key=moving?qt:-qt-1; if(key!=posedAt)time=qt; if(key!=posedAt){pose(moving,time);posedAt=key;}
    float s=size/height; GLES20.glUniform3fv(mo.uT,1,tint,0);
    Matrix.setIdentityM(model,0); Matrix.translateM(model,0,x,y,z); Matrix.rotateM(model,0,deg,0,1,0);
    Matrix.scaleM(model,0,s,s,s); Matrix.translateM(model,0,0,-minY,0); Matrix.multiplyMM(mvp,0,vp,0,model,0);
    GLES20.glUniformMatrix4fv(mo.uM,1,false,mvp,0); GLES20.glBindTexture(GLES20.GL_TEXTURE_2D,tex);
    for(Part p:parts){
      p.buf.position(0);GLES20.glVertexAttribPointer(mo.aP,3,GLES20.GL_FLOAT,false,24,p.buf);
      p.buf.position(3);GLES20.glVertexAttribPointer(mo.aT,2,GLES20.GL_FLOAT,false,24,p.buf);
      p.buf.position(5);GLES20.glVertexAttribPointer(mo.aS,1,GLES20.GL_FLOAT,false,24,p.buf);
      GLES20.glDrawElements(GLES20.GL_TRIANGLES,p.idx.capacity(),GLES20.GL_UNSIGNED_SHORT,p.idx);
    }
  }
}
