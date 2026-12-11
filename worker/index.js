const QUESTIONS = [
  ["self_treatment","How do you think people should treat themselves?"],
  ["kindness","What does being kind to another person mean to you?"],
  ["difference","How should we treat someone whose life or opinions are very different from ours?"],
  ["understanding","What can you do when you do not understand why someone acted a certain way?"],
  ["harm","What do you think matters when someone has been hurt by another person?"],
  ["trust","What helps you decide whether someone can be trusted?"],
  ["fairness","What does fairness mean when two people need different things?"],
  ["mistakes","How do you think people should respond when they make a mistake?"],
  ["relationships","What makes a relationship between people healthy and worthwhile?"],
  ["values","What do you think is most important for people to understand about one another?"]
];
const MODEL = "@cf/meta/llama-3.2-3b-instruct";
const json = (data,status=200)=>new Response(JSON.stringify(data),{status,headers:{"content-type":"application/json; charset=utf-8","cache-control":"no-store"}});
const now = ()=>new Date().toISOString();
async function sign(payload,secret){
  const enc=new TextEncoder(), key=await crypto.subtle.importKey("raw",enc.encode(secret),{name:"HMAC",hash:"SHA-256"},false,["sign"]);
  const body=btoa(unescape(encodeURIComponent(JSON.stringify(payload)))).replace(/=/g,"").replace(/\+/g,"-").replace(/\//g,"_");
  const sig=new Uint8Array(await crypto.subtle.sign("HMAC",key,enc.encode(body)));
  const s=btoa(String.fromCharCode(...sig)).replace(/=/g,"").replace(/\+/g,"-").replace(/\//g,"_");
  return body+"."+s;
}
async function verify(token,secret){
  try{
    const [body,sig]=token.split("."), enc=new TextEncoder();
    const key=await crypto.subtle.importKey("raw",enc.encode(secret),{name:"HMAC",hash:"SHA-256"},false,["verify"]);
    const raw=Uint8Array.from(atob(sig.replace(/-/g,"+").replace(/_/g,"/")+"===".slice((sig.length+3)%4)),c=>c.charCodeAt(0));
    if(!await crypto.subtle.verify("HMAC",key,raw,enc.encode(body)))return false;
    const p=JSON.parse(decodeURIComponent(escape(atob(body.replace(/-/g,"+").replace(/_/g,"/")+"===".slice((body.length+3)%4)))));
    return p.exp>Date.now();
  }catch{return false}
}
async function read(env,key,fallback){const row=await env.DB.prepare("SELECT value FROM records WHERE key=?").bind(key).first();return row?JSON.parse(row.value):fallback}
async function write(env,key,value){await env.DB.prepare("INSERT INTO records(key,value) VALUES(?,?) ON CONFLICT(key) DO UPDATE SET value=excluded.value").bind(key,JSON.stringify(value)).run()}
async function requireAuth(request,env){
  const h=request.headers.get("authorization")||"", token=h.startsWith("Bearer ")?h.slice(7):"";
  return !!(token && env.MYAI_ACCESS_CODE && await verify(token,env.MYAI_ACCESS_CODE));
}
async function generate(env,messages,max_tokens=400){
  try{
    const result=await env.AI.run(MODEL,{messages,max_tokens,temperature:0.7});
    const text=result?.response?.trim();
    if(!text)throw new Error("The free language engine returned an empty response.");
    return text;
  }catch(e){throw new Error("The free AI allowance may be exhausted, or the language service is unavailable. No paid fallback is enabled. "+String(e.message||e).slice(0,180))}
}
async function api(request,env){
  const url=new URL(request.url), path=url.pathname, method=request.method;
  if(path==="/api/login"&&method==="POST"){
    if(!env.MYAI_ACCESS_CODE)return json({detail:"Set the MYAI_ACCESS_CODE secret before deployment."},503);
    const {code=""}=await request.json();
    if(typeof code!=="string"||code!==env.MYAI_ACCESS_CODE)return json({detail:"Incorrect access code."},401);
    return json({token:await sign({exp:Date.now()+7*86400000},env.MYAI_ACCESS_CODE)});
  }
  if(!await requireAuth(request,env))return json({detail:"Please unlock MyAI with your private access code."},401);
  if(path==="/api/status"&&method==="GET"){
    const answers=await read(env,"orientation",{});
    return json({app:"MyAI – The Foundation",version:"0.03",model:MODEL,provider:"Cloudflare Workers AI · free allowance only",engine_configured:true,intelligent_chat_ready:true,orientation_complete:QUESTIONS.every(([k])=>answers[k]),orientation_answered:Object.keys(answers).length,orientation_total:10,free_tier:true});
  }
  if(path==="/api/orientation"&&method==="GET"){
    const answers=await read(env,"orientation",{});
    const q=QUESTIONS.find(([k])=>!answers[k]);
    return json({complete:!q,answered:Object.keys(answers).length,total:10,question:q?{key:q[0],prompt:q[1]}:null,profile:await read(env,"personality",null)});
  }
  if(path==="/api/orientation"&&method==="POST"){
    const {key,answer=""}=await request.json(), q=QUESTIONS.find(([k])=>k===key);
    if(!q||typeof answer!=="string"||!answer.trim())return json({detail:"Choose the current question and provide an answer."},400);
    const answers=await read(env,"orientation",{});
    if(answers[key])return json({detail:"Orientation answers are locked once saved."},409);
    if(QUESTIONS.find(([k])=>!answers[k])?.[0]!==key)return json({detail:"Please answer the questions in order."},409);
    answers[key]={question:q[1],answer:answer.trim(),recorded_at:now()}; await write(env,"orientation",answers);
    if(QUESTIONS.every(([k])=>answers[k])){
      const raw=await generate(env,[{role:"system",content:"Return JSON only. Interpret the ten answers as tentative behavioural tendencies, never a fixed personality or diagnosis. Preserve uncertainty. JSON keys: summary string, tendencies string array, uncertainties string array."},{role:"user",content:JSON.stringify(answers)}],500);
      let profile;try{profile=JSON.parse(raw)}catch{profile={summary:raw.slice(0,1200),tendencies:[],uncertainties:["The model did not return structured JSON."]}}
      profile.created_at=now(); await write(env,"personality",profile);
    }
    const next=QUESTIONS.find(([k])=>!answers[k]);
    return json({complete:!next,answered:Object.keys(answers).length,question:next?{key:next[0],prompt:next[1]}:null,profile:await read(env,"personality",null)});
  }
  if(path==="/api/profile"&&method==="GET")return json({profile:await read(env,"personality",null)});
  if(path==="/api/profile"&&method==="POST"){
    const answers=await read(env,"orientation",{});
    if(!QUESTIONS.every(([k])=>answers[k]))return json({detail:"Complete all 10 orientation answers first."},409);
    const raw=await generate(env,[{role:"system",content:"Return JSON only. Interpret these answers as tentative behavioural tendencies, not a fixed label or diagnosis. JSON keys: summary, tendencies, uncertainties."},{role:"user",content:JSON.stringify(answers)}],500);
    let profile;try{profile=JSON.parse(raw)}catch{profile={summary:raw,tendencies:[],uncertainties:["Unstructured model response."]}}
    profile.created_at=now();await write(env,"personality",profile);return json({profile});
  }
  if(path==="/api/memories"&&method==="GET")return json({memories:await read(env,"memories",[])});
  if(path==="/api/memories"&&method==="POST"){
    const {text="",topic="general"}=await request.json();if(typeof text!=="string"||!text.trim())return json({detail:"Memory cannot be empty."},400);
    const memories=await read(env,"memories",[]),item={text:text.trim(),topic:String(topic).slice(0,100)||"general",recorded_at:now(),source:"user"};
    memories.push(item);await write(env,"memories",memories);return json({memory:item,count:memories.length});
  }
  if(path==="/api/conversation"&&method==="GET")return json({messages:(await read(env,"conversation",[])).slice(-100)});
  if(path==="/api/chat"&&method==="POST"){
    const {message=""}=await request.json();if(typeof message!=="string"||!message.trim())return json({detail:"Message cannot be empty."},400);
    const answers=await read(env,"orientation",{});if(!QUESTIONS.every(([k])=>answers[k]))return json({detail:"Complete the 10-question orientation before chatting."},409);
    const memories=await read(env,"memories",[]),history=await read(env,"conversation",[]),profile=await read(env,"personality",null);
    const terms=new Set(message.toLowerCase().match(/[a-z0-9']+/g)||[]);
    const relevant=memories.map(m=>({m,score:(m.text+" "+m.topic).toLowerCase().match(/[a-z0-9']+/g)?.filter(w=>terms.has(w)).length||0})).filter(x=>x.score).sort((a,b)=>b.score-a.score).slice(0,5).map(x=>x.m);
    const system="You are the language engine for MyAI Soul. Speak naturally and concisely. Do not claim consciousness or human feelings. Never invent user memories. Distinguish facts from uncertainty. Do not encourage harm. The personality profile is tentative, not authority. Profile: "+JSON.stringify(profile)+" Relevant user memories: "+JSON.stringify(relevant);
    const reply=await generate(env,[{role:"system",content:system},...history.slice(-8).flatMap(x=>[{role:"user",content:x.user},{role:"assistant",content:x.assistant}]),{role:"user",content:message.trim()}],500);
    history.push({user:message.trim(),assistant:reply,recorded_at:now()});await write(env,"conversation",history);return json({reply});
  }
  return json({detail:"Not found."},404);
}
export default {
  async fetch(request,env){
    const url=new URL(request.url);
    if(url.pathname.startsWith("/api/")){
      try{return await api(request,env)}catch(e){return json({detail:e.message||"Server error."},503)}
    }
    return env.ASSETS.fetch(request);
  }
};
