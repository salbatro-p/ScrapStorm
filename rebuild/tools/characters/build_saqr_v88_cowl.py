"""V88 actual revised silhouette based on B+C+D, without changing the
preserved original runtime assets. Independent head and rear body casing."""
import ast
from pathlib import Path
here=Path(__file__).resolve().parent
source=(here/'build_saqr_v87b_continuous_shell.py').read_text()
a=source.index("new='''def helmet_func")
b=source.index("# coordinates above front",a)
shell=(here/'saqr_v88_shell_design.py').read_text()
source=source[:a]+"new="+repr(shell)+"\n"+source[b:]
# Preserve the real V87D fitted/baked front shell, add the new rear.
c=ast.parse((here/'build_saqr_v87c_structural_shell.py').read_text())
front=next(ast.literal_eval(x.value)for x in c.body if isinstance(x,ast.Assign) and isinstance(x.targets[0],ast.Name) and x.targets[0].id=='insert')
ins=front+"\nexec(compile((HERE/'bake_saqr_v87d_chest.py').read_text(),str(HERE/'bake_saqr_v87d_chest.py'),'exec'),globals())\n"+(here/'saqr_v88_rear_shell.py').read_text().replace('for i in range(6,ny-7,max(3,ny//8)):','for i in range(9,37,6):').replace('for i in [int(ny*t) for t in (.30,.44,.58,.72)]:','for i in [15,22,29,36]:')+"\n"
needle="insert='''def multi_consolidate():"
assert needle in source
source=source.replace(needle,"insert="+repr(ins)+"+'''def multi_consolidate():")
source=source.replace("keep=bool(em>0 or mat.name=='Dark glass')","keep=bool(em>0 or mat.name=='Dark glass' or mat.name.startswith('V87D baked'))")
exec(compile(source,str(here/'build_saqr_v87b_continuous_shell.py'),'exec'),{'__file__':str(here/'build_saqr_v87b_continuous_shell.py'),'__name__':'__main__'})
