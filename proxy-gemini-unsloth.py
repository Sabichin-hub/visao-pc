import json, os, urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

UNSLOTH = 'http://127.0.0.1:8888/v1/chat/completions'

def converter(req):
    msgs = []
    sysi = req.get('systemInstruction') or req.get('system_instruction')
    if sysi:
        texto = ''.join(p.get('text','') for p in sysi.get('parts',[]))
        if texto:
            msgs.append({'role':'system','content':texto})
    for c in req.get('contents',[]):
        role = 'assistant' if c.get('role') == 'model' else 'user'
        textos = []
        calls = []
        for p in c.get('parts',[]):
            if 'text' in p:
                textos.append(p['text'])
            elif 'functionCall' in p:
                fc = p['functionCall']
                calls.append({'id':'call_'+fc.get('name','f'),'type':'function',
                              'function':{'name':fc.get('name',''),'arguments':json.dumps(fc.get('args',{}))}})
            elif 'functionResponse' in p:
                fr = p['functionResponse']
                msgs.append({'role':'tool','tool_call_id':'call_'+fr.get('name','f'),
                             'content':json.dumps(fr.get('response',{}))})
        if textos or calls:
            m = {'role':role,'content':'\n'.join(textos) or None}
            if calls:
                m['tool_calls'] = calls
            msgs.append(m)
    tools = []
    for t in req.get('tools',[]) or []:
        for fd in t.get('functionDeclarations',[]) or []:
            tools.append({'type':'function','function':{
                'name':fd.get('name',''),'description':fd.get('description',''),
                'parameters':fd.get('parameters') or {'type':'object','properties':{}}}})
    body = {'model':'fast-chat','messages':msgs,'stream':False}
    if tools:
        body['tools'] = tools
    gc = req.get('generationConfig') or {}
    if 'temperature' in gc:
        body['temperature'] = gc['temperature']
    if 'maxOutputTokens' in gc:
        body['max_tokens'] = gc['maxOutputTokens']
    return body

def chamar_unsloth(body):
    data = json.dumps(body).encode()
    r = urllib.request.Request(UNSLOTH, data=data, headers={
        'Content-Type':'application/json',
        'Authorization':'Bearer ' + os.environ.get('UNSLOTH_API_KEY','')})
    with urllib.request.urlopen(r, timeout=600) as resp:
        return json.loads(resp.read())

def resposta_gemini(oai):
    msg = oai['choices'][0]['message']
    parts = []
    if msg.get('content'):
        parts.append({'text':msg['content']})
    for tc in msg.get('tool_calls') or []:
        try:
            args = json.loads(tc['function'].get('arguments') or '{}')
        except Exception:
            args = {}
        parts.append({'functionCall':{'name':tc['function'].get('name',''),'args':args}})
    if not parts:
        parts = [{'text':''}]
    uso = oai.get('usage') or {}
    return {'candidates':[{'content':{'role':'model','parts':parts},'finishReason':'STOP','index':0}],
            'usageMetadata':{'promptTokenCount':uso.get('prompt_tokens',0),
                             'candidatesTokenCount':uso.get('completion_tokens',0),
                             'totalTokenCount':uso.get('total_tokens',0)}}

class H(BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass
    def do_GET(self):
        self._json({'models':[{'name':'models/gemini-3.5-flash-lite','displayName':'Unsloth local (fast-chat)'}]})
    def do_POST(self):
        try:
            n = int(self.headers.get('Content-Length',0))
            req = json.loads(self.rfile.read(n) or b'{}')
            oai = chamar_unsloth(converter(req))
            gem = resposta_gemini(oai)
            if 'streamGenerateContent' in self.path:
                payload = ('data: ' + json.dumps(gem) + '\n\n').encode()
                self.send_response(200)
                self.send_header('Content-Type','text/event-stream')
                self.send_header('Content-Length',str(len(payload)))
                self.end_headers()
                self.wfile.write(payload)
            else:
                self._json(gem)
        except Exception as e:
            self._json({'error':{'code':500,'message':str(e),'status':'INTERNAL'}}, 500)
    def _json(self, obj, code=200):
        payload = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header('Content-Type','application/json')
        self.send_header('Content-Length',str(len(payload)))
        self.end_headers()
        self.wfile.write(payload)

if __name__ == '__main__':
    print('proxy gemini->unsloth em 127.0.0.1:4000', flush=True)
    ThreadingHTTPServer(('127.0.0.1',4000), H).serve_forever()
