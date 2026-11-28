// Only public client credentials. Never put database password, secret key or service_role here.
window.FBDI_CONFIG = {url:"https://bkjlkumawxymznvngmit.supabase.co", key:"sb_publishable_UEuEnNvcuNYwqBkoD3r4lw_0Fyve4Pl"};
window.FBDI_READY = /^https:\/\/[a-z0-9-]+\.supabase\.co$/.test(window.FBDI_CONFIG.url) && /^sb_publishable_/.test(window.FBDI_CONFIG.key);
window.fbdiRequest = async function(path,body,accessToken){
 if(!window.FBDI_READY) throw new Error("数据库尚未配置");
 const headers={apikey:window.FBDI_CONFIG.key,"Content-Type":"application/json"};
 if(accessToken) headers.Authorization="Bearer "+accessToken;
 const controller=new AbortController(); const timer=setTimeout(()=>controller.abort(),15000);
 try{
 const res=await fetch(window.FBDI_CONFIG.url+path,{method:"POST",headers,body:JSON.stringify(body),signal:controller.signal,cache:"no-store"});
 const raw=await res.text(); let data=null;try{data=raw?JSON.parse(raw):null}catch(e){}
 if(!res.ok){const err=new Error("HTTP "+res.status);err.status=res.status;err.code=data?.error_code||data?.code||"";throw err;}
 return data;
 }catch(e){if(!e.status){const err=new Error("无法连接 Supabase，请检查网络");err.code="network";throw err;}throw e;}finally{clearTimeout(timer);}
};
