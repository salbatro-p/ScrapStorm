"""Independent V87D actual high-poly-to-low-poly chest baking experiment."""
from pathlib import Path
here=Path(__file__).resolve().parent
source=(here/'build_saqr_v87c_structural_shell.py').read_text()
needle='needle="insert=\'\'\'def multi_consolidate():"'
assert needle in source
source=source.replace(needle,"insert += '\\nexec(compile((HERE/\"bake_saqr_v87d_chest.py\").read_text(),str(HERE/\"bake_saqr_v87d_chest.py\"),\"exec\"),globals())\\n'\n"+needle)
needle2="exec(compile(source,str(here/'build_saqr_v87b_continuous_shell.py'),'exec')"
assert needle2 in source
source=source.replace(needle2,"source=source.replace(\"keep=bool(em>0 or mat.name=='Dark glass')\",\"keep=bool(em>0 or mat.name=='Dark glass' or mat.name.startswith('V87D baked'))\")\n"+needle2)
exec(compile(source,str(here/'build_saqr_v87c_structural_shell.py'),'exec'),{'__file__':str(here/'build_saqr_v87c_structural_shell.py'),'__name__':'__main__'})
