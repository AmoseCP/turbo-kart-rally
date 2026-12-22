import './build.mjs';
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { chmod, copyFile, mkdir, mkdtemp, readFile, rename, rm, writeFile } from 'node:fs/promises';
import { resolve } from 'node:path';

const version = '45.8.2';
const targets = {
  win32: '995589212d0daceb6e37e828dcc565765c343aba9bf2b7acbc4f912c8b1be3b3',
  linux: 'fac4e412c83c71d4fe78c098aba46486db84e76e7511bce28dfe914ee2c737a3',
};
const cache = 'node_modules/.electron-cache';
await mkdir(cache, { recursive: true });
await mkdir('release', { recursive: true });
const run = (cmd, args, cwd) => execFileSync(cmd, args, { cwd, stdio: 'inherit' });
const pkg = JSON.parse(await readFile('package.json', 'utf8'));

for (const [platform, hash] of Object.entries(targets)) {
  const file = `electron-v${version}-${platform}-x64.zip`;
  const archive = resolve(cache, file);
  const valid = async () => {
    const data = await readFile(archive).catch(err => {
      if (err.code !== 'ENOENT') throw err;
    });
    return data && createHash('sha256').update(data).digest('hex') === hash;
  };
  if (!await valid()) {
    run('curl', ['-fL', '--retry', '2', '-o', archive,
      `https://github.com/electron/electron/releases/download/v${version}/${file}`]);
    if (!await valid()) throw new Error('SHA-256 mismatch: ' + file);
  }

  const win = platform === 'win32';
  const name = 'TurboKartRally-' + (win ? 'Windows' : 'Linux') + '-x64';
  const ext = win ? '.zip' : '.tar.gz';
  const stage = await mkdtemp('release/.build-');
  try {
    const dir = stage + '/' + name;
    const app = dir + '/resources/app';
    await mkdir(app, { recursive: true });
    run('unzip', ['-q', archive, '-x', 'resources/default_app.asar'], dir);
    const suffix = win ? '.exe' : '';
    const binary = dir + '/TurboKartRally' + suffix;
    await rename(dir + '/electron' + suffix, binary);
    if (!win) await chmod(binary, 0o755);
    await writeFile(app + '/package.json', JSON.stringify({
      name: pkg.name, productName: 'Turbo Kart Rally', version: pkg.version, main: 'electron.cjs',
    }));
    await copyFile('scripts/electron.cjs', app + '/electron.cjs');
    for (const asset of ['index.html', 'LICENSES.txt']) await copyFile('dist/' + asset, app + '/' + asset);
    await copyFile('docs/handheld.md', dir + '/README.txt');
    if (win) run('zip', ['-q', '-r', name + ext, name], stage);
    else run('tar', ['-czf', name + ext, name], stage);
    await rename(stage + '/' + name + ext, 'release/' + name + ext);
    console.log('Built release/' + name + ext);
  } finally {
    await rm(stage, { recursive: true });
  }
}
