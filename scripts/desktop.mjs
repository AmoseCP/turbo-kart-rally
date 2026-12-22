import { execFileSync } from 'node:child_process';
import { copyFile, mkdir, readFile, writeFile } from 'node:fs/promises';

if (process.platform !== 'darwin') throw new Error('Desktop packaging requires macOS.');
await import('./build.mjs');
const name = 'Turbo Kart Rally';
const app = `release/${name}.app`;
const root = `${app}/Contents`;
const run = (cmd, ...args) => execFileSync(cmd, args, { stdio: 'inherit' });
for (const dir of ['MacOS', 'Resources']) await mkdir(`${root}/${dir}`, { recursive: true });
for (const file of ['index.html', 'LICENSES.txt']) {
  await copyFile('dist/' + file, `${root}/Resources/${file}`);
}
const { version } = JSON.parse(await readFile('package.json', 'utf8'));
await writeFile(root + '/Info.plist', `<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>${name}</string>
<key>CFBundleIdentifier</key><string>com.amosecp.turbo-kart-rally</string>
<key>CFBundleExecutable</key><string>TurboKartRally</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>${version}</string>
<key>CFBundleVersion</key><string>${version}</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>`);
run('swiftc', '-module-cache-path', 'node_modules/.swift-cache', '-O', 'scripts/main.swift', '-o', root + '/MacOS/TurboKartRally');
run('codesign', '--force', '--sign', '-', app);
run('codesign', '--verify', '--strict', app);
console.log(app);
