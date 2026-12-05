(()=>{
 const root=document.querySelector('main');if(!root)return;
 const $=s=>root.querySelector(s), db=supabase.createClient(FCPL_CONFIG.supabaseUrl,FCPL_CONFIG.supabasePublishableKey);
 let matches=[],teams=[],innings=[],standings=[],isAdmin=false;
 const proposedRounds=[
  [['Firstcity Super Kings','FC Gladiators'],['Firstcity Strikers','FC Dragons'],['FC Titans','FC XI']],
  [['Firstcity Super Kings','FC Dragons'],['FC Gladiators','FC XI'],['Firstcity Strikers','FC Titans']],
  [['Firstcity Super Kings','FC XI'],['FC Dragons','FC Titans'],['FC Gladiators','Firstcity Strikers']],
  [['Firstcity Super Kings','FC Titans'],['FC XI','Firstcity Strikers'],['FC Dragons','FC Gladiators']],
  [['Firstcity Super Kings','Firstcity Strikers'],['FC Titans','FC Gladiators'],['FC XI','FC Dragons']]
 ];
 function proposedCard(number,round,a,b){
  const c=node('article','mc-card');c.append(node('small','',`M${String(number).padStart(2,'0')} · League · Round ${round}`));
  const v=node('div','mc-versus');v.append(node('b','',a),node('em','','VS'),node('b','',b));c.append(v);
  c.append(node('p','mc-muted','Saturday, 30 Jan 2027 · Time TBC'));return c;
 }

 const team=id=>teams.find(t=>t.team_id===id)?.team_name||id||'TBD';
 const node=(tag,cls,text)=>{const el=document.createElement(tag);if(cls)el.className=cls;if(text!==undefined)el.textContent=String(text);return el};
 function card(m){const c=node('article','mc-card');c.append(node('small','',`${m.match_id} · ${m.stage}${m.round_no?' · Round '+m.round_no:''}`));const v=node('div','mc-versus');v.append(node('b','',team(m.team1_id)),node('em','','VS'),node('b','',team(m.team2_id)));c.append(v);
 const i1=innings.find(i=>i.match_id===m.match_id&&i.team_id===m.team1_id),i2=innings.find(i=>i.match_id===m.match_id&&i.team_id===m.team2_id);
 if(m.status==='Completed'){
  if(i1&&i2)c.append(node('p','',`${i1.runs}/${i1.wickets} (${Math.floor(i1.balls_faced/6)}.${i1.balls_faced%6})  ·  ${i2.runs}/${i2.wickets} (${Math.floor(i2.balls_faced/6)}.${i2.balls_faced%6})`));
  c.append(node('p','mc-result',m.result_type==='Win'?`${team(m.winner_id)} won`:m.result_type));
  if(m.result_note)c.append(node('p','mc-muted',m.result_note));
  if(m.player_of_match)c.append(node('p','mc-muted','Player of Match: '+m.player_of_match));
 }else c.append(node('p','mc-muted',m.status==='Draft'?'Result pending confirmation':`${m.match_date||((m.stage==='League')?'2027-01-30':'2027-01-31')} · ${m.start_time?String(m.start_time).slice(0,5):'Time TBC'}`));
 return c;
 }
 function render(){const f=$('#mcFixtureCards'),r=$('#mcResultCards');f.replaceChildren();r.replaceChildren();matches.forEach(m=>{f.append(card(m));if(m.status==='Completed')r.append(card(m))});if(!f.children.length){let number=0;proposedRounds.forEach((round,index)=>round.forEach(([a,b])=>f.append(proposedCard(++number,index+1,a,b))));
  const info=node('p','mc-muted','Showing the proposed fixture schedule. Database fixtures have not been published yet.');f.prepend(info);
 }
 // Knockout fixtures are public placeholders until qualifying teams are determined.
 const knockouts=[
  ['M16','Semifinal 1','League Rank 1','League Rank 4'],
  ['M17','Semifinal 2','League Rank 2','League Rank 3'],
  ['M18','Final','Winner SF1','Winner SF2']
 ];
 knockouts.forEach(([id,stage,a,b])=>{
  if(matches.some(m=>m.match_id===id))return;
  const c=node('article','mc-card mc-knockout');
  c.append(node('small','',`${id} · ${stage}`));
  const v=node('div','mc-versus');v.append(node('b','',a),node('em','','VS'),node('b','',b));c.append(v);
  c.append(node('p','mc-muted','Sunday, 31 Jan 2027 · Time TBC'));
  f.append(c);
 });
 if(!r.children.length)r.append(node('p','mc-muted','No confirmed match results yet. Results will appear after the administrator confirms a match.'));
 const body=$('#mcStandings');body.replaceChildren();if(!standings.length){const tr=node('tr');const td=node('td','mc-muted','Points table unavailable until the Match Centre database is configured.');td.colSpan=9;tr.append(td);body.append(tr)}standings.sort((a,b)=>b.points-a.points-Number(b.nrr-a.nrr)||b.won-a.won||a.team_name.localeCompare(b.team_name));standings.forEach((s,i)=>{const tr=node('tr',i<4?'qualifies':'');[i+1,s.team_name,s.played,s.won,s.lost,s.tied,s.no_result,s.points,Number(s.nrr).toFixed(3)].forEach(v=>tr.append(node('td','',v)));body.append(tr)});
 const select=$('#mcMatch'),prior=select.value;select.replaceChildren();matches.forEach(m=>select.add(new Option(`${m.match_id}: ${team(m.team1_id)} vs ${team(m.team2_id)}`,m.match_id)));if(matches.some(m=>m.match_id===prior))select.value=prior;matchChange();}
 function matchChange(){const m=matches.find(x=>x.match_id===$('#mcMatch').value);if(!m){$('#mcMessage').textContent='No database fixtures available for result entry. Run the fixture seed SQL first.';return;}const w=$('#mcWinner');w.replaceChildren(new Option('Select winner',''));w.add(new Option(team(m.team1_id),m.team1_id));w.add(new Option(team(m.team2_id),m.team2_id));w.value=m.winner_id||'';$('#mcType').value=m.result_type||'Win';$('#mcPom').value=m.player_of_match||'';$('#mcNote').value=m.result_note||'';for(let j=1;j<=2;j++){const i=innings.find(x=>x.match_id===m.match_id&&x.team_id===m['team'+j+'_id']);$('#mcR'+j).value=i?.runs??'';$('#mcW'+j).value=i?.wickets??'';$('#mcB'+j).value=i?.balls_faced??'';$('#mcA'+j).value=String(i?.all_out||false)}typeChange()}
 function typeChange(){const t=$('#mcType').value;$('#mcWinner').disabled=t!=='Win';if(t!=='Win')$('#mcWinner').value='';for(const id of ['mcR1','mcW1','mcB1','mcA1','mcR2','mcW2','mcB2','mcA2'])$('#'+id).disabled=t==='No Result'}
 async function load(){const queries=await Promise.all([db.from('teams').select('team_id,team_name'),db.from('fcpl_matches').select('*').order('match_id'),db.from('fcpl_match_innings').select('*'),db.from('fcpl_points_table').select('*')]);const err=queries.find(q=>q.error);if(err){root.querySelectorAll('.mc-page-error').forEach(e=>e.textContent='Match data could not be loaded: '+err.error.message);matches=[];innings=[];standings=[];render();return}root.querySelectorAll('.mc-page-error').forEach(e=>e.textContent='');[teams,matches,innings,standings]=queries.map(q=>q.data||[]);render()}
 function integer(id){const v=$('#'+id).value.trim();if(!/^\d+$/.test(v))throw Error('Enter a valid nonnegative integer for '+id);return Number(v)}
 async function save(confirmResult){try{const m=matches.find(x=>x.match_id===$('#mcMatch').value);if(!m)throw Error('Select a match');const t=$('#mcType').value;const win=t==='Win'?$('#mcWinner').value:null;if(t==='Win'&&!win)throw Error('Select the winning team');
 const nr=t==='No Result';const payload={p_match_id:m.match_id,p_result_type:t,p_winner_id:win,p_runs1:nr?null:integer('mcR1'),p_wickets1:nr?null:integer('mcW1'),p_balls1:nr?null:integer('mcB1'),p_allout1:$('#mcA1').value==='true',p_runs2:nr?null:integer('mcR2'),p_wickets2:nr?null:integer('mcW2'),p_balls2:nr?null:integer('mcB2'),p_allout2:$('#mcA2').value==='true',p_player_of_match:$('#mcPom').value.trim()||null,p_note:$('#mcNote').value.trim()||null,p_confirm:confirmResult};
 if(confirmResult&&!confirm('Confirm this result? It will immediately affect the public standings.'))return;
 const {data,error}=await db.rpc('fcpl_save_match_result',payload);if(error)throw error;$('#mcMessage').textContent=data;await load();}catch(e){$('#mcMessage').textContent=e.message}}
 async function auth(){const {data:{session}}=await db.auth.getSession();if(!session){$('#mc-admin').hidden=true;isAdmin=false;return}const {data,error}=await db.from('fcpl_match_admins').select('user_id').eq('user_id',session.user.id).maybeSingle();isAdmin=!error&&!!data;$('#mc-admin').hidden=!isAdmin;const access=document.getElementById('fcplMatchAccessMessage');if(access)access.textContent=isAdmin?'Authorized match administrator: result entry enabled.':'Sign in with an authorized match administrator account to enter results.'}
 
 $('#mcMatch').addEventListener('change',matchChange);$('#mcType').addEventListener('change',typeChange);$('#mcDraft').addEventListener('click',()=>save(false));$('#mcConfirm').addEventListener('click',()=>save(true));
 auth();load();db.auth.onAuthStateChange(()=>auth());
 db.channel('fcpl-results-live').on('postgres_changes',{event:'*',schema:'public',table:'fcpl_matches'},load).on('postgres_changes',{event:'*',schema:'public',table:'fcpl_match_innings'},load).subscribe();
})();
