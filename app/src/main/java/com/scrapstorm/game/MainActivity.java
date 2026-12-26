package com.scrapstorm.game;
import android.app.Activity;
import android.app.AlertDialog;
import android.graphics.drawable.GradientDrawable;
import android.graphics.Typeface;
import javax.microedition.khronos.egl.EGL10;
import javax.microedition.khronos.egl.EGLDisplay;
import android.opengl.*;
import android.os.Bundle;
import android.view.*;
import android.widget.*;
import java.nio.*;
import java.util.*;
import javax.microedition.khronos.egl.EGLConfig;
import javax.microedition.khronos.opengles.GL10;

public class MainActivity extends Activity implements GLSurfaceView.Renderer {
  static class Block { float x,y,z,vx,vy,vz,life,size,win; boolean loose,barrel,thrown; float[] c; Models.Mesh mesh; int tower=-1; float rot; boolean still; int kind;
    Block(float x,float y,float z,float[] c){this.x=x;this.y=y;this.z=z;this.c=c;} }
  final List<Block> blocks=new ArrayList<>(),shots=new ArrayList<>(),parts=new ArrayList<>(),booms=new ArrayList<>(),far=new ArrayList<>();
  final Random rnd=new Random();
  final Models models=new Models(); final Models.Mesh[] towers=new Models.Mesh[25];
  final boolean[] broken=new boolean[25]; final int[] height=new int[25];
  final List<Block> decor=new ArrayList<>(); float unit=1.3f;
  final int[] top=new int[16384]; final List<Block> foes=new ArrayList<>(); Block boss; int hp,kills,chapter,said; float spawnT,storyT,radioT; TextView radio; String line=""; float goalP; boolean skyOpen; final float[][] stars=new float[240][]; final List<Block> ghosts=new ArrayList<>(); float ghostT,beatT,whisperT,near=99,alive,dark; int vw,vh,uL; final float[] lamp=new float[4],shadow={.17f,.15f,.21f};
  int lang; boolean musicOn=true,shown; volatile boolean paused; FrameLayout controls; TextView strikeBtn; int strikeShown=-1; float boltT; final float[][] bolt=new float[18][3]; final float[] zap={.75f,.92f,1f}; final List<Block> graves=new ArrayList<>();
  TextView shieldBtn,slowBtn,meteorBtn,dashBtn; volatile boolean meteorOn,dashOn; float dashCd,dashT,bossPhaseT; int bossPhase,xp,heroLv,questKills,questIdx; final List<float[]> dmgNums=new ArrayList<>(); float meteorCd; volatile boolean shieldOn,slowOn; float shieldT,slowT,shieldCd,slowCd; int cdKey=-1,dashShown=-1,world,cleared,shards; boolean npcSaid; int npcLine; float npcCd; Block villain; int coins,paid,gProg,gM,gP,gS,gC; final int[] up=new int[4]; final float[] black={0,0,0}; Actor minion,warrior,srogue,smage; final List<Block> orbs=new ArrayList<>(); final Actor[] npcs=new Actor[5]; int actorCount; String actorError="";
  // v18: difficulty, boss balance, dynamic-light timers, district signs, side-quest chain stats
  int diff=1,silenceCycle=-1,killsTotal,demolishedTotal,questBase,visitedMask,districtSeen; float bossMax=1,villainMax=1,muzzleT,lightT,audioT,staticT; int prevHp=999; boolean bossIntroPending,villainIntroDone;
  final List<float[]> lampPts=new ArrayList<>();
  static final float[] DIFF_HP={.7f,1f,1.45f},DIFF_DMG={.6f,1f,1.4f},DIFF_OUT={1.25f,1f,.85f};
  float bossHpMul(){return DIFF_HP[Math.max(0,Math.min(2,diff))];}
  float bossDmgMul(){return DIFF_DMG[Math.max(0,Math.min(2,diff))];}
  String diffName(){return L(new String[]{"ساهلة","عادية","صعيبة"}[diff],new String[]{"Easy","Normal","Hard"}[diff]);} final float[] teal={.1f,.7f,.72f},slowFog={.12f,.25f,.6f};
  static final int[] TYPE={0,1,2,0,4,5,3,2,6,2},GOAL={15,8,25,35,45,8,60,35,20,45};
  static final String[] TITLES={"الوعد","أول نجمة","قفل الصدأ","المحاولة 12","العنابر","صوتك أنت","ليلة الأقفال","قفل الصمت","المحاولة صفر","القبطان"},STORY={
    "300 عام وسقف من حديد فوق المدينة، وحتى واحد ما شاف نجمة. نورا كترسم نجوم ما عمرها شافتها. شعلاتك بآخر شرارة وسولاتك: «توعدني نشوف وحدة؟»",
    "ملي طاح أول برج، السقف تشقق ولمعات نجمة. ولكن «الأقفال» فاقو وطلقو الحراس. نورا ولات صوتك فالراديو.",
    "حارس القفل اللول، «الصدأ»، ضحك: «السقف ماشي حبس. سول راسك: شحال من مرة وعدتيها؟»",
    "لقيتي فذراعك 11 خط محفورين. زيز، درون قديم ولا معاكم، قال: «هادي المرة 12. كل مرة توصل... شي واحد كيمسحك.»",
    "تحت المدينة لقيتي عنبر بارد. 11 صندوق محلولين وخاويين، وعلى كل واحد رقم محاولة. من وراك شي حاجة كتجر رجليها... وطفا الضو.",
    "كيهمسو بصوتك: «توعدني نشوف وحدة؟» هادو أنت، المحاولات اللي فشلو. ضو المصباح كيبطأهم، ولكن ما كيوقفهمش.",
    "نورا لقات رسمة ديال جدة جدتها... وفيها أنت. قبل ما تفهم، الأقفال هجمو كاملين. بقا حي حتى يطلع الصبح.",
    "«الصمت» ما كيهضرش. كيمسح الذاكرة. إلا طحتي هنا، غتنسى نورا للأبد.",
    "«صفر»، الأول فيهم: ضخم ومصدي وحافظ كل حركة ديالك. همس: «أنا اللي وعدتها اللول... وأنا اللي ما قدرتش.»",
    "القبطان: «أنا اللي مسحتك 11 مرة. هادي ماشي مدينة... هادي سفينة. وحنا وصلنا.» وما باغيش يحل الباب."};
  static final String[][] RADIO={
    {"نورا: «إلا طاح البرج، غنشوف السما؟»","تسجيل قديم: «المحاولة... رقم...»"},
    {"نورا: «على يمينك! كنشوفهم من السطح!»","نورا: «صقر... ضو! ضو حقيقي!»"},
    {"الصدأ: «رجعتي تاني؟»","نورا: «ضربو فالقلب!»"},
    {"زيز: «ما تثيقش فيا، كنت خدام معاهم.»","زيز: «ولكن هاد المرة... أنا معاك.»"},
    {"نورا: «صقر، الضو ديالك كيترعد... شكون معاك؟»","صوت هامس: «طناش... رجع عندنا...»"},
    {"صوت بحال صوتك: «أنا صقر. أنت غير نسخة.»","زيز: «ما تسمعش ليهم! ضوي عليهم!»"},
    {"نورا: «الناس كاملين خرجو يشوفوك.»","الحي كامل: «صقر! صقر! صقر!»"},
    {"...........","نورا: «تفكر... وعدتيني.»"},
    {"صفر: «عطيني الشرارة...»","نورا: «حتى هو وعدني. عاونو يرتاح.»"},
    {"القبطان: «إلا فاقو، غيخربو العالم الجديد بحال القديم.»","نورا: «خليهم يختارو، بحال ما اختاريتي أنت.»"}};
  static final String[] RADIO2={
    "نورا: «البرج كيترعد... صقر، راني كنرسم هاد اللحظة.»",
    "زيز: «الحراس كيتجمعو. النجمة عجباتهم حتى هوما؟»",
    "الصدأ: «قلبي... كيوجعني ملي كتفتحيه.»",
    "نورا: «11 خط فذراعك. هاد المرة غادي نكتبو 12 بالضو.»",
    "المحاولة 7: «كمل... أنا وقفت هنا.»",
    "نورا: «صوتهم صوتك، ولكن الوعد وعدك أنت.»",
    "الحي كامل: «الصبح قرب! صبر يا صقر!»",
    "نورا: «إلا نسيتيني... غادي نعاود نشعلك.»",
    "صفر: «الشرارة كتحرق... وكتنور. بحال الوعد.»",
    "القبطان: «10 آلاف روح... ونتا كتختار بوحدك؟»"},
    RADIO2_EN={
    "Nora: The tower shakes... Saqr, I am drawing this moment.",
    "Zeez: The guards gather. Even they liked the star?",
    "Rust: My core... it hurts when you open it.",
    "Nora: Eleven lines on your arm. This time we write twelve in light.",
    "Attempt 7: Keep going... I stopped here.",
    "Nora: Their voice is yours, but the promise is yours alone.",
    "The whole street: Dawn is near! Hold on, Saqr!",
    "Nora: If you forget me... I will light you again.",
    "Zero: The spark burns... and shines. Like a promise.",
    "Captain: Ten thousand souls... and you choose alone?"};
  static final String CHOICE="طاح القبطان. من ورا السقف بان كوكب أزرق. 10 آلاف ناعس فالعنابر كيتسناو. القرار ديالك.",
    END_A="تحل السقف، ونورا شافت أول شروق. فالليل شافت نجمة وضحكات: «وفيتي.» ومن الكوكب طلعات إشارة: شي حد تما كيتسنانا. يتبع...",
    END_B="حليتي شق صغير، غير لنورا. «وفيتي»، قالت. من بعد قرن طفات شرارتك... وشعلها طفل كيرسم نجوم. يتبع...";
  static final String[] TITLES_EN={"The Promise","First Star","The Rust Lock","Attempt 12","The Vault","Your Own Voice","Night of Locks","The Silent Lock","Attempt Zero","The Captain"},STORY_EN={
    "For 300 years an iron ceiling has covered the city. No one has seen a star. Nora draws stars she has never seen. She woke you with the last spark and asked: “Promise we'll see one?”",
    "The first tower fell, the ceiling cracked and a star shone through. But the Locks are awake and sending guards. Nora is now the voice on your radio.",
    "Rust, the first Lock keeper, laughs: “The ceiling is no prison. Ask yourself how many times you have promised her.”",
    "Eleven lines are scratched into your arm. Zeez, an old drone who joined you, says: “This is attempt 12. Every time you get close, someone wipes you.”",
    "Under the city lies a cold vault: eleven boxes, open and empty, each marked with an attempt number. Something drags its feet behind you... and the lights go out.",
    "They whisper in your voice. They are you: the attempts that failed. Your flashlight slows them, but it will not stop them.",
    "Nora finds a drawing by her great-great-grandmother... and you are in it. Then every Lock attacks. Survive until dawn.",
    "Silence never speaks. It erases memory. Fall here and you forget Nora forever.",
    "Zero, the first of them all: huge, rusted, knowing your every move. It whispers: “I promised her first... and I failed.”",
    "The Captain: “I wiped you 11 times. This is no city. It is a ship, and we have arrived.” But he will not open the door."};
  static final String[][] RADIO_EN={
    {"Nora: “If the tower falls, will we see the sky?”","Old recording: “Attempt... number...”"},
    {"Nora: “On your right! I see them from the roof!”","Nora: “Saqr... light! Real light!”"},
    {"Rust: “Back again?”","Nora: “Hit its core!”"},
    {"Zeez: “Don't trust me. I used to work for them.”","Zeez: “But this time... I'm with you.”"},
    {"Nora: “Your light is shaking... who is with you?”","A whisper: “Twelve... has come back to us...”"},
    {"Your own voice: “I am Saqr. You are only a copy.”","Zeez: “Don't listen! Light them up!”"},
    {"Nora: “Everyone came out to watch you.”","The whole street: “Saqr! Saqr! Saqr!”"},
    {"...........","Nora: “Remember... you promised.”"},
    {"Zero: “Give me the spark...”","Nora: “He promised me too. Help him rest.”"},
    {"Captain: “If they wake, they will ruin this world like the old one.”","Nora: “Let them choose, as you chose.”"}};
  static final String CHOICE_EN="The Captain has fallen. A blue planet hangs beyond the ceiling. Ten thousand sleepers wait below. The choice is yours.",
    END_A_EN="The ceiling opens and Nora sees her first sunrise. That night she finds a star and laughs: “You kept it.” Then a signal rises from the planet. Someone is waiting. To be continued...",
    END_B_EN="You open one small crack, for Nora alone. “You kept it,” she says. A century later your spark dies... and a child who draws stars lights it again. To be continued...";
  static final float[][][] PAL={{{.72f,.48f,.24f},{.55f,.32f,.18f},{.82f,.62f,.36f}},{{.55f,.85f,.95f},{.35f,.62f,.9f},{.8f,.95f,1f}},{{.25f,.08f,.12f},{.38f,.1f,.14f},{.14f,.08f,.12f}},{{.55f,.6f,.7f},{.35f,.38f,.5f},{.8f,.75f,.55f}}};
  static final float[][] FOG={{.45f,.18f,.26f},{.86f,.5f,.22f},{.48f,.68f,.85f},{.16f,.02f,.05f},{.03f,.03f,.09f}},ROAD={{.11f,.1f,.16f},{.66f,.45f,.22f},{.74f,.84f,.92f},{.09f,.03f,.05f},{.22f,.24f,.3f}},WALK={{.27f,.24f,.33f},{.5f,.32f,.15f},{.52f,.66f,.8f},{.2f,.05f,.08f},{.36f,.39f,.48f}},VC={{.45f,.2f,.1f},{.72f,.52f,.2f},{.65f,.88f,.98f},{.1f,.06f,.12f},{.92f,.86f,.7f}},AMB={{1,1,1},{.95f,.7f,.35f},{1,1,1},{1,.35f,.1f},{.6f,.8f,1}};
  static final float[][] DPOS={{-16,16},{16,-8},{8,24},{0,-18},{-24,-16},{5,20},{24,8},{0,-18},{-16,-16},{16,16},{5,20},{0,-18},{-24,0},{16,-24},{8,24},{0,-18},{-24,-24},{0,-18},{24,16},{0,-28}};
  static final String[][] DISTRICTS={
    {"حي نورا","مقبرة المحركات","سطح الرسومات","ساحة القفل"},
    {"وادي الصدأ","سوق الرمال","طاحونة الريح","باب المخزن"},
    {"حديقة الناعسين","برج الجليد","دار زمرد","مصباح الصمت"},
    {"عنبر الصناديق","قاعدة الناعسين","قبو الأجوف","نفق الهمس"},
    {"منصة الهبوط","ألواح الشمس","هيكل السفينة","مصباح الحافة"}},
    DISTRICTS_EN={
    {"Nora Street","Engine Graveyard","Drawing Rooftops","Lock Square"},
    {"Rust Valley","Sand Market","Windmill Ridge","Depot Gate"},
    {"Sleeping Garden","Frost Tower","Jade's House","Silence Lamp"},
    {"Vault of Boxes","Sleepers' Base","Hollow Crypt","Whisper Tunnel"},
    {"Landing Pad","Solar Field","Ship Hull","Edge Lamp"}},
    DISTRICT_LINE={
    {"هنا رسمات نورا أول نجمة على الحيط.","المحركات هنا ماتت وهي كتحلم بالسما.","كل سطح عندو رسمة... وكل رسمة عندها اسم.","هنا كيسمعو صوت الأقفال ملي كيفيقو."},
    {"الرملة هنا صدأ، والصدأ هنا ذاكرة.","التجار كيبيعو الذكريات بالخردة.","الطاحونة كتدور حتى بلا ريح. شكون كيدورها؟","ورا هاد الباب خبى ملك الرمال وجهو."},
    {"الورد ناعس تحت الجليد من 300 عام.","من البرج كيبان السقف كامل... وكيتشقق.","زمرد كيسمع كل صوت فالجليد، حتى صوتك.","المصباح ما كيطفيش. الملكة كتخاف من الظلمة؟"},
    {"11 صندوق خاويين... والثاني عشر كيتسناك؟","10 آلاف ناعس، وكل واحد عندو اسم.","الأجوف كيدور هنا على بلاصة قلبو.","الهمس هنا بصوتك. ما تجاوبش."},
    {"هنا هبطات السفينة... قبل 300 عام.","الألواح كتجمع ضو نجمة ما شفناهاش.","هيكل السفينة كيتنفس بشوية.","آخر مصباح قبل الكوكب الأزرق."}},
    DISTRICT_LINE_EN={
    {"Here Nora drew her first star on a wall.","The engines died here dreaming of sky.","Every roof has a drawing, every drawing a name.","Here they hear the Locks waking."},
    {"The sand is rust, and rust is memory.","Traders sell memories for scrap.","The windmill turns with no wind. Who turns it?","Behind this gate the Sand King hid his face."},
    {"Flowers sleep under the ice for 300 years.","From the tower the whole ceiling shows... cracking.","Jade hears every sound in the frost, even yours.","This lamp never dies. Does the Queen fear dark?"},
    {"Eleven empty boxes... is the twelfth waiting?","Ten thousand sleepers, each with a name.","The Hollow circles here where its heart was.","The whisper here uses your voice. Do not answer."},
    {"The ship landed here... 300 years ago.","The panels gather light from an unseen star.","The hull breathes, slowly.","The last lamp before the blue planet."}};
  static final String[] WORLDS={"المدينة الحديدية","صحراء الصدأ","حديقة الجليد","الأعماق","حافة السفينة"},WORLDS_EN={"Iron City","Rust Desert","Frost Garden","The Deep","Edge of the Ship"},
    VILLAINS={"العمدة الصدئ","ملك الرمال","ملكة الصمت","الأجوف","المحاولة 13"},VILLAINS_EN={"The Rust Mayor","The Sand King","The Queen of Silence","The Hollow","Attempt 13"},
    NPC={"بيب: «البوابة الكبيرة كتدي لعوالم أخرى، وكل عالم عندو حارس.»","تاجر الرمال: «ملك الرمال كيخبي شظايا من ذاكرتك.»","زمرد العجوز: «فالجليد كل صوت كيتسمع. مشي بشوية.»","صوت فالظلمة: «ما تثيقش فالضو... حتى هو كيكذب.»","صوت القبطان: «هنا الجاذبية ضعيفة... وهنا بدات المحاولة 13.»"},
    NPC_EN={"Pip: “The great gate leads to other worlds. Each has a keeper.”","Sand trader: “The Sand King hoards shards of your memory.”","Old Jade: “In the frost every sound carries. Walk softly.”","A voice in the dark: “Don't trust the light. It lies too.”","Captain’s voice: “Gravity is weak here. This is where Attempt 13 began.”"};
  volatile float mx,mz,yaw,pitch; volatile boolean fire,pulse,magnet; volatile int start;
  int mode,level=1,score,combo=1,total,freed,moveId=-1,lookId=-1,aPos,aShade,uM,uC,uF,uW,prog;
  final List<Models.Batch> decorBatches=new ArrayList<>(),graveBatches=new ArrayList<>();
  boolean batchDirty=true; int drawCalls,lastDrawCalls,staticKey=-999,cProg,cM,cF,cL,cP,cS,cC,cW,cLo;
  float bossT,coreT,silenceT,wipeT,wipeR; boolean coreOpen; final List<Block> pylons=new ArrayList<>();
  final CubeList dynCubes=new CubeList(),transCubes=new CubeList(),staticCubes=new CubeList(),skyCubes=new CubeList();
  final GlowList glowPts=new GlowList(); float[] cubeTpl;
  static class CubeList{float[] a=new float[16384];int n;FloatBuffer buf;
    void clear(){n=0;}
    void put(float v){if(n>=a.length)a=Arrays.copyOf(a,a.length*2);a[n++]=v;}
    void cube(float[] tpl,float x,float y,float z,float w,float h,float[] c,float alpha,float win){cube(tpl,x,y,z,w,h,w,c,alpha,win);}
    void cube(float[] tpl,float x,float y,float z,float w,float h,float sz,float[] c,float alpha,float win){
      for(int i=0;i<36;i++){float lx=tpl[i*4],ly=tpl[i*4+1],lz=tpl[i*4+2];
        put(x+lx*w);put(y+ly*h);put(z+lz*sz);put(tpl[i*4+3]);put(c[0]);put(c[1]);put(c[2]);put(alpha);put(win);put(lx);put(ly);put(lz);}}
    FloatBuffer buffer(){if(buf==null||buf.capacity()<n)buf=ByteBuffer.allocateDirect(Math.max(n,1024)*4).order(ByteOrder.nativeOrder()).asFloatBuffer();
      buf.clear();buf.put(a,0,n);buf.position(0);return buf;}}
  static class GlowList{float[] a=new float[8192];int n;FloatBuffer buf;
    void clear(){n=0;}
    void put(float v){if(n>=a.length)a=Arrays.copyOf(a,a.length*2);a[n++]=v;}
    void point(float x,float y,float z,float size,float[] c,float alpha){put(x);put(y);put(z);put(size);put(c[0]);put(c[1]);put(c[2]);put(alpha);}
    FloatBuffer buffer(){if(buf==null||buf.capacity()<n)buf=ByteBuffer.allocateDirect(Math.max(n,1024)*4).order(ByteOrder.nativeOrder()).asFloatBuffer();
      buf.clear();buf.put(a,0,n);buf.position(0);return buf;}}
  float px,pz,time,comboT,cool,shake,flash,sx,sy,lx,ly,weatherT,hitStop; long last;
  static final float[][] WEATHER={{.55f,.7f,1f},{.95f,.65f,.3f},{.9f,.97f,1f},{.3f,.8f,.75f},{.8f,.85f,1f}};
  Block held; Sfx sfx; GLSurfaceView view; Ui.Hud hud; TextView title; FrameLayout root; LinearLayout menu; View ring; FloatBuffer cube;
  final float[] proj=new float[16],cam=new float[16],vp=new float[16],model=new float[16],mvp=new float[16];
  final float[] road={.11f,.1f,.16f},walk={.27f,.24f,.33f},gold={1,.82f,.3f},red={.92f,.15f,.1f},smoke={.3f,.27f,.33f},orange={1,.42f,.07f},night={.08f,.06f,.15f};

  @Override protected void onCreate(Bundle state){
    super.onCreate(state); Ui.D=getResources().getDisplayMetrics().density; sfx=new Sfx();
    chapter=Math.max(0,Math.min(9,getPreferences(0).getInt("story4",0))); skyOpen=getPreferences(0).getBoolean("sky",false); lang=getPreferences(0).getInt("lang",0); Sfx.on=getPreferences(0).getBoolean("snd",true); musicOn=getPreferences(0).getBoolean("mus",true); sfx.setLayers(musicOn,Sfx.on,0,0,0); cleared=getPreferences(0).getInt("cleared",0); shards=getPreferences(0).getInt("shards",0); coins=getPreferences(0).getInt("coins",0); xp=Math.max(0,getPreferences(0).getInt("xp",0)); heroLv=1+xp/500; questIdx=Math.max(0,Math.min(QUEST.length,getPreferences(0).getInt("quest",0))); diff=Math.max(0,Math.min(2,getPreferences(0).getInt("diff",1))); killsTotal=getPreferences(0).getInt("killsT",0); demolishedTotal=getPreferences(0).getInt("demoT",0); questBase=getPreferences(0).getInt("questBase",0); visitedMask=getPreferences(0).getInt("visited",0); for(int i=0;i<4;i++)up[i]=Math.max(0,Math.min(5,getPreferences(0).getInt("up"+i,0)));
    Random rs=new Random(5);
    for(int i=0;i<240;i++){double a=rs.nextDouble()*6.283,y=.12+rs.nextDouble()*.85,q=Math.sqrt(1-y*y);stars[i]=new float[]{(float)(Math.cos(a)*q),(float)y,(float)(Math.sin(a)*q)};}
    reset();
    view=new GLSurfaceView(this); view.setEGLContextClientVersion(2); view.setEGLConfigChooser(this::msaa); view.setRenderer(this); view.setOnTouchListener(this::touch);
    root=new FrameLayout(this); root.addView(view);
    View shadeView=new View(this); GradientDrawable vg=new GradientDrawable(); vg.setGradientType(GradientDrawable.RADIAL_GRADIENT);
    vg.setColors(new int[]{0,0,0xB0000000}); vg.setGradientRadius(getResources().getDisplayMetrics().widthPixels*.62f); shadeView.setBackground(vg); root.addView(shadeView,-1,-1);
    ring=new View(this); ring.setBackground(Ui.panel(0x22FFFFFF,0x11FFFFFF,55,0x66FFFFFF)); ring.setVisibility(View.INVISIBLE); root.addView(ring,Ui.dp(110),Ui.dp(110));
    hud=new Ui.Hud(this); root.addView(hud,-1,-1);
    radio=Ui.text(this,"",15,Ui.CREAM); radio.setBackground(Ui.panel(Ui.INK,0xE61C1440,14,Ui.TEAL));
    radio.setPadding(Ui.dp(16),Ui.dp(8),Ui.dp(16),Ui.dp(8)); radio.setVisibility(View.INVISIBLE);
    FrameLayout.LayoutParams rp=new FrameLayout.LayoutParams(Ui.dp(380),-2,Gravity.TOP|Gravity.CENTER_HORIZONTAL); rp.topMargin=Ui.dp(84); root.addView(radio,rp);
    controls=new FrameLayout(this); controls.setVisibility(View.GONE); root.addView(controls,-1,-1);
    round(L("إطلاق","Fire"),96,24,24,0xEEE8742A,()->fire=true);
    round(L("مغناطيس","Magnet"),80,136,24,0xEE12858A,()->magnet=true);
    strikeBtn=round(L("صاعقة","Strike"),80,40,136,0xEE7B4FD0,()->pulse=true);
    shieldBtn=round(L("درع","Shield"),64,228,24,0xEE1F7A4D,()->shieldOn=true);
    slowBtn=round(L("زمن","Time"),64,136,112,0xEE2F5FD0,()->slowOn=true);
    meteorBtn=round(L("نيازك","Meteor"),64,228,100,0xEEC9641E,()->meteorOn=true);
    dashBtn=round(L("اندفاع","Dash"),64,40,228,0xEE19C3C9,()->dashOn=true);
    TextView pb=Ui.text(this,"II",16,Ui.CREAM); pb.setBackground(Ui.panel(Ui.INK,Ui.INK,12,0x66FFFFFF)); pb.setOnClickListener(v->pauseGame());
    FrameLayout.LayoutParams pp=new FrameLayout.LayoutParams(Ui.dp(44),Ui.dp(40),Gravity.TOP|Gravity.CENTER_HORIZONTAL); pp.topMargin=Ui.dp(10); controls.addView(pb,pp);
    menu=new LinearLayout(this); menu.setGravity(Gravity.CENTER); menu.setClickable(true);
    menu.setBackground(new GradientDrawable(GradientDrawable.Orientation.LEFT_RIGHT,new int[]{0x66120C26,0xF2120C26}));
    LinearLayout brand=column(); brand.addView(new Ui.Logo(this),Ui.dp(120),Ui.dp(120));
    TextView name=Ui.text(this,"SCRAPSTORM",36,Ui.AMBER); name.setTypeface(Typeface.DEFAULT_BOLD); name.setLetterSpacing(.12f); brand.addView(name);
    brand.addView(Ui.text(this,L("آخر شرارة","The Last Spark"),18,Ui.TEAL));
    title=Ui.text(this,"",13,Ui.CREAM); brand.addView(title);
    brand.addView(Ui.button(this,L("المتجر","Shop"),0xFFC9641E,()->shop()),new LinearLayout.LayoutParams(Ui.dp(180),Ui.dp(42)));
    LinearLayout list=column();
    item(list,L("القصة","Story"),0xFFE8742A,()->{menu.setVisibility(View.GONE);brief("");});
    item(list,L("العالم المفتوح","Open World"),0xFF1F7A4D,()->{menu.setVisibility(View.GONE);start=5;});
    item(list,L("ليلة الرعب","Night Terror"),0xFF8B1E2D,()->{menu.setVisibility(View.GONE);start=4;});
    item(list,L("تحدي 75 ثانية","75s Challenge"),0xFF7B4FD0,()->{menu.setVisibility(View.GONE);start=1;});
    item(list,L("لعب حر","Free Play"),0xFF12858A,()->{menu.setVisibility(View.GONE);start=2;});
    item(list,L("الموسوعة","Codex"),0xFF12858A,()->codex());
    item(list,L("⚙ الإعدادات","⚙ Settings"),0xFF3A3160,()->settings(false));
    item(list,L("؟ كيفاش تلعب","? How to Play"),0xFF3A3160,()->help(false));
    menu.addView(brand,Ui.dp(340),-2); menu.addView(list,-2,-2);
    root.addView(menu,-1,-1); showMenu("");
    if(!getPreferences(0).getBoolean("intro",false)){menu.setVisibility(View.GONE);intro(0);}
    setContentView(root);
  }
  LinearLayout column(){LinearLayout l=new LinearLayout(this);l.setOrientation(LinearLayout.VERTICAL);l.setGravity(Gravity.CENTER);return l;}
  void item(LinearLayout list,String text,int color,Runnable r){
    LinearLayout.LayoutParams p=new LinearLayout.LayoutParams(Ui.dp(260),Ui.dp(46)); p.topMargin=Ui.dp(8); list.addView(Ui.button(this,text,color,r),p);
  }
  TextView round(String text,int size,int right,int bottom,int color,Runnable r){
    TextView b=Ui.text(this,text,13,Ui.CREAM); b.setTypeface(Typeface.DEFAULT_BOLD);
    b.setBackground(Ui.panel(color,color&0x00FFFFFF|0x66000000,size/2f,0xAAFFFFFF));
    b.setOnTouchListener((v,e)->{if(e.getActionMasked()==MotionEvent.ACTION_DOWN)r.run();return true;});
    FrameLayout.LayoutParams p=new FrameLayout.LayoutParams(Ui.dp(size),Ui.dp(size),Gravity.BOTTOM|Gravity.RIGHT);
    p.setMargins(0,0,Ui.dp(right),Ui.dp(bottom)); controls.addView(b,p); return b;
  }
  String L(String ar,String en){return lang==1?en:ar;}
  String tt(int i){return L(TITLES[i],TITLES_EN[i]);}
  String onOff(boolean b){return b?L("خدام","On"):L("طافي","Off");}
  void showMenu(String msg){ save();
    title.setText(msg+L("خردة ","Scrap ")+coins+"   •   "+L("التقدم ","Progress ")+chapter+"/"+TYPE.length+"   •   "+L("أحسن نتيجة ","Best ")+getPreferences(0).getInt("best",0)); title.append("\nv18  •  3D "+actorCount+"/8  "+actorError); menu.setVisibility(View.VISIBLE);
  }
  void codex(){
    StringBuilder b=new StringBuilder();
    b.append(L("المستوى ","Level ")).append(heroLv).append("  XP ").append(xp).append("\n");
    b.append(L("الشظايا ","Shards ")).append(Integer.bitCount(shards)).append("/20  •  ").append(L("حراس العوالم ","Keepers ")).append(Integer.bitCount(cleared)).append("/5\n\n");
    b.append(L("المهمة الحالية: ","Current quest: ")).append(questIdx<QUEST.length?L(QUEST[questIdx],QUEST_EN[questIdx])+" ("+questCur()+"/"+QUEST_N[questIdx]+")":L("كملتي كلشي","All complete")).append("  •  "+diffName()).append("\n\n");
    for(int w=0;w<5;w++){b.append("◆ ").append(L(WORLDS[w],WORLDS_EN[w])).append(" — ").append(L(VILLAINS[w],VILLAINS_EN[w])).append((cleared&1<<w)!=0?" ✓":"").append("\n");}
    b.append("\n").append(L("أحياء هاد العالم: ","Districts here: "));
    for(int i=0;i<4;i++)b.append(L(DISTRICTS[world][i],DISTRICTS_EN[world][i])).append(i<3?" • ":"");
    b.append("\n").append(L("الأقفال: الصدأ قلبو كيتحل ويتسد، الصمت كيمسح القدرات، صفر كيقلدك، القبطان ورا أبراج الدرع.","The Locks: Rust's core opens and closes, Silence erases abilities, Zero mirrors you, the Captain hides behind shield pylons.")).append("\n\n");
    for(int i=0;i<20;i++)if((shards&1<<i)!=0)b.append(L(LORE[i],LORE_EN[i])).append("\n");
    if(shards==0)b.append(L("جمع الشظايا في العالم المفتوح باش تفتح الأسرار.","Collect shards in Open World to unlock secrets."));
    Ui.card(this,"SCRAPSTORM",L("الموسوعة","Codex"),b.toString(),L("رجوع","Back"),()->showMenu(""),null,null,root);
  }
  void settings(boolean fromPause){
    FrameLayout shade=new FrameLayout(this); shade.setBackgroundColor(0xF207040F); shade.setClickable(true);
    LinearLayout box=column(); box.addView(Ui.text(this,L("الإعدادات","Settings"),24,Ui.AMBER));
    box.addView(Ui.text(this,L("— اللغة والصوت —","— Language & Sound —"),13,Ui.TEAL));
    item(box,L("اللغة: العربية ⇄ English","Language: English ⇄ العربية"),0xFF7B4FD0,()->{getPreferences(0).edit().putInt("lang",1-lang).apply();recreate();});
    item(box,L("الصوت: ","Sound: ")+onOff(Sfx.on),0xFF12858A,()->{Sfx.on=!Sfx.on;getPreferences(0).edit().putBoolean("snd",Sfx.on).apply();root.removeView(shade);settings(fromPause);});
    item(box,L("الموسيقى: ","Music: ")+onOff(musicOn),0xFF12858A,()->{musicOn=!musicOn;getPreferences(0).edit().putBoolean("mus",musicOn).apply();root.removeView(shade);settings(fromPause);});
    box.addView(Ui.text(this,L("— اللعب —","— Gameplay —"),13,Ui.TEAL));
    item(box,L("الصعوبة: ","Difficulty: ")+diffName(),0xFF8B1E2D,()->{diff=(diff+1)%3;getPreferences(0).edit().putInt("diff",diff).apply();root.removeView(shade);settings(fromPause);});
    box.addView(Ui.text(this,L("الصعوبة كتبدل صحة الأقفال وضرباتهم (من القفل الجاي).","Difficulty scales Lock health and damage (from the next Lock)."),12,Ui.CREAM));
    item(box,L("؟ كيفاش تلعب","? How to Play"),0xFF3A3160,()->{root.removeView(shade);help(fromPause);});
    item(box,L("شوف المقدمة","Replay intro"),0xFF8B1E2D,()->{root.removeView(shade);paused=false;sfx.startLoops();menu.setVisibility(View.GONE);intro(0);});
    item(box,L("رجوع","Back"),0xFFE8742A,()->{root.removeView(shade);if(fromPause)pauseScreen();});
    shade.addView(box,new FrameLayout.LayoutParams(-2,-2,Gravity.CENTER)); root.addView(shade,-1,-1);
  }
  void help(boolean fromPause){
    String body=L("التحرك: صبعك اليسر. الشوف: صبعك اليمن.\nإطلاق: كيهدم ويفجر. مغناطيس: كيشد بلوك ويرميه.\nصاعقة: ضربة من السما. درع: كيحميك وكيحرق اللي قرب.\nزمن: كيبطأ الأعداء. نيازك: مطر نار قدامك. اندفاع: كيهربك وسط الموجات.\n\nالأقفال:\nالصدأ — ضرب غير ملي القلب الذهبي مفتوح.\nالصمت — ملي يمسح القدرات، فجّر باش ترجع صوت نورا.\nصفر — كيبان وراك؛ العلامة الزرقا كتحذرك قبل ما ينتقل.\nالقبطان — دمّر أبراج الدرع أولا، واندفع وسط موجة المسح الحمرا.\n\nالعالم المفتوح: جمع الشظايا، زور الأحياء، واهزم حراس العوالم. البوابة الذهبية كتديك للعالم الجاي.",
      "Move: left thumb. Look: right thumb.\nFire demolishes. Magnet grabs and throws blocks.\nStrike calls lightning. Shield burns what comes close.\nTime slows enemies. Meteor rains fire ahead. Dash escapes waves.\n\nThe Locks:\nRust — strike only while the golden core is open.\nSilence — when it erases abilities, blast to bring Nora's voice back.\nZero — appears behind you; the blue marker warns you first.\nCaptain — destroy the shield pylons, dash through the red wipe wave.\n\nOpen World: collect shards, visit districts, defeat world keepers. The golden gate leads onward.");
    Ui.card(this,"SCRAPSTORM",L("كيفاش تلعب","How to Play"),body,L("رجوع","Back"),()->{if(fromPause)pauseScreen();},null,null,root);
  }
  void intro(int i){
    if(i>=3){getPreferences(0).edit().putBoolean("intro",true).apply();showMenu("");return;}
    String[] ar={"من 300 عام، سقف من حديد غطى السما. الناس نساو حتى شكل النجمة.","فهاد المدينة، بنت صغيرة سميتها نورا كترسم نجوم ما عمرها شافتها.","ليلة وحدة لقات روبوت مصدي وسط الخردة... وشعلاتو بآخر شرارة. وهنا بدا كلشي."},
      en={"300 years ago an iron ceiling closed over the sky. People forgot what a star looks like.","In this city, a little girl named Nora draws stars she has never seen.","One night she found a rusted robot in the scrap... and woke it with the last spark. That is where it all began."};
    Ui.card(this,L("المقدمة ","PROLOGUE ")+(i+1)+" / 3",L("آخر شرارة","The Last Spark"),L(ar[i],en[i]),L("التالي","Next"),()->intro(i+1),L("تخطي","Skip"),()->intro(3),root);
  }
  void pauseGame(){
    if(paused)return; paused=true; sfx.pauseLoops(); pauseScreen();
  }
  void pauseScreen(){
    FrameLayout shade=new FrameLayout(this); shade.setBackgroundColor(0xE607040F); shade.setClickable(true);
    LinearLayout box=column();
    box.addView(Ui.text(this,L("وقفة","Paused"),26,Ui.AMBER));
    box.addView(Ui.text(this,L("خود نفس... نورا كتسناك.","Take a breath... Nora is waiting."),14,Ui.CREAM));
    box.addView(Ui.text(this,"Lv "+heroLv+"  •  XP "+xp+"  •  "+L("خردة ","Scrap ")+coins+"  •  "+diffName(),14,Ui.TEAL));
    if(questIdx<QUEST.length)box.addView(Ui.text(this,"◆ "+L(QUEST[questIdx],QUEST_EN[questIdx])+"  ("+questCur()+"/"+QUEST_N[questIdx]+")",13,Ui.CREAM));
    box.addView(Ui.text(this,"Draw calls/frame ~"+lastDrawCalls,11,Ui.CREAM));
    item(box,L("▶ كمل","▶ Resume"),0xFFE8742A,()->{root.removeView(shade);paused=false;sfx.startLoops();});
    item(box,L("؟ كيفاش تلعب","? How to Play"),0xFF3A3160,()->{root.removeView(shade);help(true);});
    item(box,L("⚙ الإعدادات","⚙ Settings"),0xFF3A3160,()->{root.removeView(shade);settings(true);});
    item(box,L("القائمة","Menu"),0xFF7B4FD0,()->{root.removeView(shade);paused=false;sfx.startLoops();start=-1;});
    shade.addView(box,new FrameLayout.LayoutParams(-2,-2,Gravity.CENTER)); root.addView(shade,-1,-1);
  }
  void strike(float dx,float dy,float dz){
    cool=(mode==3&&chapter>=2?3:5)-up[1]*.4f;
    Block q=new Block(px,1.7f,pz,gold);
    for(float t=2;t<45;t+=.7f){q.x=px+dx*t;q.y=1.7f+dy*t;q.z=pz+dz*t;if(q.y<.3f||touching(q,false)||nearFoe(q))break;}
    for(int i=0;i<18;i++){float w=i==0||i==17?0:1.6f;bolt[i][0]=q.x+(rnd.nextFloat()-.5f)*w;bolt[i][1]=q.y+(30-q.y)*i/17f;bolt[i][2]=q.z+(rnd.nextFloat()-.5f)*w;}
    boltT=.35f;
    for(List<Block> l:Arrays.asList(foes,ghosts)) for(Block f:l){float ax=f.x-q.x,ay=f.y-q.y,az=f.z-q.z;if(ax*ax+ay*ay+az*az<36)f.life-=bossDamage(f,2);}
    blast(q.x,q.y,q.z,5.5f,28); flash=1; shake=.7f; Sfx.play(sfx.strikeSfx);
  }
  @Override public void onBackPressed(){if(mode!=0)pauseGame(); else if(menu.getVisibility()==View.VISIBLE)super.onBackPressed();}
  @Override protected void onDestroy(){super.onDestroy();sfx.release();}
  @Override public void onWindowFocusChanged(boolean f){
    getWindow().getDecorView().setSystemUiVisibility(View.SYSTEM_UI_FLAG_FULLSCREEN|View.SYSTEM_UI_FLAG_HIDE_NAVIGATION|View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY);
  }
  @Override protected void onPause(){super.onPause();save();if(mode!=0)pauseGame();view.onPause();sfx.pauseLoops();}
  @Override protected void onResume(){super.onResume();view.onResume();if(!paused)sfx.startLoops();}

  static float clamp(float f){return Math.max(-1,Math.min(1,f));}
  boolean touch(View v,MotionEvent e){
    int a=e.getActionMasked(),i=e.getActionIndex(),id=e.getPointerId(i);
    if(a==MotionEvent.ACTION_DOWN||a==MotionEvent.ACTION_POINTER_DOWN){
      if(e.getX(i)<v.getWidth()/2f){moveId=id;sx=e.getX(i);sy=e.getY(i);
        ring.setX(sx-ring.getWidth()/2f); ring.setY(sy-ring.getHeight()/2f); ring.setVisibility(View.VISIBLE);}
      else{lookId=id;lx=e.getX(i);ly=e.getY(i);}
    } else if(a==MotionEvent.ACTION_MOVE){
      for(int k=0;k<e.getPointerCount();k++){
        float x=e.getX(k),y=e.getY(k);
        if(e.getPointerId(k)==moveId){mx=clamp((x-sx)/150);mz=clamp((sy-y)/150);}
        if(e.getPointerId(k)==lookId){yaw+=(x-lx)*.005f;pitch=Math.max(-1.2f,Math.min(1.2f,pitch-(y-ly)*.005f));lx=x;ly=y;}
      }
    } else {
      boolean all=a!=MotionEvent.ACTION_POINTER_UP;
      if(all||id==moveId){moveId=-1;mx=0;mz=0;ring.setVisibility(View.INVISIBLE);}
      if(all||id==lookId)lookId=-1;
    }
    return true;
  }

  void reset(){
    batchDirty=true; pylons.clear(); bossT=0;coreT=0;silenceT=0;wipeT=0;coreOpen=false; districtSeen=0; villainIntroDone=false; bossIntroPending=false; muzzleT=0; lightT=0; silenceCycle=-1;
    blocks.clear();shots.clear();parts.clear();booms.clear();far.clear();held=null;foes.clear();ghosts.clear();orbs.clear();Arrays.fill(top,0);
    px=0;pz=26;pitch=.1f;yaw=0;freed=0;comboT=0;combo=1;cool=0;shake=0;flash=0;
    float[][] pal={{.16f,.55f,.62f},{.82f,.42f,.2f},{.52f,.36f,.66f},{.66f,.6f,.56f}};
    List<Models.Mesh> bs=models.find("building"),cars=models.find("car_");
    if(!bs.isEmpty())unit=2.6f/bs.get(0).size(0);
    for(int tx=-2;tx<=2;tx++) for(int tz=-2;tz<=2;tz++){
      int ti=(tx+2)*5+tz+2; Models.Mesh me=bs.isEmpty()||world>0?null:bs.get(rnd.nextInt(bs.size())); towers[ti]=me; broken[ti]=false;
      int h=3+Math.min(level,6)+rnd.nextInt(6); float[] c=world==0?pal[rnd.nextInt(4)]:PAL[world-1][rnd.nextInt(3)];
      if(me!=null)h=Math.max(4,Math.min(10,Math.round(me.size(1)*3.9f/me.size(0))));
      if(world==1)h=2+rnd.nextInt(4); if(world==2)h=5+rnd.nextInt(6); height[ti]=h;
      for(int y=0;y<h;y++) for(int i=0;i<(world==2?2:4);i++){
        Block b=new Block(tx*8+i%2,y+.5f,tz*8+i/2,c); b.win=world>0?0:rnd.nextInt(3)==0?2:1; b.tower=ti; blocks.add(b);
      }
    }
    total=blocks.size(); for(Block b:blocks){int k=cell(b.x,b.z);top[k]=Math.max(top[k],(int)b.y+1);}
    for(int i=0;i<14;i++){
      Block b=new Block((rnd.nextInt(5)-2)*8+4,.5f,(rnd.nextInt(5)-2)*8+i%3-1,red); b.barrel=true; if(world==0&&i%2==0&&!cars.isEmpty()){b.mesh=cars.get(rnd.nextInt(cars.size()));b.rot=rnd.nextInt(4)*90;} blocks.add(b);
    }
    for(int i=0;i<28;i++){
      double a=i*Math.PI/14; Block b=new Block((float)Math.cos(a)*65,0,(float)Math.sin(a)*65,night); b.size=14+rnd.nextInt(26); if(world==0&&!bs.isEmpty())b.mesh=bs.get(rnd.nextInt(bs.size())); far.add(b);
    }
    decor.clear(); lampPts.clear();
    graves.clear();
    if(!models.spooky.isEmpty()) for(int i=0;i<90;i++){
      Block d=new Block((rnd.nextInt(5)-2)*8+4+(rnd.nextFloat()-.5f)*4,0,rnd.nextInt(48)-24,red);
      d.mesh=models.spooky.get(rnd.nextInt(models.spooky.size())); d.rot=rnd.nextInt(4)*90; graves.add(d);
    }
    String[] kinds={"streetlight","bush","bench","hydrant","dumpster","trafficlight","trash","watertower"};
    for(int tx=-2;tx<=2;tx++) for(int tz=-2;tz<=2;tz++) for(int k=0;k<2;k++){
      String kind=kinds[rnd.nextInt(kinds.length)];
      List<Models.Mesh> l=models.find(kind); if(l.isEmpty())continue;
      Block d=new Block(tx*8+.5f+(k==0?-2.4f:2.4f),0,tz*8+.5f+(rnd.nextInt(5)-2),red); d.mesh=l.get(0); d.rot=k*180; decor.add(d);
      if(kind.equals("streetlight")||kind.equals("trafficlight"))lampPts.add(new float[]{d.x,3.4f,d.z});
    }
    // Deep world: KayKit Space Base props (CC0) — scrap machinery, cargo, roof modules, drills
    String[] sk={"cargo","containers","cargodepot","basemodule","roofmodule","drill","solarpanel","lights","landingpad","structure","tunnel","spacetruck","rocks","windturbine"};
    for(int i=0;i<70;i++){
      List<Models.Mesh> l=models.findSpace(sk[rnd.nextInt(sk.length)]); if(l.isEmpty())continue;
      float x=(rnd.nextInt(9)-4)*8+4+(rnd.nextFloat()-.5f)*3, z=(rnd.nextInt(9)-4)*8+4+(rnd.nextFloat()-.5f)*3;
      if(Math.abs(x)<4&&Math.abs(z-26)<6)continue;
      Block d=new Block(x,0,z,red); d.mesh=l.get(rnd.nextInt(l.size())); d.rot=rnd.nextInt(4)*90; d.size=1.1f+rnd.nextFloat()*.9f; decor.add(d);
    }
  // Dungeon props (KayKit Dungeon Remastered CC0): banners, chests, torches, barrels in every world
    if(!models.dungeon.isEmpty()){java.util.List<Models.Mesh> dl=new ArrayList<>(models.dungeon.values());
      for(int i=0;i<36;i++){float x=(rnd.nextInt(9)-4)*8+4+(rnd.nextFloat()-.5f)*3,z=(rnd.nextInt(9)-4)*8+4+(rnd.nextFloat()-.5f)*3;
        if(Math.abs(x)<4&&Math.abs(z-26)<6)continue;
        Block d=new Block(x,0,z,red);d.mesh=dl.get(rnd.nextInt(dl.size()));d.rot=rnd.nextInt(4)*90;d.size=1.4f+rnd.nextFloat();decor.add(d);}}

    // v17 deep-world dressing: Kenney Factory (worlds 0-1), Kenney Space Station (3-4), KayKit Furniture (0,2 Nora's home/garden) — all CC0
    java.util.Map<String,Models.Mesh> pack=world<=1?models.factory:world==2?models.furniture:models.station;
    if(!pack.isEmpty()){java.util.List<Models.Mesh> dl=new ArrayList<>(pack.values());
      for(int i=0;i<44;i++){float x=(rnd.nextInt(9)-4)*8+4+(rnd.nextFloat()-.5f)*3,z=(rnd.nextInt(9)-4)*8+4+(rnd.nextFloat()-.5f)*3;
        if(Math.abs(x)<4&&Math.abs(z-26)<6)continue;
        Block d=new Block(x,0,z,red);d.mesh=dl.get(rnd.nextInt(dl.size()));d.rot=rnd.nextInt(4)*90;
        d.size=world==2?1.2f+rnd.nextFloat():2f+rnd.nextFloat()*1.6f;decor.add(d);}}
    // v19 scrapyard dressing: KayKit Prototype Bits CC0 (barrels, crates, pallets, bulkhead doors)
    if(!models.scrap.isEmpty()){String[] sk2={"barrel","box","pallet","can","door","pillar","target"};
      for(int i=0;i<40;i++){java.util.List<Models.Mesh> l=models.findIn(models.scrap,sk2[rnd.nextInt(sk2.length)]);if(l.isEmpty())continue;
        float x=(rnd.nextInt(9)-4)*8+4+(rnd.nextFloat()-.5f)*3,z=(rnd.nextInt(9)-4)*8+4+(rnd.nextFloat()-.5f)*3;
        if(Math.abs(x)<4&&Math.abs(z-26)<6)continue;
        Block d=new Block(x,0,z,red);d.mesh=l.get(rnd.nextInt(l.size()));d.rot=rnd.nextInt(4)*90;d.size=1.3f+rnd.nextFloat();decor.add(d);}}
    if(world==0&&!models.furniture.isEmpty()){ // Nora Street home corner: bed, lamp, shelf, rug, chair
      String[] home={"bed_single","lamp_standing","shelf","rug","chair","table_small","pictureframe","book"};
      for(int i=0;i<home.length;i++){java.util.List<Models.Mesh> l=models.findIn(models.furniture,home[i]);if(l.isEmpty())continue;
        Block d=new Block(-20+i*2.4f,0,20,red);d.mesh=l.get(0);d.rot=180;d.size=1.3f;decor.add(d);}}
  // Districts: fixed landmark anchors per world (Nora Street, Engine Graveyard, Sleeping Garden, Eleven Boxes, Hull Crack...)
    String[][] dist={{"watertower","streetlight","dumpster","trafficlight"},{"drill","cargo","windturbine","cargodepot"},{"tree","shrine","basemodule","lights"},{"cargo","basemodule","crypt","tunnel"},{"landingpad","solarpanel","structure","lights"}};
    for(int i=0;i<4;i++){List<Models.Mesh> l=models.find(dist[world][i]); if(l.isEmpty())l=models.findSpace(dist[world][i]); if(l.isEmpty())continue;
      Block d=new Block(DPOS[world*4+i][0],0,DPOS[world*4+i][1],red); d.mesh=l.get(0); d.rot=i*90; d.size=2.2f; decor.add(d);
      lampPts.add(new float[]{d.x+2.2f,2.6f,d.z+2.2f});}
  }
  void free(Block b){if(b.tower>=0)broken[b.tower]=true; int k=cell(b.x,b.z); if(k>=0&&!b.barrel&&(!b.loose||b.still))top[k]=Math.min(top[k],(int)b.y); b.still=false; if(!b.loose){b.loose=true;if(!b.barrel){freed++;demolishedTotal++;score+=10*combo;}}}
  void collapse(Block b){
    if(!b.loose||b.still) for(Block o:blocks) if((!o.loose||o.still)&&!o.barrel&&o.x==b.x&&o.z==b.z&&o.y>b.y) free(o);
    free(b);
  }
  void burst(float x,float y,float z,int n,float[] c,float speed,float size){
    for(int i=0;i<n&&parts.size()<450;i++){
      Block p=new Block(x,y,z,c);
      p.vx=(rnd.nextFloat()-.5f)*speed; p.vy=(rnd.nextFloat()-.2f)*speed; p.vz=(rnd.nextFloat()-.5f)*speed;
      p.life=.4f+rnd.nextFloat()*.8f; p.size=size; parts.add(p);
    }
  }
  void blast(float x,float y,float z,float rad,float pow){
    boolean hit=false;
    for(Block b:blocks){
      float dx=b.x-x,dy=b.y-y,dz=b.z-z,d=(float)Math.sqrt(dx*dx+dy*dy+dz*dz);
      if(d>=rad||b==held)continue;
      collapse(b); hit=true;
      float k=pow/(d+1); b.vx=dx*k; b.vy=dy*k+4; b.vz=dz*k;
      if(b.barrel&&!booms.contains(b))booms.add(b);
    }
    for(Block f:foes){float ax=f.x-x,ay=f.y-y,az=f.z-z,lim=rad*.7f+f.size*.6f;if(ax*ax+ay*ay+az*az<lim*lim)f.life-=bossDamage(f,1);}
    if(mode==3&&chapter==7&&silenceT>0)silenceT=Math.max(0,silenceT-1.5f);
    for(Block f:ghosts){float ax=f.x-x,ay=f.y-y,az=f.z-z,lim=rad*.5f+f.size*.6f;if(ax*ax+ay*ay+az*az<lim*lim)f.life-=bossDamage(f,1);}
    burst(x,y,z,34,orange,18,.32f); burst(x,y,z,12,gold,28,.14f); burst(x,y,z,12,smoke,6,1.1f);
    shake=Math.min(.6f,shake+.25f); flash=.6f; Sfx.play(sfx.boom);
    if(hit){combo=comboT>0?Math.min(5,combo+1):1;comboT=3;hitStop=Math.max(hitStop,.045f);}
  }
  void grab(float dx,float dy,float dz){
    float best=22;
    for(Block b:blocks){
      float ax=b.x-px,ay=b.y-1.7f,az=b.z-pz,t=ax*dx+ay*dy+az*dz;
      if(t>1&&t<best&&ax*ax+ay*ay+az*az-t*t<1){best=t;held=b;}
    }
    if(held!=null){collapse(held);held.thrown=false;Sfx.play(sfx.grab);}
  }
  boolean touching(Block q,boolean solid){
    for(Block b:blocks) if(b!=q&&b!=held&&!(solid&&b.loose)&&Math.abs(b.x-q.x)<.8f&&Math.abs(b.y-q.y)<.8f&&Math.abs(b.z-q.z)<.8f)return true;
    return false;
  }
  int cell(float x,float z){int i=Math.round(x)+64,j=Math.round(z)+64;return i<0||j<0||i>127||j>127?-1:i*128+j;}
  boolean wall(float x,float z){int k=cell(x,z);return k>=0&&top[k]>1;}
  Block foe(float x,float y,float z,float size,float life){Block f=new Block(x,y,z,smoke);f.size=size;f.life=life;kinds(f);foes.add(f);return f;}
  boolean nearFoe(Block q){
    for(List<Block> l:Arrays.asList(foes,ghosts)) for(Block f:l){float ax=f.x-q.x,ay=f.y-q.y,az=f.z-q.z,lim=f.size*.7f+.5f;if(ax*ax+ay*ay+az*az<lim*lim)return true;}
    return false;
  }
  void brief(String pre){ save();
    Ui.card(this,pre+L("الفصل ","Chapter ")+(chapter+1)+" / "+TYPE.length,tt(chapter),L(STORY[chapter],STORY_EN[chapter]),L("ابدأ المهمة","Start Mission"),()->start=3,L("القائمة","Menu"),()->showMenu(""),root);
  }
  void say(String text){line=text;radioT=0;staticT=.7f;Sfx.play(sfx.grab);}
  void choice(){Ui.card(this,L("الخاتمة","Finale"),L("الاختيار الأخير","The Last Choice"),L(CHOICE,CHOICE_EN),L("فيقهم دابا","Wake them"),()->ending(L(END_A,END_A_EN)),L("خليهم ناعسين","Let them sleep"),()->ending(L(END_B,END_B_EN)),root);}
  void ending(String text){Ui.card(this,"SCRAPSTORM",L("النهاية","The End"),text,L("القائمة","Menu"),()->showMenu(""),null,null,root);}
  boolean isDark(){return mode==4||mode==5&&world==3||mode==3&&(TYPE[chapter]>=4||chapter==6||chapter==7);}
  Block ghost(float x,float z,float size,float life){Block g=new Block(x,size*.8f,z,shadow);g.size=size;g.life=life;kinds(g);ghosts.add(g);return g;}
  void haunt(float dt,float s,float c){
    dark=isDark()?.97f:0;
    if(dark==0&&mode!=5)return;
    boolean zero=mode==3&&TYPE[chapter]==6;
    alive+=dt;ghostT-=dt;near=99;
    if(ghostT<0&&ghosts.size()<(mode<3?3:mode==5?4:mode==4?Math.min(10,3+(int)(alive/20)):zero?3:4)){
      ghostT=zero?5:2.5f;double a=rnd.nextDouble()*6.283;ghost(px+(float)Math.cos(a)*22,pz+(float)Math.sin(a)*22,1.2f,3);
    }
    for(Iterator<Block> it=ghosts.iterator();it.hasNext();){
      Block g=it.next();boolean big=g.size>2;
      if(g.life<=0){burst(g.x,g.y,g.z,30,smoke,8,.8f);Sfx.play(sfx.screech);kills++;killsTotal++;questKills++;gainXp(g.size>2?250:40);dmgNum(g.x,g.y+2,g.z,g.size>2?1000:150);score+=big?1000:150;if(g==villain)villainDown();it.remove();continue;}
      float ax=px-g.x,az=pz-g.z,d=(float)Math.sqrt(ax*ax+az*az)+.01f;
      boolean lit=(az*c-ax*s)/d>.92f&&d<20;
      float gspd=(big?1.5f+bossPhase*.5f:lit?.8f:3*SPEED[g.kind])*(slowT>0?.2f:1); if(mode==5&&d>28)gspd=0; if(!big&&g.kind==2&&d<28)shoot(g,ax,az,d,dt); if(big){g.x+=ax*gspd*dt/d;g.z+=az*gspd*dt/d;}else{float[] st=steer(g,px,pz,dt);g.x+=st[0]*gspd*dt;g.z+=st[1]*gspd*dt;} near=Math.min(near,d);
      if(d<(shieldT>0?3f:1.2f)+g.size*.3f){if(shieldT>0&&!big){kills++;killsTotal++;score+=150;} if(shieldT<=0)hp-=big?Math.round(30*bossDmgMul()):20;flash=1;shake=.8f;Sfx.play(sfx.screech);if(big){g.x=px+20;g.z=pz-12;}else it.remove();}
    }
    if(dark>0&&near<7&&rnd.nextInt(8)==0)dark=1;
    beatT-=dt;if(dark>0&&near<16&&beatT<0){beatT=.35f+near*.05f;Sfx.play(sfx.beat);}
    whisperT-=dt;if(dark>0&&whisperT<0){whisperT=5+rnd.nextFloat()*6;Sfx.play(sfx.whisper);}
    if(mode==4&&hp<=0){
      mode=0;mx=0;mz=0;int sec=(int)alive,best=Math.max(sec,getPreferences(0).getInt("night",0));getPreferences(0).edit().putInt("night",best).apply();
      runOnUiThread(()->Ui.card(this,L("ليلة الرعب","Night Terror"),L("قبضو عليك","They got you"),L("قاومتي ","You survived ")+sec+L(" ثانية. أحسن رقم: "," s. Best: ")+best,L("عاود","Retry"),()->start=4,L("القائمة","Menu"),()->showMenu(""),root));
    }
  }
  float[] shardAt(int i){return new float[]{-18+12*i,(world*13+i*17)%36-18};}
  void enter(int w){
    world=w; bossPhase=0; reset(); npcSaid=false; districtSeen=0; villainIntroDone=false; visitedMask|=1<<w; getPreferences(0).edit().putInt("visited",visitedMask).apply(); ghostT=4; villainMax=(w==4?40:15)*bossHpMul(); villain=(cleared&1<<w)==0?ghost(0,-18,w==4?5.5f:3.8f,villainMax):null;
    say(L(WORLDS[w],WORLDS_EN[w])+(villain==null?"":" ! "+L(VILLAINS[w],VILLAINS_EN[w])));
  }
  void villainDown(){
    cleared|=1<<world; gainXp(300); questKills++; getPreferences(0).edit().putInt("cleared",cleared).apply(); villain=null;
    say(L("طاح ","Defeated: ")+L(VILLAINS[world],VILLAINS_EN[world]));
    if(world==4){paused=true;sfx.pauseLoops();runOnUiThread(()->Ui.card(this,L("حافة السفينة","Edge of the Ship"),L("السر الأخير","The Last Secret"),L("المحاولة 13 حيدات القناع: «أنا نورا. ماشي الطفلة... نورا اللي صنعاتك. خسرت 13 مرة باش تتعلم كيفاش تربح.»","Attempt 13 removes its mask: “I am Nora. Not the child, but the Nora who built you. I lost 13 times so you could learn how to win.”"),L("كمل","Continue"),()->{paused=false;sfx.startLoops();},null,null,root));}
    else if((cleared&15)==15)say(L("تحلات بوابة جديدة: حافة السفينة!","A new gate has opened: the Edge of the Ship!"));
  }
  boolean nearCam(float x,float z,float r){float ax=x-px,az=z-pz;return ax*ax+az*az<r*r;}
  // Enemy AI: steering with wall avoidance, separation, flank orbit (rogue), mage keep-distance
  float[] steer(Block f,float tx,float tz,float dt){
    float ax=tx-f.x,az=tz-f.z,d=(float)Math.sqrt(ax*ax+az*az)+.01f; ax/=d;az/=d;
    if(f.kind==1&&d<12){float ox=-az,oz=ax;ax=ax*.55f+ox*.85f;az=az*.55f+oz*.85f;}
    if(f.kind==2&&d<8){ax=-ax;az=-az;}
    for(Block o:foes)if(o!=f){float sx=f.x-o.x,sz=f.z-o.z,sd=sx*sx+sz*sz;if(sd<4&&sd>.001f){ax+=sx/sd*.6f;az+=sz/sd*.6f;}}
    for(Block o:ghosts)if(o!=f){float sx=f.x-o.x,sz=f.z-o.z,sd=sx*sx+sz*sz;if(sd<4&&sd>.001f){ax+=sx/sd*.6f;az+=sz/sd*.6f;}}
    if(wall(f.x+ax*2.2f,f.z+az*2.2f)){float tx2=-az,tz2=ax;if(!wall(f.x+tx2*2.2f,f.z+tz2*2.2f)){ax=tx2;az=tz2;}else{ax=-tx2;az=-tz2;}}
    float m=(float)Math.sqrt(ax*ax+az*az)+.01f;return new float[]{ax/m,az/m,d};
  }
  void bossPhases(Block b,float maxLife){
    if(b==null||b.life<=0)return; int ph=b.life>maxLife*.66f?0:b.life>maxLife*.33f?1:2;
    if(ph>bossPhase){bossPhase=ph;flash=1;shake=.9f;Sfx.play(sfx.alarm);
      int bi=mode==3?(chapter==2?0:chapter==7?1:chapter==8?2:chapter==9?3:-1):-1;
      say(bi>=0?L(BOSS_PHASE[bi][ph],BOSS_PHASE_EN[bi][ph]):ph==1?L("الحارس تصدع... ولى أسرع!","The keeper cracks... it speeds up!"):L("المرحلة الأخيرة! ضرب القلب!","Final phase! Hit the core!"));
      for(int i=0;i<2+ph;i++){double a=rnd.nextDouble()*6.28;foe(b.x+(float)Math.cos(a)*6,1,b.z+(float)Math.sin(a)*6,.9f,1);}
      burst(b.x,b.y,b.z,40,orange,20,.4f);}
  }
  // ---- Unique mechanics per Lock (v17) ----
  // Rust (ch3): armored shell, core opens in windows; only then full damage. Rust aura jams abilities near it.
  // Silence (ch8): silence field cycles — abilities + radio erased; blasts shorten it (Nora's voice breaks through).
  // Zero (ch9): mirrors you — teleports behind you, copies your dash destination, summons erased clones.
  // Captain (ch10): shield pylons must fall first; gravity well + expanding wipe ring (dash/shield to survive).
  float bossDamage(Block f,float dmg){
    if(mode==5&&f==villain)return dmg*DIFF_OUT[diff];
    if(mode!=3||f!=boss)return dmg;
    dmg*=DIFF_OUT[diff];
    if(chapter==2&&!coreOpen)return dmg*.12f;
    if(chapter==7&&silenceT>0)return dmg*.2f;
    if(chapter==9&&!pylons.isEmpty())return 0;
    return dmg;
  }
  void bossIntro(String name,String tip){
    paused=true; sfx.pauseLoops(); Sfx.play(sfx.bossIntroSfx);
    runOnUiThread(()->Ui.card(this,L("⚔ قفل ⚔","⚔ LOCK ⚔"),name,
      tip+"\n\n"+L("الصعوبة: ","Difficulty: ")+diffName()+L(" — صحة القفل ×"," — Lock health ×")+bossHpMul()+L("، ضرباتو ×",", damage ×")+bossDmgMul(),
      L("واجهو","Face it"),()->{paused=false;sfx.startLoops();},null,null,root));
  }
  String bossTip(){
    if(mode==5)return L("حارس هاد العالم. ضربو بالانفجارات والقدرات، ورد بالك من كراتو.","Keeper of this world. Blast it, use abilities, dodge its orbs.");
    switch(chapter){
      case 2:return L("الصدأ مدرع. غير ملي القلب الذهبي يفتح كياخد الضرر الكامل. القرب منو كيجامي قدراتك.","Rust is armored. Full damage only while the golden core is open. Standing close jams your abilities.");
      case 7:return L("الصمت كيمسح القدرات والراديو. فجّر حداه باش تقطع الصمت وترجع صوت نورا.","Silence erases abilities and radio. Blast near it to break the silence.");
      case 8:return L("صفر كيقلدك وكيبان وراك. العلامة الزرقا كتحذرك قبل ما ينتقل.","Zero mirrors you and appears behind you. The blue marker warns you first.");
      case 9:return L("القبطان محمي بأبراج الدرع. دمّرهم أولا، واندفع وسط موجة المسح الحمرا.","The Captain hides behind shield pylons. Destroy them first, dash through the red wipe wave.");
      default:return L("دمر القفل.","Destroy the Lock.");}
  }
  void bossMechanics(float dt){
    if(mode!=3||boss==null||boss.life<=0){hud.mech="";hud.silenced=false;return;}
    bossT+=dt;
    if(chapter==2){
      float cyc=bossT%10f; boolean open=cyc>6.5f;
      if(open&&!coreOpen)say(L("نورا: «قلب الصدأ بان! ضرب دابا!»","Nora: Rust's core is open! Hit it now!"));
      if(!open&&coreOpen)say(L("الصدأ: «تسد القلب... صدّي معايا.»","Rust: The core closes... rust with me."));
      coreOpen=open;
      float dx=px-boss.x,dz=pz-boss.z;
      if(dx*dx+dz*dz<100){shieldCd=Math.max(shieldCd,1);slowCd=Math.max(slowCd,1);meteorCd=Math.max(meteorCd,1);}
      hud.mech=coreOpen?L("◆ القلب مفتوح — ضرب!","◆ CORE OPEN — strike!"):L("◇ الدرع مسدود — القلب بعد ","◇ Armored — core in ")+Math.max(1,(int)Math.ceil(6.5f-cyc))+L(" ث","s");
    }else if(chapter==7){
      float cyc=bossT%12f;
      if(cyc>7&&silenceT<=0&&silenceCycle!=(int)(bossT/12f)){silenceCycle=(int)(bossT/12f);silenceT=5;say(L("...........","..........."));Sfx.play(sfx.whisper);}
      if(silenceT>0){silenceT-=dt;if(silenceT<=0)say(L("نورا: «صقر! سمعتيني؟ رجع الصوت!»","Nora: Saqr! Can you hear me? Sound is back!"));}
      hud.silenced=silenceT>0;
      hud.mech=silenceT>0?L("✕ الصمت: القدرات ممسوحة — فجّر باش تقطعو","✕ SILENCE: abilities erased — blast to break it"):L("◇ الصمت بعد ","◇ Silence in ")+Math.max(1,(int)Math.ceil(7-cyc))+L(" ث — حضّر الانفجار","s — ready a blast");
    }else if(chapter==8){
      hud.mech=L("◇ صفر كيقلدك — بدّل إيقاعك","◇ Zero mirrors you — change your rhythm");
      if(bossT>6){bossT=0;
        float bx=px-(float)Math.sin(yaw)*7,bz=pz+(float)Math.cos(yaw)*7;
        burst(boss.x,boss.y,boss.z,26,smoke,10,.4f);
        boss.x=Math.max(-36,Math.min(36,bx));boss.z=Math.max(-36,Math.min(36,bz));
        burst(boss.x,boss.y,boss.z,26,zap,10,.4f);Sfx.play(sfx.whisper);
        say(L("صفر: «أنا وراك. ديما وراك.»","Zero: Behind you. Always behind you."));
        if(ghosts.size()<5)ghost(boss.x+4,boss.z+4,1.2f,3);
      }
      if(dashT>0&&rnd.nextInt(20)==0){boss.x=px+(float)Math.sin(yaw)*6;boss.z=pz-(float)Math.cos(yaw)*6;}
    }else if(chapter==9){
      if(pylons.isEmpty()&&bossT<1){
        float[][] pp={{-14,-20},{14,-20},{0,-30}};
        for(float[] q:pp){Block py=foe(q[0],2,q[1],1.4f,4);pylons.add(py);}
        say(L("القبطان: «الدرع ديالي ما كيطيحش. الأبراج أولا، صقر.»","Captain: My shield does not fall. The pylons first, Saqr."));
      }
      pylons.removeIf(py->py.life<=0||!foes.contains(py));
      hud.mech=!pylons.isEmpty()?L("◇ درع القبطان: دمّر الأبراج ","◇ Captain shielded: destroy pylons ")+pylons.size()+"/3"
        :L("◆ الدرع طاح — موجة المسح بعد ","◆ Shield down — wipe wave in ")+Math.max(1,(int)Math.ceil(9-wipeT))+L(" ث، اندفع وسطها","s, dash through it");
      // gravity well pulses
      if(bossT%8f>6.5f){float dx=boss.x-px,dz=boss.z-pz,d=(float)Math.sqrt(dx*dx+dz*dz)+.01f;
        px+=dx/d*dt*3.2f;pz+=dz/d*dt*3.2f;}
      // wipe ring
      wipeT+=dt;
      if(wipeT>9){wipeT=0;wipeR=0;say(L("القبطان: «المسح بدا!»","Captain: The wipe begins!"));Sfx.play(sfx.alarm);}
      if(wipeR<60){float prev=wipeR;wipeR+=dt*11;
        float dx=px-boss.x,dz=pz-boss.z,d=(float)Math.sqrt(dx*dx+dz*dz);
        if(prev<d&&wipeR>=d&&dashT<=0&&shieldT<=0){hp-=Math.round(18*bossDmgMul());flash=1;shake=.9f;say(L("نورا: «اندفع وسط الموجة!»","Nora: Dash through the wave!"));}
      }
    }else hud.mech="";
  }
  void bossTelegraphs(long now){
    if(mode==5&&villain!=null&&bossPhase==2){ // keeper final-phase danger ring
      for(int i=0;i<20;i++){double a=i*Math.PI/10+now*3e-9;
        draw(villain.x+(float)Math.cos(a)*4.5f,.5f,villain.z+(float)Math.sin(a)*4.5f,.4f,.9f,red,1,-2);}}
    if(mode!=3||boss==null)return;
    if(bossPhase==2)for(int i=0;i<20;i++){double a=i*Math.PI/10+now*3e-9;
      draw(boss.x+(float)Math.cos(a)*4.5f,.5f,boss.z+(float)Math.sin(a)*4.5f,.4f,.9f,red,1,-2);}
    if(chapter==2){ // core ring: gold when open, rust-red when armored
      for(int i=0;i<16;i++){double a=i*Math.PI/8+now*2e-9;
        draw(boss.x+(float)Math.cos(a)*3.4f,2.6f+(float)Math.sin(a)*1.2f,boss.z+(float)Math.sin(a)*3.4f,.34f,.34f,coreOpen?gold:red,1,-2);}
      if(coreOpen)glow(boss.x,2.6f,boss.z,7,gold,.8f);
      float cyc=bossT%10f;
      if(!coreOpen&&cyc>5.5f){float r=3.4f+(cyc-5.5f)*2.2f; // core about to open: expanding gold warning ring
        for(int i=0;i<16;i++){double a=i*Math.PI/8;
          draw(boss.x+(float)Math.cos(a)*r,2.6f,boss.z+(float)Math.sin(a)*r,.3f,.3f,gold,1,-2);}}
    }else if(chapter==7&&(silenceT>0||(bossT%12f>5f&&bossT%12f<=7f))){ // silence dome + pre-silence growing ring
      for(int i=0;i<24;i++){double a=i*Math.PI/12+now*1e-9;
        float rr=silenceT>0?9:3+(bossT%12f-5)*3;glow(boss.x+(float)Math.cos(a)*rr,2.5f,boss.z+(float)Math.sin(a)*rr,2.4f,teal,silenceT>0?.5f:.35f);}
    }else if(chapter==8&&bossT>5.2f){ // Zero teleport destination marker (behind player)
      float bx=px-(float)Math.sin(yaw)*7,bz=pz+(float)Math.cos(yaw)*7;
      for(int i=0;i<12;i++){double a=i*Math.PI/6+now*6e-9;
        draw(bx+(float)Math.cos(a)*1.6f,1.2f+(float)Math.sin(a)*1.2f,bz+(float)Math.sin(a)*1.6f,.3f,.3f,zap,1,-2);}
      glow(bx,1.4f,bz,4,zap,.7f);
    }else if(chapter==9){
      if(wipeT>7.5f)glow(boss.x,3,boss.z,6+(wipeT-7.5f)*4,red,.6f); // wipe charging
      for(Block py:pylons){draw(py.x,4.5f,py.z,.5f,5,zap,1,-2);glow(py.x,4.5f,py.z,4,zap,.7f);}
      if(wipeR>0&&wipeR<60)for(int i=0;i<36;i++){double a=i*Math.PI/18;
        draw(boss.x+(float)Math.cos(a)*wipeR,.6f,boss.z+(float)Math.sin(a)*wipeR,.5f,1.1f,red,1,-2);}
    }
  }

  void gainXp(int n){xp+=n;int lv=1+xp/500;if(lv>heroLv){heroLv=lv;hp=maxHp();flash=1;say(L("مستوى جديد! ","Level up! ")+lv);Sfx.play(sfx.chime);}save();}
  void dmgNum(float x,float y,float z,int n){if(dmgNums.size()<24)dmgNums.add(new float[]{x,y,z,n,1});}
  static final String[] LORE={
 "شظية: السقف ماشي سما. السقف باب... ومسدود من الداخل.","شظية: نورا اللولة رسمات النجوم قبل ما تولد نورا الصغيرة.","شظية: كل دار عندها رقم. حتى دار نورا: 13.","شظية: العمدة الصدئ كان كيصلح الناس. دابا كيصلح غير راسو.",
 "شظية: هاد الرملة ماشي رملة. هادا صدأ 300 عام ديال المحركات.","شظية: ملك الرمال كيجمع الذكريات وكيبيعها بالخردة.","شظية: زيز خان الأقفال نهار سمع نورا كتبكي.","شظية: المحاولة 4 ماتت هنا. عطشات... وهي روبوت.",
 "شظية: الجليد كيحفظ كلشي: الورد، والصوت، والوعد اللول.","شظية: ملكة الصمت ما كتقتلش. كتمسح، وكتخليك حي وخاوي.","شظية: تحت الجليد حديقة حقيقية ناعسة من 300 عام.","شظية: إلا سمعتي صوتك فالجليد، ما تجاوبش. ماشي أنت.",
 "شظية: 10 آلاف ناعس، وكل واحد عندو اسم. القبطان حافظهم.","شظية: الأجوف ما عندوش قلب. عندو بلاصتو وكيدور عليها.","شظية: الصناديق 11 خاويين حيت أنت ما متيش. غير تنسيتي.","شظية: فالظلمة الضو كيكذب. صوت نورا لا.",
 "شظية: من هنا كيبان الكوكب الأزرق. وصلنا من شحال هادي.","شظية: القبطان ما خافش من الموت. خاف من الإنسان يفيق.","شظية: المحاولة 13 ما كانتش روبوت. كانت نورا بنفسها.","شظية: الشرارة الأخيرة ما طفاتش. غير بدلات اليد."},
    LORE_EN={
 "Shard: The ceiling is not a sky. It is a door, locked from inside.","Shard: The first Nora drew stars before little Nora was born.","Shard: Every house has a number. Nora's house is 13.","Shard: The Rust Mayor once repaired people. Now only himself.",
 "Shard: This is not sand. It is 300 years of engine rust.","Shard: The Sand King collects memories and sells them for scrap.","Shard: Zeez betrayed the Locks when he heard Nora cry.","Shard: Attempt 4 died here. Of thirst. It was a robot.",
 "Shard: Frost keeps everything: flowers, voices, the first promise.","Shard: The Queen of Silence does not kill. She erases.","Shard: Under the ice sleeps a real garden, 300 years asleep.","Shard: If the ice speaks in your voice, do not answer.",
 "Shard: Ten thousand sleepers, each with a name.","Shard: The Hollow circles where its heart was.","Shard: The 11 boxes are empty because you were forgotten.","Shard: In the dark, light lies. Nora's voice does not.",
 "Shard: From here you see the blue planet. We arrived long ago.","Shard: The Captain feared humans waking, not death.","Shard: Attempt 13 was no robot. It was Nora herself.","Shard: The last spark never died. It changed hands."};
  static final String[][] NPCS={
 {"بيب: «البوابة الكبيرة كتدي لعوالم أخرى، وكل عالم عندو حارس.»","الحاجة مريم: «رسمت نورا نجمة على بابي. ما مسحتهاش.»","ولد السطح: «شفت ضو من شق السقف! غادي نقولها لكلشي!»","الحاجة مريم: «إلا شفتي نجمة، صيفط ليا رسمة.»"},
 {"تاجر الرمال: «ملك الرمال كيخبي شظايا من ذاكرتك.»","زيز: «هنا تصلحت أول مرة. وهنا قررت نخونهم.»","حفار عجوز: «احفر فالرملة تلقى أسماء. ما تقراهاش بصوت عالي.»","زيز: «الريح هنا كتحمل أسماء الموتى.»"},
 {"زمرد العجوز: «فالجليد كل صوت كيتسمع. مشي بشوية.»","بستانية ناعسة: «...الورد غادي يفيق ملي تفيقو نتوما...»","نورا: «صقر، صوتك كيرجع ليا جوج مرات هنا.»","زمرد: «الملكة كانت بستانية... قبل ما تولي صمت.»"},
 {"صوت فالظلمة: «ما تثيقش فالضو... حتى هو كيكذب.»","حارس العنابر: «كنعد الناعسين كل ليلة. البارح نقص واحد.»","المحاولة 7: «أنا أنت... غير ما كملتش. كمل أنت.»","حارس العنابر: «الناعس اللي نقص... كان كيشبه ليك.»"},
 {"صوت القبطان: «هنا الجاذبية ضعيفة... وهنا بدات المحاولة 13.»","نورا: «من هنا الكوكب كيبان قريب بزاف، صقر.»","تسجيل نورا اللولة: «إلا وصلتي هنا، راك تعلمتي. دابا اختار.»","نورا اللولة: «الاختيار ماشي نهاية. الاختيار بداية.»"}},
    NPCS_EN={
 {"Pip: The great gate leads to other worlds. Each has a keeper.","Hajja Maryam: Nora drew a star on my door. I never wiped it.","Roof kid: I saw light through the ceiling crack!","Hajja Maryam: If you see a star, send me a drawing."},
 {"Sand trader: The Sand King hoards shards of your memory.","Zeez: I was repaired here first. Here I chose to betray them.","Old digger: Dig in the rust, find names. Do not read them aloud.","Zeez: The wind here carries the names of the dead."},
 {"Old Jade: In the frost every sound carries. Walk softly.","Sleeping gardener: the flowers wake when you wake...","Nora: Saqr, your voice echoes back twice here.","Jade: The Queen was a gardener... before the silence."},
 {"A voice in the dark: Do not trust the light. It lies too.","Vault keeper: I count the sleepers nightly. One is missing.","Attempt 7: I am you... I just did not finish. You finish.","Vault keeper: The missing sleeper... looked like you."},
 {"Captain: Gravity is weak here. Attempt 13 began here.","Nora: From here the planet looks so close, Saqr.","First Nora: If you reached here, you learned. Now choose.","First Nora: The choice is not an end. It is a beginning."}};
  static final String[][] BOSS_PHASE={
 {"الصدأ: «رجعتي تاني؟»","الصدأ: «كل مرة كتجي، كنصدى أكثر!»","نورا: «قلبو بان! ضرب دابا!»"},
 {"...........","نورا: «صقر؟ جاوبني... صقر!»","نورا: «تفكر الوعد. غير الوعد.»"},
 {"صفر: «عطيني الشرارة...»","صفر: «حافظ حركاتك. حافظ حتى خوفك.»","صفر: «إلا ربحتي... شوف نجمة عليا.»"},
 {"القبطان: «أنا اللي مسحتك 11 مرة.»","القبطان: «إلا فاقو، غيخربو كلشي!»","نورا: «خليهم يختارو، بحال ما اختاريتي أنت.»"}},
    BOSS_PHASE_EN={
 {"Rust: Back again?","Rust: Every time you come, I rust more!","Nora: Its core is open! Hit it now!"},
 {"...........","Nora: Saqr? Answer me... Saqr!","Nora: Remember the promise. Just the promise."},
 {"Zero: Give me the spark...","Zero: I know your moves. I know your fear.","Zero: If you win... see a star for me."},
 {"Captain: I wiped you 11 times.","Captain: If they wake, they ruin everything!","Nora: Let them choose, as you chose."}};
  static final String[] QUEST={"اهزم 5 حراس","اجمع 3 شظايا","اهزم 10 حراس","دمر 20 مبنى","اهزم حارس عالم","اجمع 6 شظايا","اهزم 25 حارس","اجمع 9 شظايا","اهزم حارسين","اجمع 20 شظية",
    "رسائل نورا 1: زور 3 عوالم","رسائل نورا 2: اهزم 40 حارس","رسائل نورا 3: دمر 80 مبنى","رسائل نورا 4: اهزم 4 حراس عوالم","رسائل نورا 5: وصل للمستوى 6","رسائل نورا 6: زور العوالم الخمسة"},
    QUEST_EN={"Defeat 5 guards","Collect 3 shards","Defeat 10 guards","Demolish 20 buildings","Defeat a world keeper","Collect 6 shards","Defeat 25 guards","Collect 9 shards","Defeat 2 keepers","Collect all 20 shards",
    "Nora's Letters 1: visit 3 worlds","Nora's Letters 2: defeat 40 guards","Nora's Letters 3: demolish 80 buildings","Nora's Letters 4: defeat 4 keepers","Nora's Letters 5: reach level 6","Nora's Letters 6: visit all 5 worlds"};
  static final int[] QUEST_N={5,3,10,20,1,6,25,9,2,20,3,40,80,4,6,5};
  // quest stat kinds: 0 kills(total,relative) 1 shards 2 demolished(total,relative) 3 keepers 4 worlds visited 5 hero level
  static final int[] QUEST_KIND={0,1,0,2,3,1,0,1,3,1,4,0,2,3,5,4};
  int questStat(int kind){return kind==0?killsTotal:kind==1?Integer.bitCount(shards):kind==2?demolishedTotal:kind==3?Integer.bitCount(cleared):kind==4?Integer.bitCount(visitedMask):heroLv;}
  int questCur(){if(questIdx>=QUEST.length)return 0;int k=QUEST_KIND[questIdx];
    return Math.max(0,questStat(k)-((k==0||k==2)?questBase:0));}
  void questAdvance(){questIdx++;
    if(questIdx<QUEST.length){int k=QUEST_KIND[questIdx];questBase=(k==0||k==2)?questStat(k):0;}
    save();}
  void roam(float dt){
    if(mode!=5)return;
    if(Math.abs(px)<2.5f&&Math.abs(pz+32)<2){enter(nextWorld());flash=1;return;}
    for(int i=0;i<4;i++){if((districtSeen&1<<i)!=0)continue;float[] dp=DPOS[world*4+i];
      float ddx=px-dp[0],ddz=pz-dp[1];
      if(ddx*ddx+ddz*ddz<49){districtSeen|=1<<i;say("◆ "+L(DISTRICTS[world][i],DISTRICTS_EN[world][i])+" — "+L(DISTRICT_LINE[world][i],DISTRICT_LINE_EN[world][i]));gainXp(25);}}
    float ax=px-5,az=pz-20; npcCd-=dt; if(npcCd<=0&&ax*ax+az*az<25){npcCd=9;say(L(NPCS[world][npcLine%4],NPCS_EN[world][npcLine%4]));npcLine++;}
    for(int i=0;i<4;i++){
      int bit=1<<(world*4+i); float[] q=shardAt(i);
      if((shards&bit)==0&&Math.abs(px-q[0])<1.8f&&Math.abs(pz-q[1])<1.8f){
        shards|=bit; getPreferences(0).edit().putInt("shards",shards).apply(); score+=500; Sfx.play(sfx.grab); say(L(LORE[world*4+i],LORE_EN[world*4+i])); gainXp(120);
        if(shards==(1<<20)-1)runOnUiThread(()->{paused=true;sfx.pauseLoops();Ui.card(this,L("العالم المفتوح","Open World"),L("السر","The Secret"),L("كل الشظايا كتقول جملة وحدة: «ما كانتش 12 محاولة... كانت 13. اللولة كانت نورا.»","Every shard repeats one line: “It was never twelve attempts. It was thirteen. The first was Nora.”"),L("كمل","Continue"),()->{paused=false;sfx.startLoops();},null,null,root);});
      }
    }
    if(parts.size()<280&&rnd.nextInt(3)==0){Block p=new Block(px+rnd.nextInt(36)-18,rnd.nextFloat()*7+.5f,pz+rnd.nextInt(36)-18,gold);p.vy=-.25f;p.size=.05f;p.life=3;parts.add(p);}
    if(villain!=null&&!villainIntroDone){float vx=px-villain.x,vz=pz-villain.z;
      if(vx*vx+vz*vz<625){villainIntroDone=true;bossIntro(L(VILLAINS[world],VILLAINS_EN[world]),bossTip());}}
    if(world>0) for(int i=0;i<2&&parts.size()<300;i++){
      Block p=new Block(px+rnd.nextInt(40)-20,rnd.nextFloat()*9,pz+rnd.nextInt(40)-20,AMB[world]);
      p.vx=world==1?9:0; p.vy=world==2?-2:world==3?1.5f:0; p.size=world==2?.1f:.07f; p.life=2; parts.add(p);
    }
    if(hp<=0){hp=maxHp();enter(world);say(L("نضتي من جديد.","You rise again."));}
  }
  Actor actor(String key){
    try{
      for(String f:getAssets().list("actors")){
        String n=f.toLowerCase(Locale.ROOT); if(!n.endsWith(".glb")&&!n.endsWith(".gltf"))continue;
        n=n.substring(0,n.lastIndexOf('.'));
        if(key.startsWith("=")?n.equals(key.substring(1)):n.contains(key))return Actor.load(getAssets(),"actors/"+f);
      }
      actorError="missing "+key;
    }catch(Exception e){actorError=key+": "+e; android.util.Log.e("ScrapStorm","actor "+key,e);}
    return null;
  }
  int maxHp(){return 100+20*up[0];}
  void save(){
    android.content.SharedPreferences.Editor e=getPreferences(0).edit().putInt("coins",coins).putInt("xp",xp).putInt("quest",questIdx).putInt("killsT",killsTotal).putInt("demoT",demolishedTotal).putInt("questBase",questBase).putInt("visited",visitedMask);
    for(int i=0;i<4;i++)e.putInt("up"+i,up[i]); e.apply();
  }
  void glow(float x,float y,float z,float size,float[] c,float a){glowPts.point(x,y,z,size*vh*.7f,c,a);}
  EGLConfig msaa(EGL10 egl,EGLDisplay display){
    int[] a={EGL10.EGL_RED_SIZE,8,EGL10.EGL_GREEN_SIZE,8,EGL10.EGL_BLUE_SIZE,8,EGL10.EGL_DEPTH_SIZE,16,EGL10.EGL_RENDERABLE_TYPE,4,EGL10.EGL_SAMPLE_BUFFERS,1,EGL10.EGL_SAMPLES,4,EGL10.EGL_NONE};
    EGLConfig[] out=new EGLConfig[1]; int[] n=new int[1]; egl.eglChooseConfig(display,a,out,1,n);
    if(n[0]==0){a[11]=0;a[13]=0;egl.eglChooseConfig(display,a,out,1,n);}
    return out[0];
  }
  void shop(){
    FrameLayout shade=new FrameLayout(this); shade.setBackgroundColor(0xF80C0820); shade.setClickable(true);
    LinearLayout col=column(); col.addView(Ui.text(this,L("متجر الترقيات","Upgrade Shop"),28,Ui.AMBER));
    col.addView(Ui.text(this,L("خردة: ","Scrap: ")+coins,18,Ui.TEAL));
    LinearLayout row=new LinearLayout(this);
    String[] name={L("الهيكل","Armor"),L("الصاعقة","Lightning"),L("درع الخردة","Scrap Shield"),L("المدفع","Cannon")},
      info={L("+20 صحة","+20 health"),L("شحن أسرع","Faster recharge"),L("مدة أطول","Lasts longer"),L("انفجار أكبر","Bigger blast")};
    int[] colors={0xFFB03A48,0xFF7B4FD0,0xFF1F7A4D,0xFFC9641E};
    for(int i=0;i<4;i++){
      final int k=i; LinearLayout box=column(); box.setBackground(Ui.panel(colors[i]&0x00FFFFFF|0x77000000,0xFF1C1440,20,colors[i]));
      box.addView(Ui.text(this,name[i],18,Ui.CREAM));
      box.addView(Ui.text(this,"◆◆◆◆◆".substring(0,up[i])+"◇◇◇◇◇".substring(up[i]),18,Ui.AMBER));
      box.addView(Ui.text(this,info[i],13,Ui.CREAM));
      box.addView(Ui.button(this,up[i]>=5?L("كامل","MAX"):""+(up[i]+1)*150,colors[i],()->{
        int price=(up[k]+1)*150;
        if(up[k]<5&&coins>=price){coins-=price;up[k]++;save();Sfx.play(sfx.grab);root.removeView(shade);shop();}
      }),new LinearLayout.LayoutParams(Ui.dp(120),Ui.dp(42)));
      LinearLayout.LayoutParams lp=new LinearLayout.LayoutParams(Ui.dp(152),Ui.dp(180)); lp.setMargins(Ui.dp(6),Ui.dp(10),Ui.dp(6),Ui.dp(10)); row.addView(box,lp);
    }
    col.addView(row);
    col.addView(Ui.button(this,L("رجوع","Back"),0xFFE8742A,()->{root.removeView(shade);showMenu("");}),new LinearLayout.LayoutParams(Ui.dp(200),Ui.dp(42)));
    shade.addView(col,new FrameLayout.LayoutParams(-2,-2,Gravity.CENTER)); root.addView(shade,-1,-1);
  }
  int nextWorld(){return (world+1)%((cleared&15)==15?5:4);}
  void meteors(float dx,float dy,float dz){
    meteorCd=20; float tx=px+dx*16,tz=pz+dz*16;
    for(int i=0;i<10;i++){
      Block q=new Block(tx+(rnd.nextFloat()-.5f)*14-6,22+i*3,tz+(rnd.nextFloat()-.5f)*14,orange);
      q.vx=8; q.vy=-30; shots.add(q);
    }
    Sfx.play(sfx.meteorSfx); lightT=.5f;
  }
  static final float[] white={1,1,1},SPEED={1,1.45f,.85f,.75f},HP={2,1,2,5};
  static final float[][] CHTINT={{1,1,1},{1,.85f,.7f},{1,.55f,.35f},{.85f,1,.85f},{.6f,.7f,1},{.85f,.6f,1},{1,.55f,.55f},{.65f,.9f,1},{.45f,.45f,.6f},{1,.85f,.4f}},
    WTINT={{1,1,1},{1,.7f,.4f},{.6f,.85f,1},{.9f,.4f,.45f},{1,.9f,.55f}};
  static final int[][] MIX={{0},{0,1},{1,3},{0,2},{0,0,2},{1,2},{0,1,2,3},{2,3},{3,0},{0,1,2,3}},WMIX={{0,1},{1,3},{2,0},{0,3},{1,2,3}};
  float[] tint(){return mode==3?CHTINT[chapter%10]:mode==5?WTINT[world]:white;}
  Actor mob(Block f){Actor a=f.kind==1?srogue:f.kind==2?smage:f.kind==3?warrior:minion; return a!=null?a:minion;}
  void kinds(Block f){
    if(f.size>2){f.kind=mode==3&&chapter==7||mode==5&&world==2?2:3;return;}
    int[] m=mode==3?MIX[chapter%10]:mode==5?WMIX[world]:MIX[6];
    f.kind=m[rnd.nextInt(m.length)]; f.life=HP[f.kind]; f.vx=2;
  }
  void shoot(Block f,float ax,float az,float d,float dt){
    f.vx-=dt; if(f.vx>0)return; f.vx=3.5f;
    Block o=new Block(f.x,1.6f,f.z,zap); o.vx=ax/d*11; o.vz=az/d*11; o.life=3; o.kind=f.size>2?1:0; orbs.add(o);
  }
  void orbsStep(float dt){
    for(Iterator<Block> it=orbs.iterator();it.hasNext();){
      Block o=it.next(); float k=slowT>0?dt*.2f:dt; o.x+=o.vx*k; o.z+=o.vz*k; o.life-=k;
      if(Math.abs(o.x-px)<.9f&&Math.abs(o.z-pz)<.9f){if(shieldT<=0)hp-=Math.round(8*(o.kind==1?bossDmgMul():1)); flash=.7f; shake=.4f; it.remove();}
      else if(o.life<0)it.remove();
    }
  }
  void endRun(){
    mode=0;mx=0;mz=0;held=null; int s=score;
    runOnUiThread(()->{
      if(s>getPreferences(0).getInt("best",0))getPreferences(0).edit().putInt("best",s).apply();
      showMenu(L("نقاطك: ","Score: ")+s+"\n");
    });
  }
  void update(float dt){
    if(hitStop>0){hitStop-=dt;dt*=.12f;}
    weatherT-=dt;
    if(weatherT<=0&&mode!=0){weatherT=.05f;int w=mode==5?world:mode==4?3:chapter%5;
      for(int i=0;i<3&&parts.size()<700;i++){Block q=new Block(px+(rnd.nextFloat()-.5f)*70,16+rnd.nextFloat()*8,pz+(rnd.nextFloat()-.5f)*70,WEATHER[w]);
        q.kind=99;q.life=2.6f;q.size=w==2?.16f:.11f;
        q.vx=w==1?9:w==4?5:(rnd.nextFloat()-.5f)*2; q.vy=w==0?-17:w==2?-2.2f:w==1?-.6f:-1.2f; q.vz=w==1?2:(rnd.nextFloat()-.5f)*2;parts.add(q);}}
    if(paused){fire=false;pulse=false;magnet=false;shieldOn=false;slowOn=false;meteorOn=false;dashOn=false;return;}
    if(start<0){start=0;endRun();}
    if(start>0){mode=start;start=0;level=mode==3?1+chapter/2:mode==5?2:1;world=0;score=0;time=75;reset();hp=maxHp();prevHp=hp;paid=0;kills=0;spawnT=3;alive=0;ghostT=3;storyT=0;said=0;line="";shieldT=0;slowT=0;bossPhase=0;bossT=0;coreOpen=false;silenceT=0;wipeT=0;wipeR=99;pylons.clear();questKills=0;shieldCd=0;slowCd=0;meteorCd=0;boss=null;bossIntroPending=false;if(mode==3&&TYPE[chapter]==2){bossMax=GOAL[chapter]*bossHpMul();boss=foe(0,7,-12,chapter==9?5.5f:4,bossMax);bossIntroPending=true;}if(mode==3&&TYPE[chapter]==6){bossMax=20*bossHpMul();boss=ghost(0,-10,3.5f,bossMax);bossIntroPending=true;}if(mode==5)enter(0);}
    if(bossIntroPending&&mode==3&&boss!=null){bossIntroPending=false;bossIntro(tt(chapter),bossTip());}
    shake*=Math.exp(-7*dt); flash*=Math.exp(-9*dt); boltT-=dt; shieldT-=dt;slowT-=dt;shieldCd-=dt;slowCd-=dt;meteorCd-=dt;
    if(mode==0)yaw+=.12f*dt;
    else{
      comboT-=dt;cool-=dt;if(comboT<=0)combo=1;
      if(mode==1){
        time-=dt;
        if(freed>total*.6f){level++;time+=30;reset();}
        else if(time<=0)endRun();
      }
    }
    float s=(float)Math.sin(yaw),c=(float)Math.cos(yaw),cp=(float)Math.cos(pitch);
    float dx=s*cp,dy=(float)Math.sin(pitch),dz=-c*cp;
    if(mode!=0){
      float mm=(float)Math.sqrt(mx*mx+mz*mz),sc=mm>1?1/mm:1; float spd=dashT>0?26:10; float nx=Math.max(-40,Math.min(40,px+(s*mz+c*mx)*sc*spd*dt)),nz=Math.max(-40,Math.min(40,pz+(s*mx-c*mz)*sc*spd*dt)); if(dashT>0)burst(px,1,pz,2,zap,3,.25f);
      if(!wall(nx,pz))px=nx; if(!wall(px,nz))pz=nz;
      if(fire){Block q=new Block(px,1.5f,pz,gold);q.vx=dx*38;q.vy=dy*38;q.vz=dz*38;shots.add(q);Sfx.play(sfx.shot);shake+=.05f;muzzleT=.09f;}
      if(pulse&&cool<=0&&silenceT<=0)strike(dx,dy,dz);lightT=.4f;
      if(shieldOn&&shieldCd<=0&&silenceT<=0){shieldCd=16;shieldT=8+up[2]*1.5f;lightT=.6f;Sfx.play(sfx.shieldSfx);}
      if(slowOn&&slowCd<=0&&silenceT<=0){slowCd=18;slowT=5;flash=.8f;lightT=.6f;Sfx.play(sfx.slowSfx);}
      if(meteorOn&&meteorCd<=0&&silenceT<=0)meteors(dx,dy,dz);
      if(dashOn&&dashCd<=0&&silenceT<=0){dashCd=4;dashT=.28f;lightT=.3f;Sfx.play(sfx.whoosh);}
      if(magnet){
        if(held!=null){held.vx=dx*34;held.vy=dy*34+2;held.vz=dz*34;held.thrown=true;held=null;Sfx.play(sfx.throwSfx);}
        else grab(dx,dy,dz);
      }
    }
    haunt(dt,s,c); bossMechanics(dt);
    muzzleT-=dt; lightT-=dt; staticT-=dt; audioT-=dt;
    if(hp<prevHp&&mode!=0)Sfx.play(sfx.hurtSfx); prevHp=hp;
    if(audioT<=0){audioT=.25f;
      boolean bossFight=(mode==3&&boss!=null&&boss.life>0&&(TYPE[chapter]==2||TYPE[chapter]==6))
        ||(mode==5&&villain!=null&&nearCam(villain.x,villain.z,32));
      float inten=bossFight?2f:dark>0||mode==4?1.4f:mode==3?.4f+chapter*.07f:mode==5?.5f+world*.12f:.25f;
      float windV=mode==0?.15f:world==1?.85f:world==4?.9f:world==2?.6f:mode==4?.5f:.3f;
      sfx.setLayers(musicOn,Sfx.on,inten,windV,staticT>0?.8f:silenceT>0?.25f:0);}
    if((mode==1||mode==2)&&hp<=0){hp=maxHp();flash=1;say(L("نضتي من جديد.","You rise again."));}
    roam(dt); orbsStep(dt);
    if(shieldT>0)for(List<Block> l:Arrays.asList(foes,ghosts))for(Block f:l){float ax=f.x-px,az=f.z-pz;if(ax*ax+az*az<10)f.life-=bossDamage(f,3*dt);}
    fire=false;pulse=false;magnet=false; shieldOn=false;slowOn=false;meteorOn=false;dashOn=false; dashCd-=dt;dashT-=dt;
    if(held!=null){held.x=px+dx*3;held.y=Math.max(.5f,1.5f+dy*3);held.z=pz+dz*3;}
    for(Iterator<Block> it=shots.iterator();it.hasNext();){
      Block q=it.next(); q.x+=q.vx*dt;q.y+=q.vy*dt;q.z+=q.vz*dt;
      boolean hit=q.y<0||touching(q,false)||nearFoe(q);
      if(hit)blast(q.x,q.y,q.z,3.5f+up[3]*.4f,18+up[3]*2); else burst(q.x,q.y,q.z,1,orange,1,.2f);
      if(hit||Math.abs(q.x)+Math.abs(q.z)>120||q.y>60)it.remove();
    }
    Block impact=null;
    for(Block b:blocks) if(b.loose&&!b.still&&b!=held){
      if(b.mesh!=null&&b.y>.6f)b.rot+=260*dt;
      float ox=b.x,oy=b.y,oz=b.z; b.vy-=(world==4?4:20)*dt;b.x+=b.vx*dt;b.y+=b.vy*dt;b.z+=b.vz*dt;
      int k=cell(b.x,b.z); float floor=k<0?.5f:top[k]+.5f;
      if(b.thrown&&(b.y<floor||touching(b,true)||nearFoe(b))){b.thrown=false;impact=b;}
      if(b.y<floor){
        if(oy>=floor-.4f){
          b.y=floor;b.vy*=-.3f;b.vx*=.75f;b.vz*=.75f;
          if(k>=0&&!b.barrel&&Math.abs(b.vy)<1&&Math.abs(b.vx)+Math.abs(b.vz)<1.5f){b.still=true;b.x=Math.round(b.x);b.z=Math.round(b.z);top[k]++;}
        } else {b.x=ox;b.z=oz;b.vx*=-.4f;b.vz*=-.4f;if(b.y<.5f){b.y=.5f;b.vy=0;}}
      }
    }
    if(impact!=null)blast(impact.x,impact.y,impact.z,3.5f,18);
    while(!booms.isEmpty()){Block q=booms.remove(booms.size()-1);blocks.remove(q);blast(q.x,q.y,q.z,4.5f,24);}
    for(Iterator<Block> it=parts.iterator();it.hasNext();){
      Block p=it.next(); p.life-=dt; if(p.life<=0){it.remove();continue;}
      if(p.kind!=99)p.vy+=(p.c==smoke?3:p.c==AMB[world]?0:world==4?-3:-14)*dt; if(p.kind==99&&p.y<.2f)p.life=0; p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;
      if(p.c==smoke){p.vx*=.96f;p.vy*=.96f;p.vz*=.96f;p.size+=dt;}
    }
    if(mode==3){
      spawnT-=dt;
      if(TYPE[chapter]<4&&spawnT<0&&foes.size()<(chapter==0?2:3+chapter/2)){
        spawnT=3-chapter*.2f; double a=rnd.nextDouble()*6.28;
        if(TYPE[chapter]==2)foe(boss.x,boss.y,boss.z,.9f,1); else foe((float)Math.cos(a)*34,1,(float)Math.sin(a)*34,.9f,1);
      }
      for(Iterator<Block> it=foes.iterator();it.hasNext();){
        Block f=it.next(); boolean big=f.size>2;
        if(f.life<=0){burst(f.x,f.y,f.z,30,orange,16,.35f);Sfx.play(sfx.boom);kills++;killsTotal++;questKills++;gainXp(f.size>2?250:35);dmgNum(f.x,f.y+2,f.z,f.size>2?1000:100);score+=big?1000:100;it.remove();continue;}
        if(pylons.contains(f)){f.y=2;continue;}
        float ax=px-f.x,ay=(big?f.size*.8f:1)-f.y,az=pz-f.z,d=(float)Math.sqrt(ax*ax+ay*ay+az*az)+.01f;
        float spd=(big?(d<16?0:3+bossPhase):(2.4f+chapter*.2f)*SPEED[f.kind])*(slowT>0?.2f:1);
        if(big){float v=spd*dt/d;f.x+=ax*v;f.y+=ay*v;f.z+=az*v; if(d<30)shoot(f,ax,az,d,dt);}
        else{float[] st=steer(f,px,pz,dt);f.x+=st[0]*spd*dt;f.z+=st[1]*spd*dt;f.y+=(1-f.y)*Math.min(1,dt*3);}
        if(!big&&f.kind==2&&d<28)shoot(f,ax,az,d,dt);
        if(!big&&d<(shieldT>0?2.8f:1.5f)){if(shieldT>0){kills++;killsTotal++;score+=100;} if(shieldT<=0)hp-=10;flash=1;shake=.6f;burst(f.x,f.y,f.z,20,red,10,.2f);it.remove();}
      }
      storyT+=dt;
      float done=TYPE[chapter]==0?freed*100f/total/GOAL[chapter]:TYPE[chapter]==1||TYPE[chapter]==5?kills/(float)GOAL[chapter]:TYPE[chapter]==3||TYPE[chapter]==4?storyT/GOAL[chapter]:1-boss.life/bossMax;
      goalP=done; if(chapter>=3&&hp>0&&hp<maxHp()&&(int)storyT!=(int)(storyT-dt))hp++;
      if(said==0&&storyT>1.5f&&chapter==0){say(L("يسار: تحرك. يمين: شوف. إطلاق كيهدم، مغناطيس كيشد ويرمي.","Left: move. Right: look. Fire demolishes, Magnet grabs and throws."));said=1;}
      else if(said==1&&storyT>8&&chapter==0){say(L(RADIO[chapter][0],RADIO_EN[chapter][0]));said=2;}
      else if(said==0&&storyT>3){say(L(RADIO[chapter][0],RADIO_EN[chapter][0]));said=1;} else if(said==1&&done>=.5f&&storyT>10){say(L(RADIO[chapter][1],RADIO_EN[chapter][1]));said=2;}
      if(said==2&&done>=.75f&&storyT>14){say(L(RADIO2[chapter],RADIO2_EN[chapter]));said=3;}
      boolean won=hp>0&&done>=1;
      if(won||hp<=0){
        mode=0;mx=0;mz=0;held=null;
        if(won){chapter++;getPreferences(0).edit().putInt("story4",chapter%TYPE.length).apply();}
        runOnUiThread(()->{
          if(chapter>=TYPE.length){chapter=0;skyOpen=true;getPreferences(0).edit().putBoolean("sky",true).apply();choice();}
          else brief(won?L("تمت المهمة! ","Mission complete! "):L("فشلتي! ","Failed! "));
        });
      }
    }
    radioT+=dt; String vis=silenceT>0?"...........":mode!=3&&mode!=5||radioT>line.length()/28f+5?"":line.substring(0,Math.min(line.length(),(int)(radioT*28)));
    radio.post(()->{radio.setText(vis);radio.setVisibility(vis.isEmpty()?View.INVISIBLE:View.VISIBLE);});
    String goal=mode==1?L("المرحلة ","Level ")+level+"  •  "+(int)time+L(" ث"," s"):mode==2?L("لعب حر","Free Play"):mode==3?tt(chapter)+"  •  "+(TYPE[chapter]==2||TYPE[chapter]==6?L("دمر القفل","Destroy the Lock"):TYPE[chapter]==3||TYPE[chapter]==4?L("قاوم ","Survive ")+(int)Math.max(0,GOAL[chapter]-storyT)+L(" ث"," s"):TYPE[chapter]==0?L("اهدم ","Demolish ")+freed*100/total+"/"+GOAL[chapter]+"%":(TYPE[chapter]==5?L("الممسوحين ","Erased "):L("الحراس ","Guards "))+kills+"/"+GOAL[chapter]):mode==4?L("ليلة الرعب","Night Terror")+"  •  "+(int)alive+L(" ث"," s"):mode==5?L(WORLDS[world],WORLDS_EN[world])+"  ◆ "+Integer.bitCount(shards)+"/20":"";
    if(questIdx<QUEST.length&&questCur()>=QUEST_N[questIdx]){int reward=200+questIdx*50;coins+=reward;gainXp(150);
      say(L("مهمة كملات! +","Quest complete! +")+reward+L(" خردة"," scrap"));Sfx.play(sfx.chime);questAdvance();}
    hud.quest=questIdx<QUEST.length?L(QUEST[questIdx],QUEST_EN[questIdx]):""; hud.hero="Lv "+heroLv+"  XP "+xp%500+"/500";
    hud.map(px,pz,yaw,mode==5?-32:999,foes.size()+ghosts.size());
    if(mode==3&&boss!=null&&boss.life>0)hud.target(boss.x,boss.z);
    else if(mode==5&&villain!=null&&villain.life>0)hud.target(villain.x,villain.z);
    else if(mode==5)hud.target(0,-32); else hud.target(9999,9999);
    for(Iterator<float[]> it=dmgNums.iterator();it.hasNext();){float[] dn=it.next();dn[1]+=dt*2;dn[4]-=dt;if(dn[4]<=0)it.remove();}
    hud.show(mode,hp*100/maxHp(),score,combo,cool,mode==3?goalP:freed/(total*.6f),goal);
    if(mode==3&&boss!=null)bossPhases(boss,bossMax); if(mode==5&&villain!=null)bossPhases(villain,villainMax);
    if(mode==3&&(TYPE[chapter]==2||TYPE[chapter]==6)&&boss!=null)hud.boss(Math.max(0,boss.life)/bossMax,tt(chapter));
    else if(mode==5&&villain!=null)hud.boss(Math.max(0,villain.life)/villainMax,L(VILLAINS[world],VILLAINS_EN[world]));
    else hud.boss(-1,"");
    int earn=score/10-paid; if(earn>0){coins+=earn;paid+=earn;}
    int cd=cool>0?(int)Math.ceil(cool):0;
    if(cd!=strikeShown){strikeShown=cd;runOnUiThread(()->{strikeBtn.setText(cd>0?""+cd:L("صاعقة","Strike"));strikeBtn.setAlpha(cd>0?.45f:1f);});}
    int sc=(int)Math.ceil(Math.max(0,shieldCd)),wc=(int)Math.ceil(Math.max(0,slowCd));
    int mc=(int)Math.ceil(Math.max(0,meteorCd)); int dc=(int)Math.ceil(Math.max(0,dashCd)); if(dc!=dashShown){dashShown=dc;runOnUiThread(()->{dashBtn.setText(dc>0?""+dc:L("اندفاع","Dash"));dashBtn.setAlpha(dc>0?.45f:1f);});}
    if(sc*10000+wc*100+mc!=cdKey){cdKey=sc*10000+wc*100+mc;runOnUiThread(()->{meteorBtn.setText(mc>0?""+mc:L("نيازك","Meteor"));meteorBtn.setAlpha(mc>0?.45f:1f);shieldBtn.setText(sc>0?""+sc:L("درع","Shield"));shieldBtn.setAlpha(sc>0?.45f:1f);slowBtn.setText(wc>0?""+wc:L("زمن","Time"));slowBtn.setAlpha(wc>0?.45f:1f);});}
    boolean playing=mode!=0; if(playing!=shown){shown=playing;runOnUiThread(()->controls.setVisibility(playing?View.VISIBLE:View.GONE));}
  }

  void shader(int type,String src){int s=GLES20.glCreateShader(type);GLES20.glShaderSource(s,src);GLES20.glCompileShader(s);GLES20.glAttachShader(prog,s);}
  public void onSurfaceCreated(GL10 g,EGLConfig cfg){
    prog=GLES20.glCreateProgram();
    shader(GLES20.GL_VERTEX_SHADER,"uniform mat4 m;attribute vec4 p;attribute float s;varying float v;varying float f;varying vec3 l;"
      +"void main(){gl_Position=m*p;v=s;l=p.xyz;f=clamp((gl_Position.w-15.0)/75.0,0.0,0.9);}");
    shader(GLES20.GL_FRAGMENT_SHADER,"precision mediump float;uniform vec4 c;uniform vec3 fog;uniform float win;uniform vec4 lamp;varying float v;varying float f;varying vec3 l;"
      +"void main(){if(win<-1.5){gl_FragColor=c;return;}if(win<0.0){vec3 d=normalize(l);vec3 k=mix(fog,vec3(0.05,0.04,0.16),clamp(d.y*2.5,0.0,1.0));"
      +"k+=vec3(1.0,0.6,0.3)*pow(max(dot(d,normalize(vec3(0.3,0.16,-1.0))),0.0),300.0);k=mix(k,vec3(0.2,0.55,0.9)+d*0.25,c.a*step(0.975,dot(d,normalize(vec3(-0.4,0.45,-0.8)))));gl_FragColor=vec4(k*(1.0-0.9*lamp.w),1.0);return;}"
      +"vec3 col=c.rgb*v;float h=min(abs(l.x),abs(l.z)),y=abs(l.y);"
      +"if(win>0.0){if(y<0.24&&h<0.32&&h>0.04&&max(abs(l.x),abs(l.z))>0.47)col=win>1.5?vec3(1.0,0.82,0.42):vec3(0.09,0.14,0.26);"
      +"else if(y<0.47&&(y>0.43||h>0.43))col*=0.7;}"
      +"float L=mix(1.0,1.0-smoothstep(lamp.z*0.3,lamp.z,distance(gl_FragCoord.xy,lamp.xy)),lamp.w);vec3 o=mix(col,fog,f)*(0.05+0.95*L);o=mix(o,o*o*(3.0-2.0*o),0.45);gl_FragColor=vec4(o,c.a);}");
    GLES20.glLinkProgram(prog);
    aPos=GLES20.glGetAttribLocation(prog,"p"); aShade=GLES20.glGetAttribLocation(prog,"s");
    uM=GLES20.glGetUniformLocation(prog,"m"); uC=GLES20.glGetUniformLocation(prog,"c");
    uF=GLES20.glGetUniformLocation(prog,"fog"); uW=GLES20.glGetUniformLocation(prog,"win"); uL=GLES20.glGetUniformLocation(prog,"lamp");
    int main=prog; gProg=GLES20.glCreateProgram(); prog=gProg;
    shader(GLES20.GL_VERTEX_SHADER,"uniform mat4 m;attribute vec3 p;attribute float s;attribute vec4 c;varying vec4 v;void main(){gl_Position=m*vec4(p,1.0);gl_PointSize=s/max(gl_Position.w,0.1);v=c;}");
    shader(GLES20.GL_FRAGMENT_SHADER,"precision mediump float;varying vec4 v;void main(){float d=max(0.0,1.0-length(gl_PointCoord-0.5)*2.0);gl_FragColor=vec4(v.rgb,v.a*d*d);}");
    GLES20.glLinkProgram(gProg);
    gM=GLES20.glGetUniformLocation(gProg,"m"); gP=GLES20.glGetAttribLocation(gProg,"p"); gS=GLES20.glGetAttribLocation(gProg,"s"); gC=GLES20.glGetAttribLocation(gProg,"c");
    // Merged cube batch program: per-vertex color/win/local, one draw for thousands of cubes
    cProg=GLES20.glCreateProgram(); prog=cProg;
    shader(GLES20.GL_VERTEX_SHADER,"uniform mat4 m;attribute vec3 p;attribute float s;attribute vec4 c;attribute float w;attribute vec3 l;varying float v;varying float f;varying vec3 lo;varying vec4 vc;varying float vw;"
      +"void main(){gl_Position=m*vec4(p,1.0);v=s;lo=l;vc=c;vw=w;f=clamp((gl_Position.w-15.0)/75.0,0.0,0.9);}");
    shader(GLES20.GL_FRAGMENT_SHADER,"precision mediump float;uniform vec3 fog;uniform vec4 lamp;varying float v;varying float f;varying vec3 lo;varying vec4 vc;varying float vw;"
      +"void main(){if(vw<-1.5){gl_FragColor=vc;return;}if(vw<0.0){vec3 d=normalize(lo);vec3 k=mix(fog,vec3(0.05,0.04,0.16),clamp(d.y*2.5,0.0,1.0));"
      +"k+=vec3(1.0,0.6,0.3)*pow(max(dot(d,normalize(vec3(0.3,0.16,-1.0))),0.0),300.0);k=mix(k,vec3(0.2,0.55,0.9)+d*0.25,vc.a*step(0.975,dot(d,normalize(vec3(-0.4,0.45,-0.8)))));gl_FragColor=vec4(k*(1.0-0.9*lamp.w),1.0);return;}"
      +"vec3 col=vc.rgb*v;float h=min(abs(lo.x),abs(lo.z)),y=abs(lo.y);"
      +"if(vw>0.0){if(y<0.24&&h<0.32&&h>0.04&&max(abs(lo.x),abs(lo.z))>0.47)col=vw>1.5?vec3(1.0,0.82,0.42):vec3(0.09,0.14,0.26);"
      +"else if(y<0.47&&(y>0.43||h>0.43))col*=0.7;}"
      +"float L=mix(1.0,1.0-smoothstep(lamp.z*0.3,lamp.z,distance(gl_FragCoord.xy,lamp.xy)),lamp.w);vec3 o=mix(col,fog,f)*(0.05+0.95*L);o=mix(o,o*o*(3.0-2.0*o),0.45);gl_FragColor=vec4(o,vc.a);}");
    GLES20.glLinkProgram(cProg); prog=main;
    cM=GLES20.glGetUniformLocation(cProg,"m"); cF=GLES20.glGetUniformLocation(cProg,"fog"); cL=GLES20.glGetUniformLocation(cProg,"lamp");
    cP=GLES20.glGetAttribLocation(cProg,"p"); cS=GLES20.glGetAttribLocation(cProg,"s"); cC=GLES20.glGetAttribLocation(cProg,"c");
    cW=GLES20.glGetAttribLocation(cProg,"w"); cLo=GLES20.glGetAttribLocation(cProg,"l");
    batchDirty=true; staticKey=-999; decorBatches.clear(); graveBatches.clear();
    int[][] q={{-1,-1},{1,-1},{1,1},{-1,-1},{1,1},{-1,1}};
    float[] shade={.65f,.82f,.35f,1f,.5f,.92f},d=new float[144]; int n=0;
    for(int face=0;face<6;face++) for(int[] uv:q){
      int ax=face/2; float[] p=new float[3];
      p[ax]=face%2==0?-.48f:.48f; p[(ax+1)%3]=uv[0]*.48f; p[(ax+2)%3]=uv[1]*.48f;
      d[n++]=p[0];d[n++]=p[1];d[n++]=p[2];d[n++]=shade[face];
    }
    cubeTpl=d; cube=ByteBuffer.allocateDirect(576).order(ByteOrder.nativeOrder()).asFloatBuffer(); cube.put(d);
    models.load(getAssets()); minion=actor("minion"); warrior=actor("warrior"); srogue=actor("skeleton_rogue"); smage=actor("skeleton_mage");
    String[] who={"=rogue","=barbarian","=mage","=knight","=rogue_hooded"}; for(int i=0;i<5;i++)npcs[i]=actor(who[i]);
    actorCount=(minion!=null?1:0)+(warrior!=null?1:0)+(srogue!=null?1:0)+(smage!=null?1:0); for(Actor a:npcs)if(a!=null)actorCount++;
    runOnUiThread(()->{if(menu.getVisibility()==View.VISIBLE)showMenu("");}); if(mode==0)reset();
  }
  public void onSurfaceChanged(GL10 g,int w,int h){vw=w;vh=h;GLES20.glViewport(0,0,w,h);Matrix.perspectiveM(proj,0,70,w/(float)h,.1f,200);}
  void draw(float x,float y,float z,float w,float h,float[] c,float alpha,float win){
    (alpha>=1?dynCubes:transCubes).cube(cubeTpl,x,y,z,w,h,c,alpha,win);
  }
  void drawCubeList(CubeList cl,float[] fg){
    if(cl.n==0)return; drawCalls++;
    GLES20.glUseProgram(cProg);
    GLES20.glUniformMatrix4fv(cM,1,false,vp,0);
    GLES20.glUniform3f(cF,fg[0]+flash*.5f,fg[1]+flash*.3f,fg[2]);
    GLES20.glUniform4fv(cL,1,lamp,0);
    FloatBuffer b=cl.buffer(); int stride=48;
    b.position(0);GLES20.glEnableVertexAttribArray(cP);GLES20.glVertexAttribPointer(cP,3,GLES20.GL_FLOAT,false,stride,b);
    b.position(3);GLES20.glEnableVertexAttribArray(cS);GLES20.glVertexAttribPointer(cS,1,GLES20.GL_FLOAT,false,stride,b);
    b.position(4);GLES20.glEnableVertexAttribArray(cC);GLES20.glVertexAttribPointer(cC,4,GLES20.GL_FLOAT,false,stride,b);
    b.position(8);GLES20.glEnableVertexAttribArray(cW);GLES20.glVertexAttribPointer(cW,1,GLES20.GL_FLOAT,false,stride,b);
    b.position(9);GLES20.glEnableVertexAttribArray(cLo);GLES20.glVertexAttribPointer(cLo,3,GLES20.GL_FLOAT,false,stride,b);
    GLES20.glDrawArrays(GLES20.GL_TRIANGLES,0,cl.n/12);
    GLES20.glDisableVertexAttribArray(cP);GLES20.glDisableVertexAttribArray(cS);GLES20.glDisableVertexAttribArray(cC);
    GLES20.glDisableVertexAttribArray(cW);GLES20.glDisableVertexAttribArray(cLo);
  }
  void drawGlow(){
    if(glowPts.n==0)return; drawCalls++;
    GLES20.glUseProgram(gProg); GLES20.glUniformMatrix4fv(gM,1,false,vp,0);
    FloatBuffer b=glowPts.buffer(); int stride=32;
    b.position(0);GLES20.glEnableVertexAttribArray(gP);GLES20.glVertexAttribPointer(gP,3,GLES20.GL_FLOAT,false,stride,b);
    b.position(3);GLES20.glEnableVertexAttribArray(gS);GLES20.glVertexAttribPointer(gS,1,GLES20.GL_FLOAT,false,stride,b);
    b.position(4);GLES20.glEnableVertexAttribArray(gC);GLES20.glVertexAttribPointer(gC,4,GLES20.GL_FLOAT,false,stride,b);
    GLES20.glDrawArrays(GLES20.GL_POINTS,0,glowPts.n/8);
    GLES20.glDisableVertexAttribArray(gP);GLES20.glDisableVertexAttribArray(gS);GLES20.glDisableVertexAttribArray(gC);
  }
  void rebuildStatic(){
    int key=world*1000+chapter*10+(skyOpen?1:0);
    if(key==staticKey)return; staticKey=key;
    skyCubes.clear(); staticCubes.clear();
    skyCubes.cube(cubeTpl,0,1.7f,0,170,170,night,skyOpen||world==4?1:0,-1);
    int n=skyOpen||world==4?240:chapter*24;
    for(int i=0;i<n;i++)skyCubes.cube(cubeTpl,stars[i][0]*75,1.7f+stars[i][1]*75,stars[i][2]*75,.28f,.28f,gold,1,-2);
    if(!skyOpen&&world<4){
      for(int i=-4;i<=4;i++){staticCubes.cube(cubeTpl,i*16,26,0,1.2f,1.2f,150,night,1,0);staticCubes.cube(cubeTpl,0,26,i*16,150,1.2f,1.2f,night,1,0);}
      if(chapter>0)for(int i=0;i<chapter*3;i++)staticCubes.cube(cubeTpl,-20+i*4,25.4f,-10+i*2,.5f,.3f,gold,1,-2);
    }
    if(world==4||skyOpen){skyCubes.cube(cubeTpl,-30,34,-70,14,14,zap,1,-2);skyCubes.cube(cubeTpl,-34,38,-70,5,5,white,1,-2);}
    for(int i=-10;i<10;i++)for(int j=-10;j<10;j++)staticCubes.cube(cubeTpl,i*8+4,-.5f,j*8+4,8.4f,1,ROAD[world],1,0);
    for(int i=-2;i<=2;i++)for(int j=-2;j<=2;j++)staticCubes.cube(cubeTpl,i*8+.5f,-.47f,j*8+.5f,4,1,WALK[world],1,0);
  }
  void rebuildBatches(){
    if(!batchDirty)return; batchDirty=false;
    models.freeBatches(decorBatches); models.freeBatches(graveBatches);
    List<Models.Inst> inst=new ArrayList<>(),gr=new ArrayList<>();
    for(Block b:decor)if(b.mesh!=null){float u=b.size>0?unit*b.size:unit;inst.add(new Models.Inst(b.mesh,b.x,0,b.z,b.rot,u,u,u));}
    for(Block b:far)if(b.mesh!=null)inst.add(new Models.Inst(b.mesh,b.x,0,b.z,0,7/b.mesh.size(0),b.size/b.mesh.size(1),7/b.mesh.size(2)));
    for(Block b:graves)if(b.mesh!=null)gr.add(new Models.Inst(b.mesh,b.x,0,b.z,b.rot,unit,unit,unit));
    decorBatches.addAll(models.buildBatches(inst));
    graveBatches.addAll(models.buildBatches(gr));
  }

  void blob(float x,float z,float r,float alpha){
    if(alpha<=.02f||r<=0)return;
    float ox=r*.22f,oz=r*.3f; // consistent sun direction
    draw(x+ox,.015f,z+oz,r*2,.01f,black,alpha*.45f,-2);
    draw(x+ox*.6f,.02f,z+oz*.6f,r*1.45f,.01f,black,alpha*.65f,-2);
    draw(x,.025f,z,r*.95f,.01f,black,alpha,-2);
  }
  void drawModels(){
    
    float[] fg=slowT>0?slowFog:FOG[world]; models.begin(fg[0]+flash*.5f,fg[1]+flash*.3f,fg[2],lamp);
    for(int i=0;i<25;i++){
      Models.Mesh m=towers[i]; if(m==null||broken[i])continue;
      drawCalls++;models.draw(m,vp,(i/5-2)*8+.5f,0,(i%5-2)*8+.5f,0,2.6f/m.size(0),height[i]/m.size(1),2.6f/m.size(2));
    }
    for(Block b:blocks) if(b.mesh!=null&&nearCam(b.x,b.z,58)){
      float k=2.2f/Math.max(b.mesh.size(0),b.mesh.size(2)); drawCalls++;models.draw(b.mesh,vp,b.x,b.y-.5f,b.z,b.rot,k,k,k);
    }
    rebuildBatches();
    for(Models.Batch bt:decorBatches){models.drawBatch(bt,vp);drawCalls++;}
    if(dark>0)for(Models.Batch bt:graveBatches){models.drawBatch(bt,vp);drawCalls++;}
    float t=System.nanoTime()%1000000000000L*1e-9f;
    float[] tn=tint();
    for(Block g:ghosts){
      Actor a=mob(g);
      if(a!=null){drawCalls+=a.parts.size();a.draw(models,vp,g.x,0,g.z,g.size>2?g.size*1.6f:1.9f,(float)Math.toDegrees(Math.atan2(px-g.x,pz-g.z)),true,t,tn);}
    }
    if(mode==5&&npcs[world]!=null){drawCalls+=npcs[world].parts.size();npcs[world].draw(models,vp,5,0,20,1.9f,(float)Math.toDegrees(Math.atan2(px-5,pz-20)),false,t,white);}
    for(Block f:foes){
      Actor a=mob(f);
      if(a!=null){drawCalls+=a.parts.size();a.draw(models,vp,f.x,f.size>2?f.y-f.size*.8f:f.y-1,f.z,f.size>2?f.size*1.6f:1.9f,(float)Math.toDegrees(Math.atan2(px-f.x,pz-f.z)),true,t,tn);}
    }
    if(dark==0)for(int i=0;i<6;i++){
      Actor a=npcs[i%4]; if(a==null)continue;
      int dir=i%2==0?1:-1; float z=dir*((t*1.6f+i*11)%56-28),x=-12+8*(i%4)+(i>3?1.5f:0);
      drawCalls+=a.parts.size();a.draw(models,vp,x,0,z,1.8f,dir>0?0:180,true,t,white);
    }
    models.end();
  }
  public void onDrawFrame(GL10 g){
    long now=System.nanoTime(); update(Math.min(.03f,(now-last)/1e9f)); last=now;
    float cp=(float)Math.cos(pitch),ex=px+(rnd.nextFloat()-.5f)*shake,ey=1.7f+(rnd.nextFloat()-.5f)*shake;
    Matrix.setLookAtM(cam,0,ex,ey,pz,ex+(float)Math.sin(yaw)*cp,ey+(float)Math.sin(pitch),pz-(float)Math.cos(yaw)*cp,0,1,0);
    Matrix.multiplyMM(vp,0,proj,0,cam,0);
    GLES20.glClear(GLES20.GL_COLOR_BUFFER_BIT|GLES20.GL_DEPTH_BUFFER_BIT);
    GLES20.glEnable(GLES20.GL_DEPTH_TEST);GLES20.glDisable(GLES20.GL_BLEND);
    float[] fg=slowT>0?slowFog:FOG[world];
    lamp[0]=vw/2f;lamp[1]=vh/2f;lamp[3]=dark;
    double tSec=now*1e-9;
    float flick=dark>0?(float)(.93+.05*Math.sin(tSec*23)+.04*Math.sin(tSec*41+1.7))*(((int)(tSec*7))%29==0?.72f:1f):1f;
    lamp[2]=vh*(dark==1?.2f:.65f)*flick*(1+Math.min(1.1f,Math.max(0,muzzleT)*9)+Math.min(.5f,Math.max(0,lightT)*.8f));
    drawCalls=0; dynCubes.clear(); transCubes.clear(); glowPts.clear();
    rebuildStatic();
    // collect dynamic cubes (merged into 1 opaque + 1 transparent draw)
    for(Block b:far) if(b.mesh==null) draw(b.x,b.size/2,b.z,7,b.size,world==0?night:WALK[world],1,0);
    for(Block b:blocks) if(b.mesh==null&&nearCam(b.x,b.z,58)&&(b.tower<0||broken[b.tower]||towers[b.tower]==null)) draw(b.x,b.y,b.z,b.barrel?.7f:1,1,b.c,1,b.win);
    for(Block b:shots) draw(b.x,b.y,b.z,b.c==orange?1.2f:.45f,b.c==orange?1.2f:.45f,b.c,1,0);
    for(Block f:foes){
      if(minion!=null)continue;
      float k=f.size,ax=px-f.x,az=pz-f.z,d=(float)Math.sqrt(ax*ax+az*az)+.01f;
      draw(f.x,f.y,f.z,k,k*.6f,smoke,1,0); draw(f.x+ax/d*k*.5f,f.y,f.z+az/d*k*.5f,k*.3f,k*.2f,red,1,0); draw(f.x,f.y+k*.4f,f.z,k*1.8f,.08f,walk,1,0);
    }
    for(Block e:ghosts){
      if((e.size>2?warrior:minion)!=null)continue;
      float k=e.size/1.2f,ax=px-e.x,az=pz-e.z,d=(float)Math.sqrt(ax*ax+az*az)+.01f,ux=ax/d,uz=az/d,j=(rnd.nextFloat()-.5f)*.1f*k;
      float[] col=mode==5&&e.size>2?VC[world]:shadow;
      for(int side=-1;side<=1;side+=2){
        draw(e.x-uz*side*.18f*k,.38f*k,e.z+ux*side*.18f*k,.2f*k,.76f*k,col,1,0);
        draw(e.x-uz*side*.45f*k,1f*k,e.z+ux*side*.45f*k,.14f*k,.85f*k,col,1,0);
      }
      draw(e.x,1.1f*k,e.z,.62f*k,.72f*k,col,1,0);draw(e.x+j,1.68f*k,e.z,.4f*k,.38f*k,col,1,0);
      draw(e.x+ux*.22f*k+j,1.7f*k,e.z+uz*.22f*k,.1f*k,.08f*k,red,1,-2);
      if(e.size>2)for(int side=-1;side<=1;side+=2)draw(e.x-uz*side*.3f*k,2.1f*k,e.z+ux*side*.3f*k,.12f*k,.45f*k,world==1||world==2?zap:red,1,-2);
    }
    if(mode==5){
      float[] pc=FOG[nextWorld()];
      for(int i=0;i<28;i++){double a=i*Math.PI/14+now*1e-9;draw((float)Math.cos(a)*3,3.2f+(float)Math.sin(a)*3,-32,.5f,.5f,i%2==0?zap:pc,1,-2);}
      for(int i=0;i<16;i++){double a=i*.9+now*3e-9;float r=i*.17f;draw((float)Math.cos(a)*r,3.2f+(float)Math.sin(a)*r,-32,.22f,.22f,pc,1,-2);}
      float bob=(float)Math.sin(now*4e-9)*.1f;
      if(npcs[world]==null){draw(5,.7f+bob,20,.8f,.9f,teal,1,0);draw(5,1.5f+bob,20,.55f,.45f,teal,1,0);draw(5,1.55f+bob,20.3f,.15f,.15f,zap,1,-2);draw(5,2f+bob,20,.06f,.45f,gold,1,-2);}
      for(int i=0;i<4;i++)if((shards&1<<(world*4+i))==0){float[] q=shardAt(i);draw(q[0],1+bob*3,q[1],.35f,.6f,gold,1,-2);}
    }
    if(shieldT>0)for(int i=0;i<12;i++){double a=i*Math.PI/6+now*4e-9;draw(px+(float)Math.cos(a)*2.2f,.9f+(i%3)*.35f,pz+(float)Math.sin(a)*2.2f,.28f,.28f,i%2==0?gold:zap,1,-2);}
    if(boltT>0) for(int i=0;i<17;i++) for(int k=0;k<4;k++){
      float f=k/4f; draw(bolt[i][0]+(bolt[i+1][0]-bolt[i][0])*f,bolt[i][1]+(bolt[i+1][1]-bolt[i][1])*f,bolt[i][2]+(bolt[i+1][2]-bolt[i][2])*f,.22f,.6f,zap,1,-2);
    }
    bossTelegraphs(now);
    for(int i=0;i<4;i++){float[] dp=DPOS[world*4+i];float sx2=dp[0]+2.2f,sz2=dp[1]+2.2f;
      if(!nearCam(sx2,sz2,55))continue;
      draw(sx2,1.1f,sz2,.16f,2.2f,walk,1,0);
      draw(sx2,2.35f,sz2,1.5f,.55f,(districtSeen&1<<i)!=0?gold:teal,1,-2);}
    // transparent: layered blob shadows (player/enemies/boss/NPCs/blocks), orbs, damage numbers
    for(int i=0;i<25;i++)if(!broken[i])blob((i/5-2)*8+.5f,(i%5-2)*8+.5f,2.4f,.34f);
    if(mode!=0)blob(px,pz,dashT>0?1.5f:1.05f,.5f);
    for(Block f:foes){float h=Math.max(0,f.y-1);blob(f.x,f.z,f.size*(.75f+h*.06f),.52f*Math.max(.35f,1-h*.07f));}
    for(Block e:ghosts)blob(e.x,e.z,e.size*.95f,e.size>2?.6f:.5f);
    if(mode==5)blob(5,20,1f,.5f);
    if(dark==0){float tt2=System.nanoTime()%1000000000000L*1e-9f;
      for(int i=0;i<6;i++){int dir=i%2==0?1:-1;float pz2=dir*((tt2*1.6f+i*11)%56-28),px2=-12+8*(i%4)+(i>3?1.5f:0);
        if(nearCam(px2,pz2,55))blob(px2,pz2,.95f,.45f);}}
    int shadowCap=0;
    for(Block b:blocks){if(shadowCap>=70)break;
      if(b.loose&&b!=held&&nearCam(b.x,b.z,38)){blob(b.x,b.z,.85f,.42f*Math.max(.3f,1-Math.max(0,b.y-1)*.08f));shadowCap++;}}
    if(held!=null)blob(held.x,held.z,.9f,.45f);
    for(Block o:orbs)draw(o.x,o.y,o.z,.3f,.3f,zap,1,-2);
    for(float[] dn:dmgNums)draw(dn[0],dn[1],dn[2],.18f+dn[3]/4000f,.3f,gold,Math.max(0,dn[4]),-2);
    // glow points: particles + effects in ONE point-sprite draw
    for(Block p:parts){if(!nearCam(p.x,p.z,50))continue;
      glow(p.x,p.y,p.z,p.size*2.2f,p.c,Math.min(1,p.life)*(p.c==smoke?.3f:.85f));}
    for(Block q:shots)glow(q.x,q.y,q.z,q.c==orange?3.4f:2f,q.c==orange?orange:gold,.85f);
    for(Block o:orbs)glow(o.x,o.y,o.z,1.6f,teal,.9f);
    if(boltT>0)for(int i=0;i<18;i++)glow(bolt[i][0],bolt[i][1],bolt[i][2],3f,zap,.45f);
    for(Block e:ghosts)glow(e.x,e.size*1.4f,e.z,e.size,red,.4f);
    if(mode==5){
      for(int i=0;i<14;i++){double a=i*Math.PI/7;glow((float)Math.cos(a)*3,3.2f+(float)Math.sin(a)*3,-32,2.2f,FOG[nextWorld()],.45f);}
      for(int i=0;i<4;i++)if((shards&1<<(world*4+i))==0){float[] q=shardAt(i);glow(q[0],1,q[1],2f,gold,.6f);}
    }
    // dynamic lights: street lamps (flicker), muzzle, abilities, boss aura, grave lanterns
    for(int i=0;i<lampPts.size();i++){float[] lp=lampPts.get(i);if(!nearCam(lp[0],lp[2],50))continue;
      float fl=.8f+.2f*(float)Math.sin(tSec*17+i*2.39)+(((int)(tSec*5)+i)%31==0?-.45f:0);
      glow(lp[0],lp[1],lp[2],2.8f,gold,(dark>0?.75f:.3f)*Math.max(.25f,fl));}
    if(muzzleT>0)glow(px+(float)Math.sin(yaw)*1.5f,1.5f,pz-(float)Math.cos(yaw)*1.5f,3.2f,orange,Math.min(.95f,muzzleT*10));
    if(lightT>0&&mode!=0)glow(px,1.6f,pz,5.5f,shieldT>0?gold:slowT>0?zap:teal,Math.min(.55f,lightT));
    if(mode==3&&boss!=null&&boss.life>0){float[] ac=chapter==2?orange:chapter==7?teal:chapter==8?zap:red;
      glow(boss.x,boss.size*1.1f,boss.z,boss.size*2f,ac,.32f+.14f*(float)Math.sin(tSec*6));}
    if(mode==5&&villain!=null)glow(villain.x,villain.size*1.1f,villain.z,villain.size*2f,red,.35f+.14f*(float)Math.sin(tSec*6));
    if(dark>0){int gc=0;for(Block gr:graves){if(gc>=26)break;if(!nearCam(gr.x,gr.z,42))continue;
      glow(gr.x,1.15f,gr.z,.85f,teal,.28f+.16f*(float)Math.sin(tSec*9+gc*1.7));gc++;}}
    // ---- render: sky(1) static cubes(1) dynamic cubes(1) models(batches+towers+actors) transparent(1) glow(1)
    GLES20.glDepthMask(false); drawCubeList(skyCubes,fg); GLES20.glDepthMask(true);
    drawCubeList(staticCubes,fg);
    drawCubeList(dynCubes,fg);
    drawModels();
    GLES20.glEnable(GLES20.GL_BLEND);GLES20.glDepthMask(false);
    GLES20.glBlendFunc(GLES20.GL_SRC_ALPHA,GLES20.GL_ONE_MINUS_SRC_ALPHA);
    drawCubeList(transCubes,fg);
    GLES20.glBlendFunc(GLES20.GL_SRC_ALPHA,GLES20.GL_ONE);
    drawGlow();
    GLES20.glDepthMask(true);GLES20.glDisable(GLES20.GL_BLEND);
    lastDrawCalls=drawCalls;
  }
}
