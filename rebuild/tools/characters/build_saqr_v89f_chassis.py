"""V89F chassis exploratory art. Reuses exact input source and build V88B, replaces shells."""
from pathlib import Path
here=Path(__file__).resolve().parent
src=(here/'build_saqr_v88b_cowl.py').read_text()
needle='needle="insert=\'\'\'def multi_consolidate():"'
assert needle in src
new="ins+=\"\\n\"+(here/'saqr_v89f_chassis.py').read_text()+\"\\n\"\n"
src=src.replace(needle,new+needle)
exec(compile(src,str(here/'build_saqr_v88b_cowl.py'),'exec'),{'__file__':str(here/'build_saqr_v88b_cowl.py'),'__name__':'__main__'})
