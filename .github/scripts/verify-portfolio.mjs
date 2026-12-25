/**
 * Automated CI Integrity & Design-Engineering Gate
 * Validates HTML structure, local assets, internal anchors, merge markers,
 * and Emil Kowalski motion/accessibility tokens before deployment.
 */
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const REQUIRED_FILES = [
  'index.html',
  'style.css',
  'ambient.css',
  'script.js',
  'ambient.js',
  '.nojekyll',
];

const errors = [];

function fail(msg) {
  errors.push(msg);
}

// 1. Check required files exist and have no Git conflict markers
for (const rel of REQUIRED_FILES) {
  const full = path.join(ROOT, rel);
  if (!fs.existsSync(full)) {
    fail(`Missing required file: ${rel}`);
    continue;
  }
  const stat = fs.statSync(full);
  if (rel !== '.nojekyll' && stat.size === 0) {
    fail(`Required file is empty: ${rel}`);
  }
  if (/\.(html|css|js|mjs)$/.test(rel)) {
    const content = fs.readFileSync(full, 'utf8');
    if (/^(<{7}|={7}|>{7})\s/m.test(content)) {
      fail(`Git merge conflict marker detected in ${rel}`);
    }
  }
}

const htmlPath = path.join(ROOT, 'index.html');
const cssPath = path.join(ROOT, 'style.css');
const ambientCssPath = path.join(ROOT, 'ambient.css');

if (fs.existsSync(htmlPath) && fs.existsSync(cssPath) && fs.existsSync(ambientCssPath)) {
  const html = fs.readFileSync(htmlPath, 'utf8');
  const css = fs.readFileSync(cssPath, 'utf8') + '\n' + fs.readFileSync(ambientCssPath, 'utf8');

  // 2. Validate essential metadata
  if (!/<meta\s+name=["']viewport["']/i.test(html)) {
    fail('index.html is missing <meta name="viewport">');
  }
  if (!/<title>.+<\/title>/i.test(html)) {
    fail('index.html is missing a non-empty <title>');
  }

  // 3. Validate all local src/href assets exist on disk
  const assetAttrRegex = /\b(?:src|href)=["']([^"'#?]+)(?:[?#][^"']*)?["']/gi;
  let match;
  while ((match = assetAttrRegex.exec(html)) !== null) {
    const ref = match[1].trim();
    if (
      !ref ||
      ref.startsWith('http://') ||
      ref.startsWith('https://') ||
      ref.startsWith('mailto:') ||
      ref.startsWith('tel:') ||
      ref.startsWith('data:')
    ) {
      continue;
    }
    const targetPath = path.join(ROOT, decodeURIComponent(ref));
    if (!fs.existsSync(targetPath)) {
      fail(`Broken local asset reference in index.html: "${ref}" does not exist`);
    }
  }

  // 4. Validate all internal #anchor links resolve to an existing id="..."
  const ids = new Set();
  const idRegex = /\bid=["']([^"']+)["']/gi;
  while ((match = idRegex.exec(html)) !== null) {
    ids.add(match[1]);
  }

  const anchorRegex = /\bhref=["']#([^"']+)["']/gi;
  while ((match = anchorRegex.exec(html)) !== null) {
    const targetId = match[1];
    if (!ids.has(targetId)) {
      fail(`Broken internal anchor link "#${targetId}" — no matching id="${targetId}" in index.html`);
    }
  }

  // 5. Validate Emil Kowalski design-engineering guardrails
  if (/transition\s*:\s*all\b/i.test(css)) {
    fail('CSS contains forbidden "transition: all" — animate explicit properties only');
  }
  if (!/--ease-out\s*:\s*cubic-bezier\(/i.test(css)) {
    fail('CSS is missing custom --ease-out cubic-bezier token');
  }
  if (!/--ease-in-out\s*:\s*cubic-bezier\(/i.test(css)) {
    fail('CSS is missing custom --ease-in-out cubic-bezier token');
  }
  if (!/@media\s*\(\s*prefers-reduced-motion\s*:\s*reduce\s*\)/i.test(css)) {
    fail('CSS is missing mandatory @media (prefers-reduced-motion: reduce) accessibility block');
  }
  if (!/@media\s*\(\s*hover\s*:\s*hover\s*\)\s*and\s*\(\s*pointer\s*:\s*fine\s*\)/i.test(css)) {
    fail('CSS is missing @media (hover: hover) and (pointer: fine) touch-device hover guard');
  }
}

if (errors.length > 0) {
  console.error('CI Validation Failed:');
  for (const err of errors) {
    console.error(`  - ${err}`);
  }
  process.exit(1);
}

console.log('CI Validation Passed: HTML, local assets, anchors, and Emil Kowalski motion guardrails verified.');
