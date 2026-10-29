// Preload for the legacy scraper: records its HTTP responses to a fixture
// directory, or replays them, so its output can serve as the Elixir parser's
// expected result. Club pages are not stored; they only feed discovered PDF links.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = process.env.FIXTURE_DIR;
const mode = process.env.FIXTURE_MODE;
if (!dir || !['record', 'replay'].includes(mode)) throw new Error('Set FIXTURE_DIR and FIXTURE_MODE=record|replay');

const manifestPath = join(dir, 'manifest.json');
const manifest = mode === 'replay' ? JSON.parse(readFileSync(manifestPath, 'utf8')) : {};
const realFetch = globalThis.fetch;

globalThis.fetch = async (input, options) => {
  const url = String(input);

  if (mode === 'replay') {
    if (!(url in manifest)) throw new Error(`No fixture for ${url}`);
    const file = manifest[url];
    return new Response(file === null ? '' : readFileSync(join(dir, file), 'utf8'));
  }

  const response = await realFetch(url, options);
  const body = await response.text();
  if (response.ok) {
    manifest[url] = url.includes('docs.google.com') ? fixtureName(url) : null;
    if (manifest[url]) writeFileSync(join(dir, manifest[url]), body);
    writeFileSync(manifestPath, `${JSON.stringify(manifest, null, 2)}\n`);
  }
  return new Response(body, { status: response.status, statusText: response.statusText });
};

function fixtureName(url) {
  const parsed = new URL(url);
  const sheet = parsed.pathname.split('/').find((part) => part.length > 20).slice(0, 16);
  return `${sheet}-gid${parsed.searchParams.get('gid')}.csv`;
}

mkdirSync(dir, { recursive: true });
