import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';
Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });
  try {
    const auth = req.headers.get('Authorization');
    if (!auth) return new Response(JSON.stringify({error:'Unauthorized'}), {status:401,headers:{...corsHeaders,'Content-Type':'application/json'}});
    const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_ANON_KEY')!, {global:{headers:{Authorization:auth}}});
    const {data:{user}} = await supabase.auth.getUser();
    if (!user) return new Response(JSON.stringify({error:'Unauthorized'}), {status:401,headers:{...corsHeaders,'Content-Type':'application/json'}});
    const {data:profile} = await supabase.from('profiles').select('role').eq('id',user.id).single();
    if (!profile || !['office','manager'].includes(profile.role)) return new Response(JSON.stringify({error:'Only office staff and managers can send customer SMS.'}), {status:403,headers:{...corsHeaders,'Content-Type':'application/json'}});
    const {call_id,event_type} = await req.json();
    const {data:call,error} = await supabase.from('service_calls').select('*').eq('id',call_id).single();
    if(error || !call) throw new Error('Service call not found or not accessible.');
    const account = Deno.env.get('TWILIO_ACCOUNT_SID'), token = Deno.env.get('TWILIO_AUTH_TOKEN'), from = Deno.env.get('TWILIO_FROM_NUMBER');
    if(!account || !token || !from) throw new Error('SMS provider is not configured yet.');
    const phone = call.phone.startsWith('+') ? call.phone : '+27' + call.phone.replace(/^0/,'').replace(/\D/g,'');
    const messages:Record<string,string> = {
      received:`Your service call ${call.reference} has been registered. Thank you.`,
      assigned:`Your service call ${call.reference} has been assigned to a technician. We will keep you updated.`,
      completed:`Your service call ${call.reference} has been completed. Thank you.`
    };
    const body = messages[event_type]; if(!body) throw new Error('Unsupported SMS event.');
    const params = new URLSearchParams({To:phone,From:from,Body:body});
    const response = await fetch(`https://api.twilio.com/2010-04-01/Accounts/${account}/Messages.json`,{method:'POST',headers:{'Authorization':'Basic '+btoa(`${account}:${token}`),'Content-Type':'application/x-www-form-urlencoded'},body:params});
    const result = await response.json(); if(!response.ok) throw new Error(result.message || 'SMS provider rejected the request.');
    return new Response(JSON.stringify({success:true,sid:result.sid}),{headers:{...corsHeaders,'Content-Type':'application/json'}});
  } catch(e) { return new Response(JSON.stringify({error:e.message}),{status:400,headers:{...corsHeaders,'Content-Type':'application/json'}}); }
});
