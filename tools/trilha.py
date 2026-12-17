"""Render the original looping theme and the short death cue."""
import math, wave, array, sys
rate=22050
def note(start,key,length,gain,pad=False):
    hz=440*2**((key-69)/12)
    for i in range(int(rate*length)):
        t=i/rate
        phase=math.tau*hz*t
        if pad:
            tone=math.sin(phase)+.28*math.sin(phase*2.002)
            env=math.sin(math.pi*t/length)**2
        else:
            tone=math.sin(phase)+.28*math.sin(phase*2.001)+.14*math.sin(phase*3.003)
            env=min(1,t*60)*math.exp(-3*t)*min(1,(length-t)*8)
        mix[(int(rate*start)+i)%len(mix)]+=gain*tone*env
def save(name):
    samples=array.array('h',(int(v*26000/max_amp) for v in mix))
    if sys.byteorder!='little': samples.byteswap()
    with wave.open(name+'.wav','wb') as out:
        out.setparams((1,2,rate,len(samples),'NONE',''))
        out.writeframes(samples.tobytes())
mix=[0.]*(rate*48)
chords=[(38,57,62,65),(34,53,60,62),(41,57,60,65),(36,55,60,64),
        (38,53,57,64),(31,53,58,62),(34,53,57,62),(36,55,60,64)]
melody=[69,72,74,76,77,74,72,69,65,67,69,72,70,69,64,62]
for bar in range(16):
    chord=chords[bar%8]
    for n in chord[:3]: note(bar*3-.8,n,4.6,.24,True)
    for j,n in enumerate([0,1,2,3,2,1]):
        if (bar+j)%5: note(bar*3+j*.5,chord[n],2,.48 if not j else .27)
    if bar%4!=3: note(bar*3+.25,melody[bar],2.8,.32,True)
    if bar>=8: note(bar*3+1.75,melody[(bar+1)%16],2,.22)
max_amp=max(map(abs,mix))
save('vale')
mix=[0.]*(rate*3)
for i,key in enumerate([62,57,50,38]): note(.23*i,key,2,.7)
max_amp=max(map(abs,mix))
save('queda')
