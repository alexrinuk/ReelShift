"""Update the staged ReelShift prompt workspace."""
from pathlib import Path
import re
import sys


def update(html):
    def replace(old, new):
        nonlocal html
        if html.count(old) != 1:
            raise ValueError(f"Expected one prompt workspace anchor: {old[:100]}")
        html = html.replace(old, new)

    if 'id="referenceSections"' in html:
        return unify_templates(html)

    start = html.index('    <div class="cam-tabs"')
    end = html.index('  </div>\n  <div class="cam-sidebar-body">', start)
    html = html[:start] + '''    <div class="cam-tabs" role="tablist" aria-label="Prompt workspace">
      <button class="cam-tab" id="libraryTab" role="tab" data-tab="prompts" aria-controls="promptsSidebarBody">Library</button>
      <button class="cam-tab" id="h3Tab" role="tab" data-tab="h3" aria-controls="h3SidebarBody">Build</button>
      <button class="cam-tab" id="referenceTab" role="tab" data-tab="reference" aria-controls="referenceSections">Reference</button>
    </div>
''' + html[end:]
    replace('<div class="cam-sidebar-panel" id="cameraSidebarBody" role="tabpanel"></div>', '')
    replace('id="promptsSidebarBody" role="tabpanel"', 'id="promptsSidebarBody" role="tabpanel" aria-labelledby="libraryTab"')
    replace('<div class="cam-sidebar-panel" id="promptGuidesBody" role="tabpanel"></div>', '')
    replace('<div class="cam-sidebar-panel" id="posesSidebarBody" role="tabpanel"></div>', '''<div class="cam-sidebar-panel" id="referenceSections" role="tabpanel" aria-labelledby="referenceTab">
      <nav class="reference-toolbar" aria-label="Reference sections">
        <button type="button" data-reference="camera">Camera</button>
        <button type="button" data-reference="poses">Poses</button>
        <button type="button" data-reference="guides">Model Guides</button>
      </nav>
      <div id="cameraSidebarBody"></div>
      <div id="posesSidebarBody"></div>
      <div id="promptGuidesBody"></div>
    </div>''')
    replace('add your images to the Moodboard in this order.', '''match the picture labels below to the Canvas and Moodboard references in Draw Things.
            <button type="button" id="h3Guide">Model guide</button>''')
    replace('<button id="h3Copy" type="button" disabled>Copy prompt</button>', '''<button id="h3Copy" type="button" disabled>Copy prompt</button>
          <button id="h3Save" type="button" disabled>Save to My Prompts</button>''')

    start = html.index('    const examples = AI_PROMPT_EXAMPLES.filter(promptMatches);')
    end = html.index('    body.innerHTML', start)
    html = html[:start] + '''    const templates = promptTemplates();
    const examples = templates.filter(promptMatches);
    const saved = promptsCache.slice().reverse().filter(promptMatches);
    const models = [...new Set([...templates, ...promptsCache].map(item => item.model || 'Saved prompt'))].sort();
    const modelNames = ['All models', ...models];
    const taskNames = ['All tasks', ...new Set([...templates, ...promptsCache].map(item => item.kind || 'Uncategorized'))];
''' + html[end:]
    replace('  let editingPromptId = null;', '''  let editingPromptId = null;
  let libraryView = 'templates';
  let promptTaskFilter = 'All tasks';''')
    replace('return modelOK && searchOK;', """return modelOK && searchOK &&
      (promptTaskFilter === 'All tasks' || (item.kind || 'Uncategorized') === promptTaskFilter);""")
    start = html.index('      <div class="prompt-library-intro">')
    end = html.index('      <div class="prompt-library-controls">', start)
    html = html[:start] + '''      <nav class="reference-toolbar" aria-label="Prompt collections">
        <button type="button" data-library="templates" aria-pressed="${libraryView === 'templates'}">Templates</button>
        <button type="button" data-library="saved" aria-pressed="${libraryView === 'saved'}">My Prompts</button>
      </nav>
''' + html[end:]
    replace('        <button id="promptGuidesBtn" type="button">How to prompt</button>', '''        <label class="reference-search-label">Task
          <select id="promptTaskFilter">
            ${taskNames.map(name => `<option${name === promptTaskFilter ? ' selected' : ''}>${escapeHtml(name)}</option>`).join('')}
          </select>
        </label>''')
    start = html.index('      <details class="quick-prompts">')
    end = html.index('      <div id="promptFormWrap">', start)
    html = html[:start] + html[end:]
    replace('<section class="prompt-example-section">', '<section class="prompt-example-section" ${libraryView === \'templates\' ? \'\' : \'hidden\'}>')
    replace('<section class="saved-prompt-section">', '<section class="saved-prompt-section" ${libraryView === \'saved\' ? \'\' : \'hidden\'}>')
    replace('<h3>My saved prompts</h3>', '<h3>My Prompts</h3>')
    replace('<h3>Model examples</h3>', '<h3>Templates</h3>')
    replace('              <button type="button" class="prompt-guide-jump"', '''              ${p.builder ? `<button type="button" data-build="${escapeHtml(p.id)}">Use in Builder</button>` : ''}
              ${PROMPT_GUIDES.some(guide => guide.model === p.model) ? `<button type="button" class="prompt-guide-jump"''')
    replace(' guide</button>\n              <span class="prompt-kind">', ''' guide</button>` : ''}
              <span class="prompt-kind">''')
    replace('<pre>${escapeHtml(p.prompt)}</pre></details>', '''<pre>${escapeHtml(p.prompt)}</pre>
                ${p.negativePrompt ? `<p>Negative prompt</p><pre>${escapeHtml(p.negativePrompt)}</pre><button type="button" data-negative="${escapeHtml(p.id)}">Copy negative prompt</button>` : ''}
              </details>''')

    start = html.index("    document.getElementById('promptGuidesBtn').addEventListener")
    end = html.index("    body.querySelectorAll('.prompt-copy-example')", start)
    html = html[:start] + '''    document.getElementById('promptTaskFilter').addEventListener('change', event => {
      promptTaskFilter = event.target.value;
      renderPromptsPanel();
      document.getElementById('promptTaskFilter').focus();
    });
    body.querySelectorAll('[data-library]').forEach(button => button.addEventListener('click', () => {
      libraryView = button.dataset.library;
      renderPromptsPanel();
      body.querySelector(`[data-library="${libraryView}"]`).focus();
    }));
    body.querySelectorAll('[data-guide-model]').forEach(button => button.addEventListener('click', () => {
      openModelGuide(button.dataset.guideModel);
    }));
    body.querySelectorAll('[data-build]').forEach(button => button.addEventListener('click', () => {
      loadH3Template(templates.find(item => item.id === button.dataset.build));
    }));
    body.querySelectorAll('[data-negative]').forEach(button => button.addEventListener('click', () => {
      copyText(templates.find(item => item.id === button.dataset.negative).negativePrompt);
      const label = button.textContent;
      button.textContent = 'Copied';
      setTimeout(() => { button.textContent = label; }, 1100);
    }));
''' + html[end:]
    replace('const example = AI_PROMPT_EXAMPLES.find', 'const example = templates.find')
    replace('editingPromptId = null; showPromptForm();', '''editingPromptId = null;
      libraryView = 'saved';
      renderPromptsPanel();
      showPromptForm();''')
    replace("    document.getElementById('pfCancel').addEventListener", """    document.getElementById('pfTitle').focus();
    document.getElementById('pfCancel').addEventListener""")
    replace('promptsCache.push({ id: Date.now(), model, title, prompt, negativePrompt, triggers });', '''promptsCache.push({ id: Date.now(), model, title, prompt, negativePrompt, triggers,
          ...(existing?.kind ? { kind: existing.kind } : {}) });''')
    replace('      persistPrompts();\n      editingPromptId = null;', '''      persistPrompts();
      if (!editingPromptId) {
        promptModelFilter = 'All models';
        promptTaskFilter = 'All tasks';
        promptSearchQuery = '';
      }
      editingPromptId = null;''')

    start = html.index("      id:'h3-ref2va'")
    end = html.index("      id:'krea2-portrait'", start)
    html = html[:start] + '''      id:'h3-ref2va', model:'MiniMax H3 Ref2VA', title:'Keep a character, change the scene', kind:'Reference to video',
      description:'Keep the character from one image and direct a new scene around her.',
      builder:{
        reference:'the woman’s face, short dark hair, pale coat and red scarf',
        action:'The woman walks along a rainy city street, glances toward a shop window, and continues beneath a warm awning.',
        framing:'Medium shot', movement:'Track alongside the subject',
        ambience:'Light rain, footsteps and distant traffic', music:'No music'
      }
    },
    {
      id:'h3-ref2va-product', model:'MiniMax H3 Ref2VA', title:'Orbit around a product', kind:'Reference to video',
      description:'Use one product image to preserve the bottle and label.',
      builder:{
        reference:'the amber glass bottle, black cap, cream label and rectangular silhouette',
        action:'The bottle stays upright on a dark stone counter. A warm reflection moves through the glass. The shot ends near the front of the label.',
        framing:'Close-up', movement:'Orbit around the subject', ambience:'Quiet studio room tone', music:'No music'
      }
    },
    {
''' + html[end:]
    start = html.index("    {\n      model:'MiniMax H3 Ref2VA'")
    end = html.index("    {\n      model:'Krea 2'", start)
    old_guide = html[start:end]
    camera = old_guide[old_guide.index('      camera:{'):]
    # Keep the copyable camera examples in the shared template data.
    html = html[:start] + '''    {
      model:'MiniMax H3 Ref2VA', type:'Reference-to-video and audio-video generation',
      summary:'Use MiniMax H3 [ref2va] in Draw Things to generate a new clip from image references.',
      badges:[['Image references','yes'], ['Generated audio','yes']],
      create:'In Build, describe what changes on screen, then choose framing, viewpoint and camera motion. Use Locked-off camera when the composition should stay fixed.',
      reference:'Provide image references through the Canvas and Moodboard. Use <Picture 1>, <Picture 2>, and so on to identify each image in the prompt.',
      moodboard:'Check the picture labels against the order in Draw Things. Assign each reference a clear purpose, such as identity, wardrobe or pose.',
      inpaint:'For a targeted still-image edit, use an image-editing model guide.',
      sources:[['Draw Things release notes','https://drawthings.ai/downloads/']]
    },
    {
      model:'Wan (Draw Things)', type:'Video generation',
      summary:'Camera-motion templates for Wan workflows in Draw Things.',
      badges:[],
      create:'Describe the subject action and one clear camera move. Match the template to your installed Wan checkpoint and generation mode.',
      reference:'For an image-to-video checkpoint, use the input image as your visual anchor.',
      moodboard:'',
      inpaint:'',
      sources:[['Draw Things release notes','https://drawthings.ai/downloads/']]
    },
''' + html[end:]

    def camera_data(key):
        match = re.search(r'^        ' + key + r':(\[.*\]),?$', camera, re.M)
        if not match:
            raise ValueError(f'Missing camera examples: {key}')
        return match[1]

    replace('  let activePromptGuide', '''  const cameraRecipes = ''' + camera_data('recipes') + ''';
  const wanCameraExamples = ''' + camera_data('drawThings') + ''';
  const wanCameraTitles = ['Push in on a dancer', 'Slide right from a still start', 'Track backward with a walking subject',
    'Slide left past a product', 'Push in from full body to close-up', 'Fly forward over the coast',
    'Hold a fixed close-up', 'Orbit a rooftop subject', 'Lock the camera during a spin'];

  function promptTemplates(){
    return [
      ...AI_PROMPT_EXAMPLES.map(item => item.builder ? {
        ...item, prompt: formatH3Prompt(
          ['Use <Picture 1> for ' + item.builder.reference + '.'],
          [item.builder.action, 'Camera: ' + item.builder.framing + ', ' + item.builder.movement],
          [item.builder.ambience], item.builder.music)
      } : item),
      ...PROMPT_GUIDES.filter(guide => guide.example).map(guide => ({
        id: 'guide-' + guide.model, title: 'Example from the ' + guide.model + ' guide',
        kind: 'Model example', model: guide.model, prompt: guide.example
      })),
      ...AI_PROMPT_PRESETS.map(item => ({
        id: 'adjust-' + item.id, title: item.label, kind: 'Image edit', model: 'Any model', prompt: item.text
      })),
      ...cameraRecipes.map(([title, prompt], index) => ({
        id: 'camera-' + index, title, prompt, model: 'Any model', kind: 'Camera movement'
      })),
      ...wanCameraExamples.map((item, index) => ({
        id: 'wan-camera-' + index, title: wanCameraTitles[index] || 'Camera motion ' + (index + 1),
        model: 'Wan (Draw Things)', kind: 'Camera movement', description: item.note,
        prompt: item.prompt, negativePrompt: item.negative
      }))
    ];
  }

  let activePromptGuide''')

    start = html.index('        <section class="guide-block"><h4>1. New creation')
    end = html.index('        <div class="guide-sources">', start)
    html = html[:start] + '''        ${[['Creation', guide.create], ['References', guide.reference], ['Targeted edits', guide.inpaint]]
          .filter(([, value]) => value).map(([label, value]) => `<section class="guide-block">
            <h4>${label}</h4><p>${escapeHtml(value)}</p>
            ${label === 'References' && guide.moodboard ? `<p class="guide-note">${escapeHtml(guide.moodboard)}</p>` : ''}
          </section>`).join('')}
        ${guide.recipe ? `<details class="guide-block"><summary>Prompt structure</summary><pre>${escapeHtml(guide.recipe)}</pre></details>` : ''}
        <button type="button" id="guideTemplates">Browse templates</button>
        ${guide.model === 'MiniMax H3 Ref2VA' ? '<button type="button" id="guideBuild">Open Builder</button>' : ''}
''' + html[end:]
    start = html.index("    body.querySelectorAll('.dt-copy')")
    end = html.index('  function fallbackCopy', start)
    html = html[:start] + '''    body.querySelector('#guideTemplates').addEventListener('click', () => {
      libraryView = 'templates';
      promptSearchQuery = '';
      promptTaskFilter = 'All tasks';
      promptModelFilter = promptTemplates().some(item => item.model === guide.model) ? guide.model : 'All models';
      renderPromptsPanel();
      setActiveTab('prompts');
      document.getElementById('promptSearch').focus();
    });
    body.querySelector('#guideBuild')?.addEventListener('click', () => {
      setActiveTab('h3');
      document.getElementById('h3Guide').focus();
    });
  }

  function openModelGuide(model){
    activePromptGuide = model;
    renderPromptGuidesPanel();
    setActiveTab('guides');
    document.querySelector('[data-prompt-guide][aria-current="page"]')?.focus();
  }

''' + html[end:]
    return unify_templates(update_builder(html))


def update_builder(html):
    start = html.index('  const referenceTitles = {')
    end = html.index("  document.getElementById('cameraSidebarClose').addEventListener", start)
    html = html[:start] + '''  const referenceTitles = {
    h3: ['MiniMax H3 Ref2VA', 'Build a reference-to-video prompt for Draw Things.'],
    prompts: ['Prompt Library', 'Find a template or one of your saved prompts.'],
    reference: ['Reference', 'Look up camera terms, poses and model guidance.']
  };
  const referencePanels = {camera:'cameraSidebarBody', poses:'posesSidebarBody', guides:'promptGuidesBody'};
  const workspacePanels = {prompts:'promptsSidebarBody', h3:'h3SidebarBody', reference:'referenceSections'};
  let referenceSection = 'camera';
  let workspaceTab = 'prompts';
  let sidebarOpener;

  function setActiveTab(tab){
    if (tab in referencePanels) {
      referenceSection = tab;
      tab = 'reference';
    }
    workspaceTab = tab;
    document.querySelectorAll('.cam-tab').forEach(button => {
      const active = button.dataset.tab === tab;
      button.classList.toggle('active', active);
      button.setAttribute('aria-selected', String(active));
      button.tabIndex = active ? 0 : -1;
    });
    for (const [key, id] of Object.entries(workspacePanels)) {
      document.getElementById(id).classList.toggle('active', tab === key);
    }
    for (const [key, id] of Object.entries(referencePanels)) {
      document.getElementById(id).hidden = referenceSection !== key;
      document.querySelector(`[data-reference="${key}"]`).setAttribute('aria-pressed', String(referenceSection === key));
    }
    document.querySelector('.cam-sidebar-body').scrollTop = 0;
    document.getElementById('referenceTitle').textContent = referenceTitles[tab][0];
    document.getElementById('referenceDescription').textContent = referenceTitles[tab][1];
  }

  function toggleSidebar(open, tab = workspaceTab){
    const dialog = document.getElementById('cameraSidebar');
    const backdrop = document.getElementById('cameraSidebarBackdrop');
    dialog.classList.toggle('open', open);
    backdrop.classList.toggle('open', open);
    dialog.setAttribute('aria-hidden', String(!open));
    backdrop.setAttribute('aria-hidden', String(!open));
    document.body.classList.toggle('reference-open', open);
    if (open) {
      sidebarOpener = document.activeElement;
      setActiveTab(tab);
      document.getElementById('cameraSidebarClose').focus();
    } else {
      sidebarOpener?.focus();
    }
  }
  document.querySelectorAll('[data-reference]').forEach(button => {
    button.addEventListener('click', () => setActiveTab(button.dataset.reference));
  });
  document.getElementById('cameraMenuBtn').addEventListener('click', () => toggleSidebar(true, 'camera'));
  document.getElementById('promptsMenuBtn').addEventListener('click', () => toggleSidebar(true));
  document.getElementById('posesMenuBtn').addEventListener('click', () => toggleSidebar(true, 'poses'));
''' + html[end:]
    html = html.replace("  setActiveTab('camera');\n})();", "  setActiveTab('prompts');\n})();", 1)
    html = html.replace('  .reference-toolbar{display:', '''  nav.reference-toolbar{justify-content:flex-start;align-items:center;flex-direction:row;flex-wrap:wrap;gap:8px;}
  nav.reference-toolbar button[aria-pressed="true"]{border-color:#8dbaff;background:#243b5a;}
  #referenceSections [hidden], #promptsSidebarBody [hidden], #h3SidebarBody [hidden]{display:none;}
  .reference-toolbar{display:''', 1)
    html = html.replace('<label>Camera movement', '''<label>Viewpoint
            <select name="viewpoint"></select>
          </label></div>
          <div><label>Camera movement''', 1)

    start = html.index('    h3Output.value = (action')
    end = html.index('    h3AddReference.disabled', start)
    html = html[:start] + '''    h3Output.value = (action || customAction || shots.length) && references.length === rows.length
      ? formatH3Prompt(references, shotDirection, ambience, music)
      : '';
''' + html[end:]
    html = html.replace('  function updateH3Prompt(){', '''  function formatH3Prompt(references, direction, ambience, music){
    return [
      references.join('\\n'), direction.join('\\n'),
      ambience.length && 'Overall soundscape: ' + ambience.join(', '),
      music && 'Background music: ' + music
    ].filter(Boolean).join('\\n\\n');
  }

  function updateH3Prompt(){''', 1)
    html = html.replace("h3Field('framing'),h3Field('movement')", "h3Field('framing'), h3Field('viewpoint'), h3Field('movement')", 1)
    html = html.replace("    h3Copy.disabled = !h3Output.value;", """    h3Copy.disabled = !h3Output.value;
    document.getElementById('h3Save').disabled = !h3Output.value;""", 1)
    html = html.replace('  addH3Reference();\n\n  // Keep', '''  document.getElementById('h3Guide').addEventListener('click', () => openModelGuide('MiniMax H3 Ref2VA'));
  document.getElementById('h3Save').addEventListener('click', () => {
    editingPromptId = null;
    libraryView = 'saved';
    renderPromptsPanel();
    setActiveTab('prompts');
    showPromptForm({model:'MiniMax H3 Ref2VA', prompt:h3Output.value, kind:'Reference to video'});
  });
  addH3Reference();

  function loadH3Template(template){
    const draftStarted = Array.from(h3Form.elements).some(field =>
      !['button', 'submit', 'fieldset'].includes(field.type) && !field.readOnly &&
      (['checkbox', 'radio'].includes(field.type) ? field.checked : Boolean(field.value)));
    if (draftStarted && !confirm('Replace your current builder draft with this template?')) return;

    h3Form.reset();
    [h3References, h3Shots, h3Dialogue, h3Sounds].forEach(container => container.replaceChildren());
    addH3Reference();
    h3References.querySelector('input[type="text"]').value = template.builder.reference;
    for (const name of ['action', 'framing', 'movement', 'ambience']) {
      h3Form.elements.namedItem(name).value = template.builder[name];
    }
    h3Form.elements.namedItem('musicPreset').value = template.builder.music;
    h3Form.querySelectorAll('.h3-shot-options select').forEach(select => {
      select.dispatchEvent(new Event('change'));
    });
    updateH3Prompt();
    setActiveTab('h3');
    h3Form.elements.namedItem('action').focus();
  }

  // Keep''', 1)

    # Bind the shared camera catalog before rendering either view.
    anchor = "  h3Form.querySelectorAll('.h3-shot-options select').forEach(select => {\n    const picker"
    if html.count(anchor) != 1:
        raise ValueError('Missing H3 visual picker anchor')
    html = html.replace(anchor, '''  const framingTerms = CAMERA_TERMS.find(group => group.category === 'Shot distance').items;
  const viewpointTerms = CAMERA_TERMS.find(group => group.category === 'Perspective / viewpoint').items;
  const framing = h3Form.elements.namedItem('framing');
  const movement = h3Form.elements.namedItem('movement');
  const viewpoint = h3Form.elements.namedItem('viewpoint');
  const framingOrder = ['Extreme wide shot', 'Wide shot', 'Full body shot', 'Medium wide shot',
    'Medium shot', 'Medium close-up', 'Close-up', 'Extreme close-up'];
  const extraFraming = {
    'Extreme wide shot': ['Shows the setting on a large scale, with a very small subject.', .28],
    'Medium wide shot': ['Frames the subject roughly from the knees up.', .78],
    'Medium close-up': ['Frames a person from about the chest up.', .9]
  };
  for (const [name, [explanation, size]] of Object.entries(extraFraming)) {
    framingTerms.push({name, explanation, icon:iconDistance(size)});
  }
  framing.innerHTML = h3Options(framingOrder.map(name => framingTerms.find(term => term.name === name).name), 'No preference');
  const angleTerms = CAMERA_TERMS.find(group => group.category === 'Angle').items;
  const viewpoints = [...viewpointTerms, ...angleTerms];
  viewpoint.innerHTML = h3Options(viewpoints.map(term => term.name), 'No preference');
  const viewpointPreview = document.createElement('div');
  viewpointPreview.className = 'cam-item';
  viewpointPreview.style.maxWidth = '140px';
  viewpointPreview.hidden = true;
  viewpoint.closest('label').after(viewpointPreview);
  function updateViewpointPreview(){
    const term = viewpoints.find(entry => entry.name === viewpoint.value);
    viewpointPreview.hidden = !term;
    viewpointPreview.innerHTML = term?.icon || '';
  }
  viewpoint.addEventListener('change', updateViewpointPreview);

  const movementTerms = Array.from(movement.options).slice(1).map(option => ({
    name:option.value, explanation:'', icon:''
  }));
  CAMERA_TERMS.push({category:'Camera movement', items:movementTerms});

  h3Form.querySelectorAll('.h3-shot-options select').forEach(select => {
    if (select === viewpoint) return;
    const picker''', 1)
    html = html.replace("          ${item.icon}\n", "          ${item.icon}\n", 1)
    html = html.replace("              ${item.icon}\n", '''              ${item.icon || (cat.category === 'Camera movement'
                ? `<canvas aria-hidden="true" width="320" height="180" data-camera-motion="${cat.items.indexOf(item)}" style="width:72px;height:auto"></canvas>`
                : '')}
''', 1)
    html = html.replace("    bindReferenceSearch(body, '.cam-item');", '''    body.querySelectorAll('[data-camera-motion]').forEach(canvas => {
      bindMovementPreview(canvas, Number(canvas.dataset.cameraMotion), canvas.closest('article'));
    });
    bindReferenceSearch(body, '.cam-item');''', 1)

    start = html.index('    const reducedMotion = window.matchMedia')
    end = html.index('    let selectionAnimation;', start)
    html = html[:start] + '''    function thumbnail(canvas,index){
      if (kind === 'movement') return movementPreview(canvas, index);
      drawH3Example(canvas, kind, index);
    }
''' + html[end:]
    html = html.replace("  const framingTerms = CAMERA_TERMS", '''  function movementPreview(canvas, index){
    const draw = time => drawH3Example(canvas, 'movement', index, time);
    draw(0);
    if (index < 1) return;
    let frame;
    const stop = () => { cancelAnimationFrame(frame); draw(0); };
    const play = () => {
      if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;
      cancelAnimationFrame(frame);
      const start = performance.now();
      const tick = now => {
        if (!canvas.getClientRects().length) return;
        draw(Math.min(1, ((now - start) % 2200) / 1800));
        frame = requestAnimationFrame(tick);
      };
      frame = requestAnimationFrame(tick);
    };
    return {play, stop};
  }

  function bindMovementPreview(canvas, index, card){
    const motion = movementPreview(canvas, index);
    if (!motion) return;
    card.addEventListener('pointerenter', motion.play);
    card.addEventListener('pointerleave', motion.stop);
    card.addEventListener('focusin', motion.play);
    card.addEventListener('focusout', motion.stop);
  }

  const framingTerms = CAMERA_TERMS''', 1)
    return html


def unify_templates(html):
    def edit(old, new=''):
        nonlocal html
        if html.count(old) != 1:
            raise ValueError(f'Missing or ambiguous template anchor: {old}')
        html = html.replace(old, new)

    if 'id="buildModelGuides"' in html:
        return html
    start = html.index('      <nav class="reference-toolbar" aria-label="Prompt collections">')
    end = html.index('      <div class="prompt-library-controls">', start)
    html = html[:start] + html[end:]
    start = html.index("    body.querySelectorAll('[data-library]')")
    end = html.index("    body.querySelectorAll('[data-guide-model]')", start)
    html = html[:start] + html[end:]
    edit("  let libraryView = 'templates';\n")
    edit("      libraryView = 'templates';\n")
    edit("      libraryView = 'saved';\n      renderPromptsPanel();\n      showPromptForm();", """      showPromptForm({
        model: promptModelFilter === 'All models' ? '' : promptModelFilter,
        kind: promptTaskFilter === 'All tasks' || promptTaskFilter === 'Uncategorized' ? '' : promptTaskFilter
      });""")
    edit("    libraryView = 'saved';\n")
    edit('+ Add my prompt', '+ Add template')
    edit('Save to My Prompts', 'Save as template')
    edit('Find a template or one of your saved prompts.', 'Browse, copy, or add prompt templates.')
    edit("""      <section class="prompt-example-section" ${libraryView === 'templates' ? '' : 'hidden'}>
        <div class="prompt-section-heading"><h3>Templates</h3><span>${examples.length} examples</span></div>
        <div class="prompt-example-grid">
          ${examples.length ? examples.map(p =>""", """      <section aria-label="Templates">
        <div class="prompt-example-grid">
          ${matches.length ? matches.map(p =>""")
    edit('    const examples = templates.filter(promptMatches);\n    const saved = promptsCache.slice().reverse().filter(promptMatches);', """    const matches = [...promptsCache.slice().reverse().map(item => ({...item, editable: true})), ...templates]
      .filter(promptMatches);""")
    edit('''<div><span class="prompt-model-badge">${escapeHtml(p.model)}</span><h4>${escapeHtml(p.title)}</h4></div>
                <button class="prompt-copy-example primary" data-example="${escapeHtml(p.id)}">Copy prompt</button>''', '''<div><span class="prompt-model-badge">${escapeHtml(p.model || 'Any model')}</span><h4>${escapeHtml(p.title || p.model || 'Untitled template')}</h4></div>
                <div class="prompt-card-actions">
                  <button type="button" class="primary" data-copy-template>Copy prompt</button>
                  ${p.editable ? `<button type="button" data-action="edit" data-id="${escapeHtml(p.id)}">Edit</button>
                  <button type="button" data-action="delete" data-id="${escapeHtml(p.id)}">Delete</button>` : ''}
                </div>''')
    edit('''              <span class="prompt-kind">${escapeHtml(p.kind)}</span>
              <p class="prompt-description">${escapeHtml(p.description)}</p>''', '''              ${p.kind ? `<span class="prompt-kind">${escapeHtml(p.kind)}</span>` : ''}
              ${p.description ? `<p class="prompt-description">${escapeHtml(p.description)}</p>` : ''}''')
    edit('data-negative="${escapeHtml(p.id)}"', 'data-copy-negative')
    edit("              </details>\n            </article>\n          `).join('') : '<p class=\"prompt-empty\">No examples match that search.</p>'}", """                ${p.triggers ? `<p class="saved-prompt-meta"><strong>Triggers:</strong> ${escapeHtml(p.triggers)}</p>` : ''}
              </details>
            </article>
          `).join('') : '<p class="prompt-empty">No templates match these filters.</p>'}""")
    start = html.index('      <section class="saved-prompt-section"')
    end = html.index('    `;\n', start)
    html = html[:start] + html[end:]
    start = html.index("    body.querySelectorAll('[data-negative]')")
    end = html.index("    body.querySelectorAll('[data-action]')", start)
    html = html[:start] + """    body.querySelectorAll('.prompt-example-card').forEach((card, index) => {
      const entry = matches[index];
      function bindCopy(selector, value){
        const button = card.querySelector(selector);
        if (!button) return;
        const label = button.textContent;
        button.addEventListener('click', () => {
          copyText(value);
          button.textContent = 'Copied';
          setTimeout(() => { button.textContent = label; }, 1100);
        });
      }
      bindCopy('[data-copy-template]', entry.prompt);
      bindCopy('[data-copy-negative]', entry.negativePrompt);
    });
""" + html[end:]
    edit("""      } else if(action === 'copy'){
        copyText(entry.prompt); const original=btn.textContent; btn.textContent='Copied';
        setTimeout(() => { if(btn.isConnected) btn.textContent=original; }, 1100);
""", '')
    edit("""      if (!editingPromptId) {
        promptModelFilter = 'All models';
        promptTaskFilter = 'All tasks';
        promptSearchQuery = '';
      }""", """      if (!editingPromptId && !promptMatches(promptsCache[promptsCache.length - 1])) {
        promptModelFilter = model || 'All models';
        promptTaskFilter = 'All tasks';
        promptSearchQuery = '';
      }""")
    html = html.replace("item.model || 'Saved prompt'", "item.model || 'Any model'")
    edit("confirm('Delete this prompt?')", "confirm('Delete this template?')")
    edit('Look up camera terms, poses and model guidance.', 'Look up camera terms and poses.')
    edit('        <button type="button" data-reference="guides">Model Guides</button>\n')
    edit('      <div id="promptGuidesBody"></div>\n')
    edit('aria-labelledby="h3Tab">', '''aria-labelledby="h3Tab">
      <details id="buildModelGuides">
        <summary>Model guides</summary>
        <div id="promptGuidesBody"></div>
      </details>''')
    edit(", guides:'promptGuidesBody'")
    edit("    setActiveTab('guides');", """    setActiveTab('h3');
    document.getElementById('buildModelGuides').open = true;""")
    edit("""    body.querySelector('#guideBuild')?.addEventListener('click', () => {
      setActiveTab('h3');""", """    body.querySelector('#guideBuild')?.addEventListener('click', () => {
      document.getElementById('buildModelGuides').open = false;""")
    return html


def illustrate_camera_reference(html):
    def edit(old, new):
        nonlocal html
        if html.count(old) != 1:
            raise ValueError(f'Missing or ambiguous camera illustration anchor: {old[:90]}')
        html = html.replace(old, new)

    if 'class="camera-scene"' in html:
        return html

    edit('Diagrams show where the camera sits and how much of the subject is in frame.',
         'Compare how framing, viewpoint, lenses and movement change the same scene.')
    start = html.index('              ${item.icon || (cat.category')
    end = html.index('              <div class="cam-item-text">', start)
    html = html[:start] + '''              <canvas class="camera-scene" aria-hidden="true" width="320" height="180"></canvas>
''' + html[end:]
    start = html.index("    body.querySelectorAll('[data-camera-motion]')")
    end = html.index("    bindReferenceSearch(body, '.cam-item');", start)
    html = html[:start] + '''    body.querySelectorAll('.camera-library-grid .cam-category').forEach((section, categoryIndex) => {
      const category = CAMERA_TERMS[categoryIndex];
      section.querySelectorAll('.cam-item').forEach((card, index) => {
        const canvas = card.querySelector('.camera-scene');
        if (category.category === 'Camera movement') {
          bindMovementPreview(canvas, index, card);
        } else {
          drawCameraReference(canvas, category.category, category.items[index].name);
        }
      });
    });
''' + html[end:]

    edit('  function renderCameraPanel(){', '''  function drawCameraReference(canvas, category, name){
    const framing = ['Extreme wide shot', 'Wide shot', 'Full body shot', 'Medium wide shot',
      'Medium shot', 'Medium close-up', 'Close-up', 'Extreme close-up'];
    if (category === 'Shot distance') {
      drawH3Example(canvas, 'framing', name === 'Long shot / establishing shot' ? 0 : framing.indexOf(name));
      return;
    }

    const treatments = {
      'Low angle shot': {pitch:-1},
      'High angle shot': {pitch:1},
      'Eye-level shot': {crop:[1.65,80,35]},
      "Bird's eye / overhead / top-down": {overhead:true},
      'Dutch angle': {roll:-.22, crop:[1.55,80,43]},
      'Front view': {crop:[1.8,80,40]},
      'Three-quarter view': {turn:.45, crop:[1.8,80,40]},
      'Side view': {turn:1, crop:[1.8,80,40]},
      'From behind / over-the-shoulder': {back:true, crop:[1.65,80,41]},
      'Wide angle lens': {crop:[.72,80,45]},
      'Fisheye lens': {crop:[.76,80,45], fisheye:true},
      'Telephoto lens': {crop:[2.25,80,35], compression:true},
      'Shallow depth of field': {crop:[1.8,80,38], blur:true},
      '35mm / 50mm focal length': {crop:[1.25,80,43]}
    };
    if (name === 'POV / first-person shot') {
      drawH3Example(canvas, 'framing', 9);
      return;
    }
    drawH3Example(canvas, 'reference', 0, 0, treatments[name]);
  }

  function renderCameraPanel(){''')

    edit('function drawH3Example(canvas, kind, index, t = 0){',
         'function drawH3Example(canvas, kind, index, t = 0, view = {}){')
    edit("    const [zoom,x,y] = kind === 'framing'", "    const [zoom,x,y] = view.crop || (kind === 'framing'")
    edit("[1.34,68,43] : [1,80,45];", "[1.34,68,43] : [1,80,45]);")
    edit('    c.translate(80+dx*t+orbit+shake,45+dy*t+shake);', '''    if (view.overhead) {
      rect(0,0,160,90,ground);
      shape([[56,0],[98,0],[104,90],[62,90]],'#a58b76');
      rect(113,15,37,29,'#483c46');
      rect(130,15,2,29,'#79616d');
      oval(34,28,15,17,'#4c6863');
      oval(84,50,12,6,'rgba(11,16,28,.23)');
      oval(79,44,11,5,coat);
      oval(79,43,5.5,6,'#48343d');
      oval(79,48,3,1.5,'#e8ab89');
      c.restore();
      return;
    }
    c.translate(80+dx*t+orbit+shake,45+dy*t+shake);
    c.rotate(view.roll || 0);''')
    edit('    oval(lamp,13,index === 10', '''    c.save();
    if (view.blur) c.filter = 'blur(4px)';
    if (view.pitch) c.translate(0,-view.pitch*24);
    if (view.compression) {
      c.translate(80,48);
      c.scale(1.55,1.55);
      c.translate(-80,-48);
    }
    oval(lamp,13,index === 10''')
    edit("    oval(35,38,11,14,'#4c6863');", '''    oval(35,38,11,14,'#4c6863');
    c.restore();
    if (view.pitch) {
      c.translate(79,46);
      c.scale(view.pitch > 0 ? 1.18 : 1.38, view.pitch > 0 ? 1.04 : 1.58);
      c.translate(-79,-46);
    }''')
    edit('      const back = movement && index === 8;', '''      const back = view.back || (movement && index === 8);
      const turn = view.turn || 0;''')
    edit("        oval(79,27,4.5,5.9,'#e8ab89');\n        oval(77.5,26.5,.55,.65,'#322e37');\n        oval(81,26.5,.55,.65,'#322e37');\n        rect(78,30,2,0.6,'#9b4e54');", '''        oval(79+2*turn,27,4.5-turn,5.9,'#e8ab89');
        oval(77.5+4.7*turn,26.5,.55,.65,'#322e37');
        if (turn < 1) oval(81+2*turn,26.5,.55,.65,'#322e37');
        if (turn) shape([[83,26],[83+3*turn,28],[83,29]],'#e8ab89');
        rect(78+4*turn,30,2,0.6,'#9b4e54');''')
    edit("    if(kind === 'lighting'){\n      const glow", '''    if (view.fisheye) {
      const {width,height} = canvas;
      const original = c.getImageData(0,0,width,height);
      const warped = c.createImageData(width,height);
      for (let y = 0; y < height; y++) {
        for (let x = 0; x < width; x++) {
          const nx = x/width*2-1, ny = y/height*2-1;
          const radius = nx*nx+ny*ny;
          const pixel = (y*width+x)*4;
          if (radius < .99) {
            const scale = .65+.34*radius;
            const sx = Math.floor((nx*scale+1)*width/2);
            const sy = Math.floor((ny*scale+1)*height/2);
            const sample = (sy*width+sx)*4;
            for (let channel = 0; channel < 3; channel++) warped.data[pixel+channel] = original.data[sample+channel];
          }
          warped.data[pixel+3] = 255;
        }
      }
      c.putImageData(warped,0,0);
    }
    if(kind === 'lighting'){
      const glow''')
    edit('</style>\n</head>', '''  .camera-library-grid{display:block;}
  .camera-library-grid .cam-category{
    display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%, 150px),1fr));
    gap:10px;margin-bottom:20px;
  }
  .camera-library-grid .cam-category h3{grid-column:1/-1;margin:0;}
  .camera-library-grid .cam-item{
    display:flex;flex-direction:column;align-items:stretch;gap:8px;
    min-width:0;min-height:0;margin:0;padding:7px;
  }
  .camera-library-grid .cam-item[hidden],.camera-library-grid .cam-category[hidden]{display:none;}
  .camera-library-grid .camera-scene{
    display:block;width:100%;height:auto;aspect-ratio:16/9;border-radius:6px;
  }
  .camera-library-grid .cam-item-text{display:flex;flex-direction:column;align-items:flex-start;}
  .camera-library-grid .cam-item-text strong{font-size:13px;}
  .camera-library-grid .cam-item-text span{font-size:12px;margin-bottom:6px;}
  .camera-library-grid .camera-copy-btn{margin-top:auto;}
</style>
</head>''')
    return html


def update_h3_export(html):
    if 'id="h3Validation"' in html:
        return html

    def edit(old, new):
        nonlocal html
        if html.count(old) != 1:
            raise ValueError(f'Expected one H3 builder anchor: {old[:90]}')
        html = html.replace(old, new)

    edit('<textarea id="h3Output" rows="8" readonly></textarea>', '''<div class="h3-template-grid">
            <label>Clip duration (seconds)<input type="number" name="duration" min="0.001" step="0.001" placeholder="4"></label>
            <label>Prompt format<select name="promptFormat">
              <option value="">MiniMax full reference</option>
              <option value="classic">Classic ReelShift</option>
            </select></label>
          </div>
          <div id="h3Validation" role="status"></div>
          <textarea id="h3Output" rows="8" readonly></textarea>''')
    edit("    'Character identity': ['face','hairstyle','body shape','expression'],", """    'Opening frame': ['pose','framing','subject placement','background'],
    'Movement guide': ['arm path','body movement','gait','timing'],
    'Final frame': ['pose','framing','subject placement','background'],
    'Character identity': ['face','hairstyle','body shape','expression'],""")
    edit("      '<div class=\"h3-card-actions\"><button type=\"button\" data-up>", """      '<label data-cut>Cut time (seconds)<input type="number" min="0.001" step="0.001" placeholder="Automatic"></label>' +
      '<div class="h3-card-actions"><button type="button" data-up>""")
    edit("    const references = rows.map((row, index) => {", "    const pictureEntries = rows.map((row, index) => {")
    edit("      const role = row.querySelector('select').value.toLowerCase();", "      const role = row.querySelector('select').value;")
    start = html.index("      return role || detail ? 'Use '")
    end = html.index('    const speakers = new Map();', start)
    html = html[:start] + r'''      const classic = role || detail ? 'Use ' + tag + ' for ' + [role.toLowerCase(), detail].filter(Boolean).join(' — ') +
        (retain.length ? ', preserving ' + retain.join(', ') : '') + '.' : '';
      return {tag, role, detail, retain, classic};
    });
    const pictures = pictureEntries.filter(picture => picture.classic);
    const references = pictures.map(picture => picture.classic);
    const shotRows = Array.from(h3Shots.children);
    const shotEntries = shotRows.map((row,index) => {
      row.querySelector('strong').textContent = 'Shot ' + (index + 1);
      row.querySelector('[data-up]').disabled = index === 0;
      row.querySelector('[data-down]').disabled = index === shotRows.length - 1;
      const cut = row.querySelector('[data-cut] input');
      cut.disabled = index === 0;
      cut.closest('label').hidden = index === 0;
      return {description:row.querySelector('textarea').value.trim(), cut, index};
    });
    const shots = shotEntries.filter(shot => shot.description)
      .map(shot => '[Shot ' + (shot.index + 1) + '] ' + shot.description);
''' + html[end:]

    edit("    h3Output.value = (action || customAction || shots.length) && references.length === rows.length\n      ? formatH3Prompt(references, shotDirection, ambience, music)\n      : '';",
         r'''    const durationField = h3Form.elements.namedItem('duration');
    const duration = durationField.value ? durationField.valueAsNumber : 4;
    const problems = [];
    const hasDirection = Boolean(action || customAction || shots.length);
    const timeline = shotEntries.length ? shotEntries : [{index:0, description:''}];
    const cutTimes = timeline.map((shot, index) => index === 0 ? 0 :
      shot.cut.value ? shot.cut.valueAsNumber : Math.round(duration * 1000 * index / timeline.length) / 1000);
    if (!durationField.validity.valid) problems.push('Enter a positive clip duration.');
    if (hasDirection && pictures.length !== rows.length) problems.push('Choose a role or describe each picture.');
    if (hasDirection && shotEntries.some(shot => !shot.description)) problems.push('Describe or remove each empty shot.');
    if (cutTimes.some((time, index) => index > 0 &&
      (!timeline[index].cut.validity.valid || time <= cutTimes[index - 1] || time >= duration))) {
      problems.push('Set each cut after the previous shot and before the clip ends.');
    }
    if (Array.from(h3Sounds.children).some(row => {
      const time = row.querySelector('input');
      return row.querySelector('select').value && (!time.validity.valid || time.valueAsNumber > duration);
    })) problems.push('Keep sound cues within the clip duration.');
    const validLabels = new Set(pictures.map(picture => picture.tag));
    const writtenText = [...shotDirection, ...references, ...ambience, music].join('\n').replace(/<d>[\s\S]*?<\/d>/g, '');
    const missing = new Set((writtenText.match(/<(?:Picture|Subject|Video|Audio)\s+\d+>/gi) || [])
      .filter(tag => !validLabels.has(tag)));
    if (missing.size) problems.push('Undefined references: ' + Array.from(missing).join(', ') + '.');
    const writtenTimes = [...writtenText.matchAll(/\b(\d+):([0-5]\d)(\.\d+)?\b|\b(\d+(?:\.\d+)?)\s*(?:s|seconds?)\b/gi)];
    if (writtenTimes.some(match => (match[4] ? Number(match[4]) :
      Number(match[1]) * 60 + Number(match[2] + (match[3] || ''))) > duration)) {
      problems.push('A written timestamp exceeds the clip duration.');
    }
    const anchorRoles = ['Opening frame', 'Final frame'];
    if (anchorRoles.some(role => pictures.filter(picture => picture.role === role).length > 1)) {
      problems.push('Use one picture for the opening frame and one for the final frame.');
    }
    const classic = h3Field('promptFormat') === 'classic';
    const warning = duration < 4 || duration > 15
      ? 'MiniMax’s guide lists 4–15 seconds. Check this duration in Draw Things.' : '';
    document.getElementById('h3Validation').textContent = problems.join(' ') || warning;
    h3Output.value = hasDirection && !problems.length
      ? classic ? formatH3Prompt(references, shotDirection, ambience, music)
      : formatH3FullReference({pictures, timeline, cutTimes, duration, action, customAction, camera,
        look:h3Field('look'), lighting:h3Field('lighting'), dialogue, sounds, cues:h3Field('cues'), ambience, music})
      : '';''')

    edit('  function updateH3Prompt(){', r'''  function formatH3FullReference({pictures, timeline, cutTimes, duration, action, customAction,
    camera, look, lighting, dialogue, sounds, cues, ambience, music}){
    const timestamp = seconds => {
      const milliseconds = Math.round(seconds * 1000);
      const minutes = String(Math.floor(milliseconds / 60000)).padStart(2, '0');
      const remainder = String(milliseconds % 60000).padStart(5, '0');
      return minutes + ':' + remainder.slice(0,2) + '.' + remainder.slice(2);
    };
    const movementTime = duration / 2;
    const movementShot = cutTimes.findLastIndex(time => time <= movementTime);
    const roles = {
      'Opening frame': ['opening frame', 0, 'fully_preserved'],
      'Movement guide': ['motion during the transition', movementShot, 'partially_preserved'],
      'Final frame': ['final frame', timeline.length - 1, 'fully_preserved']
    };
    const define = picture => [picture.role.toLowerCase(), picture.detail].filter(Boolean).join(' — ');
    const preserve = picture => picture.retain.length ? ' Preserve ' + picture.retain.join(', ') + '.' : '';
    const definitions = pictures.map(picture => picture.tag + ' supplies ' + define(picture) + '.');
    const retention = pictures.map(picture => {
      const [phase, shot, marker] = roles[picture.role] || ['throughout the clip', null,
        picture.role === 'Visual style' ? 'weak_reference' : 'fully_preserved'];
      const location = shot === null ? phase : '[Shot ' + (shot + 1) + '], ' + phase;
      return picture.tag + ' (' + location + '): ' + marker + ' - Use ' + define(picture) + '.' + preserve(picture);
    });
    const taskTypes = [];
    if (pictures.some(picture => ['Opening frame','Final frame'].includes(picture.role))) taskTypes.push('keyframe completion');
    if (pictures.some(picture => !['Opening frame','Final frame'].includes(picture.role))) taskTypes.push('reference generation');
    const hasLock = /\blocked[- ]off\b/i.test(camera);
    const cameraDirection = camera && (hasLock
      ? 'Keep the camera locked off throughout this shot with fixed position, angle and focal length.'
        + (camera.includes(',') ? ' Use ' + camera.split(', ').slice(0,-1).join(', ').toLowerCase() + '.' : '')
      : 'Frame the shot with ' + camera.toLowerCase() + '.');
    const direction = timeline.map((shot, index) => {
      const lastShot = index === timeline.length - 1;
      const opening = pictures.filter(picture => picture.role === 'Opening frame' && index === 0)
        .map(picture => 'Begin on ' + picture.tag + ', matching its opening pose and composition.' + preserve(picture));
      const ongoing = pictures.filter(picture => !roles[picture.role]).map(picture =>
        'Use ' + picture.tag + ' for ' + define(picture) + '.' + preserve(picture));
      const motion = pictures.filter(picture => picture.role === 'Movement guide' && index === movementShot)
        .map(picture => 'Around ' + timestamp(movementTime) + ', follow the motion indicated by ' + picture.tag +
          (picture.detail ? ' (' + picture.detail + ')' : '') + '.' + preserve(picture));
      const ending = pictures.filter(picture => picture.role === 'Final frame' && lastShot)
        .map(picture => 'At the end of the clip, settle into the final pose and framing in ' + picture.tag + '.' + preserve(picture));
      return ['[Shot ' + (index + 1) + ']' + (index ? ' At ' + timestamp(cutTimes[index]) + ',' : ''),
        ...opening, ...ongoing, cameraDirection, index === 0 && action, index === 0 && customAction,
        shot.description, ...motion, ...ending].filter(Boolean).join(' ');
    });
    return [
      ['subject_definitions', definitions.join('\n')],
      ['summary', '[' + taskTypes.join(' + ') + '] A ' + duration + '-second video. ' +
        [action, customAction, !action && !customAction && timeline[0].description, definitions.join(' ')].filter(Boolean).join(' ')],
      ['retention_analysis', retention.join('\n')],
      ['detailed_description', [look && 'Visual style: ' + look + '.', lighting && 'Lighting: ' + lighting + '.',
        ...direction, ...dialogue, ...sounds, cues].filter(Boolean).join('\n')],
      ['overall_soundscape', [...ambience, ...sounds].join(' ') || 'No additional ambient sound specified.'],
      ['non_diegetic_music', music || 'No background music.']
    ].map(([section, value]) => section + ':\n' + value).join('\n\n');
  }

  function updateH3Prompt(){''')
    # Keep the three-image workflow loadable through the existing template library.
    edit("      id:'h3-ref2va-product',", """      id:'h3-ref2va-movement', model:'MiniMax H3 Ref2VA', title:'Match a three-image movement', kind:'Reference to video',
      description:'Match the opening and final poses, with the middle image guiding the movement.',
      builder:{
        pictures:[['Opening frame','the starting pose and composition'],
          ['Movement guide','the direction of the arm and torso movement'],
          ['Final frame','the finishing pose and composition']],
        duration:'3', action:'The subject moves smoothly from the opening pose to the final pose in one continuous shot.',
        framing:'', movement:'Locked-off camera', ambience:'', music:'No music'
      }
    },
    {
      id:'h3-ref2va-product',""")
    edit("""    addH3Reference();
    h3References.querySelector('input[type="text"]').value = template.builder.reference;""", """    const pictures = template.builder.pictures || [['', template.builder.reference]];
    for (const [role, detail] of pictures) {
      addH3Reference();
      const row = h3References.lastElementChild;
      row.querySelector('input[type="text"]').value = detail;
      const select = row.querySelector('select');
      select.value = role;
      select.dispatchEvent(new Event('change'));
    }
    h3Form.elements.namedItem('duration').value = template.builder.duration || '';""")
    return html


def split_h3_builder(html):
    if 'id="h3Preview"' in html:
        return html

    start = html.index('      <details id="buildModelGuides">')
    form = html.index('      <form id="h3Form">', start)
    controls = form + len('      <form id="h3Form">\n')
    preview = html.index('        <label>Draw Things prompt\n', controls)
    end = html.index('      </form>', preview)
    preview_fields = html[preview:end].replace(
        '        <label>Draw Things prompt\n',
        '          <label for="h3Output" class="h3-preview-title">Draw Things prompt</label>\n',
        1,
    ).replace('        </label>\n        <div>', '          <div class="h3-preview-actions">', 1)
    html = (
        html[:start] + '      <form id="h3Form">\n'
        '        <div id="h3Controls" role="region" aria-label="Prompt options" tabindex="0">\n'
        + html[start:form] + html[controls:preview] +
        '        </div>\n'
        '        <section id="h3Preview" aria-label="Live prompt preview">\n'
        + preview_fields + '        </section>\n' + html[end:]
    )
    html = html.replace(
        '    document.getElementById(\'buildModelGuides\').open = true;',
        """    const guide = document.getElementById('buildModelGuides');
    guide.open = true;
    guide.scrollIntoView({block:'nearest'});""",
        1,
    )
    return html.replace('</style>\n</head>', '''  .cam-sidebar-body:has(> #h3SidebarBody.active){min-height:0;overflow:hidden;}
  #h3SidebarBody.active{box-sizing:border-box;height:100%;padding-bottom:20px;}
  #h3SidebarBody #h3Form{
    height:100%;max-width:none;gap:20px;
    grid-template-columns:minmax(0,1fr) minmax(0,1fr);
    grid-template-rows:minmax(0,1fr);
  }
  #h3Controls{
    display:grid;align-content:start;gap:12px;min-width:0;min-height:0;
    overflow:auto;overscroll-behavior:contain;padding:0 12px 4px 0;
  }
  #h3Preview{
    display:flex;flex-direction:column;gap:10px;min-width:0;min-height:0;
    box-sizing:border-box;padding:14px;border:1px solid var(--line);
    border-radius:10px;background:var(--panel);overflow:auto;
  }
  #h3Preview .h3-preview-title{font-weight:650;}
  #h3Preview #h3Output{flex:1 0 64px;min-height:64px;resize:none;margin:0;}
  #h3Validation:empty,#h3Status:empty{display:none;}
  .h3-preview-actions{display:flex;flex-wrap:wrap;align-items:center;gap:6px 8px;}
  .h3-preview-actions #h3Status{margin:0;}
  @media(max-width:720px){
    #h3SidebarBody #h3Form{grid-template-columns:minmax(0,1fr);grid-template-rows:minmax(0,1fr) minmax(0,.9fr);gap:10px;}
    #h3Controls{padding-right:6px;}
    #h3Preview{padding:10px;gap:6px;}
    #h3Preview .h3-template-grid{grid-template-columns:repeat(2,minmax(0,1fr));}
  }
</style>
</head>''', 1)


if __name__ == '__main__':
    path = Path(sys.argv[1]) / 'index.html'
    original = path.read_text()
    updated = split_h3_builder(update_h3_export(illustrate_camera_reference(update(original))))
    if updated != original:
        path.write_text(updated)
