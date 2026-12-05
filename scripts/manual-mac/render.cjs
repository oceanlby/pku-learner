const {setTimeout:sleep}=require('node:timers/promises');
const [port,pid]=process.argv.slice(2);
function teachingPage() {
  if (document.readyState !== 'complete') return false;
  const heading = document.querySelector('.teaching-net-page h1');
  if (heading?.textContent.trim() === '教学网' && heading.getBoundingClientRect().height > 0) return true;
  document.querySelector('button[data-nav="teaching-net"]')?.click();
  return false;
}
async function pageContent(url) {
  return new Promise((resolve,reject)=>{
    const ws=new WebSocket(url);
    const timer=setTimeout(()=>{ws.close();reject(new Error('Page evaluation timed out'));},3000);
    ws.onopen=()=>ws.send(JSON.stringify({id:1,method:'Runtime.evaluate',params:{expression:'('+teachingPage.toString()+')()',returnByValue:true}}));
    ws.onmessage=e=>{const msg=JSON.parse(e.data);if(msg.id===1){clearTimeout(timer);ws.close();resolve(msg.result?.result?.value===true);}};
    ws.onerror=()=>{clearTimeout(timer);reject(new Error('Cannot inspect the local renderer'));};
  });
}
(async()=>{
  for(let i=0;i<75;i++) {
    try{process.kill(Number(pid),0);}catch{throw new Error('Electron main process exited before its page rendered');}
    try {
      const list=await (await fetch('http://127.0.0.1:'+port+'/json/list',{signal:AbortSignal.timeout(1200)})).json();
      for(const target of list.filter(t=>t.type==='page'&&/^app:\/\//.test(t.url))) {
        if(await pageContent(target.webSocketDebuggerUrl)){console.log('The installed app rendered the Teaching Net page.');return;}
      }
    } catch {}
    await sleep(1000);
  }
  throw new Error('Electron did not render its application page in time');
})().catch(e=>{console.error(e.message);process.exitCode=1;});
