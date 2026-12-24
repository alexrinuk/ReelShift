const facePreview = document.getElementById('faceBatchPreview');
let faceSwapBusy = false;
let pendingFaceFrame = null;

const faceSession = (command, payload) => window.faceSwapAPI.session(command, payload);
const faceBlendSettings = () => ({
  strength: Number(document.getElementById('faceBlendStrength').value),
  softness: Number(document.getElementById('faceEdgeSoftness').value)
});

async function selectSwapSource(source){
  const faces = await faceSession('source', { image: source.dataURL });
  if(!faces.length) throw new Error('No face found in the source photo.');
  const chosen = faces.find(face => face.index === source.index) ||
    (faces.length === 1 ? faces[0] : await pickFaceFromList(faces, 'Choose the source face',
      'Click the face you want to bring into the clip.'));
  if(!chosen) return false;
  source.index = chosen.index;
  await faceSession('select-source', { index: chosen.index });
  return true;
}

async function runFaceSwap(source){
  if(selectedIndex === null || faceSwapBusy || batchRunning) return;
  const index = selectedIndex;
  const frame = frames[index];
  const image = frame.canvas.toDataURL('image/png');
  const settings = faceBlendSettings();
  faceSwapBusy = true;
  faceSwapBtn.disabled = true;
  setStatus('Loading face swap models…', true);
  try {
    if(!(await selectSwapSource(source))){
      setStatus('Face swap cancelled.');
      return;
    }
    setStatus('Looking for faces in this frame…', true);
    const { faces } = await faceSession('frame', { image });
    if(!faces.length){
      setStatus('No face found in this frame to swap.');
      return;
    }
    const target = faces.length === 1 ? faces[0] : await pickFaceFromList(faces);
    if(!target){
      setStatus('Face swap cancelled.');
      return;
    }
    setStatus('Running face swap…', true);
    const url = await faceSession('swap', { index: target.index, ...settings });
    if(frames[index] !== frame || image !== frame.canvas.toDataURL('image/png')){
      setStatus('The target frame changed. Run face swap again on the current frame.');
      return;
    }
    showResultImage(url);
    pendingFaceFrame = { frame, index, image };
    applyResultBtn.disabled = false;
    resultHint.textContent = 'Face swap for frame F' + String(index).padStart(4, '0');
    setStatus('Face swap ready to review and apply.');
  } catch(error){
    setStatus('Face swap failed: ' + error.message);
  } finally {
    await faceSession('close').catch(() => {});
    faceSwapBusy = false;
    updateSelectedPanel();
  }
}

function showFaceBatchPreview(samples){
  const gallery = document.getElementById('faceBatchPreviewFrames');
  gallery.replaceChildren();
  for(const sample of samples){
    const row = document.createElement('div');
    row.className = 'face-preview-row';
    const label = document.createElement('strong');
    label.textContent = 'Frame F' + String(sample.index).padStart(4, '0');
    row.append(label);
    for(const [caption, url] of [['Before', sample.before], ['After', sample.after]]){
      const figure = document.createElement('figure');
      const text = document.createElement('figcaption');
      text.textContent = caption;
      figure.append(text);
      if(url){
        const img = document.createElement('img');
        img.src = url;
        img.alt = caption + ' ' + label.textContent;
        figure.append(img);
      } else {
        const note = document.createElement('p');
        note.textContent = sample.reason;
        figure.append(note);
      }
      row.append(figure);
    }
    gallery.append(row);
  }
  document.getElementById('faceBatchApply').disabled = !samples.some(sample => sample.after);
  return new Promise(resolve => {
    facePreview.returnValue = 'cancel';
    facePreview.addEventListener('close', () => resolve(facePreview.returnValue === 'apply'), { once: true });
    facePreview.showModal();
  });
}

async function runBatchFaceSwap(){
  const range = readBatchRange();
  if(!range || batchRunning || faceSwapBusy) return;
  const source = cachedFaceSource;
  const clipFrames = frames;
  const settings = faceBlendSettings();
  const undo = [];
  const samples = [];
  let locked = false;
  let approved = false;
  let skipped = 0;
  let uncertain = 0;
  let failed = 0;
  let failure = '';
  startBatch(range.count);
  faceSwapBtn.disabled = true;
  setBatchStatus('Loading face swap models…', true);

  async function processFrame(index){
    const before = clipFrames[index].canvas.toDataURL('image/png');
    const sample = { index, before };
    const detected = await faceSession('frame', { image: before });
    if(!locked && detected.faces.length && !batchCancelled){
      const choice = await pickFaceFromList(detected.faces, 'Lock onto the target face',
        'Choose the person to follow across this range.');
      if(!choice){
        batchCancelled = true;
        return sample;
      }
      await faceSession('lock', { index: choice.index });
      detected.index = choice.index;
      locked = true;
    }
    if(batchCancelled) return sample;
    if(detected.index === null){
      if(detected.facesFound){
        uncertain++;
        sample.reason = 'Identity uncertain. Frame skipped.';
      } else {
        skipped++;
        sample.reason = 'No face detected.';
      }
      markReview(index, detected.facesFound ? 'uncertain' : 'skipped');
    } else {
      sample.after = await faceSession('swap', { index: detected.index, ...settings });
    }
    return sample;
  }

  async function applySample(sample){
    if(!sample.after || batchCancelled || frames !== clipFrames) return;
    const image = await loadImage(sample.after);
    if(batchCancelled || frames !== clipFrames) return;
    undo.push(snapshotFrame(sample.index));
    drawOnFrame(sample.index, image, 'faceswap');
    markReview(sample.index, '');
  }

  try {
    if(!(await selectSwapSource(source))) batchCancelled = true;
    for(let index = range.a; index <= range.b && !batchCancelled && frames === clipFrames; index++){
      markWorking(index);
      setBatchStatus('Face swapping frame ' + index + ' (' + (index - range.a + 1) + ' of ' + range.count + ')…', true);
      try {
        const sample = await processFrame(index);
        if(batchCancelled || frames !== clipFrames) break;
        if(!approved){
          // Find the first swappable frame before collecting a consecutive preview.
          if(samples.length || sample.after) samples.push(sample);
          if(samples.length === 3 || (samples.length && index === range.b)){
            approved = await showFaceBatchPreview(samples);
            if(!approved){
              batchCancelled = true;
              break;
            }
            for(const preview of samples) await applySample(preview);
            samples.length = 0;
          }
        } else {
          await applySample(sample);
        }
      } catch(error){
        failure = error.message;
        failed++;
        markReview(index, 'failed');
        if(!undo.length && failed >= 3) break;
      }
      setBatchProgress(index - range.a + 1, range.count);
    }
    if(!approved && samples.length && !batchCancelled && !failure && frames === clipFrames){
      approved = await showFaceBatchPreview(samples);
      if(!approved) batchCancelled = true;
      for(const preview of samples) await applySample(preview);
    }
  } catch(error){
    failure = error.message;
  } finally {
    await faceSession('close').catch(() => {});
    const summary = [undo.length + ' swapped', skipped + ' without a face', uncertain + ' uncertain', failed + ' failed'];
    const status = (batchCancelled ? 'Stopped. ' : '') + summary.join(' · ') + '.';
    finishBatch(undo, status + (failure ? ' ' + failure : '') + (undo.length ? ' Click Undo to restore.' : ''));
  }
}
