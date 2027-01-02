"""One launch only. Root-owned boot state is replaced before every UI start."""
import os,sys,json,re
from pathlib import Path

def valid(code):
    return 40<=code<100 or code in (110,111,112,113)

def capture(path):
    # Only the console's launch pipe is connected here. App logs are never parsed.
    with path.open('w') as f:
        for line in sys.stdin.buffer:
            m=re.fullmatch(rb'(?:qml: )?KX89_READY ([0-9]{2,3}) ([0-9]{1,2}) ([0-4]) ([01])',line.strip())
            if m:
                f.write(' '.join(x.decode() for x in m.groups())+'\n')
                f.flush()
            else:
                sys.stdout.buffer.write(line)
                sys.stdout.buffer.flush()

def read_state(path,code):
    try:
        records=path.read_text().splitlines()
        if len(records)!=1:return None
        n,player,page,unlocked=map(int,records[0].split())
        if not valid(n) or n!=code or not 0<=player<=99 or not 0<=page<=4:return None
        if (player==0 and unlocked!=1) or (player!=0 and unlocked!=0):return None
        return {'player':player,'page':page if code==112 and page<4 else 1}
    except (ValueError,OSError):return None
    finally:path.unlink(missing_ok=True)

if __name__=='__main__':
    path=Path('/run/kx89-private/return')
    if sys.argv[1]=='capture':capture(path)
    else:
        state=read_state(path,int(sys.argv[1]))
        if state:print('[KX89] One-shot return prepared',file=sys.stderr)
        print('var firstBoot = false; var kxReturn = '+json.dumps(state)+';')
