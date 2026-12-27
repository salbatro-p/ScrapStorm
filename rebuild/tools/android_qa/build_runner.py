import os,sys,subprocess,tempfile,zipfile
from pathlib import Path
here=Path(__file__).resolve().parent
sdk=Path(os.environ['ANDROID_SDK_ROOT']);bt=sdk/'build-tools/36.1.0';platform=sdk/'platforms/android-36'
jar=platform/'android.jar';libs=[platform/'optional/android.test.runner.jar',platform/'optional/android.test.base.jar']
out=Path(sys.argv[1]).resolve();out.parent.mkdir(parents=True,exist_ok=True)
key=Path(os.environ['SCRAPSTORM_QA_KEY']);ecj=Path(os.environ['SCRAPSTORM_ECJ'])
def run(*args):subprocess.run([str(x) for x in args],check=True)
with tempfile.TemporaryDirectory(prefix='scrapstorm-lab-') as tmp:
    t=Path(tmp);classes=t/'classes';classes.mkdir();dex=t/'dex';dex.mkdir();res=t/'resources.apk'
    run(bt/'aapt2','link','-I',jar,'--manifest',here/'AndroidManifest.xml','--min-sdk-version','29','--target-sdk-version','34','--version-code','1','--version-name','1.0','-o',res)
    boot=os.pathsep.join(map(str,[jar,*libs,bt/'core-lambda-stubs.jar']))
    run('java','-jar',ecj,'-source','8','-target','8','-proc:none','-bootclasspath',boot,'-classpath',boot,'-d',classes,here/'ScrapStormGate.java',here/'TelemetryDecoder.java')
    testjar=t/'runner.jar'
    with zipfile.ZipFile(testjar,'w') as z:
      for f in classes.rglob('*.class'):z.write(f,f.relative_to(classes).as_posix())
    run(bt/'d8','--min-api','29','--release','--lib',jar,'--lib',libs[0],'--lib',libs[1],'--output',dex,testjar)
    unsigned=t/'unsigned.apk'
    with zipfile.ZipFile(res) as zin,zipfile.ZipFile(unsigned,'w',compression=zipfile.ZIP_DEFLATED) as zout:
      for i in zin.infolist():zout.writestr(i,zin.read(i.filename))
      for f in dex.glob('classes*.dex'):zout.write(f,f.name)
    aligned=t/'aligned.apk'
    run(bt/'zipalign','-P','16','-f','4',unsigned,aligned)
    run(bt/'apksigner','sign','--ks',key,'--ks-key-alias','androiddebugkey','--ks-pass','env:SCRAPSTORM_QA_PASS','--key-pass','env:SCRAPSTORM_QA_PASS','--out',out,aligned)
    run(bt/'apksigner','verify','--verbose','--print-certs',out)
    run(bt/'zipalign','-c','-P','16','4',out)
