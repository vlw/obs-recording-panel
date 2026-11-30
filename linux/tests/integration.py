import asyncio,json,hashlib,base64,os
from websockets import serve
seen=[]
def sha(s):return base64.b64encode(hashlib.sha256(s.encode()).digest()).decode()
async def handle(s):
 await s.send(json.dumps({'op':0,'d':{'rpcVersion':1,'authentication':{'salt':'salt','challenge':'challenge'}}}))
 d=json.loads(await s.recv())['d'];assert d['authentication']==sha(sha('test-парольsalt')+'challenge')
 await s.send(json.dumps({'op':2,'d':{'negotiatedRpcVersion':1}}))
 paused=False; muted=False; duration_ms=59000; mute_toggles=0; frozen=False
 async for raw in s:
  msg=json.loads(raw);d=msg['d'];t=d['requestType']; seen.append(t); data={}
  assert t in ['GetRecordStatus','GetInputList','GetInputMute','PauseRecord','ResumeRecord','SetInputMute'],t
  if t=='GetRecordStatus':
   if not paused and not frozen: duration_ms+=200
   data={'outputActive':True,'outputPaused':paused,'outputDuration':duration_ms}
  if t=='GetInputMute': data={'inputMuted':muted}
  if t=='GetInputList': data={'inputs':[{'inputName':'Test Mic'}]}
  if t=='PauseRecord':
   # In frozen mode, simulate deadlocked OBS: acks WS request but state never changes!
   if not frozen: paused=True
  if t=='ResumeRecord':
   if not frozen: paused=False
  if t=='SetInputMute':
   if frozen:
    # Simulate completely hung WS command: never send a reply at all!
    continue
   muted=d['requestData']['inputMuted']
   mute_toggles+=1
   if mute_toggles>=2: frozen=True
  await s.send(json.dumps({'op':7,'d':{'requestId':d['requestId'],'requestType':t,'requestStatus':{'result':True,'code':100},'responseData':data}}))
async def main():
 async with serve(handle,'127.0.0.1',14455):
  qml_path=os.path.join(os.path.dirname(os.path.abspath(__file__)),'Integration.qml')
  p=await asyncio.create_subprocess_exec('qml6',qml_path,env={**os.environ,'QT_QPA_PLATFORM':'offscreen'})
  rc=await p.wait();assert rc==0
  assert all(t in seen for t in ['PauseRecord','ResumeRecord','SetInputMute'])
  print('PASS integration:', ', '.join(seen))
asyncio.run(main())
