// Use the native macOS ZIP extractor with the pinned Electron Packager.
// The older JavaScript extractor can exit silently before finishing on the
// owner's Mac (Darwin 27.2 / Node 24.16). Scope the substitution to this
// process, and only extract the official ZIP matching Electron's checksum.
'use strict';
const fs = require('node:fs');
const path = require('node:path');
const { createHash } = require('node:crypto');
const { execFileSync } = require('node:child_process');
const { createRequire } = require('node:module');

const appDir = path.resolve(__dirname, '..', 'app');
const appRequire = createRequire(path.join(appDir, 'package.json'));
const manifest = appRequire('./package.json');
const electronVersion = manifest.devDependencies.electron;
const packagerVersion = manifest.devDependencies['electron-packager'];
if (process.platform !== 'darwin' || process.arch !== 'arm64') {
  throw new Error('Apple Silicon macOS with native arm64 Node is required.');
}
if (appRequire('electron-packager/package.json').version !== packagerVersion) {
  throw new Error('Installed Electron Packager differs from the locked version; run npm ci.');
}
const checksums = JSON.parse(fs.readFileSync(path.join(appDir, 'node_modules', 'electron', 'checksums.json'), 'utf8'));
const zipName = `electron-v${electronVersion}-darwin-arm64.zip`;
const expected = checksums[zipName];
if (!/^[a-f0-9]{64}$/.test(expected || '')) throw new Error('Missing official Electron ZIP checksum.');

const packagerEntry = appRequire.resolve('electron-packager');
const packagerRequire = createRequire(packagerEntry);
const extractor = packagerRequire.resolve('extract-zip');
packagerRequire(extractor);
require.cache[extractor].exports = async (zip, options) => {
  if (path.basename(zip) !== zipName) throw new Error('Unexpected Electron ZIP: ' + zip);
  const actual = createHash('sha256').update(fs.readFileSync(zip)).digest('hex');
  if (actual !== expected) throw new Error('Electron ZIP SHA256 check failed.');
  execFileSync('/usr/bin/ditto', ['-x', '-k', zip, options.dir], { stdio: 'inherit' });
  if (!fs.existsSync(path.join(options.dir, 'Electron.app', 'Contents', 'Info.plist'))) {
    throw new Error('Native extraction did not produce Electron.app.');
  }
};

process.chdir(appDir);
process.exitCode = 1;
let finished = false;
process.on('beforeExit', () => {
  if (!finished) console.error('Packaging terminated prematurely without producing a verified application.');
});
appRequire('electron-packager')({
  dir: '.',
  name: 'ReelShift',
  platform: 'darwin',
  arch: 'arm64',
  electronVersion,
  out: '../release',
  overwrite: true,
  icon: '../electron.icns',
  appBundleId: 'com.electron.frame-bench',
  prune: true
}).then(result => {
  const candidate = path.resolve(appDir, '../release/ReelShift-darwin-arm64/ReelShift.app');
  const plist = path.join(candidate, 'Contents', 'Info.plist');
  if (!result.length || !fs.existsSync(plist)) throw new Error('Package did not produce ReelShift.app.');
  const id = execFileSync('/usr/bin/plutil', ['-extract', 'CFBundleIdentifier', 'raw', '-o', '-', plist], {encoding:'utf8'}).trim();
  if (id !== 'com.electron.frame-bench') throw new Error('Unexpected application bundle identifier: ' + id);
  fs.accessSync(path.join(candidate, 'Contents', 'MacOS', 'ReelShift'), fs.constants.X_OK);
  finished = true;
  console.log(result);
  process.exitCode = 0;
}).catch(error => {
  finished = true;
  console.error(error);
});
