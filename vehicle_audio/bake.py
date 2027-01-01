"""Bake original mono vehicle SFX with Python's standard library."""
from array import array
from math import sin, cos, exp, tanh, tau
from pathlib import Path
from random import Random
import wave

RATE = 32000
rng = Random(407)
folder = Path(__file__).parent

def smooth(x):
    x = min(1., max(0., x))
    return x*x*(3-2*x)

def save(name, duration, render, loop=True):
    length = round(duration*RATE)
    fade = round(.095*RATE) if loop else 0
    buf = [render(i/RATE) for i in range(length+fade)]
    # Overlap the tail into the start, including the filter state.
    for i in range(fade):
        f = smooth(i/fade)
        buf[i] = buf[i]*f + buf[length+i]*(1-f)
    buf = buf[:length]
    mean = sum(buf)/length
    scale = .94/max(abs(x-mean) for x in buf)
    data = array('h')
    for i,x in enumerate(buf):
        env = 1 if loop else smooth(i/70)*smooth((length-i)/900)
        data.append(round(32767*env*(x-mean)*scale))
    with wave.open(str(folder/(name+'.wav')), 'wb') as f:
        f.setparams((1,2,RATE,0,'NONE',''))
        f.writeframes(data.tobytes())

def filtered(lo, hi):
    a, b = [1-exp(-tau*h/RATE) for h in (lo,hi)]
    low = high = 0.
    def sample():
        nonlocal low, high
        x = rng.uniform(-1,1)
        low += a*(x-low)
        high += b*(x-high)
        return high-low
    return sample

def motor(rpm, exhaust=False):
    # Four cylinders, two firing events per revolution. Keep an integer
    # cycle count for the loop, with unequal cylinder pulses and belt noise.
    freq = rpm/30
    hiss, growl = filtered(950,4800), filtered(60,550)
    def sample(t):
        cycle = freq*t + .028*sin(tau*3*t) + .015*sin(tau*9*t)
        pulse = cycle%1
        firing = (1,.85,.95,.79)[int(cycle)%4]
        phase = tau*cycle
        age = pulse/freq
        chest = .56*sin(phase)+.31*sin(2*phase+.7)+.13*sin(.5*phase)
        bark = exp(-age*340)*(sin(tau*age*410)+.42*sin(tau*age*875))
        valve = exp(-pulse*8)*hiss()
        rough = growl()*(.44+exp(-pulse*6))
        if exhaust:
            return tanh(1.45*firing*(chest+.8*bark+rough*1.5+.23*valve))
        return tanh(firing*(chest+.54*bark+.49*valve+rough*.93+.09*sin(phase*4.25)))
    return sample

for rpm in (960,2400,4320,6480):
    save('motor_'+str(rpm),1.,motor(rpm))
save('exhaust',1.,motor(3600,True))

hiss=filtered(1200,7000)
bass=filtered(45,480)
sputter=motor(1440)
def crank(t):
    rev = tau*(6*t+3*t*t)
    starter=(.55+.43*sin(rev))*(.19*sin(rev*29)+.42*bass()+.16*hiss())
    return starter*(1-smooth((t-.44)/.14)) + sputter(t)*smooth((t-.38)/.08)*(1-smooth((t-.49)/.46))
save('start',.97,crank,False)
save('stop',.85,lambda t: (sin(tau*(65*t-43*t*t))*.43+1.5*bass()+.12*hiss())*exp(-4.4*t)*(.66+.34*cos(tau*t*16)),False)

def transient(t, start, decay, hz):
    u=t-start
    return exp(-decay*u)*(sin(tau*u*hz)+1.8*bass()+.36*hiss()) if u>=0 else 0.

save('shift',.29,lambda t:transient(t,0,46,135)+.61*transient(t,.076,41,88),False)
save('pop',.32,lambda t:tanh(2*transient(t,0,27,95)+.56*transient(t,.092,45,132)),False)
save('hit',.92,lambda t:tanh(1.8*transient(t,0,9,54)+transient(t,.029,14,89)+.76*transient(t,.105,16,270)+hiss()*.88*exp(-7*t)),False)
save('landing',.47,lambda t:transient(t,0,14,47)+.43*transient(t,.081,22,66),False)
save('vent',.64,lambda t:hiss()*exp(-6*t)*(.75+.23*sin(tau*(26*t-14*t*t))),False)
save('turbo',1.,lambda t:.13*sin(tau*1580*t+.53*sin(tau*15*t))+.043*sin(tau*3160*t)+.58*hiss())
save('horn',1.,lambda t:tanh(sum(sin(tau*f*t)+.38*sin(2*tau*f*t+.8)+.17*sin(4*tau*f*t) for f in (408,510))))
save('screech',2.,lambda t:.39*sin(tau*845*t+3*sin(tau*14*t)+1.8*sin(tau*52*t))+.16*sin(tau*1393*t+5*sin(tau*23*t))+.66*hiss()+bass())
for name,lo,hi,rate,decay in [
    ('road',90,850,2,15),('wind',48,620,0,10),('gravel',290,5600,87,310),
    ('sand',580,3950,17,70),('mud',60,550,16,42),('grass',155,2300,46,155),
    ('water',480,8000,37,94)]:
    noise=filtered(lo,hi)
    burst=0.
    def texture(t):
        global burst
        burst*=exp(-decay/RATE)
        if rng.random()<rate/RATE:burst+=rng.uniform(.18,1.)
        return noise()*(.14+burst+.04*sin(tau*3*t))+burst*bass()*.36
    save(name,2.,texture)
save('splash',1.,lambda t:(.5*hiss()+bass())*smooth(t/.04)*exp(-3.7*t),False)


# Short crack, a delayed second arrival and a low rolling tail.
rumble=filtered(31,121)
crackle=filtered(110,2100)
def thunder(t):
    boom=sum(exp(-k*(t-start)) for start,k in [(0,2.4),(.19,2.9),(.72,1.6),(1.41,2.3)] if t>=start)
    return rumble()*boom*(.83+.17*cos(14*t))+.16*crackle()*(exp(-14*t)+.4*exp(-24*abs(t-.19)))
save('thunder',5.,thunder,False)

# Original looping environmental effects. Crossfade the tail with the start.
wind_bed = filtered(75, 460)
rain_bed = filtered(750, 9600)
city_bed = filtered(45, 285)
pass_bed = filtered(170, 1800)
save('breeze', 7, lambda t: wind_bed()*(.64+.22*sin(1.7*t)+.11*cos(3*t)))
save('rainfall', 6, lambda t: rain_bed()*(.72+.12*cos(8*t)) + (.36*rng.random() if rng.random()<.003 else 0))
save('city', 8, lambda t: city_bed()*(.8+.2*cos(4*t))+.013*sin(2*tau*61*t+2*sin(3*t)))
save('passing', 3, lambda t: pass_bed()*.44+.064*sin(tau*92*t)+.03*sin(tau*184*t))
def birds(t):
    for start, f, duration in [(.68,3240,.19),(.95,2750,.16),(3.6,2150,.31),(6.5,3600,.15),(6.69,3280,.24)]:
        u=(t-start)/duration
        if 0<u<1:
            return sin(tau*duration*(f*u+530*u*u-420*u**3)+1.7*sin(53*u))*sin(u*tau*.5)**2
    return 0.
save('birds', 10, birds)
