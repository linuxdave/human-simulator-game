"""Finds an else that the parser would hand to the wrong if: a one-line if holding another if, followed by else or elif."""
import glob,re,sys
bad=0
for f in glob.glob(sys.argv[1]+'/**/*.gd',recursive=True):
    L=open(f).read().split('\n')
    for i,l in enumerate(L[:-1]):
        ind=len(l)-len(l.lstrip('\t')); s=l.strip(); n=L[i+1]
        if re.match(r'(else|elif)\b',n.strip()) and len(n)-len(n.lstrip('\t'))==ind and re.match(r'(if|elif|for|while)\b',s):
            body=s.split(':',1)[1] if ':' in s else ''
            body=re.sub(r'"[^"]*"','',body)
            if re.search(r'(^|;)\s*(if|for|while)\b',body): bad+=1; print(f.split('/')[-1],i+1,s[:110])
print(bad,'to fix')
