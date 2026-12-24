// Pure prompt assembly and validation; no model calls.
(() => {
  'use strict';
  const roles = ['Opening frame','Movement guide','Final frame','Character identity','Wardrobe','Prop','Location','Composition','Visual style','Other reference'];
  const moves = {
    hold:'Hold the camera position and orientation', fpv:'Fly physically forward in an FPV-style move',
    forward:'Dolly physically forward', backward:'Dolly physically backward',
    left:'Truck physically to the left', right:'Truck physically to the right',
    follow:'Track behind the moving subject', alongside:'Track alongside the moving subject',
    panLeft:'Pan left from the current camera position', panRight:'Pan right from the current camera position',
    tiltUp:'Tilt the view upward without raising the camera', tiltDown:'Tilt the view downward without lowering the camera',
    craneUp:'Raise the camera physically', craneDown:'Lower the camera physically',
    orbitLeft:'Orbit left around the target', orbitRight:'Orbit right around the target',
    zoomIn:'Optically zoom in without moving the camera', zoomOut:'Optically zoom out without moving the camera'
  };
  const moveLabels = {
    hold:'Hold position',fpv:'FPV · fly forward',forward:'Dolly forward',backward:'Dolly backward',
    left:'Truck left',right:'Truck right',follow:'Follow behind subject',alongside:'Track alongside subject',
    panLeft:'Pan left',panRight:'Pan right',tiltUp:'Tilt up',tiltDown:'Tilt down',craneUp:'Crane up',craneDown:'Crane down',
    orbitLeft:'Orbit left',orbitRight:'Orbit right',zoomIn:'Optical zoom in',zoomOut:'Optical zoom out'
  };
  const speedLabels = {steady:'Steady',slow:'Slow and controlled',fast:'Fast and controlled',easeIn:'Accelerate gradually',easeOut:'Decelerate smoothly',easeBoth:'Ease in and out',stop:'Decelerate to a full stop'};
  const speeds = {steady:'at a constant speed',slow:'slowly and smoothly',fast:'quickly but smoothly',easeIn:'gradually accelerating',easeOut:'gradually decelerating',easeBoth:'smoothly accelerating then decelerating',stop:'decelerating smoothly to a complete stop by the end of this beat'};
  const elevationLabels = {auto:'Follow camera move',level:'Maintain elevation',rise:'Rise',descend:'Descend'};
  const rotationLabels = {auto:'Follow camera move',fixed:'Keep heading and pitch',yawLeft:'Turn left',yawRight:'Turn right',pitchUp:'Look up',pitchDown:'Look down',bankLeft:'Bank left',bankRight:'Bank right'};
  const elevation = {level:'Keep the camera at its current elevation.',rise:'Raise the camera during this beat.',descend:'Lower the camera during this beat.'};
  const rotation = {fixed:'Keep heading and pitch fixed.',yawLeft:'Turn the camera gently left.',yawRight:'Turn the camera gently right.',pitchUp:'Pitch the camera upward.',pitchDown:'Pitch the camera downward.',bankLeft:'Bank the camera left.',bankRight:'Bank the camera right.'};
  const issueLabels = ['Unwanted zoom','Identity drift','Wrong direction','Ignored end frame','Unwanted movement','Morphing','Poor realism'];
  const issueTips = {
    'Unwanted zoom':'When no optical zoom is intended, lock focal length; describe physical translation separately from zoom.',
    'Identity drift':'Preserve the identity and facial features; use a clear character identity reference.',
    'Wrong direction':'Name the intended target and direction in each camera path. Check opposite pan/turn combinations.',
    'Ignored end frame':'Assign one Final frame and make the last beat settle into its pose and composition.',
    'Unwanted movement':'Describe exactly which subjects or objects should remain still; lock the camera only if the entire shot is stationary.',
    'Morphing':'Preserve anatomy, environmental geometry and object appearance; make changes gradual.',
    'Poor realism':'Request natural photographic realism, physically plausible motion and stable detail.'
  };
  const id = () => globalThis.crypto?.randomUUID?.() || Date.now().toString(36)+Math.random().toString(36).slice(2);
  const ref = (role='',detail='') => ({id:id(), role, detail, keep:'', beat:''});
  const beat = (seconds=4, move='hold', path='', action='', speed='steady') => ({id:id(),seconds:String(seconds),move,path,action,speed,elevation:'auto',rotation:'auto'});
  const defaults = () => ({version:1,refs:[ref('Opening frame')],beats:[beat()],style:'',lockCamera:false,lockLens:true,lockHeight:false,lockHorizon:true,preserve:[],preservation:'',sound:'',fps:'24',format:'text',fixes:[]});
  const presets = name => {
    const s=defaults();
    if(name==='static'){s.lockCamera=true;s.beats=[beat(4,'hold','','The subject performs the intended movement naturally and settles into the finishing pose.')];}
    if(name==='fpv'){s.style='FPV perspective, realistic footage';s.lockHeight=true;s.beats=[
      beat(1,'hold','','','steady'),beat(2,'fpv','toward the foreground landmark','','easeIn'),
      beat(3,'fpv','past the landmark and toward the destination','','steady'),beat(2,'fpv','toward the final view','','stop')];}
    if(name==='three'){s.refs=[ref('Opening frame'),ref('Movement guide','Direction of the subject’s movement'),ref('Final frame')];s.lockCamera=true;s.beats=[beat(1,'hold','','Begin with the starting pose.'),beat(1,'hold','','Move naturally along the indicated body path.'),beat(1,'hold','','Settle into the final pose.')];s.refs[1].beat=s.beats[1].id;}
    if(name==='two'){s.refs=[ref('Opening frame'),ref('Final frame')];s.beats=[beat(2,'hold','','Begin the intended transition.'),beat(2,'hold','','Complete the intended movement and settle into the final composition.')];}
    return s;
  };
  const clone = value => JSON.parse(JSON.stringify(value));
  const fmt = n => Number(Number(n).toFixed(3)).toString();
  const trim = v => String(v??'').trim();
  const sentence = v => {v=trim(v);return v ? v+(/[.!?]$/.test(v)?'':'.') : '';};
  const tag = i => '<Picture '+(i+1)+'>';
  const durationOf = s => s.beats.reduce((acc,b)=>acc+(Number(b.seconds)||0),0);
  const time = (s,i) => s.beats.slice(0,i).reduce((n,b)=>n+(Number(b.seconds)||0),0);
  const isTranslate = m => ['fpv','forward','backward','left','right','follow','alongside','craneUp','craneDown','orbitLeft','orbitRight'].includes(m);
  function validate(s) {
    const errors=[], warnings=[];
    if(!s.refs.length)errors.push('Add at least one image reference.');
    if(s.refs.some(r=>!roles.includes(r.role)))errors.push('Assign a role to every picture.');
    for(const role of ['Opening frame','Final frame']) if(s.refs.filter(r=>r.role===role).length>1)errors.push('Use just one '+role.toLowerCase()+'.');
    if(s.refs.some(r=>r.role==='Other reference'&&!trim(r.detail)))errors.push('Describe each custom reference.');
    if(!s.beats.length)errors.push('Add a timeline beat.');
    if(!s.beats.some(b=>b.move!=='hold'||trim(b.action)||trim(b.path)))errors.push('Describe the subject action or choose a camera move.');
    const duration=durationOf(s);
    if(!Number.isFinite(duration)||s.beats.some(b=>!Number.isFinite(Number(b.seconds))||Number(b.seconds)<=0))errors.push('Every beat needs a positive, finite duration.');
    if(duration<4||duration>15)warnings.push('Requested length is outside the 4–15 s range used in the earlier H3 guide. Check available frame counts in Draw Things.');
    for(const [i,b] of s.beats.entries()){
      const p='Beat '+(i+1)+': ';
      if(!Object.hasOwn(moves,b.move)||!Object.hasOwn(speedLabels,b.speed)||!Object.hasOwn(elevationLabels,b.elevation)||!Object.hasOwn(rotationLabels,b.rotation)){errors.push(p+'choose valid camera options.');continue;}
      if(s.lockCamera&&(b.move!=='hold'||!['auto','level'].includes(b.elevation)||!['auto','fixed'].includes(b.rotation)))errors.push(p+'camera is completely locked but this beat moves or rotates it.');
      if(s.lockLens&&['zoomIn','zoomOut'].includes(b.move))errors.push(p+'optical zoom conflicts with fixed focal length.');
      if((s.lockHeight||b.elevation==='level')&&(['craneUp','craneDown'].includes(b.move)||['rise','descend'].includes(b.elevation)))errors.push(p+'vertical movement conflicts with constant elevation.');
      if((b.move==='craneUp'&&b.elevation==='descend')||(b.move==='craneDown'&&b.elevation==='rise'))errors.push(p+'crane and elevation directions conflict.');
      if(s.lockHorizon&&['bankLeft','bankRight'].includes(b.rotation))errors.push(p+'banking conflicts with a level horizon.');
      if(b.rotation==='fixed'&&['panLeft','panRight','tiltUp','tiltDown','orbitLeft','orbitRight'].includes(b.move))errors.push(p+'rotation or orbit conflicts with fixed heading and pitch.');
      if((b.move==='panLeft'&&b.rotation==='yawRight')||(b.move==='panRight'&&b.rotation==='yawLeft')||(b.move==='tiltUp'&&b.rotation==='pitchDown')||(b.move==='tiltDown'&&b.rotation==='pitchUp'))errors.push(p+'opposing camera directions.');
      if(b.move==='hold'&&(!['auto','level'].includes(b.elevation)||!['auto','fixed'].includes(b.rotation)))errors.push(p+'Hold position cannot include vertical movement or rotation. Choose a move.');
      if(b.move==='hold'&&trim(b.path))warnings.push(p+'path text is ignored while holding position. Put subject motion in Action instead.');
      if(b.move==='hold'&&b.speed!=='steady')warnings.push(p+'speed is ignored while holding position.');
      if(b.move==='hold'&&!trim(b.action)&&i===0&&s.beats.length===1)warnings.push(p+'nothing is moving; describe the intended action.');
      if(b.move!=='hold'&&isTranslate(b.move)&&!trim(b.path))warnings.push(p+'name the destination or subject to make the camera move clearer.');
      if(Number(b.seconds)<.5)warnings.push(p+'very short beat; combine rapid actions if possible.');
      const pathText=trim(b.path).replace(/\b(?:no|without)\s+(?:any\s+)?(?:optical\s+)?zoom(?:ing)?\b/gi,'');
      if(s.lockLens&&/\bzoom(?:ing)?\s+(?:in|out)\b/i.test(pathText))warnings.push(p+'path mentions zoom while focal length is locked. Clarify physical movement versus optical zoom.');
      if(s.lockHeight&&/\b(?:ascend|descend|rise|climb|dive|increase altitude|decrease altitude|fly up|fly down)\b/i.test(pathText))warnings.push(p+'path may contradict constant elevation. Recheck the wording.');
    }
    if(s.beats.length>Math.max(3,Math.floor(duration)))warnings.push('Many beats for this clip length. Simpler short clips are easier to direct.');
    const refs=new Set(s.refs.map((_,i)=>tag(i).toLowerCase()));
    const text=[s.style,s.preservation,s.sound,...s.refs.flatMap(r=>[r.detail,r.keep]),...s.beats.flatMap(b=>[b.path,b.action])].join(' ');
    const missing=[...new Set((text.match(/<Picture\s+\d+>/gi)||[]).map(t=>t.toLowerCase()).filter(t=>!refs.has(t)))];
    if(missing.length)errors.push('Undefined picture labels: '+missing.join(', ')+'.');
    if(s.refs.some(r=>r.role==='Movement guide'&&r.beat&&!s.beats.some(b=>b.id===r.beat)))errors.push('A movement guide refers to a deleted beat. Select another beat.');
    if(s.fixes.includes('Ignored end frame')&&!s.refs.some(r=>r.role==='Final frame'))warnings.push('Add a Final frame reference before reinforcing the endpoint.');
    return {errors:[...new Set(errors)],warnings:[...new Set(warnings)],duration};
  }
  function build(s){
    const checks=validate(s);
    if(checks.errors.length)return {...checks,prompt:''};
    const definitions=s.refs.map((r,i)=>tag(i)+' — '+r.role.toLowerCase()+(trim(r.detail)?': '+trim(r.detail):'')+'.');
    const preservation=s.refs.map((r,i)=>trim(r.keep)?'Preserve '+trim(r.keep)+' from '+tag(i)+'.':'').filter(Boolean);
    const anchors={open:s.refs.findIndex(r=>r.role==='Opening frame'),end:s.refs.findIndex(r=>r.role==='Final frame')};
    const guidance=s.refs.map((r,i)=>{
      if(['Opening frame','Movement guide','Final frame'].includes(r.role))return '';
      return 'Use '+tag(i)+' as the '+r.role.toLowerCase()+' reference throughout the clip'+(trim(r.detail)?' ('+trim(r.detail)+')':'')+'.';
    }).filter(Boolean);
    const constraints=['Keep this as one continuous shot without cuts or abrupt jumps.'];
    if(s.lockCamera)constraints.push('The camera remains completely locked off: fixed position, angle, focal length, and framing.');
    else{
      if(s.lockLens)constraints.push('Keep the focal length fixed throughout. No optical or digital zoom; any change in apparent size comes from physical camera movement.');
      if(s.lockHeight)constraints.push('Maintain exactly the starting camera elevation throughout, with no ascent or descent.');
      if(s.lockHorizon)constraints.push('Keep the horizon level, with no camera roll.');
    }
    if(s.preserve.length)constraints.push('Maintain '+s.preserve.join(', ').toLowerCase()+'.');
    if(trim(s.preservation))constraints.push(sentence(s.preservation));
    if(s.fixes.includes('Morphing'))constraints.push('Maintain coherent shapes and proportions between frames, with physically continuous movement and no morphing.');
    if(s.fixes.includes('Poor realism'))constraints.push('Render as natural photographic footage with believable physics, consistent detail and lifelike color.');
    if(s.fixes.includes('Ignored end frame')&&anchors.end>=0)constraints.push('The final image is the intended endpoint, not merely a style reference. The final pose and framing must settle into '+tag(anchors.end)+'.');
    const direction=s.beats.map((b,i)=>{
      const parts=[];
      if(i===0&&anchors.open>=0)parts.push('Begin on '+tag(anchors.open)+', matching its opening pose and composition.');
      let cam=moves[b.move];
      if(b.move!=='hold')cam+=' '+speeds[b.speed]+(trim(b.path)?', '+trim(b.path).replace(/[.!?]$/,''):'');
      parts.push(sentence(cam));
      if(b.elevation!=='auto')parts.push(elevation[b.elevation]);
      if(b.rotation!=='auto')parts.push(rotation[b.rotation]);
      if(trim(b.action))parts.push(sentence(b.action));
      s.refs.forEach((r,j)=>{
        if(r.role==='Movement guide'&&(r.beat?r.beat===b.id:i===Math.floor(s.beats.length/2)))parts.push('Use '+tag(j)+' to guide the movement'+(trim(r.detail)?' ('+trim(r.detail)+')':'')+', not as a separate cut.');
      });
      if(i===s.beats.length-1&&anchors.end>=0)parts.push('End on '+tag(anchors.end)+', settling into its final pose and framing.');
      return fmt(time(s,i))+'–'+fmt(time(s,i+1))+' s: '+parts.join(' ');
    });
    const summary='Create a '+fmt(checks.duration)+'-second continuous video'+(trim(s.style)?' with '+trim(s.style).replace(/[.!?]$/,''):'')+'.';
    const retain=[...guidance,...preservation,...constraints];
    let prompt;
    if(s.format==='full'){
      const roleMark=r=>r.role==='Movement guide'?'partially_preserved':r.role==='Visual style'?'weak_reference':'fully_preserved';
      prompt=[
        'subject_definitions:\n'+definitions.join('\n'),
        'summary:\n'+ (anchors.open>=0||anchors.end>=0?'[keyframe completion] ':'[reference generation] ')+summary,
        'retention_analysis:\n'+s.refs.map((r,i)=>tag(i)+': '+roleMark(r)+' — '+r.role.toLowerCase()+(trim(r.keep)?'; preserve '+trim(r.keep):'')+'.').concat(retain).join('\n'),
        'detailed_description:\n[Shot 1] '+direction.join('\n'),
        'overall_soundscape:\n'+(trim(s.sound)||'No additional sound direction.'),
        'non_diegetic_music:\n'+(/\bno (?:background )?music\b/i.test(s.sound)?'No background music.':'Unspecified.')
      ].join('\n\n');
    } else prompt=[summary,definitions.join('\n'),retain.join(' '),direction.join('\n'),trim(s.sound)&&'Sound: '+sentence(s.sound)].filter(Boolean).join('\n\n');
    return {...checks,prompt};
  }
  function applyFixes(s,issues){
    const next=clone(s);
    const applied=[];
    if(issues.includes('Unwanted zoom')&&!next.beats.some(b=>['zoomIn','zoomOut'].includes(b.move))){next.lockLens=true;applied.push('Unwanted zoom');}
    if(issues.includes('Identity drift')){next.preserve=[...new Set([...next.preserve,'Identity and facial features'])];applied.push('Identity drift');}
    if(issues.includes('Morphing')){next.preserve=[...new Set([...next.preserve,'Body proportions and anatomy','Environment geometry and layout','Existing objects and their appearance'])];applied.push('Morphing');}
    if(issues.includes('Poor realism'))applied.push('Poor realism');
    if(issues.includes('Ignored end frame')&&next.refs.some(r=>r.role==='Final frame'))applied.push('Ignored end frame');
    next.fixes=[...new Set([...next.fixes,...applied])];
    return {state:next,applied,manual:issues.filter(i=>!applied.includes(i))};
  }
  globalThis.ReelShiftDirectorEngine={roles,moves,moveLabels,speedLabels,elevationLabels,rotationLabels,issueLabels,issueTips,ref,beat,defaults,presets,clone,fmt,tag,time,durationOf,validate,build,applyFixes,id};
})();
