#!/usr/bin/env python3
"""Build the anonymous, offline-readable companion from its archived TeX sources."""
from __future__ import annotations
import argparse
import hashlib
import html
import json
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
from html.parser import HTMLParser
from urllib.parse import unquote, urlsplit

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
REFS = ROOT/'paper/inputs/companion-refs'
REPO = 'https://github.com/zenobench-review/zenobench'
PAGES = {
    'index': 'Companion material',
    'reproduction': 'Artifacts and reproduction',
    'extended-results': 'Extended experimental results',
    'price-bound': 'The price-bound experiment',
    'mathematical-notes': 'Additional mathematical results',
    'certificates': 'Certificate reference',
    'formalization': 'Formalization map',
}
SOURCES = {
    'reproduction': ['reproduction-guide.tex'],
    'extended-results': ['experimental-extras.tex'],
    'price-bound': ['price-bound-experiment.tex'],
    'mathematical-notes': ['theory-extras.tex'],
    'certificates': ['certificate-extras.tex'],
    'formalization': ['formal-status.tex'],
}
INTRO = {
    'reproduction': r'''This guide distinguishes checking the released certificates, rebuilding tables, rescoring stored planner plans, and running new experiments. These operations require different files. In particular, rescoring stored validated plans does not reproduce the conversion of every original planner output.''',
    'extended-results': r'''These analyses complement the planner comparison in the paper. The first gives a concrete example of nearly complete hypervolume with missing exact points. The others examine recovery along the front and by point class. Generation and operational records follow the figures. The figures and their data belong to the recorded experiment, not a new run.''',
    'price-bound': r'''This is a separate, earlier experiment on small instances. It measures the effect of enabling the price bound on an unfiltered sample, including failures. Its solver version, assumptions and sample differ from those of the released benchmark. The full protocol and results are retained below.''',
    'mathematical-notes': r'''These results supplement the proofs supplied with the paper. They retain the original structural proofs under weaker or alternative assumptions, optional model variants, another exact dynamic program, the detailed counted step bound, and implementation notes. References to the supplement use the numbering of the accompanying manuscript.''',
    'certificates': r'''This reference preserves the full format and bound-kind descriptions, including a split-bound extension that is not used by the released benchmark. The paper's supplement gives the bounds and soundness arguments needed for the released certificates. Acceptance concerns the mathematical transport model, subject to the stated assumptions and correct matching of certificate data to the instance.''',
    'formalization': r'''This map connects mathematical results to their Lean declarations. It is a navigation aid for reading the formal development, not a substitute for the statements and assumptions. The conditions are those of the pinned formal results. Links to the broader structural and potential proofs lead to their archived versions, while the article uses the common metric assumptions. Other references identify the proofs in the accompanying supplement or additional notes. The correspondence does not extend the proof to parsing, compiled execution or PDDL semantics.''',
}
NOTATION = r'''
\subsection{Notation and assumptions}
There are $n$ central cities, $t$ passengers and $p$ planes, with $1\le p\le t$.
The hubs are $\CI$ and $\CG$, and $s=2t-p$.
Flights through central city $i$ take $d_i$ to or from $\CI$ and $\dbar_i$ to or from $\CG$.
The central-flight duration from $i$ to $j$ is $D_{ij}$, and landing at $i$ costs $c_i$.
Costs and durations are nonnegative integers.
The mathematical model permits a dependent action to begin when its predecessor ends.
Unless a variant explicitly says otherwise, planes and passengers finish at $\CG$.
The hypotheses used below are
\[
\begin{aligned}
\text{(S)}\quad & d_i=\dbar_i,\\
\text{(H)}\quad & |d_i-d_j|\le D_{ij},\\
\text{(T)}\quad & \max\{|d_i-d_j|,|\dbar_i-\dbar_j|\}\le D_{ij},\\
\text{(A1-NS)}\quad & \min\{d_i+d_j,\dbar_i+\dbar_j\}\le D_{ij}.
\end{aligned}
\]
The last three conditions hold for all ordered city pairs, including $i=j$.
Alignment means that the vectors $d$ and $\dbar$ order every pair of cities in the same direction, with ties allowed.
Full triangles mean $\delta(a,b)\le\delta(a,x)+\delta(x,b)$ whenever $a\ne b$ and the three flights are available.
The crossed characterization additionally requires positive durations between distinct locations.
The supplement gives the complete plan model and constructions.
'''
CERT_NOTATION = r'''
\subsection{Reading the additional bound}
The notation and hypotheses are those of the supplement's certificate appendix.
Here $q\ge1$ is an integer scaling factor, $\mu(a,b)\ge0$ is a flight price, and $\rho$ is a lower bound on the total price of a passenger route.
A walk bound $V(M,x)$ is a checked lower bound on the weight of every plane walk reaching $x$ by deadline $M$.
The bound $v\le V(M,\CG)$ and $\rho(\CG)$ therefore apply to every complete plane and passenger route.
The table $D^L$ agrees with listed central durations and uses validated lower durations for the other central flights.
The assumptions (S), (H), (T) and (A1-NS) are defined in the \href{mathematical-notes.html#notation-and-assumptions}{mathematical notes}.
'''

def group(text, start):
    while start < len(text) and text[start].isspace(): start += 1
    if start >= len(text) or text[start] != '{':
        raise ValueError(f'Expected a braced argument at {text[start:start+90]!r}')
    depth, i = 1, start + 1
    while i < len(text):
        if text[i] == '\\':
            i += 2; continue
        if text[i] == '{': depth += 1
        if text[i] == '}':
            depth -= 1
            if depth == 0: return text[start+1:i], i+1
        i += 1
    raise ValueError('Unclosed LaTeX argument')

def calls(text, command, n, function):
    pattern = re.compile(r'\\'+re.escape(command)+r'(?![A-Za-z])')
    cursor, out = 0, []
    for match in pattern.finditer(text):
        if match.start() < cursor: continue
        args, end = [], match.end()
        for _ in range(n):
            arg, end = group(text, end); args.append(arg)
        out.extend([text[cursor:match.start()], function(*args)])
        cursor = end
    return ''.join(out)+text[cursor:]

def definitions(path, command, n):
    result = {}
    def capture(*args):
        result[tuple(args[:-1])] = args[-1]
        return ''
    calls(path.read_text(), command, n, capture)
    return result

def slug(label): return label.replace(':','-').replace('_','-')

def sha(path): return hashlib.sha256(path.read_bytes()).hexdigest()

def read_sources():
    contents = {}
    for page, files in SOURCES.items():
        contents[page] = '\n\n'.join((HERE/'source'/name).read_text() for name in files)
    bits = re.split(r'(?=\\subsection\{)', contents['mathematical-notes'])
    pointers = [s for s in bits if re.match(r'\\subsection\{Formalization pointers',s)]
    contents['mathematical-notes'] = '\n'.join(s for s in bits if s not in pointers)
    contents['formalization'] += '\n\n'+'\n'.join(pointers)
    return contents

def collect_labels(contents):
    labels = {}
    for page, text in contents.items():
        counter = {'statement':0,'equation':0,'figure':0,'table':0,'algorithm':0,'section':0}
        pattern = r'\\begin\{(proposition|theorem|lemma|corollary|equation|figure\*?|table\*?|algorithm)\}(?:\[[^\]]*\])?.*?\\end\{\1\}'
        for block in re.finditer(pattern,text,re.S):
            kind = block[1].rstrip('*')
            category = 'statement' if kind in {'proposition','theorem','lemma','corollary'} else kind
            counter[category] += 1
            for label in re.findall(r'\\label\{([^}]+)\}',block[0]):
                labels[label] = (page, str(counter[category]),kind)
        for label in re.findall(r'\\label\{([^}]+)\}',text):
            if label not in labels:
                counter['section'] += 1
                labels[label] = (page,str(counter['section']),'section')
    return labels

def read_aux():
    labels = {}
    for name in ['main.labels','supplement.labels']:
        path = REFS/name
        if not path.exists(): raise SystemExit(f'Missing {path.relative_to(ROOT)}: compile {name[:-7]}.tex, then run make companion-refs.')
        for key,value in re.findall(r'\\newlabel\{([^}]+)\}\{\{([^}]*)\}',path.read_text()):
            labels[key] = value
    return labels

def prepare(page, text, values, protocol, macros, labels, aux, used, missing):
    verbatim = []
    def hold(m):
        verbatim.append(m[0]); return f'ZZVERBATIMBLOCK{len(verbatim)-1}ZZ'
    text = re.sub(r'\\begin\{verbatim\}.*?\\end\{verbatim\}',hold,text,flags=re.S)
    text = re.sub(r'(?<!\\)%[^\n]*','',text)
    def result(a,b):
        used[f'result/{a}/{b}'] = values[a,b]
        return values[a,b]
    def prot(a):
        used[f'protocol/{a}'] = protocol[a,]
        return protocol[a,]
    text = calls(text,'result',2,result)
    text = calls(text,'protocol',1,prot)
    for key,val in sorted(macros.items(),key=lambda x:-len(x[0])):
        text = re.sub(r'\\'+re.escape(key)+r'(?![A-Za-z])(?:\{\})?',lambda m:val,text)
    text = re.sub(r'\\solvername(?:\{\})?',r'\\textsc{Solver}',text)
    text = calls(text,'systemname',1,lambda x:r'\textsc{'+x+'}')
    text = calls(text,'path',1,lambda x:r'\texttt{'+x.replace('_',r'\_')+'}')
    for key,val in {'CI':'C_I','CG':'C_G','dbar':r'\bar d','nland':'s','Mk':'M','Ecost':'E'}.items():
        text = re.sub(r'\\'+key+r'(?![A-Za-z])',lambda m:'{'+val+'}',text)
    text = re.sub(r'\{\\rm\s+([^{}]+)\}', lambda m:r'{\mathrm{'+m[1]+'}}', text)
    text = re.sub(r'(\\subsection\{[^}]+\})\s*(\\sub(?:sub)?section\{[^}]+\})',r'\1',text)
    def anchor(label): return r'\hypertarget{'+slug(label)+'}{}'
    text = calls(text,'proofstep',1,lambda title: '\n'+r'\paragraph{'+title+'}'+'\n')
    text = calls(text,'label',1,anchor)
    def equation(m):
        anchors = re.findall(r'\\hypertarget\{([^}]+)\}\{\}', m[1])
        body = re.sub(r'\\hypertarget\{[^}]+\}\{\}', '', m[1])
        number = next((num for label,(target,num,kind) in labels.items() if target==page and slug(label) in anchors),None)
        tag = (r'\tag{'+number+'}') if number else ''
        return ''.join(r'\hypertarget{'+a+'}{}' for a in anchors)+'\n'+r'\begin{equation}'+body+tag+r'\end{equation}'
    text = re.sub(r'\\begin\{equation\}(.*?)\\end\{equation\}',equation,text,flags=re.S)
    def ref(label):
        if label in labels:
            target,num,_ = labels[label]
            return r'\href{'+target+'.html#'+slug(label)+'}{'+num+'}'
        if label in aux: return aux[label]
        missing.add(label); return 'UNRESOLVED-REFERENCE-'+label
    for label,target,title in [
        ('app:reproduction','reproduction','the reproduction guide'),
        ('app:price-bound','price-bound','the price-bound experiment'),
    ]:
        text = re.sub(r'Appendix[~\s]+\\ref\{'+re.escape(label)+r'\}',lambda m:r'\href{'+target+'.html}{'+title+'}',text)
    text = calls(text,'eqref',1,lambda label:'('+ref(label)+')')
    text = calls(text,'ref',1,ref)
    def archived_figure(m):
        block=m[0]
        for key,name in {
            'general-fig-supp-block-repair':'general-block-repair.svg',
            'general-fig-supp-linked-times':'general-linked-times.svg',
            'general-fig-supp-work-potential':'general-work-potential.svg',
        }.items():
            if key in block:
                return re.sub(r'\\begin\{tikzpicture\}.*?\\end\{tikzpicture\}',lambda _:r'\includegraphics{assets/'+name+'}',block,flags=re.S)
        return block
    text=re.sub(r'\\begin\{figure\}(?:\[[^]]*\])?.*?\\end\{figure\}',archived_figure,text,flags=re.S)
    def algorithm(m):
        body = m[0]
        caption = re.search(r'\\caption\{([^}]+)\}',body)
        anchors = re.findall(r'\\hypertarget\{[^}]+\}\{\}',body)
        inner = re.search(r'\\begin\{algorithmic\}(?:\[[^]]+\])?(.*?)\\end\{algorithmic\}',body,re.S)[1]
        lines, indent = [], 0
        for raw in inner.splitlines():
            line=raw.strip()
            if not line: continue
            if re.match(r'\\(ENDIF|ENDWHILE|ENDFOR|ELSE)',line): indent=max(0,indent-1)
            line = re.sub(r'\\STATE\s*','',line)
            line = re.sub(r'\\(WHILE|IF|FOR)\{(.*)\}',lambda m:m[1].lower()+' '+m[2]+':',line)
            line = re.sub(r'\\(ENDIF|ENDWHILE|ENDFOR)',lambda m:'end '+m[1][3:].lower(),line)
            line = line.replace(r'\ELSE','else:')
            lines.append('  '*indent+line)
            if line.startswith(('while ','if ','for ','else:')): indent+=1
        return '\n'+''.join(anchors)+'\n'+r'\paragraph{'+(caption[1] if caption else 'Algorithm')+'}\n'+r'\begin{verbatim}'+'\n'+'\n'.join(lines)+'\n'+r'\end{verbatim}'+'\n'
    text = re.sub(r'\\begin\{algorithm\}(?:\[[^]]+\])?.*?\\end\{algorithm\}',algorithm,text,flags=re.S)
    for kind in ['theorem','proposition','lemma','corollary']:
        def statement(m):
            body=m[2]
            anchor_match=re.search(r'\\hypertarget\{([^}]+)\}',body)
            number=''
            if anchor_match:
                for label,(target,num,_) in labels.items():
                    if target==page and slug(label)==anchor_match[1]: number=' '+num; break
            title=kind.capitalize()+number+(f' ({m[1]})' if m[1] else '')
            return '\n'+r'\paragraph{'+title+'}'+body+'\n'
        text = re.sub(r'\\begin\{'+kind+r'\}(?:\[([^]]+)\])?(.*?)\\end\{'+kind+r'\}',statement,text,flags=re.S)
    text = re.sub(r'\\begin\{proof\}(?:\[([^]]+)\])?',lambda m:'\n'+r'\paragraph{'+(m[1] or 'Proof')+'}',text)
    text = text.replace(r'\end{proof}','\n')
    text = re.sub(r'\\setlength\{\\tabcolsep\}\{[^}]+\}','',text)
    text = re.sub(r'\\(?:footnotesize|small|centering|noindent)(?![A-Za-z])','',text)
    text = re.sub(r'\\includegraphics(?:\[[^]]+\])?\{generated/([^}]+)\}',lambda m:r'\includegraphics{assets/'+(m[1][:-4]+'.svg' if m[1].endswith('.pdf') else m[1])+'}',text)
    text = text.replace('The parity definition and its equivalence to a transfer forest are proved below.', 'The parity definition and its equivalence to a transfer forest are proved in the structural appendix of the supplement.')
    text = text.replace('The executable uses a Debug build', r'\subsection{MO-DaE implementation and archive extraction}'+'\n\n'+'The MO-DaE executable uses a Debug build')
    text = text.replace('the common re-timing procedure below', 'the common procedure in the supplement (Re-timing and Validation)')
    text = text.replace(r'\section{Extended Experimental Results}', '').replace(r'\subsubsection{Scheduling with Two Planes}', '')
    text = re.sub(r'\\section\{Artifacts and Reproduction\}\s*','',text)
    if page == 'price-bound': text = re.sub(r'\\subsection\{The Price-Bound Experiment\}\s*','',text)
    text = text.replace(r'\subsubsection{',r'\WEBTHREE{').replace(r'\subsection{',r'\section{').replace(r'\WEBTHREE{',r'\subsection{')
    for i,block in enumerate(verbatim): text=text.replace(f'ZZVERBATIMBLOCK{i}ZZ',block)
    return text

class Inspector(HTMLParser):
    def __init__(self):
        super().__init__(); self.ids=set(); self.links=[]; self.math=0; self.images=0; self.cells=0
    def handle_starttag(self,tag,attrs):
        attrs=dict(attrs)
        if 'id' in attrs:self.ids.add(attrs['id'])
        if tag in ('a','link') and 'href' in attrs:self.links.append(attrs['href'])
        if tag in ('img','script') and 'src' in attrs:self.links.append(attrs['src'])
        if tag=='math':self.math+=1
        if tag=='img':self.images+=1
        if tag in ('td','th'):self.cells+=1

def validate(out):
    parsed={}
    for page in PAGES:
        path=out/(page+'.html'); data=path.read_text(); parser=Inspector();parser.feed(data);parsed[path]=parser
        for bad in ['UNRESOLVED-REFERENCE',r'\result{',r'\protocol{',r'\solvername', 'ZZVERBATIM', '/' + 'Users/']:
            if bad in data:raise ValueError(f'{path.name}: forbidden or unresolved text {bad!r}')
        if page in ['price-bound','mathematical-notes','certificates'] and parser.math==0:raise ValueError(f'{page}: no rendered math')
        if page=='extended-results' and parser.images!=3:raise ValueError('Expected all three experimental figures')
    for path,parser in parsed.items():
        for url in parser.links:
            target=urlsplit(url)
            if target.scheme or target.netloc: continue
            file=(path.parent/unquote(target.path)).resolve() if target.path else path
            if not file.is_file(): raise ValueError(f'{path.name}: missing local link {url}')
            if target.fragment and file.suffix=='.html':
                if file not in parsed:
                    extra=Inspector();extra.feed(file.read_text());parsed[file]=extra
                if unquote(target.fragment) not in parsed[file].ids:raise ValueError(f'{path.name}: missing anchor {url}')
    return {p.stem:{'math_expressions':x.math,'images':x.images,'table_cells':x.cells} for p,x in parsed.items()}

def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--output',type=Path,default=ROOT/'docs'/'companion')
    args=ap.parse_args(); out=args.output.resolve()
    if not shutil.which('pandoc'):raise SystemExit('Install Pandoc 3.9 or later, then rerun this command.')
    contents=read_sources(); labels=collect_labels(contents);aux=read_aux()
    values=definitions(ROOT/'paper/generated/numbers.tex','resultdef',3)
    protocol=definitions(ROOT/'paper/generated/protocol.tex','protocoldef',2)
    macros={}
    for name in ['examples.tex','certificate-inventory.tex']:
        macros.update({k[0].lstrip('\\'):v for k,v in definitions(ROOT/'paper/generated'/name,'newcommand',2).items()})
    out.mkdir(parents=True,exist_ok=True)
    (out/'sources').mkdir(exist_ok=True);(out/'data').mkdir(exist_ok=True)
    shutil.copytree(HERE/'assets',out/'assets',dirs_exist_ok=True)
    shutil.copy2(HERE/'style.css',out/'style.css')
    for src in (HERE/'source').glob('*'):
        if src.is_file():shutil.copy2(src,out/'sources'/src.name)
    used,missing={},set()
    nav=''.join(f'<a href="{p}.html">{html.escape(t)}</a>' for p,t in PAGES.items())
    manifest={'format':1,'scope':'Anonymous companion for the accompanying manuscript; no new experiment','sources':{},'values':{},'validation':{}}
    for p in sorted((HERE/'source').glob('*')):
        if p.is_file():manifest['sources']['website/companion/source/'+p.name]=sha(p)
    for asset in sorted((HERE/'assets').glob('*')):
        if asset.is_file():manifest['sources']['website/companion/assets/'+asset.name]=sha(asset)
    for name in ['main.labels','supplement.labels']:
        manifest['sources']['paper/inputs/companion-refs/'+name]=sha(REFS/name)
    manifest['sources']['paper/generated/front-recovery-provenance.json']=sha(ROOT/'paper/generated/front-recovery-provenance.json')
    for name in ['numbers.tex','protocol.tex','examples.tex','certificate-inventory.tex']:
        p=ROOT/'paper/generated'/name;manifest['sources']['paper/generated/'+name]=sha(p)
    for page,title in PAGES.items():
        if page=='index':
            text=(HERE/'source/index.md').read_text();fmt='markdown'
        else:
            context=NOTATION if page in ('mathematical-notes','formalization') else CERT_NOTATION if page=='certificates' else ''
            text=INTRO[page]+'\n\n'+context+'\n\n'+contents[page]
            text=prepare(page,text,values,protocol,macros,labels,aux,used,missing);fmt='latex'
            (out/'sources'/(page+'-expanded.tex')).write_text(text)
        with tempfile.TemporaryDirectory(prefix='zenobench-companion-') as tmp:
            source=Path(tmp)/('input.tex' if fmt=='latex' else 'input.md');source.write_text(text)
            command=['pandoc',str(source),'--from='+fmt,'--to=html5','--mathml','--toc','--toc-depth=2','--section-divs','--standalone','--template='+str(HERE/'template.html'),'--metadata=title:'+title,'--variable=nav:'+nav,'--variable=page:'+page,*(['--variable=isarticle:true','--shift-heading-level-by=1'] if page!='index' else []),'--bibliography='+str(HERE/'source/references.bib'),'--citeproc','--output='+str(out/(page+'.html'))]
            result=subprocess.run(command,text=True,capture_output=True)
            if result.returncode:raise SystemExit(result.stderr)
            if result.stderr.strip(): print(page+': '+result.stderr.strip())
        data=(out/(page+'.html')).read_text()
        if 'Could not convert TeX math' in result.stderr:raise ValueError(page+': unrendered mathematical formula')
        (out/(page+'.html')).write_text(data)
    if missing:raise ValueError('Unresolved manuscript labels: '+', '.join(sorted(missing)))
    manifest['values']=used
    (out/'data/resolved-values.json').write_text(json.dumps(used,indent=2,sort_keys=True)+'\n')
    provenance=json.loads((ROOT/'paper/generated/front-recovery-provenance.json').read_text())
    public={k:provenance[k] for k in ['instance','planner','seed','score','exact_front','recovered','missing']}
    public['source_record']='S1: front_recovery_example'
    (out/'data/front-recovery.json').write_text(json.dumps(public,indent=2)+'\n')
    (out/'data/build-manifest.json').write_text('{}\n')
    manifest['validation']=validate(out)
    manifest['builder']={'pandoc':subprocess.check_output(['pandoc','--version'],text=True).splitlines()[0],'math':'MathML, no external script'}
    (out/'data/build-manifest.json').write_text(json.dumps(manifest,indent=2,sort_keys=True)+'\n')
    print(f'Built {len(PAGES)} pages in {out}')
    for page,stats in manifest['validation'].items():print(f'  {page}: {stats}')

if __name__=='__main__':main()
