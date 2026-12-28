package com.scrapstorm.rebuild.labtest;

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
 static final String TAG="ScrapStormNativeGate",PKG="com.scrapstorm.rebuild.qa",PREFIX="SCRAPSTORM_QA ";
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
 private JSONObject newerFrame(long after,String label)throws Exception{
   return awaitFrame(f->f.optLong("ms")>after&&"play".equals(f.optString("state")),8000,label);
 }
 private double wrapAngle(double value){while(value>Math.PI)value-=2*Math.PI;while(value<-Math.PI)value+=2*Math.PI;return value;}
 private void aimAtGoal(double goalHeight)throws Exception{
   for(int i=0;i<6;i++){
    JSONObject f=latest();JSONArray goal=f.optJSONArray("goal");if(goal==null||goal.length()<3)return;
    JSONArray center=new JSONArray().put(goal.getDouble(0)).put(goal.getDouble(1)+goalHeight).put(goal.getDouble(2));
    if(aimStep(f,center))return;
   }
 }
 private void aimAtThread()throws Exception{
   for(int i=0;i<6;i++){
    JSONObject f=latest();JSONArray center=f.optJSONArray("goal_center");
    require(center!=null&&center.length()==3,"exact visible instrument target");
    if(aimStep(f,center))return;
   }
 }
 private boolean aimStep(JSONObject f,JSONArray goal)throws Exception{
   JSONArray pos=f.getJSONArray("camera_pos"),vp=f.getJSONArray("viewport");
   double dx=goal.getDouble(0)-pos.getDouble(0),dz=goal.getDouble(2)-pos.getDouble(2);
   double dyaw=wrapAngle(Math.atan2(-dx,-dz)-f.optDouble("yaw"));
   double dp=Math.atan2(goal.getDouble(1)-pos.getDouble(1),Math.hypot(dx,dz))-f.optDouble("pitch");
   if(Math.abs(dyaw)<.055&&Math.abs(dp)<.04)return true;
   float[] dim=deviceSize();
   double correction=Math.max(1.0,Math.max(Math.abs(dyaw),Math.abs(dp))/.78);
   float mx=(float)(-dyaw/correction/.0042*dim[0]/vp.getDouble(0)),my=(float)(-dp/correction/.0042*dim[1]/vp.getDouble(1));
   drag(dim[0]*.63f,dim[1]*.51f,mx,my,280,0);
   JSONObject next;
   if(f.optInt("chapter")==17){
    JSONObject released=awaitEvent("look_released","index","0",f.optLong("ms")+1,10000);
    next=awaitFrame(o->o.optLong("ms")>released.optLong("ms")&&"play".equals(o.optString("state"))&&o.optInt("look_touch",-2)==-1,12000,"fresh Cinder closed-loop look after release");
   }else next=newerFrame(f.optLong("ms"),"closed-loop look sample");
   log("AIM_INPUT",new JSONObject().put("yaw_error",dyaw).put("pitch_error",dp).put("dx",mx).put("dy",my).put("new_yaw",next.optDouble("yaw")).put("new_pitch",next.optDouble("pitch")));
   return false;
 }
 private boolean tapReady(String action,long hold)throws Exception{
   JSONObject f=latest();if(f==null||!"play".equals(f.optString("state"))||findButton(f,new String[]{action},null)==null)return false;
   tapActions(new String[]{action},null,hold);return true;
 }
 private void handleThreat(boolean nearInstrument)throws Exception{
   JSONObject f=latest();JSONArray enemy=f.optJSONArray("nearest_threat");
   if(enemy==null||enemy.length()<4)return;
   double distance=dist(f.getJSONArray("pos"),enemy);
   if(distance>9.0)return;
   if(f.optDouble("shield_left")<1.0&&f.optDouble("energy")>=24)tapReady("shield",90);
   if(distance<5.2&&latest().optDouble("energy")>=25&&!nearInstrument)tapReady("pulse",90);
   if(nearInstrument && distance>3.5)return;
   for(int k=0;k<3;k++){
    f=latest();enemy=f.optJSONArray("nearest_threat");
    if(enemy==null||enemy.length()<4||dist(f.getJSONArray("pos"),enemy)>8.0)break;
    if(aimStep(f,enemy))break;
   }
   if(latest().optDouble("energy")>=14)tapReady("attack",1000);
 }
 private double goalDistance(JSONObject f)throws Exception{
   JSONArray goal=f.optJSONArray("goal");return goal==null||goal.length()<3?Double.POSITIVE_INFINITY:dist(f.getJSONArray("pos"),goal);
 }
 private boolean afterlightFixture()throws Exception{
   // Only the already disposable Firebase profile created by this same test.
   waitState("play");tap("pause",null);waitState("pause");tap("settings",null);waitScreen("settings");tap("language","en");
   awaitFrame(f->"en".equals(f.optString("lang"))&&"settings".equals(f.optString("screen")),15000,"English restore before arc");
   tap("settings_back",null);waitState("pause");tap("menu",null);waitState("menu");
   File save=new File(ctx.getFilesDir(),"scrapstorm-rebuild-v1.json");
   require(save.isFile(),"existing isolated Godot checkpoint in target filesDir");
   byte[] bytes=new byte[(int)save.length()];
   try(DataInputStream in=new DataInputStream(new FileInputStream(save))){in.readFully(bytes);}
   JSONObject original=new JSONObject(new String(bytes,"UTF-8"));
   require(original.optInt("version")==1,"verified prior QA checkpoint format");
   JSONObject seed=new JSONObject("{\"afterlight_decision\":\"\",\"camera\":\"fpp\",\"chapter\":9,\"difficulty\":1,\"echoes\":{},\"ending\":\"awaken\",\"graphics\":\"performance\",\"haptics\":true,\"harbor_decision\":\"\",\"has_checkpoint\":true,\"language\":\"en\",\"scrap\":22,\"sensitivity\":\"normal\",\"upgrades\":{\"armor\":3,\"battery\":3,\"cannon\":2,\"chronometer\":1,\"conductor\":1,\"shield\":3},\"version\":1,\"volume\":100}");
   File staged=new File(ctx.getFilesDir(),"scrapstorm-afterlight-lab-fixture.pending");
   try(FileOutputStream stream=new FileOutputStream(staged)){stream.write(seed.toString().getBytes("UTF-8"));stream.getFD().sync();}
   require(staged.renameTo(save),"disposable QA legacy completion fixture installed");
   log("AFTERLIGHT_SCOPE","Isolated completed v30 automated-route checkpoint (490 earned scrap); upgrades purchased through production Campaign.buy, 22 remaining; derived fixture SHA256 48e37d6d5552db6461154c6e6acabd62729d488f4f4029edbbf5e17919bbbfcd; no position/progress writes after launch.");
   tap("continue",null);waitScreen("episode");shot("11_episode_offer");
   tap("afterlight_begin",null);
   JSONObject arrival=awaitFrame(f->f.optInt("chapter")==11&&("cinematic".equals(f.optString("state"))||"chapter".equals(f.optString("state"))),60000,"Afterlight actual arrival");
   awaitEvent("load_cpu","sector","5",lastActionMs,8000);
   if("cinematic".equals(arrival.optString("state")))tap("cinematic_skip",null);
   awaitFrame(f->f.optInt("chapter")==11&&"chapter".equals(f.optString("state")),30000,"Afterlight actual briefing");
   shot("12_afterlight_briefing");tap("chapter_begin",null);
   JSONObject start=awaitFrame(f->f.optInt("chapter")==11&&"play".equals(f.optString("state"))&&"fpp".equals(f.optString("camera")),30000,"Afterlight FPP");
   require(findButton(start,new String[]{"thread"},null)!=null,"one actual newly unlocked Thread touch button");
   shot("13_afterlight_fpp");double fps=sampleFPS("afterlight_fpp",5);memoryWitness("afterlight_fpp");
   JSONArray from=start.getJSONArray("pos");
   for(int step=0;step<14;step++){
     JSONObject current=awaitFrame(f->"play".equals(f.optString("state"))&&f.optJSONArray("goal")!=null,15000,"Afterlight route step");
     if(goalDistance(current)<2.8)break;
     handleThreat(false);
     aimAtGoal(.85);
     current=latest();JSONArray vp=current.getJSONArray("viewport");float[] dim=deviceSize();
     long hold=(long)Math.max(180,Math.min(1450,(goalDistance(current)-1.85)/5.3*1000));
     drag(dim[0]*.08f,dim[1]*.85f,0,-(float)(72*dim[1]/vp.getDouble(1)),280,hold);
     newerFrame(current.optLong("ms"),"movement complete");
   }
   JSONObject near=awaitFrame(f->"play".equals(f.optString("state"))&&goalDistance(f)<4.8,15000,"reachable real instrument");
   log("AFTERLIGHT_WALK_METERS",dist(near.getJSONArray("pos"),from));
   require(dist(near.getJSONArray("pos"),from)>12.0,"meaningful movement in new terrain");
   if(near.optBoolean("goal_locked")){tap("pulse",null);awaitEvent("instrument_tuned","index","0",lastActionMs,12000);}
   awaitFrame(f->!f.optBoolean("goal_locked"),10000,"first instrument tuned");
   handleThreat(true);aimAtThread();
   tap("thread",null);waitAbility("thread",lastActionMs);
   JSONObject woven=awaitEvent("thread_completed","target","instrument",lastActionMs,15000);
   require(woven.optInt("index")==0&&woven.optDouble("duration")>=.95,"real sustained Echo Thread completed");
   shot("14_thread_woven");
   JSONObject close=latest();
   if(goalDistance(close)>2.9){JSONArray vp=close.getJSONArray("viewport");float[] dim=deviceSize();drag(dim[0]*.08f,dim[1]*.85f,0,-(float)(56*dim[1]/vp.getDouble(1)),280,450);}
   tap("interact",null);
   awaitFrame(f->f.optInt("chapter")==11&&f.optInt("progress")==1,12000,"signature actually recovered");
   tap("camera",null);awaitFrame(f->"tpp".equals(f.optString("camera"))&&f.optDouble("blend",0)>.98,20000,"Afterlight TPP");
   shot("15_afterlight_tpp");double third=sampleFPS("afterlight_tpp",5);memoryWitness("afterlight_tpp");
   log("AFTERLIGHT_RESULT",new JSONObject().put("functional",true).put("fpp_fps",fps).put("tpp_fps",third));
   tap("camera",null);awaitFrame(f->"fpp".equals(f.optString("camera"))&&f.optDouble("blend",1)<.02,20000,"Afterlight return FPP");
   return fps>=30.0&&third>=30.0;
 }
 private void advanceToGoal(double range,int limit)throws Exception{
   for(int step=0;step<limit;step++){
    JSONObject f=awaitFrame(x->"play".equals(x.optString("state"))&&x.optJSONArray("goal")!=null,10000,"Harbor approach");
    if(goalDistance(f)<range)return;
    handleThreat(false);aimAtGoal(.85);
    f=latest();float[] dim=deviceSize();JSONArray vp=f.getJSONArray("viewport");
    long hold=(long)Math.max(180,Math.min(1350,(goalDistance(f)-range*.55)/5.3*1000));
    drag(dim[0]*.08f,dim[1]*.85f,0,-(float)(70*dim[1]/vp.getDouble(1)),250,hold);
    JSONObject moved=newerFrame(f.optLong("ms"),"Harbor motion");
    require(moved.getJSONArray("pos").getDouble(1)>-.55,"stay on actual harbor deck");
   }
   require(goalDistance(latest())<range,"Harbor destination reached");
 }
 private boolean harborFixture()throws Exception{
   waitState("play");tap("pause",null);waitState("pause");tap("menu",null);waitState("menu");
   File save=new File(ctx.getFilesDir(),"scrapstorm-rebuild-v1.json");
   require(save.isFile(),"real disposable checkpoint before Harbor");
   JSONObject seed=new JSONObject("{\"afterlight_decision\":\"transmit\",\"camera\":\"fpp\",\"chapter\":11,\"difficulty\":1,\"echoes\":{},\"ending\":\"awaken\",\"graphics\":\"performance\",\"haptics\":true,\"harbor_decision\":\"\",\"has_checkpoint\":true,\"language\":\"en\",\"scrap\":93,\"sensitivity\":\"normal\",\"upgrades\":{\"armor\":3,\"battery\":3,\"cannon\":2,\"chronometer\":1,\"conductor\":1,\"shield\":3},\"version\":1,\"volume\":100}");
   File staged=new File(ctx.getFilesDir(),"scrapstorm-harbor-lab-fixture.pending");
   try(FileOutputStream stream=new FileOutputStream(staged)){stream.write(seed.toString().getBytes("UTF-8"));stream.getFD().sync();}
   require(staged.renameTo(save),"disposable completed Afterlight fixture installed");
   log("HARBOR_SCOPE","Actual v31 completed controller route checkpoint (561 earned scrap); 468 paid for production upgrades, 93 remaining; derived fixture SHA256 6bb8868443e36352a6d052efadb748003fa791671410a4fa9f3377e76ca91dbe. No direct poses/progress writes after start, not a whole native campaign.");
   tap("continue",null);waitScreen("archive_review");tap("harbor_begin",null);
   JSONObject arrival=awaitFrame(f->f.optInt("chapter")==13&&("cinematic".equals(f.optString("state"))||"chapter".equals(f.optString("state"))),60000,"Harbor actual arrival");
   awaitEvent("load_cpu","sector","6",lastActionMs,8000);
   if("cinematic".equals(arrival.optString("state")))tap("cinematic_skip",null);
   awaitFrame(f->f.optInt("chapter")==13&&"chapter".equals(f.optString("state")),30000,"Harbor briefing");
   shot("16_harbor_briefing");tap("chapter_begin",null);
   JSONObject start=awaitFrame(f->f.optInt("chapter")==13&&"play".equals(f.optString("state"))&&"fpp".equals(f.optString("camera")),30000,"Harbor FPP");
   require(findButton(start,new String[]{"forge"},null)!=null,"new arc Forge button actually visible");
   shot("17_harbor_fpp");double first=sampleFPS("harbor_fpp",5);
   advanceToGoal(2.85,14);JSONObject near=latest();
   require("span_a".equals(near.optString("goal_forge"))&&!near.optBoolean("forge_survey"),"reached first real unbuilt socket");
   require(dist(start.getJSONArray("pos"),near.getJSONArray("pos"))>15,"meaningful real walk to harbor socket");
   handleThreat(true);aimAtThread();
   tap("forge",null);waitAbility("forge",lastActionMs);awaitEvent("forge_built","socket","span_a",lastActionMs,18000);
   JSONObject ready=awaitFrame(f->"span_a".equals(f.optString("goal_forge"))&&f.optBoolean("forge_survey"),12000,"real bridge ready and far-bank marker");
   require(ready.getJSONArray("pos").getDouble(2)>22,"player actually starts on near bank");
   shot("18_harbor_bridge_ready");advanceToGoal(2.65,10);
   JSONObject far=latest();require(far.getJSONArray("pos").getDouble(2)<14.0&&far.getJSONArray("pos").getDouble(1)>-.55,"normal touchscreen walk crosses actual channel");
   log("HARBOR_CROSSING",new JSONObject().put("from",ready.getJSONArray("pos")).put("to",far.getJSONArray("pos")).put("distance",dist(ready.getJSONArray("pos"),far.getJSONArray("pos"))));
   tap("interact",null);awaitFrame(f->f.optInt("chapter")==13&&f.optInt("progress")==1,12000,"crossing actually verified");
   shot("19_harbor_far_bank");tap("camera",null);awaitFrame(f->"tpp".equals(f.optString("camera"))&&f.optDouble("blend",0)>.98,20000,"Harbor TPP");
   shot("20_harbor_tpp");double third=sampleFPS("harbor_tpp",5);
   tap("camera",null);awaitFrame(f->"fpp".equals(f.optString("camera"))&&f.optDouble("blend",1)<.02,20000,"Harbor return FPP");
   log("HARBOR_RESULT",new JSONObject().put("functional",true).put("fpp_fps",first).put("tpp_fps",third));
   return first>=30.0&&third>=30.0;
 }
 private void legacyNativeEntryAndControls()throws Exception{
   ctx=getInstrumentation().getTargetContext();ui=getInstrumentation().getUiAutomation();
   require("true".equals(Settings.System.getString(ctx.getContentResolver(),"firebase.test.lab")),"disposable Firebase device");
   log("DEVICE",Build.MODEL+" API "+Build.VERSION.SDK_INT);
   Intent launch=ctx.getPackageManager().getLaunchIntentForPackage(PKG);require(launch!=null,"target launch activity");launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);ctx.startActivity(launch);
   try{
    awaitFrame(f->"menu".equals(f.optString("state"))&&!f.optBoolean("world_loaded"),35000,"entry menu");verifyVisibleTitle();shot("01_menu");memoryWitness("title");
    long tapStart=SystemClock.elapsedRealtime();tap("new_game",null);
    JSONObject action=awaitEvent("action","action","new_game",lastActionMs,5000);
    JSONObject loadingEvent=awaitEvent("state","state","loading",action.optLong("ms"),5000);
    log("LOAD_EVENT_DELAY_MS",SystemClock.elapsedRealtime()-tapStart);
    // Record what really happened on the screen, without mistaking periodic frame telemetry for an immediate action event.
    shot("01b_after_loading_event");
    JSONObject loaded=awaitFrame(f->("cinematic".equals(f.optString("state"))||"chapter".equals(f.optString("state")))&&f.optLong("ms")>=loadingEvent.optLong("ms"),45000,"opening");
    log("FIRST_SECTOR_FRAME_MS",loaded.optLong("ms")-loadingEvent.optLong("ms"));awaitEvent("load_cpu","sector","0",loadingEvent.optLong("ms"),8000);memoryWitness("first_sector");
    JSONObject intro=latest();
    if("cinematic".equals(intro.optString("state"))){tap("cinematic_skip",null);}
    waitState("chapter");tap("chapter_begin",null);JSONObject f=waitState("play");require("fpp".equals(f.optString("camera")),"default first person");shot("04_fpp");
    double fppFPS=sampleFPS("fpp",5);memoryWitness("fpp_window");
    JSONArray start=f.getJSONArray("pos"),vp=f.getJSONArray("viewport");float[] dim=deviceSize();
    drag(dim[0]*.08f,dim[1]*.83f,0,-(float)(85*dim[1]/vp.getDouble(1)),320,2100);
    JSONObject after=awaitFrame(x->"play".equals(x.optString("state"))&&dist(x.getJSONArray("pos"),start)>2.5,18000,"actual locomotion");log("WALK_METERS",dist(start,after.getJSONArray("pos")));memoryWitness("after_walk");
    awaitEvent("footfall","played","true",f.optLong("ms"),8000);
    log("CAMERA_TOUCH_BEGIN",SystemClock.elapsedRealtime());tap("camera",null);awaitFrame(x->"tpp".equals(x.optString("camera"))&&x.optDouble("blend",0)>.98&&x.optLong("ms")>lastActionMs,15000,"smooth switch TPP");shot("06_tpp");memoryWitness("tpp");
    double tppFPS=sampleFPS("tpp",5);
    tap("camera",null);awaitFrame(x->"fpp".equals(x.optString("camera"))&&x.optDouble("blend",1)<.02&&x.optLong("ms")>lastActionMs,15000,"switch FPP");shot("07_return_fpp");
    // Exercise actual navigation Back rather than imitating it with the pause button.
    long backMs=latest().optLong("ms");
    shell("input keyevent 4");
    awaitEvent("system_back","state","play",backMs,8000);
    waitState("pause");require(true,"native system back opens pause without process death");
    tap("settings",null);waitScreen("settings");tap("language","ar");awaitFrame(x->"ar".equals(x.optString("lang"))&&"settings".equals(x.optString("screen")),15000,"Arabic settings");shot("08_ar_settings");
    JSONObject localized=awaitEvent("localized_live","lang","ar",lastActionMs,8000);
    require(localized.optInt("visible_markers")>=3&&localized.optInt("matching_markers")==localized.optInt("visible_markers"),"live world marker captions change language");
    require(localized.optString("sample").matches("(?s).*[\\u0600-\\u08FF].*"),"actual live marker text contains Arabic glyphs");
    tap("settings_back",null);waitState("pause");tap("resume",null);awaitFrame(x->"play".equals(x.optString("state"))&&"ar".equals(x.optString("lang")),15000,"Arabic resume");shot("09_ar_game");
    tap("shield",null);waitAbility("shield",lastActionMs);
    tap("attack",null);waitAbility("arc",lastActionMs);
    shot("10_combat_after_arabic");
    boolean arcPerformance=afterlightFixture();
    boolean harborPerformance=harborFixture();
    // A successful interaction is not a performance pass. Enforce a 30 FPS
    // average minimum independently after collecting both perspective witnesses.
    log("PERFORMANCE_SCOPE","two 5-second real gameplay windows; not a sustained thermal benchmark");
    require(fppFPS>=30.0 && tppFPS>=30.0&&arcPerformance&&harborPerformance,"each real view mode in all three sectors meets preliminary 30 FPS");
   }finally{JSONArray scales=new JSONArray();for(JSONObject o:records())if("adaptive_scale".equals(o.optString("event")))scales.put(o);log("ADAPTIVE_SCALE_EVENTS",scales);log("SUMMARY",new JSONObject().put("checks",checks).put("taps",taps).put("swipes",swipes).put("shots",shots).put("verified",new JSONArray(verified)).put("latest",latest()));}
 }


 /** Focused Cinder diagnostic on a disposable Firebase device. The prior
  * checkpoint was earned through production input and shop purchases;
  * no direct position, energy, physics or story writes after launch. */
 private void cinderStatus(String label,JSONObject f)throws Exception{
   require(f!=null,"native telemetry available "+label);
   log("CINDER_ROUTE_STATUS",new JSONObject().put("label",label).put("hp",f.optDouble("hp")).put("energy",f.optDouble("energy")).put("state",f.optString("state")).put("pos",f.optJSONArray("pos")).put("nearest",f.optJSONArray("nearest_threat")).put("shield_left",f.optDouble("shield_left")));
   require("play".equals(f.optString("state"))&&f.optDouble("hp")>0,"alive in actual Cinder gameplay "+label);
 }
 private boolean cinderDry(JSONObject f)throws Exception{
   double z=f.getJSONArray("pos").getDouble(2);
   return z>17.5||(z<2.8&&z>-13.8)||z<-31.4;
 }
 // Inputs only; no damage, resource, enemy, pose, clock or save modifications.
 // Clear nearby threats on dry land rather than stand still while being attacked.
 private void cinderDefend(String label,int rounds)throws Exception{
   for(int i=0;i<rounds;i++){
    JSONObject f=latest();cinderStatus(label+" "+i,f);
    if(!cinderDry(f))return;
    JSONArray threat=f.optJSONArray("nearest_threat");
    if(threat==null||threat.length()<4||dist(f.getJSONArray("pos"),threat)>12.0)return;
    if(f.optDouble("shield_left")<.9&&f.optDouble("energy")>=24)tapReady("shield",90);
    for(int j=0;j<5;j++){
      f=latest();cinderStatus(label+" aim "+j,f);threat=f.optJSONArray("nearest_threat");
      if(threat==null||threat.length()<4||dist(f.getJSONArray("pos"),threat)>12.0)break;
      if(aimStep(f,threat))break;
    }
    f=latest();cinderStatus(label+" action",f);threat=f.optJSONArray("nearest_threat");
    if(threat==null||threat.length()<4)return;
    double d=dist(f.getJSONArray("pos"),threat);
    if(d<5.2&&f.optDouble("energy")>=30)tapReady("pulse",90);
    if(latest().optDouble("energy")>=14)tapReady("attack",650);
    JSONObject next=newerFrame(f.optLong("ms"),"actual Cinder defensive action");
    cinderStatus(label+" after",next);
   }
 }
 private boolean stationaryGround(JSONObject f)throws Exception{
   if(f==null)return false;
   JSONArray p=f.optJSONArray("pos"),v=f.optJSONArray("velocity"),m=f.optJSONArray("touch_move");
   return "play".equals(f.optString("state")) && f.optDouble("hp")>0 &&
      p!=null&&p.length()==3&&p.getDouble(1)>-.25 &&
      v!=null&&v.length()==3&&Math.hypot(v.getDouble(0),v.getDouble(2))<.12 &&
      m!=null&&m.length()==2&&Math.hypot(m.getDouble(0),m.getDouble(1))<.01 &&
      f.optInt("move_touch",-2)==-1;
 }
 // Native input event, not a simulated position. Three synchronous moves
 // avoid multiplying input latency by twelve on an overloaded device.
 private void cinderMove(float sx,float sy,float dx,float dy,long hold)throws Exception{
   long down=SystemClock.uptimeMillis();MotionEvent e=MotionEvent.obtain(down,down,MotionEvent.ACTION_DOWN,sx,sy,0);
   e.setSource(InputDevice.SOURCE_TOUCHSCREEN);boolean ok=ui.injectInputEvent(e,true);e.recycle();
   for(int i=1;i<=3;i++){SystemClock.sleep(25);e=MotionEvent.obtain(down,SystemClock.uptimeMillis(),MotionEvent.ACTION_MOVE,sx+dx*i/3,sy+dy*i/3,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);ok=ui.injectInputEvent(e,true)&&ok;e.recycle();}
   if(hold>0)SystemClock.sleep(hold);
   e=MotionEvent.obtain(down,SystemClock.uptimeMillis(),MotionEvent.ACTION_UP,sx+dx,sy+dy,0);
   e.setSource(InputDevice.SOURCE_TOUCHSCREEN);ok=ui.injectInputEvent(e,true)&&ok;e.recycle();swipes++;
   require(ok,"native Cinder movement and up accepted");log("CINDER_STROKE_DURATION_MS",SystemClock.uptimeMillis()-down);
 }
 private void nativeWaypoint(double x,double z,double tolerance,int maximum)throws Exception{
   for(int i=0;i<maximum;i++){
    JSONObject f=awaitFrame(this::stationaryGround,12000,"Cinder settled before new stroke");
    cinderStatus("walk step "+i,f);
    JSONObject bridge=f.optJSONObject("inertia_state");
    if(cinderDry(f)&&(bridge==null||bridge.optString("held").isEmpty())){
      cinderDefend("dry approach",2);
      f=awaitFrame(this::stationaryGround,12000,"Cinder settled after defense");cinderStatus("dry resumed",f);
    }
    JSONArray p=f.getJSONArray("pos"),vp=f.getJSONArray("viewport");
    double dx=x-p.getDouble(0),dz=z-p.getDouble(2),d=Math.hypot(dx,dz);
    if(d<tolerance){log("CINDER_WALK_TARGET",new JSONObject().put("x",x).put("z",z).put("actual",p).put("stationary",true));return;}
    double yaw=f.optDouble("yaw"),lx=(Math.cos(yaw)*dx-Math.sin(yaw)*dz)/d,lz=(Math.sin(yaw)*dx+Math.cos(yaw)*dz)/d;
    float[] size=deviceSize();
    double power=d<2.5?.30:d<5?.45:d<9?.65:1.0;
    long held=(long)Math.max(45,Math.min(900,(d-tolerance*.45)/(5.3*power)*1000-220));
    // Approach docking near an edge in small strokes. Timing is not used as
    // a position witness; read the actual engine release event and velocity.
    if(d<5.0)held=Math.min(250,held);
    long before=f.optLong("ms");
    cinderMove(size[0]*.08f,size[1]*.83f,(float)(lx*74*power*size[0]/vp.getDouble(0)),(float)(lz*74*power*size[1]/vp.getDouble(1)),held);
    JSONObject released=awaitEvent("move_released","index","0",before+1,10000);
    require(released.optInt("move_touch",-2)==-1&&released.getJSONArray("pos").getDouble(1)>-.25,"actual grounded movement release received");
    JSONObject settled=awaitFrame(o->o.optLong("ms")>released.optLong("ms")&&stationaryGround(o),15000,"Cinder actual grounded stationary after release");
    double brake=dist(released.getJSONArray("pos"),settled.getJSONArray("pos"));
    log("CINDER_BRAKE",new JSONObject().put("from",released.getJSONArray("pos")).put("to",settled.getJSONArray("pos")).put("distance",brake));
    require(brake<1.25,"actual post-release displacement within conservative bound");
   }
   JSONObject finalFrame=awaitFrame(this::stationaryGround,12000,"Cinder final stationary frame");
   JSONArray p=finalFrame.getJSONArray("pos");
   require(Math.hypot(x-p.getDouble(0),z-p.getDouble(2))<tolerance,"actual stationary native waypoint reached");
 }
 // Maintain one actual joystick hold across the real occupied deck; a
 // periodic telemetry sample may be one second old, but the far dry bank
 // has at least 19m of room. Stop after actual confirmed crossing; never
 // infer a crossing from a target tolerance or unheld physical position.
 private JSONObject crossCinderContinuously(String id,double farZ,int expectedProgress)throws Exception{
   JSONObject f=awaitFrame(o->{JSONObject x=o.optJSONObject("inertia_state");return "play".equals(o.optString("state"))&&x!=null&&id.equals(x.optString("held"));},8000,"actual held deck before continuous input "+id);
   cinderStatus("continuous "+id+" start",f);
   JSONArray vp=f.getJSONArray("viewport");float[] size=deviceSize();
   float sx=size[0]*.08f,sy=size[1]*.83f;
   double yaw=f.optDouble("yaw");
   float dx=(float)(Math.sin(yaw)*74*size[0]/vp.getDouble(0)),dy=(float)(-Math.cos(yaw)*74*size[1]/vp.getDouble(1));
   long startMs=f.optLong("ms"),down=SystemClock.uptimeMillis();boolean ok=true;JSONObject reached=null;
   MotionEvent e=MotionEvent.obtain(down,down,MotionEvent.ACTION_DOWN,sx,sy,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);ok=ui.injectInputEvent(e,true);e.recycle();
   try{
    for(int i=1;i<=3;i++){
     SystemClock.sleep(25);e=MotionEvent.obtain(down,SystemClock.uptimeMillis(),MotionEvent.ACTION_MOVE,sx+dx*i/3,sy+dy*i/3,0);
     e.setSource(InputDevice.SOURCE_TOUCHSCREEN);ok=ui.injectInputEvent(e,true)&&ok;e.recycle();
    }
    long expires=SystemClock.elapsedRealtime()+14000;
    while(SystemClock.elapsedRealtime()<expires){
     JSONObject current=latest();
     if(current!=null&&current.optLong("ms")>startMs){
      JSONArray pos=current.optJSONArray("pos");
      JSONObject station=current.optJSONObject("inertia_state").getJSONObject("stations").getJSONObject(id);
      log("CINDER_CONTINUOUS",new JSONObject().put("id",id).put("pos",pos).put("hp",current.optDouble("hp")).put("held",current.optJSONObject("inertia_state").optString("held")).put("crossed",station.optBoolean("crossed")).put("progress",current.optInt("progress")));
      if(pos.getDouble(1)<-.35||Math.abs(pos.getDouble(0))>2.0||!"play".equals(current.optString("state")))break;
      if(pos.getDouble(2)<farZ-.65&&station.optBoolean("crossed")&&current.optInt("progress")==expectedProgress){reached=current;break;}
     }
     SystemClock.sleep(200);
    }
   }finally{
    e=MotionEvent.obtain(down,SystemClock.uptimeMillis(),MotionEvent.ACTION_UP,sx+dx,sy+dy,0);e.setSource(InputDevice.SOURCE_TOUCHSCREEN);ok=ui.injectInputEvent(e,true)&&ok;e.recycle();swipes++;
   }
   require(ok,"all continuous native input events accepted "+id);
   require(reached!=null,"actual objective and far-bank physical crossing "+id);
   awaitEvent("inertia_crossing","id",id,startMs,10000);
   JSONObject released=awaitEvent("move_released","index","0",startMs,10000);
   JSONObject settled=awaitFrame(o->o.optLong("ms")>released.optLong("ms")&&stationaryGround(o),15000,"settled after continuous crossing "+id);
   require(settled.optInt("progress")==expectedProgress,"crossing still recorded after release "+id);
   log("CINDER_CONTINUOUS_RESULT",new JSONObject().put("id",id).put("pos",settled.getJSONArray("pos")).put("brake",dist(settled.getJSONArray("pos"),released.getJSONArray("pos"))));
   return settled;
 }
 private JSONObject cinderStation(JSONObject frame,String id)throws Exception{
   JSONObject state=frame.optJSONObject("inertia_state");
   require(state!=null&&state.optJSONObject("stations")!=null,"read-only native Cinder station telemetry");
   JSONObject station=state.getJSONObject("stations").optJSONObject(id);
   require(station!=null,"actual native station "+id);return station;
 }
 private void faceStation(String id)throws Exception{
   for(int i=0;i<8;i++){
    JSONObject f=latest();JSONArray target=cinderStation(f,id).getJSONArray("target");
    if(aimStep(f,target))return;
   }
   require(false,"native view aligned to "+id);
 }
 private void assistStation(String id)throws Exception{
   JSONObject stopped=awaitFrame(this::stationaryGround,12000,"stationary before aiming "+id);cinderStatus("pre-assist "+id,stopped);faceStation(id);
   JSONObject far=awaitFrame(f->{
    JSONObject state=f.optJSONObject("inertia_state");
    JSONObject station=state==null||state.optJSONObject("stations")==null?null:state.optJSONObject("stations").optJSONObject(id);
    return station!=null&&Math.abs(Math.sin(station.optDouble("phase")))>0.80&&!station.optBoolean("aligned")&&stationaryGround(f);
   },30000,"actual far-from-aligned phase "+id);
   cinderStatus("far phase "+id,far);JSONObject b=findButton(far,new String[]{"inertia"},null);
   require(b!=null,"actual Anchor button available");
   float[] xy=point(far,b);lastActionMs=far.optLong("ms");
   contact(xy[0],xy[1],90);
   awaitEvent("inertia_arm","station",id,lastActionMs,12000);
   JSONObject latched=awaitEvent("ability","station",id,lastActionMs,24000);
   require("inertia".equals(latched.optString("kind"))&&latched.optDouble("hold")>0,"actual latch via same ability path");
   awaitFrame(f->{
    JSONObject state=f.optJSONObject("inertia_state");
    return state!=null&&id.equals(state.optString("held"))&&state.optString("pending").isEmpty();
   },12000,"actual held bridge "+id);
 }
 public void testCinderTimingAndBridge()throws Exception{
   ctx=getInstrumentation().getTargetContext();ui=getInstrumentation().getUiAutomation();
   require("true".equals(Settings.System.getString(ctx.getContentResolver(),"firebase.test.lab")),"disposable Firebase device only");
   log("DEVICE",Build.MODEL+" API "+Build.VERSION.SDK_INT);
   // Actual completed Meridian controller route: 742 earned, 468 spent
   // using Campaign.buy, 274 remaining. SHA exact fixture recorded in docs.
   byte[] seed=android.util.Base64.decode("eyJhZnRlcmxpZ2h0X2RlY2lzaW9uIjoidHJhbnNtaXQiLCJhbmNob3JfYXNzaXN0IjpmYWxzZSwiY2FtZXJhIjoiZnBwIiwiY2hhcHRlciI6MTUsImNpbmRlcl9kZWNpc2lvbiI6IiIsImRpZmZpY3VsdHkiOjEsImVjaG9lcyI6e30sImVuZGluZyI6ImF3YWtlbiIsImZpZWxkX3JlY29yZHMiOnt9LCJncmFwaGljcyI6InBlcmZvcm1hbmNlIiwiaGFwdGljcyI6dHJ1ZSwiaGFyYm9yX2RlY2lzaW9uIjoiYmx1ZXByaW50cyIsImhhc19jaGVja3BvaW50Ijp0cnVlLCJsYW5ndWFnZSI6ImVuIiwibWVyaWRpYW5fZGVjaXNpb24iOiJicm9hZGNhc3QiLCJyZWR1Y2VkX21vdGlvbiI6ZmFsc2UsInJldGljbGUiOiJzdGFuZGFyZCIsInNjcmFwIjoyNzQsInNlbnNpdGl2aXR5Ijoibm9ybWFsIiwidXBncmFkZXMiOnsiYXJtb3IiOjMsImJhdHRlcnkiOjMsImNhbm5vbiI6MiwiY2hyb25vbWV0ZXIiOjEsImNvbmR1Y3RvciI6MSwic2hpZWxkIjozfSwidmVyc2lvbiI6MSwidm9sdW1lIjoxMDB9",android.util.Base64.DEFAULT);
   File save=new File(ctx.getFilesDir(),"scrapstorm-rebuild-v1.json"),staged=new File(ctx.getFilesDir(),"scrapstorm-cinder-lab-fixture.pending");
   try(FileOutputStream stream=new FileOutputStream(staged)){stream.write(seed);stream.getFD().sync();}
   require(staged.renameTo(save),"disposable earned checkpoint installed before launch");
   Intent launch=ctx.getPackageManager().getLaunchIntentForPackage(PKG);require(launch!=null,"target launch activity");launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);ctx.startActivity(launch);
   try{
    awaitFrame(f->"menu".equals(f.optString("state"))&&!f.optBoolean("world_loaded")&&findButton(f,new String[]{"continue"},null)!=null,45000,"actual saved title");
    shot("01_cinder_saved_title");tap("continue",null);waitScreen("meridian_review");tap("cinder_begin",null);
    JSONObject arrival=awaitFrame(f->f.optInt("chapter")==17&&("cinematic".equals(f.optString("state"))||"chapter".equals(f.optString("state"))),60000,"Cinder actual arrival");
    awaitEvent("load_cpu","sector","8",lastActionMs,12000);
    if("cinematic".equals(arrival.optString("state")))tap("cinematic_skip",null);
    waitState("chapter");tap("chapter_begin",null);
    JSONObject start=awaitFrame(f->f.optInt("chapter")==17&&"play".equals(f.optString("state"))&&"fpp".equals(f.optString("camera")),45000,"Cinder actual FPP");
    shot("02_cinder_fpp");double fpsA=sampleFPS("cinder_fpp",5);
    tap("pause",null);waitState("pause");tap("settings",null);waitScreen("settings");tap("settings_comfort",null);
    tap("anchor_assist",true);awaitFrame(f->"settings".equals(f.optString("state"))&&f.optBoolean("anchor_assist"),15000,"actual optional selection saved");
    shot("03_cinder_assist_settings");tap("settings_back",null);waitState("pause");tap("resume",null);waitState("play");
    nativeWaypoint(0.0,18.9,.35,44);cinderDefend("intake approach",4);
    assistStation("intake");
    JSONObject first=crossCinderContinuously("intake",4.0,1);
    shot("04_intake_crossed");
    require(dist(start.getJSONArray("pos"),first.getJSONArray("pos"))>40,"meaningful real traversal");
    tap("camera",null);awaitFrame(f->"tpp".equals(f.optString("camera"))&&f.optDouble("blend",0)>.98,20000,"Cinder actual TPP");
    cinderDefend("middle deck before steady sample",8);cinderStatus("TPP start sample",latest());
    shot("05_cinder_tpp");double fpsB=sampleFPS("cinder_tpp",5);cinderStatus("TPP end sample",latest());
    nativeWaypoint(0.0,-12.0,.35,38);cinderDefend("return approach",4);
    assistStation("return");
    JSONObject second=crossCinderContinuously("return",-30.0,2);
    shot("07_both_crossed");
    tap("camera",null);awaitFrame(f->"fpp".equals(f.optString("camera"))&&f.optDouble("blend",1)<.02,20000,"Cinder actual return FPP");
    log("CINDER_NATIVE_RESULT",new JSONObject().put("functional",true).put("walk_first_m",dist(start.getJSONArray("pos"),first.getJSONArray("pos"))).put("walk_second_m",dist(first.getJSONArray("pos"),second.getJSONArray("pos"))).put("fpp_fps",fpsA).put("tpp_fps",fpsB));
    require(fpsA>=30.0&&fpsB>=30.0,"separate preliminary 30 FPS in both modes");
   }finally{log("CINDER_NATIVE_SUMMARY",new JSONObject().put("checks",checks).put("taps",taps).put("swipes",swipes).put("shots",shots).put("verified",new JSONArray(verified)).put("latest",latest()));}
 }

}
