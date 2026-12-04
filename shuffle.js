(() => {
  const $ = s => document.querySelector(s);
  const db = supabase.createClient(FCPL_CONFIG.supabaseUrl, FCPL_CONFIG.supabasePublishableKey);
  let locked=false,started=false,busy=false;
  const msg=s=>$('#shuffleFeedback').textContent=s;
  async function load(){
    const [{data:state,error:stateError},{data:players,error:playerError}]=await Promise.all([
      db.from('auction_sequence_state').select('*').eq('id',1).maybeSingle(),
      db.from('players').select('player_id,player_name,auction_order').order('auction_order',{ascending:true,nullsFirst:false})
    ]);
    if(stateError||playerError){msg((stateError||playerError).message+' Run FCPL_SHUFFLE_DATABASE_SETUP.sql first.');return;}
    locked=!!state?.is_locked;started=!!state?.has_started;
    const count=(players||[]).filter(p=>p.auction_order!=null).length;
    $('#shuffleCount').textContent=`${count} of ${(players||[]).length} assigned`;
    $('#shuffleState').textContent=locked?'LOCKED':count?'SEQUENCE READY':'NOT SHUFFLED';
    $('#shufflePlayers').disabled=busy||locked;
    $('#lockSequence').disabled=busy||locked||count!==(players||[]).length||!count;
    $('#sequenceList').innerHTML=(players||[]).filter(p=>p.auction_order!=null).map(p=>{
      const row=document.createElement('div');row.className='sequenceRow';
      const a=document.createElement('b'),b=document.createElement('span'),c=document.createElement('strong');
      a.textContent=String(p.auction_order).padStart(2,'0');b.textContent=p.player_id;c.textContent=p.player_name;
      row.append(a,b,c);return row.outerHTML;
    }).join('')||'<p>No sequence generated yet.</p>';
  }
  async function shuffle(){
    if(busy)return;busy=true;$('#shufflePlayers').disabled=true;msg('Assigning a new random sequence…');
    const {data,error}=await db.rpc('fcpl_shuffle_auction_order');
    $('#shuffleConfirm').close();busy=false;
    msg(error?error.message:`Shuffle completed: ${data?.assigned_count??'all'} players assigned.`);
    await load();
    if(!error)window.dispatchEvent(new Event('fcpl:sequence-updated'));
  }
  async function lock(){
    if(!confirm('Lock the current sequence and start the auction? Reshuffling will be disabled.'))return;
    const {error}=await db.rpc('fcpl_lock_auction_sequence');
    msg(error?error.message:'Auction order locked.');await load();
  }
  addEventListener('DOMContentLoaded',()=>{
    $('#shufflePlayers').onclick=()=>{if(!locked)$('#shuffleConfirm').showModal()};
    $('#confirmShuffle').onclick=e=>{e.preventDefault();shuffle()};
    $('#viewSequence').onclick=()=>$('#sequenceList').classList.toggle('hidden');
    $('#lockSequence').onclick=lock;
    load();
    db.auth.onAuthStateChange((_event,session)=>{if(session)load()});
    db.channel('fcpl-shuffle-state').on('postgres_changes',{event:'*',schema:'public',table:'auction_sequence_state'},load).subscribe();
  });
})();
