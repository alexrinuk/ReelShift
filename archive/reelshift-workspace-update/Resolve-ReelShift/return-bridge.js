const http = require('node:http');
const os = require('node:os');
const path = require('node:path');
const fs = require('node:fs/promises');
const { createHash, randomBytes } = require('node:crypto');

const mediaDirectory = path.join(os.homedir(), 'Library', 'Application Support', 'ReelShift Returns');
const endpoint = path.join(mediaDirectory, 'resolve-endpoint');

function originFile(source) {
  const hash = createHash('sha256').update(source).digest('hex');
  return path.join(mediaDirectory, 'origin-' + hash + '.json');
}

async function saveOrigin(source, origin) {
  await fs.mkdir(mediaDirectory, { recursive: true, mode: 0o700 });
  await fs.writeFile(originFile(source), JSON.stringify(origin), { mode: 0o600 });
}

async function loadOrigin(source) {
  if (typeof source !== 'string') return null;
  try {
    return JSON.parse(await fs.readFile(originFile(source), 'utf8'));
  } catch (error) {
    if (error.code !== 'ENOENT') console.warn('Could not read the original Resolve position:', error);
    return null;
  }
}

async function reserveOutput(extension) {
  await fs.mkdir(mediaDirectory, { recursive: true, mode: 0o700 });
  const folder = await fs.mkdtemp(path.join(mediaDirectory, 'return-'));
  return path.join(folder, 'ReelShift Edit.' + extension);
}

async function sendResult(payload) {
  let socketPath;
  try {
    socketPath = await fs.readFile(endpoint, 'utf8');
  } catch (error) {
    if (error.code !== 'ENOENT') throw error;
    throw new Error('Open Workspace → Workflow Integrations → ReelShift in Resolve and try again.');
  }
  return new Promise((resolve, reject) => {
    const request = http.request({ socketPath, method: 'POST', path: '/' }, response => {
      let body = '';
      response.setEncoding('utf8');
      response.on('data', chunk => { body += chunk; });
      response.on('error', reject);
      response.on('end', () => {
        try {
          const result = JSON.parse(body);
          if (!result.ok) throw new Error(result.message);
          resolve(result.message);
        } catch (error) {
          reject(error);
        }
      });
    });
    request.on('error', error => {
      if (['ENOENT', 'ECONNREFUSED'].includes(error.code)) {
        reject(new Error('Open Workspace → Workflow Integrations → ReelShift in Resolve and try again.'));
      } else {
        reject(error);
      }
    });
    request.end(JSON.stringify(payload));
  });
}

async function startReceiver(importResult) {
  await fs.mkdir(mediaDirectory, { recursive: true, mode: 0o700 });
  const socketPath = path.join(os.tmpdir(), 'rs-' + randomBytes(4).toString('hex'));
  const server = http.createServer(async (request, response) => {
    try {
      if (request.method !== 'POST') throw new Error('Invalid Resolve return request.');
      let body = '';
      for await (const chunk of request) {
        body += chunk;
        if (body.length > 16384) throw new Error('Invalid Resolve return request.');
      }
      const payload = JSON.parse(body);
      const output = await fs.realpath(payload.output);
      if (path.dirname(path.dirname(output)) !== await fs.realpath(mediaDirectory) ||
          !path.basename(path.dirname(output)).startsWith('return-') ||
          !/^ReelShift Edit\.(mp4|mov|png)$/.test(path.basename(output)) ||
          !(await fs.stat(output)).isFile()) {
        throw new Error('Invalid ReelShift output.');
      }
      const message = await importResult({ ...payload, output });
      response.end(JSON.stringify({ ok: true, message }));
    } catch (error) {
      response.end(JSON.stringify({ ok: false, message: error.message }));
    }
  });
  await new Promise((resolve, reject) => {
    server.once('error', reject);
    server.listen(socketPath, resolve);
  });
  try {
    await fs.chmod(socketPath, 0o600);
    const registration = endpoint + '-' + path.basename(socketPath);
    await fs.writeFile(registration, socketPath, { mode: 0o600 });
    await fs.rename(registration, endpoint);
    return server;
  } catch (error) {
    server.close();
    throw error;
  }
}

module.exports = { reserveOutput, sendResult, startReceiver, saveOrigin, loadOrigin };
