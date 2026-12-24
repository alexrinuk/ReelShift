// Contextual help layer. It deliberately does not modify the Director's prompt or draft state.
(() => {
  'use strict';
  const H=globalThis.ReelShiftDirectorHelp;
  const root=document.getElementById('h3Director');
  if(!H||!root||document.getElementById('hdHelpExamples'))return;
  const create=(tag,cls,text)=>{
    const el=document.createElement(tag);if(cls)el.className=cls;if(text!==undefined)el.textContent=text;return el;
  };
  const storageKey='reelshift.h3Director.showExamples.v1';
  let showExamples=false;
  try{showExamples=localStorage.getItem(storageKey)==='true';}catch{}
  const toolbar=create('div','hd-help-toolbar');
  const toggleLabel=create('label','hd-help-toggle');
  const toggle=create('input');toggle.type='checkbox';toggle.id='hdHelpExamples';toggle.checked=showExamples;
  toggleLabel.append(toggle,document.createTextNode('Show examples'));
  const hint=create('span','hd-help-intro','Hover or click ? to see what an option means and how to prompt it.');
  toolbar.append(toggleLabel,hint);
  root.querySelector('.hd-intro').append(toolbar);

  // This layer mounts to the document rather than a scrolling card, so it is not clipped.
  const panel=create('aside','hd-help-popover');panel.id='hdHelpPopover';panel.hidden=true;
  panel.setAttribute('role','dialog');panel.setAttribute('aria-modal','false');panel.setAttribute('aria-labelledby','hdHelpTitle');
  document.body.append(panel);
  const header=create('div','hd-help-popover-head');
  const heading=create('strong','hd-help-title');heading.id='hdHelpTitle';
  const close=create('button','hd-help-close','×');close.type='button';close.setAttribute('aria-label','Close option help');
  header.append(heading,close);
  const current=create('div','hd-help-current');
  const other=create('details','hd-help-other');
  const otherSummary=create('summary',null,'Compare all options');
  const otherList=create('div','hd-help-other-list');
  other.append(otherSummary,otherList);panel.append(header,current,other);

  const decorated=new WeakMap();
  let serial=0,active=null,pinned=false,openTimer=0,closeTimer=0,frame=0,lastContent='';
  function helpKey(input){
    if(input.id==='hdPreset')return 'preset';
    if(input.id==='hdOutcome')return 'outcome';
    if(input.id==='hdRunNotes')return 'notes';
    if(input.dataset.global!==undefined){
      const k=input.dataset.global;
      return ['fps','format'].includes(k)?k:'global:'+k;
    }
    if(input.dataset.refField!==undefined){
      const k=input.dataset.refField;
      return k==='role'?'role':k==='beat'?'ref-beat':'ref:'+k;
    }
    if(input.dataset.beatField!==undefined){
      const k=input.dataset.beatField;
      return ['move','speed','elevation','rotation'].includes(k)?k:'beat:'+k;
    }
    if(input.dataset.preserve!==undefined)return 'preserve:'+input.dataset.preserve;
    if(input.hasAttribute('data-issue'))return 'issue:'+input.value;
    return null;
  }
  function formatSample(data){return data.kind+': '+data.sample.replace(/\n/g,' ');}
  function selectedTitle(input,key){
    if(input.tagName==='SELECT')return input.selectedOptions[0]?.textContent||H.definitions[key].title;
    return H.definitions[key].title;
  }
  function updateInline(input,info){
    const data=H.get(info.key,input.value);
    const visible=showExamples&&!!data&&!input.disabled&&(input.type!=='checkbox'||input.checked);
    info.preview.hidden=!visible;
    if(!data)return;
    const value=formatSample(data);
    if(info.preview.textContent!==value)info.preview.textContent=value;
    // Checkbox and input help examples are connected to the control only while visible.
    const existing=(input.getAttribute('aria-describedby')||'').split(/\s+/).filter(x=>x&&x!==info.preview.id);
    if(visible)existing.push(info.preview.id);
    if(existing.length){const next=existing.join(' ');if(input.getAttribute('aria-describedby')!==next)input.setAttribute('aria-describedby',next);}
    else if(input.hasAttribute('aria-describedby'))input.removeAttribute('aria-describedby');
  }
  function decorate(input){
    let info=decorated.get(input);
    if(info){updateInline(input,info);return;}
    const key=helpKey(input),def=H.definitions[key];
    if(!def)return;
    const label=input.closest('label');
    if(!label||!root.contains(label))return;
    const wrapper=create('div','hd-help-field');
    wrapper.dataset.hdHelpKey=key;
    if(label.style.marginTop){wrapper.style.marginTop=label.style.marginTop;label.style.marginTop='';}
    if(input.type==='checkbox')wrapper.classList.add('hd-help-check');
    else if(key==='fps'||key==='format')wrapper.classList.add('hd-help-compact');
    const button=create('button','hd-help-trigger','?');button.type='button';
    button.setAttribute('aria-label','Help: '+def.title);button.setAttribute('aria-expanded','false');
    button.setAttribute('aria-haspopup','dialog');button.setAttribute('aria-controls',panel.id);
    const preview=create('p','hd-help-example');preview.id='hdHelpExample'+(++serial);preview.hidden=true;
    label.before(wrapper);wrapper.append(label,button,preview);
    info={key,button,preview,input};decorated.set(input,info);
    button.addEventListener('pointerenter',ev=>{
      if(ev.pointerType==='touch'||(active&&pinned))return;
      cancelTimers();
      if(active?.button===button)return;
      openTimer=setTimeout(()=>open(info,false),220);
    });
    button.addEventListener('pointerleave',()=>{
      clearTimeout(openTimer);
      if(active?.button===button&&!pinned)scheduleClose();
    });
    button.addEventListener('click',ev=>{
      cancelTimers();
      if(active?.button===button&&pinned){hide(false);return;}
      open(info,true);
      // Keyboard users can tab directly from the close button to option comparisons.
      if(ev.detail===0)close.focus({preventScroll:true});
    });
    updateInline(input,info);
  }
  function scan(){
    root.querySelectorAll('select,input,textarea').forEach(decorate);
    if(active&&!root.contains(active.button))hide(false);
    else if(active){
      const signature=contentSignature(active);
      if(signature!==lastContent)render(active);
      position();
    }
  }
  function scheduleScan(){
    if(frame)return;
    frame=requestAnimationFrame(()=>{frame=0;scan();});
  }
  const observer=new MutationObserver(scheduleScan);
  observer.observe(root,{childList:true,subtree:true});
  root.addEventListener('input',scheduleScan);
  root.addEventListener('change',scheduleScan);
  toggle.addEventListener('change',()=>{
    showExamples=toggle.checked;
    try{localStorage.setItem(storageKey,String(showExamples));}catch{}
    scan();
  });
  function cancelTimers(){clearTimeout(openTimer);clearTimeout(closeTimer);}
  function scheduleClose(){
    clearTimeout(closeTimer);closeTimer=setTimeout(()=>{if(!pinned)hide(false);},250);
  }
  panel.addEventListener('pointerenter',cancelTimers);
  panel.addEventListener('pointerleave',()=>{if(!pinned)scheduleClose();});
  panel.addEventListener('focusin',()=>{if(active){pinned=true;cancelTimers();}});
  function contentSignature(info){
    const {input,key}=info;
    return JSON.stringify([key,input.value,input.disabled,input.tagName==='SELECT'?[...input.options].map(o=>[o.value,o.textContent]):null]);
  }
  function entry(item,title){
    const box=create('div','hd-help-entry');
    if(title)box.append(create('strong','hd-help-option-title',title));
    box.append(create('p','hd-help-meaning',item.meaning));
    const sample=create('div','hd-help-sample');
    sample.append(create('span','hd-help-sample-label',item.kind),create('p','hd-help-sample-text',item.sample));
    box.append(sample);return box;
  }
  function render(info){
    const {input,key}=info,def=H.definitions[key],data=H.get(key,input.value);
    const wasOpen=other.open;
    heading.textContent=def.title;
    current.replaceChildren();
    if(data)current.append(entry(data,input.tagName==='SELECT'?selectedTitle(input,key):null));
    if(input.disabled)current.append(create('p','hd-help-disabled','This field is unavailable with the current camera move. It becomes relevant when you choose a compatible move.'));
    otherList.replaceChildren();
    const options=input.tagName==='SELECT'?[...input.options].filter(o=>o.value!==input.value):[];
    for(const option of options){
      const item=H.get(key,option.value);
      if(item)otherList.append(entry(item,option.textContent));
    }
    other.hidden=!otherList.children.length;
    otherSummary.textContent='Compare other options ('+otherList.children.length+')';
    other.open=wasOpen&&!other.hidden;
    lastContent=contentSignature(info);
  }
  function anchorVisible(b){
    if(root.hidden||!root.contains(b)||!b.getClientRects().length)return false;
    const rect=b.getBoundingClientRect();
    if(rect.bottom<=0||rect.top>=window.innerHeight||rect.right<=0||rect.left>=window.innerWidth)return false;
    const scroller=b.closest('.hd-controls,.hd-preview');
    if(scroller){
      const r=scroller.getBoundingClientRect();
      if(rect.bottom<=r.top||rect.top>=r.bottom||rect.right<=r.left||rect.left>=r.right)return false;
    }
    return true;
  }
  function position(){
    if(!active||panel.hidden)return;
    if(!anchorVisible(active.button)){hide(false);return;}
    const rect=active.button.getBoundingClientRect(),pad=10,gap=7,w=window.innerWidth,h=window.innerHeight;
    panel.style.maxWidth=Math.max(140,w-2*pad)+'px';
    panel.style.width=Math.min(370,Math.max(140,w-2*pad))+'px';
    const below=h-rect.bottom-gap-pad,above=rect.top-gap-pad;
    const upper=below<Math.min(260,panel.scrollHeight)&&above>below;
    panel.style.maxHeight=Math.max(100,Math.min(470,upper?above:below))+'px';
    const width=panel.offsetWidth,height=panel.offsetHeight;
    panel.style.left=Math.max(pad,Math.min(w-width-pad,rect.right-width))+'px';
    panel.style.top=Math.max(pad,Math.min(h-height-pad,upper?rect.top-gap-height:rect.bottom+gap))+'px';
  }
  function open(info,stick){
    if(!anchorVisible(info.button))return;
    if(active&&active!==info)active.button.setAttribute('aria-expanded','false');
    active=info;pinned=stick;other.open=false;lastContent='';
    render(info);panel.hidden=false;info.button.setAttribute('aria-expanded','true');
    panel.scrollTop=0;position();
  }
  function hide(returnFocus){
    cancelTimers();
    const previous=active;
    if(previous)previous.button.setAttribute('aria-expanded','false');
    active=null;pinned=false;lastContent='';panel.hidden=true;
    if(returnFocus&&previous&&document.contains(previous.button))previous.button.focus({preventScroll:true});
  }
  close.addEventListener('click',()=>hide(true));
  other.addEventListener('toggle',position);
  document.addEventListener('pointerdown',ev=>{
    if(active&&!panel.contains(ev.target)&&!active.button.contains(ev.target))hide(false);
  });
  document.addEventListener('keydown',ev=>{
    if(ev.key==='Escape'&&active){ev.preventDefault();ev.stopPropagation();hide(true);}
  },true);
  document.addEventListener('scroll',ev=>{if(!panel.contains(ev.target))position();},true);
  window.addEventListener('resize',position);
  document.getElementById('h3DirectorModes')?.addEventListener('click',()=>hide(false));
  document.addEventListener('reelshift-director-classic',()=>hide(false));
  scan();
})();
