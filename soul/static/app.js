const $=id=>document.getElementById(id);
let currentQuestion=null;
let speaking=false;
let selectedVoice=null;
let lastReply="";
let boundaryTimer=null;

async function api(path,options={}) {
  const response=await fetch("/api"+path,{headers:{"Content-Type":"application/json"},...options});
  const data=await response.json().catch(()=>({detail:"Unexpected server response"}));
  if(!response.ok) throw new Error(data.detail||"Request failed");
  return data;
}

function setPresence(state) {
  const wrap=$("line-wrap");
  wrap.classList.remove("thinking","speaking","listening");
  if(state) wrap.classList.add(state);
  const labels={idle:"HERE, WHEN YOU ARE",thinking:"THINKING",speaking:"SPEAKING",listening:"I'M LISTENING"};
  $("presence-label").textContent=labels[state]||labels.idle;
}

function chooseVoice() {
  if(!("speechSynthesis" in window)) return null;
  const voices=window.speechSynthesis.getVoices()||[];
  if(!voices.length) return null;
  const english=voices.filter(v=>/^en(-|_)/i.test(v.lang));
  const pool=english.length?english:voices;
  const preferred=pool.find(v=>/natural|neural|premium|enhanced/i.test(v.name))
    ||pool.find(v=>/en-gb/i.test(v.lang))
    ||pool.find(v=>/en/i.test(v.lang))
    ||pool[0];
  selectedVoice=preferred;
  return selectedVoice;
}

function stopSpeech() {
  if("speechSynthesis" in window) window.speechSynthesis.cancel();
  speaking=false;
  if(boundaryTimer) clearTimeout(boundaryTimer);
  setPresence("idle");
}

function speak(text) {
  lastReply=text;
  if(!("speechSynthesis" in window) || !("SpeechSynthesisUtterance" in window)) {
    setPresence("idle");
    return;
  }
  stopSpeech();
  const utterance=new SpeechSynthesisUtterance(text);
  const voice=selectedVoice||chooseVoice();
  if(voice) utterance.voice=voice;
  utterance.rate=0.96;
  utterance.pitch=1.04;
  utterance.onstart=()=>{speaking=true;setPresence("speaking");};
  utterance.onboundary=()=>{const line=$("line-wrap");line.classList.remove("word-pulse");void line.offsetWidth;line.classList.add("word-pulse");};
  utterance.onend=()=>{speaking=false;setPresence("idle");};
  utterance.onerror=()=>{speaking=false;setPresence("idle");};
  window.speechSynthesis.speak(utterance);
}

function addBubble(role,text) {
  const el=document.createElement("p");
  el.className="message "+role;
  el.textContent=text;
  $("chat-log").appendChild(el);
  $("chat-log").scrollTop=$("chat-log").scrollHeight;
}

async function loadStatus() {
  const s=await api("/status");
  $("model-pill").textContent=s.engine_configured?"MIND READY":"ENGINE OFFLINE";
  $("model-pill").title=s.provider+" · "+s.model;
}

async function loadConversation() {
  const d=await api("/conversation");
  $("chat-log").replaceChildren();
  d.messages.forEach(m=>{addBubble("user",m.user);addBubble("ai",m.assistant);});
}

async function loadOrientation() {
  const d=await api("/orientation");
  $("orientation-count").textContent="FIRST CONVERSATION · "+String(Math.min(d.answered+1,10)).padStart(2,"0")+" / 10";
  $("progress-bar").style.width=(d.answered/10*100)+"%";
  if(d.complete) {
    if(!d.profile) {
      try { await api("/profile",{method:"POST"}); }
      catch(err) {$("orientation-error").textContent=err.message;return;}
    }
    $("orientation-panel").classList.add("hidden");
    $("chat-panel").classList.remove("hidden");
    await loadConversation();
    return;
  }
  currentQuestion=d.question;
  $("question-title").textContent=d.question.prompt;
  $("orientation-answer").value="";
  $("orientation-panel").classList.remove("hidden");
  $("chat-panel").classList.add("hidden");
}

$("orientation-form").addEventListener("submit",async e=>{
  e.preventDefault();
  if(!currentQuestion) return;
  const button=e.submitter;
  button.disabled=true;
  $("orientation-error").textContent="";
  setPresence("thinking");
  try {
    await api("/orientation",{method:"POST",body:JSON.stringify({key:currentQuestion.key,answer:$("orientation-answer").value})});
    await loadOrientation();
    setPresence("idle");
  } catch(err) {
    $("orientation-error").textContent=err.message;
    setPresence("idle");
  } finally {button.disabled=false;}
});

$("chat-form").addEventListener("submit",async e=>{
  e.preventDefault();
  const input=$("chat-input");
  const message=input.value.trim();
  if(!message) return;
  input.value="";
  addBubble("user",message);
  const button=e.submitter;
  button.disabled=true;
  $("chat-error").textContent="";
  setPresence("thinking");
  try {
    const d=await api("/chat",{method:"POST",body:JSON.stringify({message})});
    addBubble("ai",d.reply);
    speak(d.reply);
  } catch(err) {
    $("chat-error").textContent=err.message;
    setPresence("idle");
  } finally {button.disabled=false;}
});

function start() {
  if("speechSynthesis" in window) {
    chooseVoice();
    window.speechSynthesis.onvoiceschanged=chooseVoice;
  }
  if("serviceWorker" in navigator) navigator.serviceWorker.register("/static/sw.js").catch(()=>{});
  loadStatus().then(loadOrientation).catch(err=>{
    $("model-pill").textContent="OFFLINE";
    $("orientation-error").textContent=err.message;
  });
}
start();
