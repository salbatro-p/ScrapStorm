"""V89G retains F's original industrial geometry; refits lower helmet and changes
material values in the actual authoring scene, no ambient light or game changes."""
from pathlib import Path
here=Path(__file__).resolve().parent
src=(here/'build_saqr_v88b_cowl.py').read_text()
ch=(here/'saqr_v89f_chassis.py').read_text().replace("'27373F',.47,.32","'647B84',.20,.48").replace("'395C60',.41,.36","'7C9D9F',.16,.49").replace("'819296',.34,.40","'ACB9B9',.18,.47").replace("'17262C',.04,.73","'42555B',.02,.73")
ch=ch.replace("z=1.480+.347*u","z=1.467+.360*u").replace("[.073,.099,.120,.139,.145,.142,.122,.083]","[.093,.107,.122,.139,.145,.142,.122,.083]").replace("[.064,.086,.114,.143,.153,.148,.121,.075]","[.092,.103,.119,.143,.153,.148,.121,.075]")
# Coherent old limb materials as ceramic enamel and muted petrol; underlying geometry unchanged.
ch+="\nfor name,color in [('V87 rescue ivory ceramic','AAB6B2'),('V87 petrol enamel','689398'),('V87 flex elastomer','34494F')]:\n m=A.M[name];m.diffuse_color=A.rgb(color)\n nd=m.node_tree.nodes.get('Principled BSDF');nd.inputs['Base Color'].default_value=A.rgb(color);nd.inputs['Metallic'].default_value=.12;nd.inputs['Roughness'].default_value=.52 if 'elastomer' not in name else .78\n"
needle='needle="insert=\'\'\'def multi_consolidate():"'
assert needle in src
src=src.replace(needle,"ins+="+repr(chr(10)+ch+chr(10))+chr(10)+needle)
exec(compile(src,str(here/'build_saqr_v88b_cowl.py'),'exec'),{'__file__':str(here/'build_saqr_v88b_cowl.py'),'__name__':'__main__'})
