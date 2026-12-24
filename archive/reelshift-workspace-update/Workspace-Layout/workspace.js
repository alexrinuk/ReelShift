// ReelShift workspace organization. Reparents existing controls, never clones or rewires them.
(() => {
  'use strict';
  const $=id=>document.getElementById(id);
  const create=(tag,cls,txt)=>{const e=document.createElement(tag);if(cls)e.className=cls;if(txt!==undefined)e.textContent=txt;return e;};
  const store=(key,value)=>{try{localStorage.setItem(key,value);}catch{}};
  const load=(key,fallback)=>{try{return localStorage.getItem(key)||fallback;}catch{return fallback;}};
  function setText(el,txt){if(el&&el.textContent!==txt)el.textContent=txt;}
  function makeTabs(tabList,panels,initial,onSelect){
    tabList.setAttribute('role','tablist');
    const buttons=new Map();
    let active='';
    function activate(key,focus=false){
      if(!panels.some(p=>p.key===key))key=panels[0].key;
      const changed=key!==active;
      active=key;
      for(const p of panels){
        const selected=p.key===key;
        p.element.hidden=!selected;
        const b=buttons.get(p.key);
        b.setAttribute('aria-selected',String(selected));
        b.tabIndex=selected?0:-1;
      }
      if(focus)buttons.get(key).focus();
      if(changed&&onSelect)onSelect(key);
      return key;
    }
    for(const p of panels){
      p.element.id=p.element.id||tabList.id+'-'+p.key+'-panel';
      p.element.setAttribute('role','tabpanel');
      const b=create('button','rs-tab',p.label);
      b.type='button';b.id=tabList.id+'-'+p.key;
      b.setAttribute('role','tab');b.setAttribute('aria-controls',p.element.id);
      p.element.setAttribute('aria-labelledby',b.id);
      b.addEventListener('click',()=>activate(p.key));
      b.addEventListener('keydown',ev=>{
        const index=panels.findIndex(t=>t.key===p.key);
        let next;
        if(ev.key==='ArrowRight')next=(index+1)%panels.length;
        else if(ev.key==='ArrowLeft')next=(index+panels.length-1)%panels.length;
        else if(ev.key==='Home')next=0;
        else if(ev.key==='End')next=panels.length-1;
        else return;
        ev.preventDefault();activate(panels[next].key,true);
      });
      buttons.set(p.key,b);tabList.append(b);
    }
    activate(initial);
    return {activate,buttons,get active(){return active;}};
  }
  function organizeMain(){
    const workspace=$('workspace'),media=$('mediaPreviews'),source=$('sourceMedia'),ai=$('dtBox');
    const result=$('applyResultBtn')?.closest('.preview-card');
    const batch=$('batchStatus')?.closest('.batch-bar');
    const strip=$('filmstrip')?.closest('.filmstrip-wrap');
    const second=workspace?.querySelector('.filmstrip-wrap.swap-wrap');
    const oldTools=workspace?.querySelector('.editing-panels');
    // Validate the entire structure before moving a single control. Keep vanilla layout for unknown versions.
    if(!workspace||!media||!source||!ai||!result||!batch||!strip||!second||!oldTools||
       media.parentElement!==workspace||strip.parentElement!==workspace||second.parentElement!==workspace||
       !media.contains(source)||!media.contains(result)||!oldTools.contains(ai)||!oldTools.contains(batch)||
       media.children.length<3||$('rsWorkspaceGrid'))return false;
    const frame=[...media.children].find(e=>e!==source&&e!==result&&e.classList.contains('preview-card'));
    if(!frame)return false;
    const grid=create('div','rs-workspace-grid');grid.id='rsWorkspaceGrid';
    const canvas=create('div','rs-workspace-canvas');
    const inspector=create('section','rs-inspector');inspector.id='rsInspector';
    inspector.setAttribute('aria-label','Editing tools');
    const inspectorHeader=create('header','rs-inspector-header');
    inspectorHeader.append(create('h2','rs-inspector-title','Editing tools'));
    const toolTabs=create('nav','rs-tool-tabs');toolTabs.id='rsToolTabs';toolTabs.setAttribute('aria-label','Editing tools');
    inspectorHeader.append(toolTabs);
    const body=create('div','rs-inspector-body');body.id='rsInspectorBody';
    inspector.append(inspectorHeader,body);
    const secondDetails=create('details','rs-second-clip');secondDetails.id='rsSecondClip';
    const secondSummary=create('summary','rs-second-summary');
    secondSummary.append(create('span',null,'Second clip / replacement frames'));
    const secondCount=create('span','rs-secondary-count');secondSummary.append(secondCount);
    secondDetails.append(secondSummary,second);
    workspace.insertBefore(grid,media);
    grid.append(canvas,inspector);
    canvas.append(media,strip,secondDetails);
    body.append(result,ai,batch);
    // The old container was intentionally emptied; preserve it if another patch added anything.
    if(!oldTools.children.length)oldTools.remove();
    const stateKey='reelshift.workspace.tool.v1';
    const tools=makeTabs(toolTabs,[
      {key:'result',label:'Result',element:result},
      {key:'ai',label:'Draw Things',element:ai},
      {key:'batch',label:'Batch edit',element:batch}
    ],load(stateKey,'result'),key=>store(stateKey,key));
    secondDetails.open=load('reelshift.workspace.secondClip.v1','false')==='true';
    secondDetails.addEventListener('toggle',()=>store('reelshift.workspace.secondClip.v1',String(secondDetails.open)));
    // Keep the Result viewport following the source media's aspect ratio, as before.
    const syncRatio=()=>{
      const ratio=media.style.getPropertyValue('--media-ratio');
      if(ratio)inspector.style.setProperty('--rs-result-ratio',ratio);
      else inspector.style.removeProperty('--rs-result-ratio');
    };
    new MutationObserver(syncRatio).observe(media,{attributes:true,attributeFilter:['style']});
    syncRatio();
    const img=$('resultImg')||result.querySelector('.big-preview img');
    const apply=$('applyResultBtn');
    let lastResult=img?.getAttribute('src')||'';
    const refreshResult=()=>{
      const next=img?.getAttribute('src')||'';
      if(next&&next!==lastResult&&tools.active!=='result'&&$('batchStopBtn')?.disabled!==false)tools.activate('result');
      tools.buttons.get('result').classList.toggle('rs-tab-ready',Boolean(next&&!apply.disabled));
      tools.buttons.get('result').title=next&&!apply.disabled?'Result ready to apply':'Preview and apply a result';
      lastResult=next;
    };
    if(img)new MutationObserver(refreshResult).observe(img,{attributes:true,attributeFilter:['src','hidden']});
    new MutationObserver(refreshResult).observe(apply,{attributes:true,attributeFilter:['disabled']});
    refreshResult();
    // Give the user a status indication even while another tool is selected.
    function indicateBusy(id,key){
      const stop=$(id),button=tools.buttons.get(key);
      if(!stop||!button)return;
      const update=()=>{
        const running=!stop.disabled;
        button.classList.toggle('rs-tab-running',running);
        if(running)button.setAttribute('aria-label',button.textContent+' (running)');
        else button.removeAttribute('aria-label');
      };
      new MutationObserver(update).observe(stop,{attributes:true,attributeFilter:['disabled']});update();
    }
    indicateBusy('batchStopBtn','batch');indicateBusy('dtStopBtn','ai');
    // Preserve the existing clip count inside the expanded panel; mirror it in the collapsed heading.
    const count=second.querySelector('.frame-total')||$('swapCount');
    if(count){
      const refresh=()=>{const n=count.textContent.trim();setText(secondCount,n&&n!=='0'?n+' frames':'');};
      new MutationObserver(refresh).observe(count,{subtree:true,childList:true,characterData:true});refresh();
    }
    // Turn a dense, repetitive label into the actual name of the controls.
    const clipTitle=workspace.querySelector('.clip-controls-heading strong');
    setText(clipTitle,'Clip range');
    const resultHeading=result.querySelector('.preview-heading h2');setText(resultHeading,'Result preview');
    const promptLabel=ai.querySelector('label[for="dtPrompt"]');setText(promptLabel,'Prompt');
    const negativeLabel=ai.querySelector('label[for="dtNegative"]');setText(negativeLabel,'Negative prompt');
    const strengthLabel=ai.querySelector('label[for="dtStrength"]');setText(strengthLabel,'Edit strength');
    // Put advanced face settings on their own line beneath normal frame actions.
    const faceDetails=frame.querySelector('.frame-actions details');
    if(faceDetails)faceDetails.classList.add('rs-face-advanced');
    // Keep the normal result panel paste/drop behavior; when a result is supplied via
    // Paste/Face swap outside an active batch it is automatically revealed above.
    workspace.classList.add('rs-organized');
    // Avoid visually duplicated labels, but leave actual controls and their names intact.
    for(const el of [source,frame,result,strip,batch,second]){
      for(const kicker of el.querySelectorAll('.section-kicker'))kicker.classList.add('rs-redundant-kicker');
    }
    return true;
  }

  function organizeDirector(){
    const director=$('h3Director'),controls=director?.querySelector('.hd-controls'),intro=controls?.querySelector('.hd-intro');
    const refs=$('hdRefs')?.closest('.hd-section'),motion=$('hdBeats')?.closest('.hd-section');
    const camera=$('hdStyle')?.closest('.hd-section');
    const preserve=director?.querySelector('[data-global="preservation"]')?.closest('.hd-section');
    if(!director||!controls||!intro||!refs||!motion||!camera||!preserve||$('rsDirectorTabs')||
       [intro,refs,motion,camera,preserve].some(e=>e.parentElement!==controls))return false;
    // Keep all form controls and IDs in the DOM. Only one logical group is visible;
    // the Director engine still reads the complete draft and builds the live prompt.
    const header=create('div','rs-director-toolbar');
    const steps=create('nav','rs-director-tabs');steps.id='rsDirectorTabs';steps.setAttribute('aria-label','Director workflow');
    controls.insertBefore(header,intro);header.append(intro,steps);
    const stateKey='reelshift.workspace.directorStep.v1';
    const tabs=makeTabs(steps,[
      {key:'references',label:'References',element:refs},
      {key:'motion',label:'Motion',element:motion},
      {key:'camera',label:'Camera & look',element:camera},
      {key:'preserve',label:'Preserve & sound',element:preserve}
    ],load(stateKey,'references'),key=>{store(stateKey,key);controls.scrollTop=0;});
    controls.append(refs,motion,camera,preserve);
    const updateLabels=()=>{
      const n=$('hdRefs')?.children.length||0;
      const length=$('hdLength')?.textContent?.trim()||'';
      setText(tabs.buttons.get('references'),'References'+(n?' · '+n:''));
      setText(tabs.buttons.get('motion'),'Motion'+(length?' · '+length:''));
    };
    new MutationObserver(updateLabels).observe($('hdRefs'),{childList:true});
    new MutationObserver(updateLabels).observe($('hdLength'),{childList:true,characterData:true,subtree:true});
    updateLabels();
    // The prompt is always visible. Give validation errors a direct route back to the relevant section.
    const checkBox=$('hdChecks');
    if(checkBox){
      const actions=create('div','rs-validation-actions');actions.hidden=true;checkBox.after(actions);
      const refresh=()=>{
        const messages=[...checkBox.querySelectorAll('.hd-check-row:not(.ok)')].map(el=>el.textContent).join(' ');
        const relevant=[];
        if(/picture|refere[nc]|movement guide|final frame/i.test(messages))relevant.push(['references','Review references']);
        if(/beat|duration|clip length|frame counts|path|direction|camera move/i.test(messages))relevant.push(['motion','Review motion']);
        if(/lock|elevation|focal length|horizon|zoom/i.test(messages))relevant.push(['camera','Review camera constraints']);
        const key=relevant.map(a=>a[0]).join(',');
        if(actions.dataset.keys===key)return;
        actions.dataset.keys=key;actions.replaceChildren();actions.hidden=!relevant.length;
        for(const [name,label] of relevant){
          const b=create('button','rs-validation-link',label);b.type='button';b.addEventListener('click',()=>tabs.activate(name));actions.append(b);
        }
      };
      new MutationObserver(refresh).observe(checkBox,{childList:true,subtree:true,characterData:true});refresh();
    }
    director.classList.add('rs-director-organized');
    return true;
  }
  // The previous editor and Director scripts have already run. Existing DOM nodes retain all original
  // listeners, data, media elements and state. Unknown layouts are deliberately left in place.
  try{organizeMain();}catch(error){console.error('ReelShift workspace layout:',error);}
  try{organizeDirector();}catch(error){console.error('ReelShift Director layout:',error);}
})();
