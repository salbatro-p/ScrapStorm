"""Extract actual continuous native mapped anatomy and normalized weights
from V87B. No runtime assets changed. Authoring seed for independent skin
underlay experiment, not a gameplay-ready rig."""
from pathlib import Path
here=Path(__file__).resolve().parent
driver=(here/'build_saqr_v87b_continuous_shell.py').read_text()
needle="exec(compile(source,str(here/'build_saqr_v87_anatomical_shell.py'),'exec')"
assert needle in driver
inject="""# Export actual continuous underlay source before segmented meshes exist.
# Exclude human head, which is intentionally covered by separate robotic helmet.
# Leave original broad body geometry but pull it slightly inward under armor.
face_zone=np.argmax(W[F].mean(1),axis=1)
np.savez_compressed(out/'continuous_underlay_source.npz',positions=(Q2-N*.012).astype(np.float32),normals=N.astype(np.float32),faces=F[face_zone!=names.index('Head')].astype(np.uint32),weights=W.astype(np.float32),names=np.array(names),root=np.array([0.,0.,0.]))
print('CONTINUOUS_SOURCE',len(Q2),len(F),len(names),flush=True)
raise SystemExit(0)
"""
driver=driver.replace(needle,"source=source.replace('# Generate separate material patches',"+repr(inject)+"+'\\n# Generate separate material patches')\n"+needle)
exec(compile(driver,str(here/'build_saqr_v87b_continuous_shell.py'),'exec'),{'__file__':str(here/'build_saqr_v87b_continuous_shell.py'),'__name__':'__main__'})
