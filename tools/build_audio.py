"""Menyiapkan pustaka audio pengguna untuk web: tiap ketukan dipisah jadi variasi, loop dijahit silang, saringan lembut, OGG."""
import wave,sys,os,subprocess,json,numpy as np
from scipy.signal import butter,sosfiltfilt
S,D=sys.argv[1],sys.argv[2]; os.makedirs(D,exist_ok=True); SR=44100
def rd(f): w=wave.open(f'{S}/{f}.wav'); return np.frombuffer(w.readframes(w.getnframes()),'<i2').astype(float)/32768
def eq(a,lo,hi): 
    if lo: a=sosfiltfilt(butter(1,lo,'high',fs=SR,output='sos'),a)
    return sosfiltfilt(butter(1,hi,'low',fs=SR,output='sos'),a)
def wr(n,a,pk):
    a=a/max(abs(a).max(),1e-6)*pk; p=(np.clip(a,-1,1)*32767).astype('<i2').tobytes(); subprocess.run(['ffmpeg','-y','-loglevel','error','-f','s16le','-ar',str(SR),'-ac','1','-i','-','-ar','32000','-c:a','libvorbis','-q:a','3',f'{D}/{n}.ogg'],input=p,check=True)
M={}
def shots(n,f,t,L,lo,hi,pk=.8,pre=.012):
    a=eq(rd(f),lo,hi); M[n]=len(t)
    for i,x in enumerate(t): b=a[int((x-pre)*SR):int((x-pre+L)*SR)].copy(); k=int(.004*SR); b[:k]*=np.linspace(0,1,k); k=int(L*.3*SR); b[-k:]*=np.linspace(1,0,k)**2; wr(f'{n}_{i}',b,pk)
def loop(n,f,t0,t1,lo,hi,pk=.6,x=.4):
    a=eq(rd(f),lo,hi); a=a[int(t0*SR):int(t1*SR)]; k=int(x*SR); w=np.linspace(0,np.pi/2,k); b=a[:-k].copy(); b[:k]=a[:k]*np.sin(w)+a[-k:]*np.cos(w); M[n]=0; wr(n,b,pk)
shots('chop_carrot','prep/chopping_carrot_wood_board',[.12,.47,.80,1.14,1.56,1.93],.24,60,4200); shots('chop_onion','prep/chopping_onion_wood_board',[.12,.42,.76,1.11,1.43,1.81],.22,60,5200); shots('chop_chili','prep/chopping_chili_wood_board',[.12,.41,.67,.93,1.20,1.45],.18,80,5600); shots('chop_garlic','prep/chopping_garlic_wood_board',[.12,.34,.56,.80,1.05,1.27],.17,80,5000); shots('chop_meat','prep/chopping_meat_board',[.12,.59,1.06,1.51,2.02,2.46],.28,40,2200)
shots('mince','prep/mincing_herbs',[.1,.3,.5,.7,.9,1.1],.16,120,6500,.7); shots('peel','prep/peeling_vegetable',[.2,.55,.9,1.25,1.6,1.95],.28,400,6000,.6)
shots('knife','equipment/knife_placed_on_board',[.15,.42],.5,80,5000); shots('spatula','equipment/metal_spatula_pan_contact',[.15,.42],.5,250,8000,.6); shots('pan_set','equipment/pan_set_on_stove',[.15,.42],.6,50,5000); shots('plate_set','equipment/plate_set_on_counter',[.15,.42],.5,200,8000,.7); shots('plating','equipment/food_plating_utensil',[.15,.42],.5,200,7000,.6); shots('rice','equipment/rice_scooping',[.15,.42],.4,150,6000,.6)
shots('fridge','equipment/refrigerator_door',[.15],1.05,30,2500); shots('drawer','equipment/drawer_open_close',[.15],.95,50,3500); shots('ignite','cooking/gas_burner_ignite',[.04],1.1,60,5000); shots('steam','cooking/steam_release',[.1],1.35,500,7000,.5)
loop('sizzle','cooking/oil_sizzling_LOOP',.5,7.5,900,8500); loop('saute','cooking/sauteing_food',.2,4.8,500,7000); loop('boil','cooking/water_boiling_LOOP',.5,7.5,60,900); loop('faucet','water/water_faucet_flow_LOOP',.5,7.5,150,4500); loop('rinse','water/rinsing_under_tap',.1,2.4,200,5000,.6,.3); loop('splash','water/washing_vegetables_splash',.1,3.4,150,3800,.6,.3); loop('pour_pot','water/water_pouring_into_pot',.1,2.7,120,3000,.6,.3); loop('pour_sauce','serving/sauce_pour_plate',.45,1.35,120,3200,.6,.2)
json.dump(M,open(D+'/index.json','w'))
