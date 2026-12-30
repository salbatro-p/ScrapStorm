package com.scrapstorm.reforge.blackoutlab;

import android.app.Instrumentation;
import android.app.ActivityManager;
import android.os.Debug;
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
 static final String TAG="ScrapStormNativeGate",PKG="com.scrapstorm.reforge.blackoutqa",PREFIX="SCRAPSTORM_QA ";
 private UiAutomation ui;private Context ctx;private float[] cachedDeviceSize;private int pid=0,checks=0,taps=0,swipes=0,shots=0;private long lastActionMs=-1;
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
   // Stream lines instead of materializing the full process log on every poll.
   // Diagnostic JPEG chunks and framework logs do not become JSON objects.
   ParcelFileDescriptor descriptor=ui.executeShellCommand("logcat --pid="+pid+" -d -v brief godot:I '*:S'");
   TelemetryDecoder decoder=new TelemetryDecoder();
   try(BufferedReader reader=new BufferedReader(new InputStreamReader(new ParcelFileDescriptor.AutoCloseInputStream(descriptor),"UTF-8"),8192)){
     String line;
     while((line=reader.readLine())!=null){
       String payload=decoder.accept(line);if(payload==null)continue;
       try{out.add(new JSONObject(payload));}catch(JSONException e){/* A clipped record is never used as evidence. */}
     }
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
    JSONArray vp=f.getJSONArray("viewport");
    if(raster.getWidth()<=raster.getHeight() || vp.getDouble(0)<=vp.getDouble(1)){
      log("WAIT_LANDSCAPE",new JSONObject().put("raster",new JSONArray().put(raster.getWidth()).put(raster.getHeight())).put("viewport",vp));
      raster.recycle();SystemClock.sleep(450);continue;
    }
    cachedDeviceSize=new float[]{raster.getWidth(),raster.getHeight()};
    int x=(int)(button.getDouble("x")*raster.getWidth()/vp.getDouble(0)),y=(int)(button.getDouble("y")*raster.getHeight()/vp.getDouble(1));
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
 private JSONObject awaitEvent(String name,String key,String expected,long minMs,long timeout)throws Exception{
   long until=SystemClock.elapsedRealtime()+timeout;
   while(SystemClock.elapsedRealtime()<until){
    for(JSONObject row:records())if(name.equals(row.optString("event"))&&expected.equals(row.optString(key))&&row.optLong("ms")>=minMs){log("EVENT_WITNESS",row);verified.add(name+":"+expected);return row;}
    SystemClock.sleep(150);
   }
   throw new AssertionError("event "+name+" "+expected);
 }
 private JSONObject waitState(String state)throws Exception{return awaitFrame(f->state.equals(f.optString("state")),25000,state);}
 private JSONObject waitScreen(String screen)throws Exception{return awaitFrame(f->screen.equals(f.optString("screen")),18000,"screen:"+screen);}
 private JSONObject findButton(JSONObject frame,String[] actions,Object value)throws Exception{
   JSONArray buttons=frame.optJSONArray("buttons");if(buttons==null)return null;
   for(int i=0;i<buttons.length();i++){JSONObject b=buttons.getJSONObject(i);if(!Arrays.asList(actions).contains(b.optString("a"))||b.optBoolean("d"))continue;if(value==null||String.valueOf(value).equals(String.valueOf(b.opt("v"))))return b;}
   return null;
 }
 private float[] deviceSize()throws Exception{
   // Landscape orientation is fixed by the test. Read the dimensions once rather than allocate a full-screen bitmap on every tap.
   if(cachedDeviceSize==null){Bitmap b=ui.takeScreenshot();if(b==null)throw new AssertionError("native screenshot unavailable");cachedDeviceSize=new float[]{b.getWidth(),b.getHeight()};b.recycle();}
   return cachedDeviceSize;
 }
 private void memoryWitness(String stage)throws Exception{
   Runtime r=Runtime.getRuntime();ActivityManager am=(ActivityManager)ctx.getSystemService(Context.ACTIVITY_SERVICE);
   ActivityManager.MemoryInfo sys=new ActivityManager.MemoryInfo();am.getMemoryInfo(sys);
   Debug.MemoryInfo own=new Debug.MemoryInfo();Debug.getMemoryInfo(own);
   log("MEMORY_WITNESS",new JSONObject().put("stage",stage).put("pid",android.os.Process.myPid()).put("target_pid",pid)
      .put("java_used_kib",(r.totalMemory()-r.freeMemory())/1024).put("java_max_kib",r.maxMemory()/1024)
      .put("native_heap_kib",Debug.getNativeHeapAllocatedSize()/1024).put("own_pss_kib",own.getTotalPss())
      .put("available_kib",sys.availMem/1024).put("system_low_memory",sys.lowMemory));
 }
 private float[] point(JSONObject f,JSONObject btn)throws Exception{
   float[] dim=deviceSize();JSONArray vp=f.getJSONArray("viewport");
   require(dim[0]>dim[1] && vp.getDouble(0)>vp.getDouble(1),"actual native landscape locked");
   require(Math.abs(dim[0]/dim[1]-vp.getDouble(0)/vp.getDouble(1))<.12,"screen and viewport aspect consistent");
   JSONArray safe=f.optJSONArray("safe_rect");
   require(safe!=null && safe.length()==4,"native layout reports safe rectangle");
   double lx=btn.getDouble("x"),ly=btn.getDouble("y");
   require(lx>safe.getDouble(0)&&lx<safe.getDouble(0)+safe.getDouble(2)&&ly>safe.getDouble(1)&&ly<safe.getDouble(1)+safe.getDouble(3),"button center in reported safe UI area");
   float px=(float)(lx*dim[0]/vp.getDouble(0)),py=(float)(ly*dim[1]/vp.getDouble(1));
   float edge=Math.min(dim[0],dim[1])*.13f;
   require(px>edge&&px<dim[0]-edge,"physical left/right navigation guard");
   log("SAFE_TOUCH",new JSONObject().put("name",btn.optString("a")).put("x",px).put("y",py).put("guard_px",edge).put("window",new JSONArray().put(dim[0]).put(dim[1])).put("safe_rect",safe));
   return new float[]{px,py};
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
   for(int y=0;y<h;y+=14)for(int x=0;x<w;x+=14){int color=b.getPixel(x,y);int l=((color>>16)&255)*3+((color>>8)&255)*6+(color&255);l/=10;sum+=l;sum2+=(long)l*l;n++;if(l>7)nonblack++;}
   double mean=(double)sum/n,variance=(double)sum2/n-mean*mean;require(nonblack>n/10&&variance>20,"nonblank actual raster "+name);
   // Native central world ROI avoids reticle, side buttons and bottom notices.
   long centerSum=0,centerN=0,centerLit=0;int centerMax=0;
   for(int y=(int)(h*.57);y<(int)(h*.75);y+=6)for(int x=(int)(w*.31);x<(int)(w*.58);x+=6){
    int rgb=b.getPixel(x,y),r=(rgb>>16)&255,g=(rgb>>8)&255,bl=rgb&255;int l=(3*r+6*g+bl)/10;
    centerSum+=l;centerN++;if(l>10)centerLit++;centerMax=Math.max(centerMax,Math.max(r,Math.max(g,bl)));
   }
   double centerMean=(double)centerSum/Math.max(1,centerN),centerLitFraction=(double)centerLit/Math.max(1,centerN);
   if(name.contains("deep_")&&name.endsWith("_off"))require(centerMax<=2,"optical blackout native world ROI "+name);
   if(name.contains("deep_")&&name.endsWith("_on"))require(centerMean>=8&&centerLitFraction>=.15,"lamp visibly reveals native world ROI "+name);
   log("OPTICAL_ROI",new JSONObject().put("name",name).put("count",centerN).put("max_channel",centerMax).put("mean_luma",centerMean).put("fraction_luma_gt10",centerLitFraction));

   // This diagnostic captures only a native scaled witness, to avoid holding and
   // PNG-encoding multiple full-size bitmaps inside the instrumented game process.
   Bitmap small=Bitmap.createScaledBitmap(b,640,Math.max(1,640*h/w),true);b.recycle();
   ByteArrayOutputStream thumb=new ByteArrayOutputStream();small.compress(Bitmap.CompressFormat.JPEG,64,thumb);small.recycle();
   byte[] image=thumb.toByteArray();StringBuilder hash=new StringBuilder();for(byte x:MessageDigest.getInstance("SHA-256").digest(image))hash.append(String.format(Locale.US,"%02x",x&255));
   String enc=android.util.Base64.encodeToString(image,android.util.Base64.NO_WRAP);int parts=(enc.length()+1699)/1700;
   for(int i=0;i<parts;i++)Log.i(TAG,"SHOT64 "+name+" "+(i+1)+"/"+parts+" "+enc.substring(i*1700,Math.min(enc.length(),(i+1)*1700)));
   shots++;log("SCREENSHOT",new JSONObject().put("name",name).put("native_width",w).put("native_height",h).put("thumb_width",640).put("mean_luma",mean).put("variance",variance).put("sha256_jpeg",hash.toString()).put("thumb_parts",parts));
 }
 private double sampleFPS(String label,long seconds)throws Exception{
   JSONObject first=latest();require(first!=null,"first render sample "+label);long start=first.optLong("ms"),frames=first.optLong("engine_frames_drawn");
   JSONObject last=awaitFrame(f->"play".equals(f.optString("state"))&&f.optLong("ms")>=start+seconds*1000,seconds*1000+12000,"steady "+label);
   double fps=(last.optLong("engine_frames_drawn")-frames)*1000.0/(last.optLong("ms")-start);
   log("ACTUAL_FRAME_RATE",new JSONObject().put("label",label).put("fps",fps).put("elapsed_ms",last.optLong("ms")-start).put("rendered_frames",last.optLong("engine_frames_drawn")-frames).put("metrics",last.optJSONObject("metrics")).put("scale",last.optDouble("scale_3d")));
   return fps;
 }

 private String digest(File file)throws Exception{
  if(!file.exists())return "absent";
  MessageDigest md=MessageDigest.getInstance("SHA-256");
  try(InputStream in=new FileInputStream(file)){byte[] b=new byte[8192];int n;while((n=in.read(b))!=-1)md.update(b,0,n);}
  StringBuilder out=new StringBuilder();for(byte v:md.digest())out.append(String.format(Locale.US,"%02x",v&255));return out.toString();
 }
 private void stage(int chapter)throws Exception{
  tap("developer_menu",null);waitScreen("developer_stages");int page=(chapter-1)/8;
  for(int i=1;i<=page;i++){final int pageIndex=i;tap("developer_page",i);awaitFrame(f->findButton(f,new String[]{"developer_stage"},Math.min(21,pageIndex*8))!=null,10000,"page "+i);}
  tap("developer_stage",chapter-1);
  awaitFrame(f->"chapter".equals(f.optString("state"))&&f.optInt("chapter")==chapter,55000,"briefing "+chapter);
  tap("chapter_begin",null);
  awaitFrame(f->"play".equals(f.optString("state"))&&f.optInt("chapter")==chapter,25000,"play "+chapter);
 }
 private void leave()throws Exception{
  tap("pause",null);waitState("pause");tap("menu",null);waitState("menu");
 }
 public void testModulePhysicalAcceptance()throws Exception{
  ctx=getInstrumentation().getTargetContext();ui=getInstrumentation().getUiAutomation();
  require("true".equals(Settings.System.getString(ctx.getContentResolver(),"firebase.test.lab")),"disposable Firebase device only");
  require(ctx.getPackageManager().getPackageInfo(PKG,0).versionCode==81,"exact version 81");
  log("DEVICE",Build.MODEL+" API "+Build.VERSION.SDK_INT);
  File save=new File(ctx.getFilesDir(),"scrapstorm-rebuild-v1.json");
  String original=digest(save);
  Intent launch=ctx.getPackageManager().getLaunchIntentForPackage(PKG);require(launch!=null,"target launch activity");launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);ctx.startActivity(launch);
  try{
   waitState("menu");verifyVisibleTitle();shot("01_menu");
   stage(1);JSONObject f=waitState("play");
   require(findButton(f,new String[]{"magnet"},null)==null,"removed SALVAGE");
   require(findButton(f,new String[]{"power_next"},null)==null,"no selector until second module acquired");
   JSONObject dash=findButton(f,new String[]{"sprint"},null);require(dash!=null&&dash.getDouble("x")>f.getJSONArray("viewport").getDouble(0)/2,"DASH right");
   double fpp=sampleFPS("chapter_1_fpp",5);
   tap("flight",null);awaitEvent("action","action","flight",lastActionMs,8000);shot("02_flight");
   tap("camera",null);awaitFrame(x->"tpp".equals(x.optString("camera"))&&x.optDouble("blend")>.98,15000,"TPP");
   double tpp=sampleFPS("chapter_1_tpp",5);shot("03_tpp");
   tap("camera",null);awaitFrame(x->"fpp".equals(x.optString("camera"))&&x.optDouble("blend")<.02,15000,"return FPP");
   leave();require(original.equals(digest(save)),"chapter QA left story save unchanged");
   stage(9);
   tap("camera",null);awaitFrame(x->"tpp".equals(x.optString("camera"))&&x.optDouble("blend")>.98,15000,"chapter 9 TPP");
   tap("attack",null);waitAbility("arc",lastActionMs);
   JSONObject strikePose=awaitEvent("cast_peak","kind","arc",lastActionMs,8000);
   require(strikePose.optDouble("right_y")>1.15&&strikePose.optDouble("right_z")<-.22&&strikePose.optDouble("left_y")<strikePose.optDouble("right_y")-.15,"TPP Strike raises real right arm");
   for(int i=0;i<4;i++){tap("power_next",null);awaitEvent("action","action","power_next",lastActionMs,8000);SystemClock.sleep(850);}
   tap("attack",null);waitAbility("plasma",lastActionMs);
   JSONObject plasmaPose=awaitEvent("cast_peak","kind","plasma",lastActionMs,8000);
   require(plasmaPose.optDouble("right_y")>1.15&&plasmaPose.optDouble("left_y")>1.12&&plasmaPose.optDouble("right_z")<-.22&&plasmaPose.optDouble("left_z")<-.18&&plasmaPose.optDouble("separation")>.15,"TPP Plasma raises both real arms");shot("04_plasma");
   double moduleFPS=sampleFPS("chapter_9_after_modules",5);leave();
   require(original.equals(digest(save)),"chapter 9 QA left story save unchanged");
   stage(6);
   awaitFrame(x->x.optBoolean("optical_blackout")&&!x.optBoolean("lamp_on"),12000,"chapter 6 starts in optical blackout");
   shot("05_deep_fpp_off");
   tap("lamp",null);awaitEvent("action","action","lamp",lastActionMs,8000);
   awaitFrame(x->x.optBoolean("lamp_on")&&!x.optBoolean("optical_blackout"),10000,"FPP actual lamp on");
   shot("06_deep_fpp_on");double deepFpp=sampleFPS("chapter_6_lit_fpp",5);
   tap("camera",null);awaitFrame(x->"tpp".equals(x.optString("camera"))&&x.optDouble("blend")>.98,15000,"deep TPP");
   tap("lamp",null);awaitFrame(x->x.optBoolean("optical_blackout")&&!x.optBoolean("lamp_on"),10000,"TPP optical blackout");
   shot("07_deep_tpp_off");
   tap("lamp",null);awaitFrame(x->x.optBoolean("lamp_on")&&!x.optBoolean("optical_blackout"),10000,"TPP actual lamp on");
   shot("08_deep_tpp_on");double deepTpp=sampleFPS("chapter_6_lit_tpp",5);
   leave();require(original.equals(digest(save)),"all developer stages left story save unchanged");
   log("PERFORMANCE_SCOPE","five five-second windows: chapter 1 FPP/TPP, chapter 9 after modules, chapter 6 lamp FPP/TPP; not thermal validation");
   require(fpp>=30&&tpp>=30&&moduleFPS>=30&&deepFpp>=30&&deepTpp>=30,"preliminary 30 FPS across all five physical windows");
  }finally{
   log("MODULE_NATIVE_SUMMARY",new JSONObject().put("checks",checks).put("taps",taps).put("shots",shots).put("verified",new JSONArray(verified)).put("latest",latest()));
  }
 }
}
