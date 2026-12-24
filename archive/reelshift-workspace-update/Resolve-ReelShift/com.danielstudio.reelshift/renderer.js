const mode = document.querySelector('#mode');
const hint = document.querySelector('#hint');
const descriptions = {
  frame: 'Export the visible frame at the playhead as a PNG.',
  clip: 'Render the timeline range occupied by the clip at the playhead.',
  timeline: 'Render the entire active timeline as one video.',
  source: 'Send the original file for the clip at the playhead.'
};
function updateHint() {
  hint.textContent = descriptions[mode.value];
}
mode.addEventListener('change', updateHint);
updateHint();
const buttons = [...document.querySelectorAll('button')];
const status = document.querySelector('#status');
window.reelshift.onProgress(message => { status.textContent = message; });
for (const button of buttons) {
  button.addEventListener('click', async () => {
    for (const control of [...buttons, mode]) control.disabled = true;
    status.textContent = 'Working…';
    try {
      status.textContent = await (button.id === 'send' ? window.reelshift.send(mode.value) : window.reelshift.import());
    } catch (error) {
      status.textContent = error.message.replace(/^Error invoking remote method .*?: Error: /, '');
    } finally {
      for (const control of [...buttons, mode]) control.disabled = false;
    }
  });
}
