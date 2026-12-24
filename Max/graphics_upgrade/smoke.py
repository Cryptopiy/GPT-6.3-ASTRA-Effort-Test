from run import *
args=['--windowed','--borderless','--resolution','1280x720','--position','2548,1430','--disable-vsync','--quit-after','180','--','--qa','--test-exit']
sys.exit(call(args,work/'smoke',base/'Skylane.exe'))
