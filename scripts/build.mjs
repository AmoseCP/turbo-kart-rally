import { build } from 'esbuild';
import { mkdir, readFile, writeFile } from 'node:fs/promises';

const read = path => readFile(path, 'utf8');
const { outputFiles } = await build({
  entryPoints: ['src/main.js', '@fontsource/lilita-one/latin-400.css',
    '@fontsource/nunito/latin-700.css', '@fontsource/nunito/latin-900.css', 'src/styles.css'],
  bundle: true, format: 'esm', minify: true, write: false, outdir: 'dist',
  loader: { '.woff': 'dataurl', '.woff2': 'dataurl' },
});
const css = outputFiles.filter(f => f.path.endsWith('.css')).map(f => f.text).join('\n');
const js = outputFiles.find(f => f.path.endsWith('/main.js')).text;
const html = (await read('index.html'))
  .replace(/ *<link [^>]*fonts\.googleapis\.com[^>]*>\n/g, '')
  .replace(/<link rel="stylesheet"[^>]*>/, () => `<style>${css}</style>`)
  .replace(/<script type="importmap">[\s\S]*?<\/script>/, '')
  .replace('<script type="module" src="src/main.js"></script>', () => `<script type="module">${js}</script>`);
const licenses = await Promise.all(['three', '@fontsource/lilita-one', '@fontsource/nunito'].map(
  async pkg => pkg + '\n' + await read('node_modules/' + pkg + '/LICENSE')
));
await mkdir('dist', { recursive: true });
await writeFile('dist/index.html', html);
await writeFile('dist/LICENSES.txt', [await read('LICENSE'), ...licenses].join('\n\n'));
