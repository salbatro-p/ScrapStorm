package com.scrapstorm.rebuild.labtest;

import android.app.Instrumentation;
import android.app.UiAutomation;
import android.content.Context;
import android.content.Intent;
import android.graphics.Bitmap;
import android.os.Build;
import android.os.ParcelFileDescriptor;
import android.os.SystemClock;
import android.provider.Settings;
import android.test.InstrumentationTestCase;
import android.util.Log;
import android.view.InputDevice;
import android.view.KeyEvent;
import android.view.MotionEvent;
import java.io.*;
import java.security.MessageDigest;
import java.util.*;
import org.json.*;

public final class ScrapStormGate extends InstrumentationTestCase {
 static final String TAG="ScrapStormNativeGate",PKG="com.scrapstorm.rebuild.qa",PREFIX="SCRAPSTORM_QA ";
 private UiAutomation ui;private Context ctx;private int pid=0,checks=0,taps=0,swipes=0,shots=0;private long lastActionMs=-1;
 private final TreeSet<String> verified=new TreeSet<>();
 private interface Match { boolean matches(JSONObject f)throws Exception; }
 private void require(boolean pass,String name){checks++;Log.i(TAG,"CHECK "+name+"="+(pass?"PASS":"FAIL"));if(!pass)throw new AssertionError(name);}
 private void log(String k,Object v){Log.i(TAG,k+"="+v);}
 private String shell(String cmd)throws Exception{
   ParcelFileDescriptor p=ui.executeShellCommand(cmd);
   try(InputStream in=new ParcelFileDescriptor.AutoCloseInputStream(p); ByteArrayOutputStream out=new ByteArrayOutputStream()){
     byte[] buf=new byte[8192];int n;while((n=in.read(buf))>0){if(out.size()+n>4_500_000)throw new IOException("bounded log read exceeded");out.write(buf,0,n);}
     return out.toString("UTF-8");
   }
 }
 private int appPid()throws Exception{
   String raw=shell("pidof "+PKG).trim();if(raw.isEmpty())return 0;String token=raw.split("\\s+")[0];return token.matches("[0-9]+")?Integer.parseInt(token):0;
 }
 private List<JSONObject> records()throws Exception{
   if(pid<=0)pid=appPid();
   List<JSONObject> out=new ArrayList<>();if(pid<=0)return out;
   String raw=shell("logcat --pid="+pid+" -d -v brief");
   for(String line:raw.split("\\n")){
     int k=line.indexOf(PREFIX);if(k<0)continue;
     try{out.add(new JSONObject(line.substring(k+PREFIX.length())));}catch(JSONException e){log("TRUNCATED_TELEMETRY",line.substring(0,Math.min(line.length(),96)));}
   }
   return out;
 }
 private JSONObject latest()throws Exception{
   List<JSONObject> rows=records();
   for(int i=rows.size()-1;i>=0;i--){JSONObject o=rows.get(i);if("frame".equals(o.optString("event")))return o;}
   return null;
 }
 private JSONObject awaitFrame(Match predicate,long timeout,String label)throws Exception{
   long until=SystemClock.elapsedRealtime()+timeout;JSONObject last=null;
   while(SystemClock.elapsedRealtime()<until){last=latest();if(last!=null&&predicate.matches(last)){verified.add(label);log("VERIFIED_FRAME",new JSONObject().put("label",label).put("chapter",last.optInt("chapter")).put("state",last.optString("state")).put("screen",last.optString("screen")).put("camera",last.optString("camera")).put("progress",last.optInt("progress")).put("pos",last.optJSONArray("pos")).put("metrics",last.optJSONObject("metrics")));return last;}SystemClock.sleep(450);}
   log("FRAME_TIMEOUT",label+" last="+(last==null?"null":last.toString()));throw new AssertionError(label);
 }
 private void verifyVisibleTitle()throws Exception{
   // The first run captured the Godot splash despite a menu-state event.
   // Require the warm gold New Story button and structured real title surface
   // before any touch. Sampling is at actual device resolution.
   long t0=SystemClock.elapsedRealtime(),until=t0+25000;int best=0;
   while(SystemClock.elapsedRealtime()<until){
    JSONObject f=latest(); if(f==null){SystemClock.sleep(400);continue;}
    if(!"menu".equals(f.optString("state"))){SystemClock.sleep(400);continue;}
    JSONObject button=findButton(f,new String[]{"new_game"},null);
    if(button==null){SystemClock.sleep(400);continue;}
    Bitmap raster=ui.takeScreenshot();if(raster==null){SystemClock.sleep(400);continue;}
    JSONArray vp=f.getJSONArray("viewport");int x=(int)(button.getDouble("x")*raster.getWidth()/vp.getDouble(0)),y=(int)(button.getDouble("y")*raster.getHeight()/vp.getDouble(1));
    int gold=0,total=0;
    for(int dy=-32;dy<=32;dy+=8)for(int dx=-120;dx<=120;dx+=10){
     int c=raster.getPixel(Math.max(0,Math.min(raster.getWidth()-1,x+dx)),Math.max(0,Math.min(raster.getHeight()-1,y+dy)));
     int r=(c>>16)&255,g=(c>>8)&255,b=c&255;total++;if(r>140&&g>85&&r-g>=12&&g-b>=15)gold++;
    }
    raster.recycle();best=Math.max(best,gold);if(gold>total*.35&&f.optLong("engine_frames_drawn")>=2&&!f.optBoolean("world_loaded")){
      log("VISIBLE_MENU",new JSONObject().put("gold",gold).put("samples",total).put("wait_ms",SystemClock.elapsedRealtime()-t0).put("drawn",f.optLong("engine_frames_drawn")));
      require(true,"visible title and no preview sector");return;
    }
    SystemClock.sleep(450);
   }
   log("VISIBLE_MENU_FAIL",best);require(false,"visible title, not splash");
 }
 private JSONObject waitState(String state)throws Exception{return awaitFrame(f->state.equals(f.optString("state")),25000,state);}
 private JSONObject waitScreen(String screen)throws Exception{return awaitFrame(f->screen.equals(f.optString("screen")),18000,"screen:"+screen);}
 private JSONObject findButton(JSONObject frame,String[] actions,Object value)throws Exception{
   JSONArray buttons=frame.optJSONArray("buttons");if(buttons==null)return null;
   for(int i=0;i<buttons.length();i++){JSONObject b=buttons.getJSONObject(i);if(!Arrays.asList(actions).contains(b.optString("a"))||b.optBoolean("d"))continue;if(value==null||String.valueOf(value).equals(String.valueOf(b.opt("v"))))return b;}
   return null;
 }
 private float[] deviceSize()throws Exception{Bitmap b=ui.takeScreenshot();if(b==null)throw new AssertionError("native screenshot unavailable");float[] o={b.getWidth(),b.getHeight()};b.recycle();return o;}
 private float[] point(JSONObject f,JSONObject btn)throws Exception{
   float[] dim=deviceSize();JSONArray vp=f.getJSONArray("viewport");
   return new float[]{(float)(btn.getDouble("x")*dim[0]/vp.getDouble(0)),(float)(btn.getDouble("y")*dim[1]/vp.getDouble(1))};
 }
 private void contact(float x,float y,long hold)throws Exception{
   long down=SystemClock.uptimeMillis();MotionEvent e=MotionEvent.obtain(down,down,MotionEvent.ACTION_DOWN,x,y,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);boolean ok=ui.injectInputEvent(e,true);e.recycle();
   SystemClock.sleep(hold);e=MotionEvent.obtain(down,SystemClock.uptimeMillis(),MotionEvent.ACTION_UP,x,y,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);ok=ui.injectInputEvent(e,true)&&ok;e.recycle();taps++;require(ok,"native tap/hold")
   ;SystemClock.sleep(150);
 }
 private void tap(String action,Object value)throws Exception{tapActions(new String[]{action},value,90);}
 private void tapActions(String[] names,Object value,long hold)throws Exception{
   JSONObject frame=awaitFrame(f->findButton(f,names,value)!=null,16000,"button:"+names[0]);JSONObject btn=findButton(frame,names,value);lastActionMs=frame.optLong("ms",-1);
   float[] xy=point(frame,btn);log("ACTUAL_TOUCH",new JSONObject().put("name",btn.optString("a")).put("value",btn.opt("v")).put("x",xy[0]).put("y",xy[1]).put("hold_ms",hold));contact(xy[0],xy[1],hold);
 }
 private void drag(float sx,float sy,float dx,float dy,long duration,long hold)throws Exception{
   long down=SystemClock.uptimeMillis();MotionEvent e=MotionEvent.obtain(down,down,MotionEvent.ACTION_DOWN,sx,sy,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);boolean ok=ui.injectInputEvent(e,true);e.recycle();
   int steps=12;for(int i=1;i<=steps;i++){SystemClock.sleep(Math.max(8,duration/steps));e=MotionEvent.obtain(down,SystemClock.uptimeMillis(),MotionEvent.ACTION_MOVE,sx+dx*i/steps,sy+dy*i/steps,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);ok=ui.injectInputEvent(e,true)&&ok;e.recycle();}
   if(hold>0)SystemClock.sleep(hold);e=MotionEvent.obtain(down,SystemClock.uptimeMillis(),MotionEvent.ACTION_UP,sx+dx,sy+dy,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);ok=ui.injectInputEvent(e,true)&&ok;e.recycle();swipes++;require(ok,"native drag");
 }
 private double dist(JSONArray a,JSONArray b)throws Exception{return Math.hypot(a.getDouble(0)-b.getDouble(0),a.getDouble(2)-b.getDouble(2));}
 private void waitAbility(String kind,long after)throws Exception{
   long until=SystemClock.elapsedRealtime()+12000;
   while(SystemClock.elapsedRealtime()<until){for(JSONObject o:records()){if("ability".equals(o.optString("event"))&&kind.equals(o.optString("kind"))&&o.optLong("ms")>=after){verified.add("ability:"+kind);log("ABILITY_WITNESS",o);return;}}SystemClock.sleep(350);}
   throw new AssertionError("no real ability event "+kind);
 }
 private void shot(String name)throws Exception{
   Bitmap b=ui.takeScreenshot();require(b!=null,"capture "+name);
   int w=b.getWidth(),h=b.getHeight();long sum=0,sum2=0,n=0,nonblack=0;
   for(int y=0;y<h;y+=12)for(int x=0;x<w;x+=12){int color=b.getPixel(x,y);int l=((color>>16)&255)*3+((color>>8)&255)*6+(color&255);l/=10;sum+=l;sum2+=(long)l*l;n++;if(l>7)nonblack++;}
   double mean=(double)sum/n,variance=(double)sum2/n-mean*mean;require(nonblack>n/10&&variance>20,"nonblank actual raster "+name);
   File directory=ctx.getExternalFilesDir("scrap-qa");if(directory!=null&&!directory.exists())directory.mkdirs();
   ByteArrayOutputStream bytes=new ByteArrayOutputStream();b.compress(Bitmap.CompressFormat.PNG,100,bytes);byte[] png=bytes.toByteArray();
   if(directory!=null){File path=new File(directory,name+".png");try(FileOutputStream f=new FileOutputStream(path)){f.write(png);}log("SHOT_PATH",path.getAbsolutePath());}
   StringBuilder hash=new StringBuilder();for(byte x:MessageDigest.getInstance("SHA-256").digest(png))hash.append(String.format(Locale.US,"%02x",x&255));
   // Native thumbnails can be reconstructed from the lab log even if screenshot artifact download is denied.
   Bitmap small=Bitmap.createScaledBitmap(b,480,Math.max(1,480*h/w),true);ByteArrayOutputStream thumb=new ByteArrayOutputStream();small.compress(Bitmap.CompressFormat.JPEG,53,thumb);small.recycle();b.recycle();
   String enc=android.util.Base64.encodeToString(thumb.toByteArray(),android.util.Base64.NO_WRAP);int parts=(enc.length()+1699)/1700;
   for(int i=0;i<parts;i++)Log.i(TAG,"SHOT64 "+name+" "+(i+1)+"/"+parts+" "+enc.substring(i*1700,Math.min(enc.length(),(i+1)*1700)));
   shots++;log("SCREENSHOT",new JSONObject().put("name",name).put("width",w).put("height",h).put("mean_luma",mean).put("variance",variance).put("sha256_png",hash.toString()).put("thumb_parts",parts));
 }
 private void aimAtGoal()throws Exception{
   JSONObject f=latest();JSONArray pos=f.optJSONArray("pos"),goal=f.optJSONArray("goal"),vp=f.optJSONArray("viewport");
   if(goal==null||goal.length()<3)return;
   double dx=goal.getDouble(0)-pos.getDouble(0),dz=goal.getDouble(2)-pos.getDouble(2);
   double desiredYaw=Math.atan2(-dx,-dz),dyaw=desiredYaw-f.optDouble("yaw");while(dyaw>Math.PI)dyaw-=2*Math.PI;while(dyaw<-Math.PI)dyaw+=2*Math.PI;
   double desiredPitch=Math.atan2(goal.getDouble(1)+0.85-(pos.getDouble(1)+1.62),Math.hypot(dx,dz)),dp=desiredPitch-f.optDouble("pitch");
   float[] dim=deviceSize();float scaleX=(float)(dim[0]/vp.getDouble(0)),scaleY=(float)(dim[1]/vp.getDouble(1));float mx=(float)(-dyaw/.0042*scaleX),my=(float)(-dp/.0042*scaleY);
   int n=Math.max(1,(int)Math.ceil(Math.max(Math.abs(mx),Math.abs(my))/(dim[0]*.18f)));
   for(int i=0;i<n;i++)drag(dim[0]*.65f,dim[1]*.53f,mx/n,my/n,260,0);
   SystemClock.sleep(900);log("AIM_INPUT",new JSONObject().put("yaw_target",desiredYaw).put("pitch_target",desiredPitch).put("dx",mx).put("dy",my));
 }
 public void testNativeEntryAndControls()throws Exception{
   ctx=getInstrumentation().getTargetContext();ui=getInstrumentation().getUiAutomation();
   require("true".equals(Settings.System.getString(ctx.getContentResolver(),"firebase.test.lab")),"disposable Firebase device");
   log("DEVICE",Build.MODEL+" API "+Build.VERSION.SDK_INT);
   Intent launch=ctx.getPackageManager().getLaunchIntentForPackage(PKG);require(launch!=null,"target launch activity");launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);ctx.startActivity(launch);
   try{
    awaitFrame(f->"menu".equals(f.optString("state"))&&!f.optBoolean("world_loaded"),35000,"entry menu");verifyVisibleTitle();shot("01_menu");
    tap("new_game",null);JSONObject loading=awaitFrame(f->Arrays.asList("loading","cinematic","chapter").contains(f.optString("state")),5000,"load or complete");if("loading".equals(loading.optString("state")))shot("01b_loading");awaitFrame(f->"cinematic".equals(f.optString("state"))||"chapter".equals(f.optString("state")),45000,"opening");
    JSONObject intro=latest();
    if("cinematic".equals(intro.optString("state"))){shot("02_opening");tap("cinematic_skip",null);}
    waitState("chapter");shot("03_briefing");tap("chapter_begin",null);JSONObject f=waitState("play");require("fpp".equals(f.optString("camera")),"default first person");shot("04_fpp");
    JSONArray start=f.getJSONArray("pos"),vp=f.getJSONArray("viewport");float[] dim=deviceSize();drag(dim[0]*.08f,dim[1]*.83f,0,-(float)(85*dim[1]/vp.getDouble(1)),320,2100);
    JSONObject after=awaitFrame(x->"play".equals(x.optString("state"))&&dist(x.getJSONArray("pos"),start)>2.5,15000,"actual locomotion");log("WALK_METERS",dist(start,after.getJSONArray("pos")));shot("05_walk");
    tap("camera",null);awaitFrame(x->"tpp".equals(x.optString("camera"))&&x.optDouble("blend",0)>.98,10000,"smooth switch TPP");shot("06_tpp");
    tap("camera",null);awaitFrame(x->"fpp".equals(x.optString("camera"))&&x.optDouble("blend",1)<.02,10000,"switch FPP");
    // Real look gesture and repeated attack holds, no direct state changes.
    for(int attempt=0;attempt<3;attempt++){
     aimAtGoal();JSONObject now=latest();if(now.optInt("progress")>0)break;
     tapActions(new String[]{"attack","attack_hold"},null,1650);waitAbility("arc",lastActionMs);SystemClock.sleep(600);
     JSONObject next=latest();if(next.optInt("progress")>0)break;
    }
    awaitFrame(x->x.optInt("progress")>=1,15000,"actual lock destroyed");shot("07_demolition");
    tap("pulse",null);waitAbility("pulse",lastActionMs);shot("08_pulse");
    // Charge is designed to recover, so retry buttons only when enabled and actual energy sufficient.
    awaitFrame(x->x.optDouble("energy")>=29,20000,"charge recovered");
    tap("shield",null);waitAbility("shield",lastActionMs);shot("09_shield");
    tap("pause",null);waitState("pause");shot("10_pause");
    tap("settings",null);waitScreen("settings");
    tap("language","ar");awaitFrame(x->"ar".equals(x.optString("lang"))&&"settings".equals(x.optString("screen")),15000,"Arabic settings");shot("11_ar_settings");
    tap("settings_back",null);waitState("pause");tap("resume",null);awaitFrame(x->"play".equals(x.optString("state"))&&"ar".equals(x.optString("lang")),15000,"Arabic resume");shot("12_ar_game");
    tap("pause",null);waitState("pause");
    log("PERFORMANCE_SCOPE","native Android process frame windows while actual gameplay; not fixed-path sustained GPU benchmark");
   }finally{log("SUMMARY",new JSONObject().put("checks",checks).put("taps",taps).put("swipes",swipes).put("shots",shots).put("verified",new JSONArray(verified)).put("latest",latest()));}
 }
}
