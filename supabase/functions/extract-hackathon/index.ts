// Deploy with: supabase functions deploy extract-hackathon
// Configure GEMINI_API_KEY as a Supabase Edge Function secret. Never ship it in Flutter.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "POST, OPTIONS" };
const isPrivateHost = (host:string) => {
 const value=host.toLowerCase().replace(/^\[|\]$/g,"");
 if(value==="localhost"||value.endsWith(".localhost")||value.endsWith(".local")||value.endsWith(".internal")||value==="::1"||value==="0.0.0.0") return true;
 const octets=value.split(".").map(Number);
 if(octets.length===4&&octets.every((n)=>Number.isInteger(n)&&n>=0&&n<=255)){
  const [a,b]=octets; return a===10||a===127||(a===169&&b===254)||(a===172&&b>=16&&b<=31)||(a===192&&b===168);
 }
 return false;
};
const schema = { type:"OBJECT", properties:{ name:{type:"STRING"}, organizer:{type:"STRING"}, description:{type:"STRING"}, registration_deadline:{type:"STRING",description:"ISO 8601 date-time or empty string"}, start_date:{type:"STRING"}, end_date:{type:"STRING"}, eligibility:{type:"STRING"}, team_size:{type:"STRING"}, prizes:{type:"STRING"}, official_website:{type:"STRING"}, rounds:{type:"ARRAY",items:{type:"OBJECT",properties:{name:{type:"STRING"},deadline:{type:"STRING"},requirements:{type:"ARRAY",items:{type:"STRING"}}},required:["name","deadline","requirements"]}}, judging_criteria:{type:"ARRAY",items:{type:"STRING"}}, resource_links:{type:"ARRAY",items:{type:"STRING"}}, uncertainties:{type:"ARRAY",items:{type:"STRING"}}, field_evidence:{type:"OBJECT",properties:{name:{type:"STRING"},organizer:{type:"STRING"},registration_deadline:{type:"STRING"},start_date:{type:"STRING"},end_date:{type:"STRING"},eligibility:{type:"STRING"},team_size:{type:"STRING"},prizes:{type:"STRING"},official_website:{type:"STRING"}}} }, required:["name","organizer","description","registration_deadline","start_date","end_date","eligibility","team_size","prizes","official_website","rounds","judging_criteria","resource_links","uncertainties","field_evidence"] };
serve(async (req)=>{
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 if(req.method!=="POST") return new Response(JSON.stringify({error:"Method not allowed"}),{status:405,headers:{...cors,"Content-Type":"application/json"}});
 try {
  const auth=req.headers.get("Authorization"); if(!auth) return new Response(JSON.stringify({error:"Unauthorized"}),{status:401,headers:{...cors,"Content-Type":"application/json"}});
  const supabase=createClient(Deno.env.get("SUPABASE_URL")!,Deno.env.get("SUPABASE_ANON_KEY")!,{global:{headers:{Authorization:auth}}});
  const {data:{user},error}=await supabase.auth.getUser(); if(error||!user) return new Response(JSON.stringify({error:"Unauthorized"}),{status:401,headers:{...cors,"Content-Type":"application/json"}});
  const body=await req.json(); let source=String(body.source_text??"").slice(0,30000); const sourceUrl=typeof body.source_url==="string"?body.source_url.slice(0,2048):null;
  let pdfPart: Record<string,unknown>|null=null;
  if (body.storage_path) {
    const path=String(body.storage_path);
    if (!path.startsWith(`${user.id}/`) || path.includes('..') || path.length>512) return new Response(JSON.stringify({error:"Invalid source file path."}),{status:403,headers:{...cors,"Content-Type":"application/json"}});
    const serviceKey=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"); if(!serviceKey) throw new Error("Storage access is not configured");
    const fileResponse=await fetch(`${Deno.env.get("SUPABASE_URL")}/storage/v1/object/event-sources/${path.split('/').map(encodeURIComponent).join('/')}`,{headers:{apikey:serviceKey,Authorization:`Bearer ${serviceKey}`}});
    if(!fileResponse.ok) throw new Error("Could not read uploaded PDF");
    const bytes=new Uint8Array(await fileResponse.arrayBuffer()); if(bytes.length>8*1024*1024) return new Response(JSON.stringify({error:"PDF must be 8 MB or smaller."}),{status:413,headers:{...cors,"Content-Type":"application/json"}});
    let binary=""; for(let i=0;i<bytes.length;i+=0x8000) binary+=String.fromCharCode(...bytes.subarray(i,i+0x8000));
    pdfPart={inline_data:{mime_type:"application/pdf",data:btoa(binary)}};
  }
  if (sourceUrl && !pdfPart) {
    let parsed:URL; try { parsed=new URL(sourceUrl); } catch { return new Response(JSON.stringify({error:"Source URL is invalid."}),{status:400,headers:{...cors,"Content-Type":"application/json"}}); }
    if (parsed.protocol!=="https:" || parsed.username || parsed.password || !parsed.hostname || isPrivateHost(parsed.hostname)) return new Response(JSON.stringify({error:"Only public HTTPS event URLs are supported."}),{status:400,headers:{...cors,"Content-Type":"application/json"}});
    const tavilyKey=Deno.env.get("TAVILY_API_KEY");
    if (!tavilyKey && source.trim()===sourceUrl) return new Response(JSON.stringify({error:"URL extraction is not configured. Set TAVILY_API_KEY or paste the event description."}),{status:503,headers:{...cors,"Content-Type":"application/json"}});
    if (tavilyKey) {
      try { const page=await fetch("https://api.tavily.com/extract",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({api_key:tavilyKey,urls:[sourceUrl],extract_depth:"basic",include_images:false}),signal:AbortSignal.timeout(15000)});
        if(page.ok){const payload=await page.json();const extracted=payload.results?.[0]?.raw_content;if(typeof extracted==="string"&&extracted.trim())source=`${source}\n\n${extracted.slice(0,25000)}`;}
      } catch { if(source.trim()===sourceUrl) return new Response(JSON.stringify({error:"Could not retrieve this event page. Paste its description to continue."}),{status:502,headers:{...cors,"Content-Type":"application/json"}}); }
    }
  }
  if(source.trim().length<20 && !pdfPart) return new Response(JSON.stringify({error:"Provide event text, a public HTTPS event URL, or a PDF."}),{status:400,headers:{...cors,"Content-Type":"application/json"}});
  const key=Deno.env.get("GEMINI_API_KEY"); if(!key) throw new Error("AI extraction is not configured");
  const prompt=`Extract only facts explicitly supported by the supplied source. Do not infer or invent dates, requirements, prizes, organizer, eligibility, or team size. For missing scalar fields return an empty string. Keep uncertain items in uncertainties. Preserve source wording for requirements. For every populated scalar field, add a short exact supporting excerpt to field_evidence; if no exact excerpt exists, leave it empty. Source text:\n${source}`;
  const parts:Record<string,unknown>[]=[{text:prompt}]; if(pdfPart) parts.push(pdfPart);
  const response=await fetch(`https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${key}`,{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({contents:[{parts}],generationConfig:{responseMimeType:"application/json",responseSchema:schema,temperature:0.1}})});
  if(!response.ok) throw new Error(`Gemini request failed (${response.status})`);
  const payload=await response.json(); const text=payload.candidates?.[0]?.content?.parts?.[0]?.text; if(!text) throw new Error("AI returned no structured result");
  const extracted=JSON.parse(text); return new Response(JSON.stringify({data:extracted,source_reference:sourceUrl,storage_path:body.storage_path??null,review_required:true}),{headers:{...cors,"Content-Type":"application/json"}});
 } catch(e) { console.error("extract-hackathon failed",e instanceof Error?e.message:"unknown"); return new Response(JSON.stringify({error:"Extraction failed. You can enter the event details manually."}),{status:500,headers:{...cors,"Content-Type":"application/json"}}); }
});
