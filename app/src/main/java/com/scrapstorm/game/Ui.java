package com.scrapstorm.game;
import android.content.Context;
import android.graphics.*;
import android.graphics.drawable.GradientDrawable;
import android.view.*;
import android.widget.*;

class Ui {
  static final int INK=0xF2120C26,AMBER=0xFFFFB627,TEAL=0xFF19C3C9,CORAL=0xFFFF5D5D,PLUM=0xFF7B4FD0,CREAM=0xFFFFF3D6;
  static float D=1;
  static int dp(float v){return (int)(v*D);}
  static GradientDrawable panel(int from,int to,float radius,int stroke){
    GradientDrawable g=new GradientDrawable(GradientDrawable.Orientation.TL_BR,new int[]{from,to});
    g.setCornerRadius(dp(radius)); g.setStroke(dp(1.5f),stroke); return g;
  }
  static TextView text(Context c,String s,float size,int color){
    TextView t=new TextView(c); t.setText(s); t.setTextSize(size); t.setTextColor(color);
    t.setGravity(Gravity.CENTER); t.setShadowLayer(8,0,2,0xAA000000); return t;
  }
  static TextView button(Context c,String s,int color,Runnable r){
    TextView b=text(c,s,18,CREAM); b.setTypeface(Typeface.DEFAULT_BOLD);
    b.setBackground(panel(color,color&0x00FFFFFF|0x99000000,14,0x66FFFFFF));
    b.setOnTouchListener((v,e)->{
      int a=e.getActionMasked();
      if(a==MotionEvent.ACTION_DOWN)v.animate().scaleX(.94f).scaleY(.94f).setDuration(60);
      else if(a==MotionEvent.ACTION_UP||a==MotionEvent.ACTION_CANCEL){v.animate().scaleX(1).scaleY(1).setDuration(90);if(a==MotionEvent.ACTION_UP)r.run();}
      return true;
    });
    return b;
  }
  static void card(Context c,String kicker,String title,String body,String yes,Runnable onYes,String no,Runnable onNo,ViewGroup root){
    FrameLayout shade=new FrameLayout(c); shade.setBackgroundColor(0xCC07040F); shade.setClickable(true);
    LinearLayout box=new LinearLayout(c); box.setOrientation(LinearLayout.VERTICAL);
    box.setPadding(dp(28),dp(16),dp(28),dp(16)); box.setBackground(panel(0xFF1C1440,INK,22,AMBER));
    box.addView(text(c,kicker,13,TEAL));
    TextView head=text(c,title,26,AMBER); head.setTypeface(Typeface.DEFAULT_BOLD); box.addView(head);
    TextView t=text(c,body,17,CREAM); t.setLineSpacing(0,1.25f);
    ScrollView sc=new ScrollView(c); sc.addView(t); box.addView(sc,new LinearLayout.LayoutParams(-1,0,1));
    LinearLayout row=new LinearLayout(c); row.setGravity(Gravity.CENTER);
    String[] names={yes,no}; Runnable[] acts={onYes,onNo};
    for(int i=0;i<2;i++){
      if(names[i]==null)continue;
      Runnable act=acts[i];
      LinearLayout.LayoutParams q=new LinearLayout.LayoutParams(dp(190),dp(46)); q.setMargins(dp(8),dp(10),dp(8),0);
      row.addView(button(c,names[i],i==0?0xFFE8742A:PLUM,()->{root.removeView(shade);act.run();}),q);
    }
    box.addView(row);
    FrameLayout.LayoutParams lp=new FrameLayout.LayoutParams(dp(540),-1,Gravity.CENTER); lp.setMargins(0,dp(12),0,dp(12));
    shade.addView(box,lp); root.addView(shade,-1,-1);
  }
  static class Logo extends View {
    final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
    Logo(Context c){super(c);}
    @Override protected void onDraw(Canvas k){
      float w=getWidth()/2f,h=getHeight()/2f,r=Math.min(w,h)*.92f;
      Path hex=new Path();
      for(int i=0;i<6;i++){double a=Math.PI/3*i-Math.PI/2;float x=w+(float)Math.cos(a)*r,y=h+(float)Math.sin(a)*r;if(i==0)hex.moveTo(x,y);else hex.lineTo(x,y);}
      hex.close();
      p.setStyle(Paint.Style.FILL);p.setColor(INK);k.drawPath(hex,p);
      p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(r*.08f);p.setColor(AMBER);k.drawPath(hex,p);
      Path b=new Path(); b.moveTo(w+r*.12f,h-r*.65f); b.lineTo(w-r*.35f,h+r*.08f); b.lineTo(w-r*.02f,h+r*.08f);
      b.lineTo(w-r*.14f,h+r*.65f); b.lineTo(w+r*.38f,h-r*.12f); b.lineTo(w+r*.04f,h-r*.12f); b.close();
      p.setStyle(Paint.Style.FILL);p.setShader(new LinearGradient(w,h-r,w,h+r,AMBER,CORAL,Shader.TileMode.CLAMP));
      k.drawPath(b,p);p.setShader(null);
      p.setColor(TEAL);k.drawCircle(w+r*.42f,h-r*.42f,r*.07f,p);
    }
  }
  static class Hud extends View {
    final Paint p=new Paint(Paint.ANTI_ALIAS_FLAG);
    volatile int mode,hp,score,combo; volatile float cool,prog,bossHp=-1; volatile String goal="",bossName="",quest="",hero="",mech=""; volatile boolean silenced; volatile float mpx,mpz,myaw,mgate=999,tx=9999,tz=9999; volatile int mfoes;
    Hud(Context c){super(c);p.setTypeface(Typeface.DEFAULT_BOLD);}
    void show(int mode,int hp,int score,int combo,float cool,float prog,String goal){
      this.mode=mode;this.hp=hp;this.score=score;this.combo=combo;this.cool=cool;this.prog=prog;this.goal=goal;postInvalidate();
    }
    void boss(float hp,String name){bossHp=hp;bossName=name;}
    void map(float x,float z,float yaw,float gate,int foes){mpx=x;mpz=z;myaw=yaw;mgate=gate;mfoes=foes;}
    void target(float x,float z){tx=x;tz=z;}
    void bar(Canvas k,float y,float v,int color){
      p.setColor(0x88000000);k.drawRoundRect(dp(24),y,dp(264),y+dp(9),dp(5),dp(5),p);
      p.setColor(color);k.drawRoundRect(dp(24),y,dp(24)+dp(240)*Math.max(0,Math.min(1,v)),y+dp(9),dp(5),dp(5),p);
    }
    @Override protected void onDraw(Canvas k){
      if(mode==0)return;
      float cx=getWidth()/2f,cy=getHeight()/2f;
      p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(dp(2));p.setColor(cool<=0?AMBER:CREAM);
      k.drawCircle(cx,cy,dp(9),p);k.drawPoint(cx,cy,p);
      p.setStyle(Paint.Style.FILL);p.setColor(0xAA120C26);k.drawRoundRect(dp(12),dp(10),dp(276),dp(78),dp(14),dp(14),p);
      p.setColor(CREAM);p.setTextSize(dp(13));p.setTextAlign(Paint.Align.CENTER);k.drawText(goal,dp(144),dp(32),p);
      bar(k,dp(43),prog,TEAL);
      if(mode>=3)bar(k,dp(60),hp/100f,CORAL);
      p.setTextAlign(Paint.Align.RIGHT);p.setTextSize(dp(24));p.setColor(AMBER);k.drawText(""+score,getWidth()-dp(20),dp(36),p);
      if(combo>1){p.setTextSize(dp(17));p.setColor(CORAL);k.drawText("×"+combo,getWidth()-dp(20),dp(60),p);}
      if(bossHp>=0){float w=getWidth()*.52f,x=(getWidth()-w)/2,y=dp(52);
        p.setColor(0xAA120C26);k.drawRoundRect(x-dp(6),y-dp(22),x+w+dp(6),y+dp(18),dp(10),dp(10),p);
        p.setTextAlign(Paint.Align.CENTER);p.setTextSize(dp(14));p.setColor(AMBER);k.drawText(bossName,getWidth()/2f,y-dp(6),p);
        p.setColor(0x88000000);k.drawRoundRect(x,y,x+w,y+dp(10),dp(5),dp(5),p);
        p.setColor(CORAL);k.drawRoundRect(x,y,x+w*Math.max(0,Math.min(1,bossHp)),y+dp(10),dp(5),dp(5),p);
        p.setColor(0x66FFFFFF);for(int i=1;i<4;i++)k.drawRect(x+w*i/4,y,x+w*i/4+dp(2),y+dp(10),p);
        if(!mech.isEmpty()){p.setTextSize(dp(13));p.setColor(TEAL);k.drawText(mech,getWidth()/2f,y+dp(30),p);}}
      if(silenced){p.setColor(0x66000000);k.drawRect(0,0,getWidth(),getHeight(),p);
        p.setTextAlign(Paint.Align.CENTER);p.setTextSize(dp(30));p.setColor(CREAM);k.drawText(". . . . . . .",getWidth()/2f,getHeight()*.3f,p);}
      // quest tracker + hero level (top-left under panel)
      p.setTextAlign(Paint.Align.LEFT);p.setTextSize(dp(12));p.setColor(TEAL);
      if(!quest.isEmpty())k.drawText("◆ "+quest,dp(16),dp(96),p);
      p.setColor(CREAM);k.drawText(hero,dp(16),dp(112),p);
      // minimap / compass (top-right under score): player center, gate gold, north marker rotates with yaw
      float mx0=getWidth()-dp(70),my0=dp(118),mr=dp(46);
      p.setColor(0xAA120C26);k.drawCircle(mx0,my0,mr,p);
      p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(dp(2));p.setColor(0x66FFFFFF);k.drawCircle(mx0,my0,mr,p);p.setStyle(Paint.Style.FILL);
      float na=-myaw; p.setColor(CREAM);p.setTextSize(dp(13));p.setTextAlign(Paint.Align.CENTER);
      k.drawText("N",mx0+(float)Math.sin(na)*(mr-dp(10)),my0-(float)Math.cos(na)*(mr-dp(10))+dp(5),p);
      if(mgate<900){float gx=Math.max(-1,Math.min(1,(0-mpx)/45f)),gz=Math.max(-1,Math.min(1,(mgate-mpz)/45f));
        float rx=gx*(float)Math.cos(myaw)-gz*(float)Math.sin(myaw),rz=gx*(float)Math.sin(myaw)+gz*(float)Math.cos(myaw);
        p.setColor(AMBER);k.drawCircle(mx0+rx*(mr-dp(8)),my0+rz*(mr-dp(8)),dp(5),p);}
      if(mfoes>0){p.setColor(CORAL);p.setTextSize(dp(11));k.drawText("⚔"+mfoes,mx0,my0+mr+dp(14),p);}
      p.setColor(TEAL);k.drawCircle(mx0,my0,dp(4),p);
      if(tx<9000){float dx=tx-mpx,dz=tz-mpz,dist=(float)Math.sqrt(dx*dx+dz*dz);
        float rx=dx*(float)Math.cos(myaw)-dz*(float)Math.sin(myaw),rz=dx*(float)Math.sin(myaw)+dz*(float)Math.cos(myaw);
        float m=Math.max(Math.abs(rx),Math.abs(rz)); if(m>0){rx/=m;rz/=m;}
        float ox=mx0+rx*(mr-dp(8)),oy=my0+rz*(mr-dp(8));
        p.setColor(AMBER);Path d=new Path();d.moveTo(ox,oy-dp(7));d.lineTo(ox+dp(5),oy);d.lineTo(ox,oy+dp(7));d.lineTo(ox-dp(5),oy);d.close();k.drawPath(d,p);
        p.setTextSize(dp(11));p.setTextAlign(Paint.Align.CENTER);k.drawText((int)dist+"m",mx0,my0+mr+dp(26),p);}
      if(mode>=3&&hp<25){p.setStyle(Paint.Style.STROKE);p.setStrokeWidth(dp(10));p.setColor(0x55FF2222);
        k.drawRect(dp(5),dp(5),getWidth()-dp(5),getHeight()-dp(5),p);p.setStyle(Paint.Style.FILL);}
    }
  }
}
