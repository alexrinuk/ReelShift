// Light DOM contract test: tests layout moves & event behavior without Electron.
const fs=require('node:fs'), path=require('node:path'), vm=require('node:vm'), assert=require('node:assert/strict');
class Style {
  constructor(){this.data=new Map();}
  getPropertyValue(k){return this.data.get(k)||'';}
  setProperty(k,v){this.data.set(k,String(v));}
  removeProperty(k){this.data.delete(k);}
}
class Element {
  constructor(tag,cl='',id='',txt=''){
    this.tagName=tag.toUpperCase();this.className=cl;this.id=id;this._text=txt;this.children=[];this.parentElement=null;
    this.hidden=false;this.disabled=false;this.open=false;this.dataset={};this.attributes=new Map();this.events={};this.style=new Style();
    this.classList={contains:c=>this.className.split(/\s+/).includes(c),add:c=>{if(!this.classList.contains(c))this.className+=(this.className?' ':'')+c;},toggle:(c,on)=>{if(on===undefined)on=!this.classList.contains(c);if(on)this.classList.add(c);else this.className=this.className.split(/\s+/).filter(x=>x!==c).join(' ');}};
  }
  get textContent(){return this._text+this.children.map(e=>e.textContent).join('');}
  set textContent(t){this._text=String(t);this.replaceChildren();}
  append(...items){for(const e of items){if(e.parentElement)e.remove();this.children.push(e);e.parentElement=this;}}
  insertBefore(e,ref){if(e.parentElement)e.remove();const i=this.children.indexOf(ref);assert.ok(i>=0);this.children.splice(i,0,e);e.parentElement=this;}
  after(e){const parent=this.parentElement;const i=parent.children.indexOf(this);if(e.parentElement)e.remove();parent.children.splice(i+1,0,e);e.parentElement=parent;}
  remove(){if(!this.parentElement)return;const p=this.parentElement;p.children.splice(p.children.indexOf(this),1);this.parentElement=null;}
  replaceChildren(...es){for(const e of this.children)e.parentElement=null;this.children=[];this.append(...es);}
  contains(e){return this===e||this.children.some(c=>c.contains(e));}
  setAttribute(k,v){this.attributes.set(k,String(v));}
  getAttribute(k){return this.attributes.get(k)??null;}
  removeAttribute(k){this.attributes.delete(k);}
  addEventListener(k,fn){(this.events[k]??=[]).push(fn);}
  dispatch(k,args={}){for(const fn of this.events[k]||[])fn({target:this,preventDefault(){},...args});}
  focus(){this.focused=true;}
  matches(s){
    let excluded=s.match(/:not\(([^)]+)\)$/);
    if(excluded){s=s.slice(0,excluded.index);if(this.matches(excluded[1]))return false;}
    let attrs=[...s.matchAll(/\[([^=\]]+)(?:="([^"]*)")?\]/g)];
    for(const m of attrs)if(m[2]!==undefined?this.getAttribute(m[1])!==m[2]:this.getAttribute(m[1])===null)return false;
    s=s.replace(/\[[^\]]+\]/g,'');
    const id=s.match(/#([\w-]+)/);if(id&&this.id!==id[1])return false;
    for(const cl of s.matchAll(/\.([\w-]+)/g))if(!this.classList.contains(cl[1]))return false;
    const tag=s.match(/^([a-z][\w-]*)/i);return !tag||this.tagName===tag[1].toUpperCase();
  }
  querySelectorAll(selector){
    const parts=selector.trim().split(/\s+/), results=[];
    function walk(e){
      for(const child of e.children){
        if(child.matches(parts.at(-1))){
          let parent=child.parentElement,ok=true;
          for(let i=parts.length-2;i>=0;i--){
            while(parent&&!parent.matches(parts[i]))parent=parent.parentElement;
            if(!parent){ok=false;break;}parent=parent.parentElement;
          }
          if(ok)results.push(child);
        }
        walk(child);
      }
    }walk(this);return results;
  }
  querySelector(s){return this.querySelectorAll(s)[0]||null;}
  closest(s){let e=this;while(e&&!e.matches(s))e=e.parentElement;return e;}
}
const doc=new Element('body');
const e=(tag,cl,id,txt)=>new Element(tag,cl,id,txt);
const workspace=e('div','workspace active','workspace'),clip=e('div','clip-bar'),heading=e('div','clip-controls-heading'),strong=e('strong','','','Choose which frames to work on');
heading.append(strong);clip.append(heading);
const media=e('div','compare-row','mediaPreviews'),source=e('section','preview-card','sourceMedia'),frame=e('section','preview-card'),result=e('aside','preview-card'),preview=e('div','big-preview'),resultImg=e('img','','resultImg'),apply=e('button','','applyResultBtn','Apply');apply.disabled=true;
preview.append(resultImg);result.append(preview,apply);media.append(source,frame,result);media.style.setProperty('--media-ratio','1.5');
const strip=e('section','filmstrip-wrap'),film=e('div','filmstrip','filmstrip');strip.append(film);
const second=e('section','filmstrip-wrap swap-wrap'),count=e('span','frame-total','swapCount','0');second.append(count);
const oldTools=e('div','editing-panels'),ai=e('section','preview-card dt-box','dtBox'),batch=e('section','batch-bar'),batchStatus=e('div','','batchStatus');
const batchStop=e('button','','batchStopBtn'),aiStop=e('button','','dtStopBtn');batchStop.disabled=aiStop.disabled=true;
const dtPrompt=e('textarea','','dtPrompt');dtPrompt.value='Keep this prompt';ai.append(dtPrompt,aiStop);batch.append(batchStatus,batchStop);oldTools.append(batch,ai);
const exportBar=e('div','action-bar'),exportBtn=e('button','','exportBtn');exportBar.append(exportBtn);
workspace.append(clip,media,strip,oldTools,second,exportBar);
const director=e('section','','h3Director'),controls=e('div','hd-controls'),intro=e('header','hd-intro'),refs=e('section','hd-section'),hdRefs=e('div','','hdRefs'),camera=e('section','hd-section'),style=e('input','','hdStyle'),motion=e('section','hd-section'),hdBeats=e('div','','hdBeats'),hdLength=e('strong','','hdLength','4 s'),preserve=e('section','hd-section'),preservation=e('textarea'),live=e('div','hd-preview'),checks=e('div','','hdChecks');
preservation.setAttribute('data-global','preservation');preserve.append(preservation);refs.append(hdRefs);camera.append(style);motion.append(hdBeats,hdLength);
hdRefs.append(e('article'));controls.append(intro,refs,camera,motion,preserve);live.append(checks);director.append(controls,live);doc.append(workspace,director);
const observers=[];
class MutationObserver {constructor(cb){this.cb=cb;}observe(target){observers.push([target,this.cb]);}}
const notify=t=>{for(const [target,cb] of observers)if(target===t)cb([]);};
const store=new Map(),context={document:{getElementById:id=>doc.querySelector('#'+id),createElement:tag=>e(tag),body:doc},localStorage:{getItem:k=>store.get(k)||null,setItem:(k,v)=>store.set(k,v)},MutationObserver,console};
let originalListener=0;apply.addEventListener('click',()=>originalListener++);
vm.runInNewContext(fs.readFileSync(path.join(__dirname,'../Workspace-Layout/workspace.js'),'utf8'),context);
const $=context.document.getElementById;
assert.ok(workspace.classList.contains('rs-organized'));
assert.ok(director.classList.contains('rs-director-organized'));
assert.equal(media.children.length,2);assert.ok(media.contains(source)&&media.contains(frame));
assert.ok($('rsInspectorBody').contains(result)&&$('rsInspectorBody').contains(ai)&&$('rsInspectorBody').contains(batch));
assert.ok($('rsSecondClip').contains(second));assert.equal($('rsSecondClip').open,false);
assert.equal(result.hidden,false);assert.equal(ai.hidden,true);assert.equal(batch.hidden,true);
assert.equal(dtPrompt.value,'Keep this prompt');
apply.dispatch('click');assert.equal(originalListener,1);
$('rsToolTabs-ai').dispatch('click');assert.equal(ai.hidden,false);assert.equal(result.hidden,true);
resultImg.setAttribute('src','local-result.png');apply.disabled=false;notify(resultImg);assert.equal(result.hidden,false);assert.equal(ai.hidden,true);
$('rsToolTabs-batch').dispatch('click');assert.equal(batch.hidden,false);
batchStop.disabled=false;notify(batchStop);assert.ok($('rsToolTabs-batch').classList.contains('rs-tab-running'));
assert.equal(refs.hidden,false);assert.equal(motion.hidden,true);
$('rsDirectorTabs-motion').dispatch('click');assert.equal(motion.hidden,false);assert.equal(refs.hidden,true);
$('rsDirectorTabs-motion').dispatch('keydown',{key:'ArrowRight'});assert.equal(camera.hidden,false);assert.equal(motion.hidden,true);
assert.equal($('hdStyle'),style);assert.ok(director.contains(preservation));
hdLength.textContent='8 s';notify(hdLength);assert.equal($('rsDirectorTabs-motion').textContent,'Motion · 8 s');
assert.ok(workspace.contains(exportBtn));
assert.equal($('rsInspector').style.getPropertyValue('--rs-result-ratio'),'1.5');
console.log('Workspace contract passed: original controls/listeners, tool tabs, result reveal, collapse, Director steps and live duration.');
