"""Composições e efeitos originais sintetizados para Vale da Aurora.
Regerar: python gerar_audio.py /caminho/vale-da-aurora/assets/audio
Requer numpy, scipy e ffmpeg. Não é necessário para jogar ou exportar.
"""
from pathlib import Path
import sys, math, wave, subprocess, tempfile, shutil
import numpy as np
from scipy.signal import butter,sosfilt
TAXA=22050
PASTA=Path(sys.argv[1]);PASTA.mkdir(parents=True,exist_ok=True)
rng=np.random.default_rng(24112026)
def gravar(nome,dados,ogg=False,pico=.72):
 dados=np.asarray(dados,dtype=float)
 dados-=np.mean(dados,axis=0)
 dados*=pico/max(float(np.max(np.abs(dados))),1e-8)
 pcm=(np.clip(dados,-1,1)*32767).astype('<i2')
 with tempfile.NamedTemporaryFile(suffix='.wav',delete=False) as f: temporario=Path(f.name)
 with wave.open(str(temporario),'wb') as f:
  f.setnchannels(1 if dados.ndim==1 else dados.shape[1]);f.setsampwidth(2);f.setframerate(TAXA);f.writeframes(pcm.tobytes())
 if ogg:
  subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(temporario),'-c:a','libvorbis','-q:a','4',str(PASTA/(nome+'.ogg'))],check=True);temporario.unlink()
 else:
  shutil.copyfile(temporario,PASTA/(nome+'.wav'));temporario.unlink()
def nota(midi,duracao=1.2,timbre='corda'):
 t=np.arange(int(TAXA*duracao))/TAXA;f=440*2**((midi-69)/12)
 if timbre=='corda':
  sinal=sum(np.sin(2*np.pi*f*h*t)*np.exp(-t*(1.5+h*.55))/(h**1.7) for h in range(1,6))
  env=np.minimum(1,t/.006)*np.minimum(1,(duracao-t)/.06)
 elif timbre=='baixo':
  sinal=np.sin(2*np.pi*f*t)+.12*np.sin(2*np.pi*f*2*t);env=(1-np.exp(-t*80))*np.exp(-t*4)*np.minimum(1,(duracao-t)/.04)
 else:
  fase=2*np.pi*f*t+.022*np.sin(2*np.pi*4.8*t)
  sinal=np.sin(fase)+.12*np.sin(2*fase);env=np.minimum(1,t/.07)*np.minimum(1,(duracao-t)/.16)*np.exp(-t*.7)
 return sinal*env

def musica(nome,bpm,barras,noite=False):
 batida=60/bpm;duracao=barras*4*batida;n=int(duracao*TAXA);mix=np.zeros((n,2))
 def inserir(sinal,instante,ganho=1,pan=0):
  indices=(np.arange(len(sinal))+round(instante*TAXA))%n
  np.add.at(mix[:,0],indices,sinal*ganho*math.sqrt((1-pan)/2));np.add.at(mix[:,1],indices,sinal*ganho*math.sqrt((1+pan)/2))
 acordes=[(50,54,57,61),(55,59,62,66),(47,50,54,57),(45,49,52,55)]
 frases=[[74,78,81,78,76,74,69,71],[74,76,78,81,83,81,78,76],[71,74,78,76,74,71,69,66],[69,73,76,78,76,73,71,69]]
 for barra in range(barras):
  acorde=acordes[barra%4];inicio=barra*4*batida
  for j in range(8):
   inserir(nota(acorde[j%4]+12,1.8 if noite else 1.1),inicio+j*.5*batida,.055 if noite else .06,(-.42 if j%2 else .42))
  for j in [0,2]:inserir(nota(acorde[0]-12,1.3,'baixo'),inicio+j*batida,.10 if noite else .14,-.08)
  if noite:
   for j in [0,2.5]:inserir(nota(frases[barra%4][int(j*2)],2.2,'flauta'),inicio+j*batida,.05,.2)
  elif barra%8 not in [6,7]:
   for j,midi in enumerate(frases[(barra//2)%4]):
    if j==6 and barra%2:continue
    inserir(nota(midi,.6 if j<7 else .9,'flauta' if barra>=16 else 'corda'),inicio+j*.5*batida,.10 if barra>=16 else .12,.1)
  if not noite:
   for j in range(8):
    t=np.arange(int(.045*TAXA))/TAXA;chocalho=sosfilt(butter(2,2800,fs=TAXA,btype='highpass',output='sos'),rng.normal(0,1,len(t)))*np.exp(-t*85)
    inserir(chocalho,inicio+j*.5*batida,.008 if j%2 else .012,.3)
   for j in [0,1.5,2.75]:
    t=np.arange(int(.11*TAXA))/TAXA;percussao=np.sin(2*np.pi*(105*t+14*(1-np.exp(-t*25))))*np.exp(-t*40)
    inserir(percussao,inicio+j*batida,.045,-.25)
 # Reflexões circulares mantêm a cauda do último acorde no início do loop.
 mix+=.11*np.roll(mix,int(.17*TAXA),axis=0)+.07*np.roll(mix[:,::-1],int(.29*TAXA),axis=0)
 gravar(nome,mix,True,.76)
 print(nome,round(duracao,1),'s')

musica('trilha_dia',92,32)
musica('trilha_noite',64,16,True)
# Efeitos curtos, com ataques/arremates suaves para evitar estalos.
def ruido(dur,grave=False):
 t=np.arange(int(dur*TAXA))/TAXA
 a=sosfilt(butter(2,900 if grave else 4500,fs=TAXA,output='sos'),rng.normal(0,1,len(t)))
 return t,a
for nome,dur in [('enxada',.25),('regador',.52),('sementes',.22),('passo',.10),('comer',.24)]:
 t,a=ruido(dur,nome in ['enxada','passo'])
 env=np.minimum(1,t/.006)*np.minimum(1,(dur-t)/.03)*np.exp(-t*(12 if nome!='regador' else 3))
 if nome=='enxada':a=a*.45+np.sin(2*np.pi*95*t)*np.exp(-t*40)
 elif nome=='regador':a*=.5+.4*np.sin(2*np.pi*27*t);a+=.08*np.sin(2*np.pi*(900*t+130*t*t))
 elif nome=='sementes':a*=np.sin(2*np.pi*18*t)**4
 elif nome=='comer':a*=.3+.7*np.sin(2*np.pi*11*t)**4
 gravar(nome,a*env,pico=.5 if nome!='passo' else .3)
for nome,notas in {'menu':[74],'escolha':[69,74],'colheita':[74,78,81],'compra':[81,86],'expedicao':[62,69,74],'dialogo':[69,73],'dormir':[74,69,66],'amanhecer':[62,66,69,74],'conquista':[62,66,69,74,78,81]}.items():
 dur=.18*len(notas)+.5;n=int(dur*TAXA);mix=np.zeros(n)
 for i,midi in enumerate(notas):
  som=nota(midi,.5);inicio=int(i*.12*TAXA);mix[inicio:inicio+len(som)]+=som*.3
 gravar(nome,mix,pico=.6)
# Ambiências originais: vento suave, pássaros, grilos e chuva.
for nome in ['campo','noite','chuva']:
 dur=24;n=dur*TAXA;t=np.arange(n)/TAXA
 vento=sosfilt(butter(2,350,fs=TAXA,output='sos'),rng.normal(0,1,n))*.025*(.7+.3*np.sin(2*np.pi*t/9))
 if nome=='campo':
  for inicio in [1,4.5,8.2,14,19.3,22]:
   tt=np.arange(int(.3*TAXA))/TAXA;som=.025*np.sin(2*np.pi*(1800*tt+1300*tt*tt))*np.sin(np.pi*tt/.3)**2
   i=int(inicio*TAXA);vento[i:i+len(som)]+=som
 elif nome=='noite':vento+=.009*np.sin(2*np.pi*3400*t)*np.maximum(0,np.sin(2*np.pi*5*t))**8*(.5+.5*np.sin(2*np.pi*.13*t))
 else:vento+=sosfilt(butter(2,4500,fs=TAXA,output='sos'),rng.normal(0,1,n))*.05
 borda=int(.03*TAXA);vento[:borda]*=np.linspace(0,1,borda);vento[-borda:]*=np.linspace(1,0,borda)
 gravar('ambiente_'+nome,np.column_stack([vento,.93*np.roll(vento,220)]),True,.25)
print('Áudio original gerado em',PASTA)
