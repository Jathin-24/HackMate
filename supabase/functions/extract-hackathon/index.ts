// Deploy with: supabase functions deploy extract-hackathon
// Configure GEMINI_API_KEY as a Supabase Edge Function secret. Never ship it in Flutter.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const cors = { "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type", "Access-Control-Allow-Methods": "POST, OPTIONS" };
const schema = { type:"OBJECT", properties:{ name:{type:"STRING"}, organizer:{type:"STRING"}, description:{type:"STRING"}, registration_deadline:{type:"STRING",description:"ISO 8601 date-time or empty string"}, start_date:{type:"STRING"}, end_date:{type:"STRING"}, eligibility:{type:"STRING"}, team_size:{type:"STRING"}, prizes:{type:"STRING"}, official_website:{type:"STRING"}, rounds:{type:"ARRAY",items:{type:"OBJECT",properties:{name:{type:"STRING"},deadline:{type:"STRING"},requirements:{type:"ARRAY",items:{type:"STRING"}}},required:["name","deadline","requirements"]}}, judging_criteria:{type:"ARRAY",items:{type:"STRING"}}, resource_links:{type:"ARRAY",items:{type:"STRING"}}, uncertainties:{type:"ARRAY",items:{type:"STRING"}} }, required:["name","organizer","description","registration_deadline","start_date","end_date","eligibility","team_size","prizes","official_website","rounds","judging_criteria","resource_links","uncertainties"] };
serve(async (req)=>{
 if(req.method==="OPTIONS") return new Response("ok",{headers:cors});
 if(req.method!=="POST") return new Response(JSON.stringify({error:"Method not allowed"}),{status:405,headers:{...cors,"Content-Type":"application/json"}});
 try {
  const auth=req.headers.get("Authorization"); if(!auth) return new Response(JSON.stringify({error:"Unauthorized"}),{status:401,headers:{...cors,"Content-Type":"application/json"}});
  const supabase=createClient(Deno.env.get("SUPABASE_URL")!,Deno.env.get("SUPABASE_ANON_KEY")!,{global:{headers:{Authorization:auth}}});
  const {data:{user},error}=await supabase.auth.getUser(); if(error||!user) return new Response(JSON.stringify({error:"Unauthorized"}),{status:401,headers:{...cors,"Content-Type":"application/json"}});
  const body=await req.json(); const source=String(body.source_text??"").slice(0,30000); if(source.trim().length<20) return new Response(JSON.stringify({error:"Provide at least 20 characters of source text."}),{status:400,headers:{...cors,"Content-Type":"application/json"}});
  const key=Deno.env.get("GEMINI_API_KEY"); if(!key) throw new Error("AI extraction is not configured");
  const prompt=`Extract only facts explicitly supported by the source. Do not infer or invent dates, requirements, prizes, or organizer. For missing scalar fields return an empty string. Keep uncertain items in uncertainties. Preserve source wording for requirements. Source:
${source}`;
  const response=await fetch(`https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=${key}`,{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({contents:[{parts:[{text:prompt}]}],generationConfig:{responseMimeType:"application/json",responseSchema:schema,temperature:0.1}})});
  if(!response.ok) throw new Error(`Gemini request failed (${response.status})`);
  const payload=await response.json(); const text=payload.candidates?.[0]?.content?.parts?.[0]?.text; if(!text) throw new Error("AI returned no structured result");
  const extracted=JSON.parse(text); return new Response(JSON.stringify({data:extracted,source_reference:body.source_url??null,review_required:true}),{headers:{...cors,"Content-Type":"application/json"}});
 } catch(e) { console.error("extract-hackathon failed",e instanceof Error?e.message:"unknown"); return new Response(JSON.stringify({error:"Extraction failed. You can enter the event details manually."}),{status:500,headers:{...cors,"Content-Type":"application/json"}}); }
});
