def sub(f,*prs):
    s=open(f).read()
    for o,n in prs:
        assert s.count(o)==1,(f,s.count(o),o[:60]); s=s.replace(o,n)
    open(f,'w').write(s)
