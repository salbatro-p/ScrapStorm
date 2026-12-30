package com.scrapstorm.reforge.blackoutlab;
import java.util.Base64;
import java.nio.charset.StandardCharsets;
public final class TelemetryDecoderTest {
    private static int checks=0;
    private static void check(boolean b) { checks++; if (!b) throw new AssertionError("check "+checks); }
    private static String chunk(long id,int part,int count,String body){return "I/godot ( 1234): SCRAPSTORM_QA_PART "+id+" "+part+" "+count+" "+body;}
    private static String decoded(String s){return new String(Base64.getDecoder().decode(s),StandardCharsets.UTF_8);}
    public static void main(String[] args) {
        TelemetryDecoder d=new TelemetryDecoder();
        String a=new String(new char[240]).replace('\0','x'), b=new String(new char[240]).replace('\0','y');
        check(d.accept("I/ScrapStormNativeGate( 1234): TRUNCATED_TELEMETRY=I/godot ( 1234): SCRAPSTORM_QA {}")==null);
        check("{}".equals(d.accept("I/godot ( 1234): SCRAPSTORM_QA {}")));
        check(d.accept(chunk(1,0,3,a))==null);
        check(d.accept(chunk(2,0,2,b))==null);
        check(d.accept(chunk(1,1,3,"clipped"))==null);
        check(d.accept(chunk(1,2,3,"end="))==null);
        check(decoded(b+"done").equals(d.accept(chunk(2,1,2,"done"))));
        check(decoded(a+b+"end=").equals(d.accept(chunk(1,1,3,b))));
        check(d.accept(chunk(3,0,999,""))==null);
        check(d.accept(chunk(4,4,1,""))==null);
        check(d.accept(chunk(5,0,2,a))==null);
        check(d.accept(chunk(5,0,2,b))==null);
        check(d.accept(chunk(5,1,2,"bad"))==null);
        check(d.accept(chunk(6,0,2,a))==null);
        check(d.accept(chunk(6,0,2,a))==null);
        check(decoded(a+"end=").equals(d.accept(chunk(6,1,2,"end="))));
        StringBuilder large=new StringBuilder("{\"state\":\"play\",\"message\":\"");
        for(int i=0;i<560;i++)large.append("نبضة-");
        large.append("\"}");
        String wire=Base64.getEncoder().encodeToString(large.toString().getBytes(StandardCharsets.UTF_8));
        int total=(wire.length()+239)/240;
        String result=null;
        for(int i=0;i<total;i++){
            String line=chunk(7,i,total,wire.substring(i*240,Math.min(wire.length(),(i+1)*240)));
            check(line.getBytes(StandardCharsets.UTF_8).length<320);
            String output=d.accept(line);
            if(i<total-1)check(output==null);else result=output;
        }
        check(large.toString().equals(result));
        // A malformed base64 line or self-generated diagnostic cannot produce a record.
        check(d.accept(chunk(8,0,1,"!"))==null);
        check(d.accept("I/ScrapStormNativeGate( 214): "+chunk(8,0,1,"e30="))==null);
        System.out.println("TELEMETRY_DECODER "+checks+"/"+checks);
    }
}
