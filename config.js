// Only public client credentials. Never put database password, secret key or service_role here.
window.FBDI_CONFIG = {url:"https://bkjlkumawxymznvngmit.supabase.co", key:"sb_publishable_UEuEnNvcuNYwqBkoD3r4lw_0Fyve4Pl"};
window.FBDI_READY = /^https:\/\/[a-z0-9-]+\.supabase\.co$/.test(window.FBDI_CONFIG.url) && /^sb_publishable_/.test(window.FBDI_CONFIG.key);
window.fbdiRequest = async function(path,body,accessToken){
 if(!window.FBDI_READY) throw new Error("数据库尚未配置");
 const headers={apikey:window.FBDI_CONFIG.key,"Content-Type":"application/json"};
 if(accessToken) headers.Authorization="Bearer "+accessToken;
 const res=await fetch(window.FBDI_CONFIG.url+path,{method:"POST",headers,body:JSON.stringify(body)});
 if(!res.ok) throw new Error("请求失败 ("+res.status+")");
 const raw=await res.text(); return raw?JSON.parse(raw):null;
};
