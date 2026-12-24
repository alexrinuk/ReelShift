const { spawn } = require('child_process');
const { createInterface } = require('readline');
const path = require('path');

module.exports = function registerFaceSwap(ipcMain) {
  const workers = new Map();
  ipcMain.handle('face-swap:session', async ({ sender }, command, payload) => {
    if (command === 'close') {
      workers.get(sender)?.kill();
      workers.delete(sender);
      return;
    }
    let worker = workers.get(sender);
    if (!worker) {
      const python = process.env.FRAMEBENCH_PYTHON || '/Library/Frameworks/Python.framework/Versions/3.12/bin/python3';
      const proc = spawn(python, ['-u', path.join(__dirname, 'python', 'face_swap_session.py')]);
      let pending;
      let stderr = '';
      proc.stderr.on('data', chunk => { stderr = (stderr + chunk).slice(-3000); });
      const finish = (error, result) => {
        if (!pending) return;
        const { resolve, reject, timer } = pending;
        pending = null;
        clearTimeout(timer);
        if (error) reject(new Error(error));
        else resolve(result);
      };
      const closed = message => {
        if (workers.get(sender) === worker) workers.delete(sender);
        finish(message);
      };
      const kill = () => proc.kill();
      proc.once('error', error => closed(error.message));
      const onDestroyed = () => kill();
      sender.once('destroyed', onDestroyed);
      proc.once('close', () => {
        sender.removeListener('destroyed', onDestroyed);
        closed(stderr.trim() || 'Face swap worker stopped.');
      });
      createInterface({ input: proc.stdout }).on('line', line => {
        try {
          const response = JSON.parse(line);
          finish(response.error, response.result);
        } catch {
          finish('Face swap worker returned an invalid response.');
          kill();
        }
      });
      worker = {
        kill,
        request(request) {
          if (pending) throw new Error('Face swap is already processing a frame.');
          return new Promise((resolve, reject) => {
            const timer = setTimeout(() => {
              finish('Face swap timed out.');
              kill();
            }, 90000);
            pending = { resolve, reject, timer };
            proc.stdin.write(JSON.stringify(request) + '\n', error => {
              if (error) finish(error.message);
            });
          });
        }
      };
      proc.stdin.on('error', error => finish(error.message));
      workers.set(sender, worker);
    }
    return worker.request({ command, ...payload });
  });
};
