package com.scrapstorm.game;
import android.media.*;
import java.util.Random;

class Sfx {
  static final int SR=22050;
  interface Wave { double at(double t); }
  final AudioTrack boom,shot,pulse,grab,music,beat,whisper,screech,whoosh,chime,alarm;
  // v18: layered music (base/tension/boss, same 4s loop, volume-crossfaded), ambience loops, ability SFX variety
  final AudioTrack musicTension,musicBoss,wind,staticNoise,shieldSfx,slowSfx,meteorSfx,strikeSfx,throwSfx,hurtSfx,bossIntroSfx;
  boolean loopsStarted,loopsPaused;
  Sfx(){
    Random r=new Random(7); double[] lp={0};
    boom=make(.8,t->{lp[0]+=(r.nextDouble()*2-1-lp[0])*.12; return (lp[0]*2.2+Math.sin(2*Math.PI*52*t))*Math.exp(-5*t)*.7;});
    shot=make(.25,t->Math.sin(2*Math.PI*(700*t-900*t*t))*Math.exp(-12*t)*.5);
    pulse=make(.6,t->Math.sin(2*Math.PI*(60*t+420*t*t))*(1-t/.6)*.7);
    grab=make(.3,t->Math.sin(2*Math.PI*330*t)*Math.sin(2*Math.PI*14*t)*.4);
    double[] lo={0},hi={0};
    beat=make(.3,t->(Math.sin(2*Math.PI*50*t)*Math.exp(-20*t)+(t>.15?Math.sin(2*Math.PI*44*t)*Math.exp(-20*(t-.15))*.7:0))*.9);
    whisper=make(1.5,t->{double n=r.nextDouble()*2-1;hi[0]+=(n-hi[0])*.5;lo[0]+=(n-lo[0])*.15;return (hi[0]-lo[0])*Math.sin(Math.PI*t/1.5)*(.6+.4*Math.sin(2*Math.PI*7*t))*.6;});
    screech=make(.7,t->Math.sin(2*Math.PI*900*t+9*Math.sin(2*Math.PI*37*t))*Math.exp(-3*t)*.5);
    double[] bass={55,55,65.4,55,73.4,55,82.4,65.4};
    // Layer 1 (always): soft sub pulse + warm pad chord (A minor) — exploration
    music=make(4,t->{double n=t%.5;
      double sub=Math.sin(2*Math.PI*bass[(int)(t*2)%8]*t)*Math.exp(-3*n)*.5;
      double pad=(Math.sin(2*Math.PI*220*t)+Math.sin(2*Math.PI*261.6*t)*.7+Math.sin(2*Math.PI*329.6*t)*.5)*(.5+.5*Math.sin(2*Math.PI*t/4))*.12;
      return sub*.6+pad;});
    // Layer 2 (danger/dark): hats + minor arp — fades in with intensity
    double[] arp={440,523.3,659.3,523.3,587.3,440,392,493.9};
    musicTension=make(4,t->{double n=t%.25,k=t%.5;
      double hat=(t+.125)%.25<.03?(r.nextDouble()-.5)*.35:0;
      double a=Math.sin(2*Math.PI*arp[(int)(t*4)%8]*t)*Math.exp(-9*n)*.3;
      double kick=Math.sin(2*Math.PI*48*k)*Math.exp(-10*k)*.5;
      return hat+a+kick;});
    // Layer 3 (boss): driving kick, distorted bass, dissonant lead stab
    musicBoss=make(4,t->{double n=t%.25,k=t%.5;
      double kick=Math.sin(2*Math.PI*(42*k+6*(1-Math.exp(-30*k))))*Math.exp(-8*k);
      double low=Math.signum(Math.sin(2*Math.PI*bass[(int)(t*4)%8]*t))*Math.exp(-6*n)*.3;
      double lead=(int)(t*2)%4==3?Math.sin(2*Math.PI*466.2*t)*Math.exp(-6*(t%.5))*.22:0;
      double hat=(t+.25)%.5<.05?(r.nextDouble()-.5)*.4:0;
      return (kick*.7+low+lead+hat)*.5;});
    // Ambience: wind (slow filtered-noise swell) + radio static (band noise + crackle)
    double[] wl={0};
    wind=make(4,t->{wl[0]+=(r.nextDouble()*2-1-wl[0])*.02;
      return wl[0]*(1.6+.9*Math.sin(2*Math.PI*t/4)+.5*Math.sin(2*Math.PI*t/1.7));});
    double[] sh={0},sl={0};
    staticNoise=make(2,t->{double n=r.nextDouble()*2-1;sh[0]+=(n-sh[0])*.6;sl[0]+=(n-sl[0])*.08;
      double crackle=r.nextDouble()>.997?.8:0;
      return (sh[0]-sl[0])*.5+crackle*(r.nextDouble()-.5);});
    shieldSfx=make(.7,t->(Math.sin(2*Math.PI*392*t)+Math.sin(2*Math.PI*587*t)*.6)*Math.sin(Math.PI*t/.7)*.45);
    slowSfx=make(.9,t->Math.sin(2*Math.PI*(880*t-520*t*t))*Math.exp(-2.5*t)*.5);
    meteorSfx=make(1.1,t->Math.sin(2*Math.PI*(1600*t-1100*t*t))*(t/1.1)*.45);
    strikeSfx=make(.55,t->{double n=r.nextDouble()*2-1;
      return (n*.7+Math.sin(2*Math.PI*90*t)*.8)*Math.exp(-7*t)*.8;});
    throwSfx=make(.3,t->(r.nextDouble()*2-1)*Math.sin(Math.PI*t/.3)*(.3+.7*t/.3)*.45);
    hurtSfx=make(.25,t->Math.sin(2*Math.PI*(180*t-260*t*t))*Math.exp(-9*t)*.8);
    bossIntroSfx=make(1.4,t->(Math.sin(2*Math.PI*55*t)+Math.sin(2*Math.PI*58.3*t))*(1-Math.exp(-3*t))*Math.exp(-1.6*t)*.55);
    whoosh=make(.35,t->(r.nextDouble()*2-1)*Math.sin(Math.PI*t/.35)*.5);
    chime=make(.8,t->(Math.sin(2*Math.PI*880*t)+Math.sin(2*Math.PI*1320*t)*.6+Math.sin(2*Math.PI*1760*t)*.3)*Math.exp(-4*t)*.4);
    alarm=make(.6,t->Math.sin(2*Math.PI*(t<.3?620:440)*t)*Math.exp(-2*t)*.45);
    music.setLoopPoints(0,SR*4,-1); musicTension.setLoopPoints(0,SR*4,-1); musicBoss.setLoopPoints(0,SR*4,-1);
    wind.setLoopPoints(0,SR*4,-1); staticNoise.setLoopPoints(0,SR*2,-1);
  }
  static AudioTrack make(double sec,Wave w){
    short[] d=new short[(int)(SR*sec)];
    for(int i=0;i<d.length;i++) d[i]=(short)(Math.max(-1,Math.min(1,w.at(i/(double)SR)))*30000);
    AudioTrack a=new AudioTrack(AudioManager.STREAM_MUSIC,SR,AudioFormat.CHANNEL_OUT_MONO,AudioFormat.ENCODING_PCM_16BIT,d.length*2,AudioTrack.MODE_STATIC);
    a.write(d,0,d.length); return a;
  }
  static boolean on=true;
  AudioTrack[] loops(){return new AudioTrack[]{music,musicTension,musicBoss,wind,staticNoise};}
  void startLoops(){if(loopsStarted&&!loopsPaused)return;
    for(AudioTrack a:loops()){try{if(loopsPaused)a.play();else{a.stop();a.reloadStaticData();a.play();}}catch(Exception ignored){}}
    loopsStarted=true;loopsPaused=false;}
  void pauseLoops(){if(!loopsStarted||loopsPaused)return;for(AudioTrack a:loops())try{a.pause();}catch(Exception ignored){}loopsPaused=true;}
  // intensity 0..2 (explore -> danger -> boss); wind/static 0..1. Called throttled, not per frame.
  void setLayers(boolean musicOn,boolean sndOn,float intensity,float windVol,float staticVol){
    float i=Math.max(0,Math.min(2,intensity));
    music.setVolume(musicOn?.55f:0);
    musicTension.setVolume(musicOn?Math.min(1,i)*.8f:0);
    musicBoss.setVolume(musicOn?Math.max(0,i-1)*.95f:0);
    wind.setVolume(sndOn?Math.max(0,Math.min(1,windVol))*.5f:0);
    staticNoise.setVolume(sndOn?Math.max(0,Math.min(1,staticVol))*.35f:0);
  }
  void release(){for(AudioTrack a:new AudioTrack[]{boom,shot,pulse,grab,music,beat,whisper,screech,whoosh,chime,alarm,musicTension,musicBoss,wind,staticNoise,shieldSfx,slowSfx,meteorSfx,strikeSfx,throwSfx,hurtSfx,bossIntroSfx})a.release();}
  static void play(AudioTrack a){if(!on)return;a.stop();a.reloadStaticData();a.play();}
}
