(() => {
  'use strict';
  const E=globalThis.ReelShiftDirectorEngine;
  const root=document.getElementById('h3Director');
  const modes=document.getElementById('h3DirectorModes');
  const classic=document.getElementById('h3Form');
  if(!E||!root||!classic||!modes)return;
  const $=id=>document.getElementById(id);
  const esc=v=>String(v??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  const opts=(values, selected, blank) => (blank!==undefined?'<option value="">'+esc(blank)+'</option>':'')+
    Object.entries(Array.isArray(values)?Object.fromEntries(values.map(x=>[x,x])):values).map(([v,l])=>'<option value="'+esc(v)+'"'+(selected===v?' selected':'')+'>'+esc(l)+'</option>').join('');
  const storageKey='reelshift.h3Director.draft.v1',modeKey='reelshift.h3Director.mode.v1';
  let draft=E.defaults(), result, previews=new Map(), resultURL=null, draftTimer, history=[];
  let initialMode='director';
  try{
    const stored=JSON.parse(localStorage.getItem(storageKey)||'null');
    if(stored?.version===1&&Array.isArray(stored.refs)&&Array.isArray(stored.beats)&&stored.refs.length<=9&&stored.beats.length<=20)
      draft={...E.defaults(),...stored};
    if(!Array.isArray(draft.preserve)||!Array.isArray(draft.fixes)||draft.refs.some(r=>!r||typeof r.id!=='string')||draft.beats.some(b=>!b||typeof b.id!=='string'))draft=E.defaults();
    initialMode=localStorage.getItem(modeKey)==='classic'?'classic':'director';
  }catch{}
  function status(message){$('hdStatus').textContent=message;}
  function persist(){
    clearTimeout(draftTimer);
    // Debounce rather than serializing on every keystroke. Flush on navigation.
    draftTimer=setTimeout(saveDraft,170);
  }
  function saveDraft(){try{localStorage.setItem(storageKey,JSON.stringify(draft));}catch{status('Draft could not be saved locally. Copy the prompt before closing.');}}
  window.addEventListener('pagehide',saveDraft);
  function setMode(mode){
    classic.hidden=mode!=='classic'; root.hidden=mode==='classic';
    modes.querySelectorAll('[data-h3-mode]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.h3Mode===mode)));
    try{localStorage.setItem(modeKey,mode);}catch{}
    if(mode==='classic')saveDraft();
  }
  modes.addEventListener('click',ev=>{const b=ev.target.closest('[data-h3-mode]');if(b)setMode(b.dataset.h3Mode);});
  document.addEventListener('reelshift-director-classic',()=>setMode('classic'));
  function clearPreviews(){for(const p of previews.values())URL.revokeObjectURL(p.url);previews.clear();}
  function setDraft(s){
    clearPreviews();draft={...E.defaults(),...E.clone(s)};renderAll();saveDraft();
  }
  function syncGlobals(){
    root.querySelectorAll('[data-global]').forEach(input=>{
      const v=draft[input.dataset.global];
      if(input.type==='checkbox')input.checked=Boolean(v);else input.value=v??'';
    });
    root.querySelectorAll('[data-preserve]').forEach(input=>input.checked=draft.preserve.includes(input.dataset.preserve));
  }
  const rowActions=(kind,i,n)=>'<div class="hd-row-actions">'+
    '<button type="button" data-op="up" aria-label="Move '+kind+' up" '+(i===0?'disabled':'')+'>↑</button>'+
    '<button type="button" data-op="down" aria-label="Move '+kind+' down" '+(i===n-1?'disabled':'')+'>↓</button>'+
    '<button type="button" data-op="remove" aria-label="Remove '+kind+'">Remove</button></div>';
  function renderRefs(){
    const beatOptions=Object.fromEntries(draft.beats.map((b,i)=>[b.id,'Beat '+(i+1)]));
    $('hdRefs').innerHTML=draft.refs.map((r,i)=>{
      const pic=previews.get(r.id);
      return '<article class="hd-card" data-ref="'+esc(r.id)+'"><div class="hd-row-title"><strong>Picture '+(i+1)+'</strong>'+rowActions('picture',i,draft.refs.length)+'</div>'+
        '<div class="hd-ref-body"><div class="hd-ref-file">'+(pic?'<img class="hd-thumb" alt="Local reference preview" src="'+esc(pic.url)+'"><small title="'+esc(pic.name)+'">'+esc(pic.name)+'</small>':'<div class="hd-thumb hd-thumb-empty">No preview</div>')+
        '<button type="button" data-op="pick">'+(pic?'Change image':'Preview image')+'</button><input type="file" accept="image/*" data-ref-file hidden></div>'+
        '<div><label>Role<select data-ref-field="role">'+opts(E.roles,r.role,'Choose role')+'</select></label>'+
        '<label style="margin-top:6px">Reference details<input data-ref-field="detail" value="'+esc(r.detail)+'" placeholder="What is this reference for?"></label></div></div>'+
        (r.role==='Movement guide'?'<label>Apply motion guide during<select data-ref-field="beat">'+opts(beatOptions,r.beat,'Middle beat (automatic)')+'</select></label>':'')+
        '<label>Keep from this image (optional)<input data-ref-field="keep" value="'+esc(r.keep)+'" placeholder="e.g. clothing, framing, architecture"></label></article>';
    }).join('')||'<p class="hd-hint">Add the first reference used in Draw Things.</p>';
    $('hdAddRef').disabled=draft.refs.length>=9;
  }
  const fieldSelect=(label,key,items,current)=>'<label>'+label+'<select data-beat-field="'+key+'">'+opts(items,current)+'</select></label>';
  function renderBeats(){
    $('hdBeats').innerHTML=draft.beats.map((b,i)=>'<article class="hd-card" data-beat="'+esc(b.id)+'">'+
      '<div class="hd-row-title"><strong>Beat '+(i+1)+'</strong><small data-range></small>'+rowActions('beat',i,draft.beats.length)+'</div>'+
      '<div class="hd-grid"><label>Duration (seconds)<input type="number" min="0.1" step="0.1" data-beat-field="seconds" value="'+esc(b.seconds)+'"></label>'+
      fieldSelect('Camera move','move',E.moveLabels,b.move)+
      fieldSelect('Speed / transition','speed',E.speedLabels,b.speed)+fieldSelect('Elevation','elevation',E.elevationLabels,b.elevation)+
      fieldSelect('Additional rotation','rotation',E.rotationLabels,b.rotation)+'</div>'+
      '<label>Camera path / destination<input data-beat-field="path" value="'+esc(b.path)+'" placeholder="e.g. over the foreground, toward the sea"></label>'+
      '<label>Subject action / expressions / interaction<textarea rows="2" data-beat-field="action" placeholder="What moves during this beat?">'+esc(b.action)+'</textarea></label></article>').join('')||
      '<p class="hd-hint">Add a beat to plan the shot.</p>';
    $('hdAddBeat').disabled=draft.beats.length>=20;
    syncBeats();
  }
  function syncBeats(){
    root.querySelectorAll('[data-beat]').forEach((row,i)=>{
      const b=draft.beats[i];
      row.querySelector('[data-range]').textContent=E.fmt(E.time(draft,i))+'–'+E.fmt(E.time(draft,i+1))+' s';
      for(const field of ['speed','path']){
        const input=row.querySelector('[data-beat-field="'+field+'"]');input.disabled=b.move==='hold';
      }
    });
  }
  function renderTimeline(){
    const duration=E.durationOf(draft);
    $('hdLength').textContent=E.fmt(duration)+' s';
    $('hdFrameEstimate').textContent=Math.round(duration*Number(draft.fps))+' frames (estimate)';
    $('hdTimeline').innerHTML=draft.beats.map((b,i)=>{
      const t=E.fmt(E.time(draft,i))+'–'+E.fmt(E.time(draft,i+1))+' s';
      const label=E.moveLabels[b.move]||'Unspecified';
      return '<div class="hd-timebar" style="flex:'+Math.max(0.01,Number(b.seconds)||0.01)+' 1 0" title="'+esc('Beat '+(i+1)+': '+t+' · '+label)+'"><strong>'+esc(label)+'</strong><span>'+esc(t)+'</span></div>';
    }).join('');
  }
  function update(){
    result=E.build(draft);
    syncBeats();renderTimeline();
    const checks=$('hdChecks');
    checks.innerHTML=result.errors.concat(result.warnings).map((m,i)=>'<div class="hd-check-row '+(i<result.errors.length?'error':'')+'">'+esc(m)+'</div>').join('')||
      '<div class="hd-check-row ok">No detected instruction conflicts.</div>';
    $('hdOutput').value=result.prompt;
    for(const id of ['hdCopy','hdSaveTemplate','hdRecord'])$(id).disabled=!result.prompt;
    persist();
  }
  function renderAll(){syncGlobals();renderRefs();renderBeats();update();}
  const reorder=(items,index,op)=>{
    if(op==='remove'){items.splice(index,1);return;}
    const to=index+(op==='up'?-1:1);
    if(to>=0&&to<items.length)[items[index],items[to]]=[items[to],items[index]];
  };
  const getIssues=()=>Array.from(root.querySelectorAll('[data-issue]:checked'),e=>e.value);
  function showTips(){
    const issues=getIssues();
    $('hdSuggestions').innerHTML=issues.length?'<ul>'+issues.map(i=>'<li>'+esc(E.issueTips[i])+'</li>').join('')+'</ul>':'';
    $('hdApplyFixes').disabled=!issues.length;
  }
  $('hdTags').innerHTML=E.issueLabels.map(i=>'<label><input type="checkbox" data-issue value="'+esc(i)+'">'+esc(i)+'</label>').join('');
  root.addEventListener('input',ev=>{
    const input=ev.target;
    if(input.dataset.global!==undefined){
      draft[input.dataset.global]=input.type==='checkbox'?input.checked:input.value;update();
    } else if(input.dataset.preserve!==undefined){
      const val=input.dataset.preserve;draft.preserve=input.checked?[...new Set([...draft.preserve,val])]:draft.preserve.filter(p=>p!==val);update();
    } else if(input.dataset.refField!==undefined){
      const r=draft.refs.find(r=>r.id===input.closest('[data-ref]').dataset.ref);
      if(!r)return;r[input.dataset.refField]=input.value;
      if(input.dataset.refField==='role'){if(r.role!=='Movement guide')r.beat='';renderRefs();}
      update();
    } else if(input.dataset.beatField!==undefined){
      const b=draft.beats.find(b=>b.id===input.closest('[data-beat]').dataset.beat);
      if(b){b[input.dataset.beatField]=input.value;update();}
    } else if(input.hasAttribute('data-issue'))showTips();
  });
  root.addEventListener('change',ev=>{
    const field=ev.target;
    if(!field.hasAttribute('data-ref-file'))return;
    const file=field.files?.[0];if(!file)return;
    const id=field.closest('[data-ref]').dataset.ref;
    if(!file.type.startsWith('image/')){status('Select an image file.');return;}
    if(previews.has(id))URL.revokeObjectURL(previews.get(id).url);
    previews.set(id,{url:URL.createObjectURL(file),name:file.name});
    renderRefs();status('Preview attached locally. Add the original image to Draw Things yourself.');
  });
  root.addEventListener('click',ev=>{
    const button=ev.target.closest('[data-op]');if(!button)return;
    const refRow=button.closest('[data-ref]'),beatRow=button.closest('[data-beat]');
    const op=button.dataset.op;
    if(refRow){
      const i=draft.refs.findIndex(r=>r.id===refRow.dataset.ref);
      if(i<0)return;
      if(op==='pick'){refRow.querySelector('input[type=file]').click();return;}
      if(/<Picture\s+\d+>/i.test(JSON.stringify(draft))&&!confirm('Picture labels will be renumbered. Review any picture numbers in your written directions. Continue?'))return;
      if(op==='remove'&&previews.has(draft.refs[i].id)){URL.revokeObjectURL(previews.get(draft.refs[i].id).url);previews.delete(draft.refs[i].id);}
      reorder(draft.refs,i,op);renderRefs();update();
    }else if(beatRow){
      const i=draft.beats.findIndex(b=>b.id===beatRow.dataset.beat);
      if(i<0)return;
      if(op==='remove'){
        const affected=draft.refs.filter(r=>r.beat===draft.beats[i].id);
        if(affected.length&&!confirm('This beat has a movement guide. Reset its timing to the automatic middle beat?'))return;
        affected.forEach(r=>r.beat='');
      }
      reorder(draft.beats,i,op);renderBeats();renderRefs();update();
    }
  });
  $('hdAddRef').onclick=()=>{if(draft.refs.length<9){draft.refs.push(E.ref());renderRefs();update();$('hdRefs').lastElementChild.querySelector('select').focus();}};
  $('hdAddBeat').onclick=()=>{if(draft.beats.length<20){draft.beats.push(E.beat(1));renderBeats();renderRefs();update();$('hdBeats').lastElementChild.querySelector('input').focus();}};
  $('hdLoadPreset').onclick=()=>{const p=$('hdPreset').value;if(p&&confirm('Replace the Director draft with this preset?')){setDraft(E.presets(p));status('Preset loaded. Customize its reference roles and actions.');}};
  $('hdReset').onclick=()=>{if(confirm('Clear the current Director draft? Saved history remains unchanged.')){setDraft(E.defaults());status('New draft.');}};
  $('hdApplyFixes').onclick=()=>{
    const fixes=E.applyFixes(draft,getIssues());draft=fixes.state;syncGlobals();update();
    status((fixes.applied.length?'Applied: '+fixes.applied.join(', ')+'. ':'')+(fixes.manual.length?'Review manually: '+fixes.manual.join(', ')+'.':''));
  };
  async function copy(value,output){
    try{await navigator.clipboard.writeText(value);status('Prompt copied.');}
    catch{if(output){output.focus();output.select();status('Press ⌘C to copy the selected prompt.');}else{status('Clipboard unavailable. Restore the run and copy from Live prompt.');}}
  }
  $('hdCopy').onclick=()=>{if(result.prompt)copy(result.prompt,$('hdOutput'));};
  $('hdSaveTemplate').onclick=()=>{
    if(result.prompt)document.dispatchEvent(new CustomEvent('reelshift-director-save',{detail:{prompt:result.prompt}}));
  };
  // IndexedDB stores only deliberately saved run records and optional local videos.
  let dbPromise;
  function db(){
    if(!dbPromise)dbPromise=new Promise((resolve,reject)=>{
      const req=indexedDB.open('ReelShiftH3Director',1);
      req.onupgradeneeded=()=>req.result.createObjectStore('runs',{keyPath:'id'});
      req.onsuccess=()=>resolve(req.result);req.onerror=()=>reject(req.error);
      req.onblocked=()=>reject(new Error('History database is busy.'));
    }).catch(err=>{dbPromise=null;throw err;});
    return dbPromise;
  }
  async function dbOp(mode,operation){
    const database=await db();
    return new Promise((resolve,reject)=>{
      const tx=database.transaction('runs',mode);const req=operation(tx.objectStore('runs'));
      tx.oncomplete=()=>resolve(req.result);tx.onabort=()=>reject(tx.error||req.error);tx.onerror=()=>reject(tx.error||req.error);
    });
  }
  function closeVideo(){
    const player=$('hdResultPlayer');player.pause();player.removeAttribute('src');player.load();player.hidden=true;
    if(resultURL){URL.revokeObjectURL(resultURL);resultURL=null;}
  }
  function renderHistory(){
    $('hdRunCount').textContent=history.length?'('+history.length+')':'';
    $('hdHistory').innerHTML=history.map(r=>'<article class="hd-history-row" data-run="'+esc(r.id)+'"><div class="hd-head"><strong>'+esc(r.outcome)+'</strong><small>'+esc(new Date(r.date).toLocaleString())+'</small></div>'+
      '<small>'+esc(r.duration)+' s · '+esc(r.issues.join(', ')||'No issue tags')+'</small>'+
      (r.notes?'<p>'+esc(r.notes)+'</p>':'')+(r.filename?'<small>Result: '+esc(r.filename)+'</small>':'')+
      '<div class="hd-actions"><button type="button" data-run-op="restore">Restore draft</button><button type="button" data-run-op="copy">Copy saved prompt</button>'+
      (r.video?'<button type="button" data-run-op="video">Play result</button>':'')+'<button type="button" data-run-op="delete">Delete</button></div></article>').join('')||
      '<p class="hd-hint">No runs saved yet. Generate in Draw Things and record what happened here.</p>';
  }
  async function reloadHistory(strict=false){
    try{history=(await dbOp('readonly',store=>store.getAll())).sort((a,b)=>b.date-a.date);renderHistory();}
    catch(e){$('hdHistory').textContent='Local history is unavailable: '+String(e?.message||e);if(strict)throw e;}
  }
  $('hdFeedback').addEventListener('toggle',()=>{if($('hdFeedback').open)reloadHistory();else closeVideo();});
  $('hdRecord').onclick=async()=>{
    if(!result.prompt)return;
    const video=$('hdVideo').files?.[0];
    if(video&&video.size>100*1024*1024){status('Result video exceeds 100 MB. Save without the video or choose a smaller file.');return;}
    const data={id:E.id(),date:Date.now(),outcome:$('hdOutcome').value,issues:getIssues(),notes:$('hdRunNotes').value,
      filename:video?.name||'',video:video||null,draft:E.clone(draft),prompt:result.prompt,duration:result.duration};
    const button=$('hdRecord');button.disabled=true;status('Saving run locally…');
    try{await dbOp('readwrite',store=>store.add(data));$('hdVideo').value='';$('hdRunNotes').value='';status('Run saved locally.');await reloadHistory();}
    catch(e){status('Could not save the run: '+String(e?.message||e)+'. Try again without a video.');}
    finally{button.disabled=!result.prompt;}
  };
  $('hdHistory').addEventListener('click',async ev=>{
    const b=ev.target.closest('[data-run-op]');if(!b)return;
    const r=history.find(r=>r.id===b.closest('[data-run]').dataset.run);if(!r)return;
    switch(b.dataset.runOp){
      case 'restore':if(confirm('Replace the Director draft with this saved run?')){setDraft(r.draft);$('hdOutcome').value=r.outcome;$('hdRunNotes').value=r.notes;root.querySelectorAll('[data-issue]').forEach(e=>e.checked=r.issues.includes(e.value));showTips();status('Draft restored. Reference thumbnails must be selected again.');}break;
      case 'copy':await copy(r.prompt);break;
      case 'video':closeVideo();resultURL=URL.createObjectURL(r.video);$('hdResultPlayer').src=resultURL;$('hdResultPlayer').hidden=false;$('hdResultPlayer').scrollIntoView({block:'nearest'});$('hdResultPlayer').play().catch(()=>{});break;
      case 'delete':if(confirm('Delete this saved run and its attached result?')){try{closeVideo();await dbOp('readwrite',store=>store.delete(r.id));await reloadHistory();status('Run deleted.');}catch(e){status('Could not delete run.');}}break;
    }
  });
  $('hdExport').onclick=async()=>{
    try{
      await reloadHistory(true);
      const data=history.map(({video,...rest})=>({...rest,hasVideo:!!video}));
      const url=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));
      const a=document.createElement('a');a.href=url;a.download='ReelShift-H3-history.json';document.body.append(a);a.click();a.remove();setTimeout(()=>URL.revokeObjectURL(url),1000);
      status('Exported prompts, outcomes and draft settings (not video files).');
    }catch(e){status('Cannot export local history.');}
  };
  renderAll();setMode(initialMode);
})();
