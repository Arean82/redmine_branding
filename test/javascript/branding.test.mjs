import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { JSDOM } from 'jsdom';

const source = readFileSync(new URL('../../assets/javascripts/branding.js', import.meta.url), 'utf8');

function run(headHtml, bodyHtml, { theme = false } = {}) {
  const html = `<!DOCTYPE html>
<html${theme ? ' data-branding-logo="theme"' : ''}>
<head><meta charset="utf-8">${headHtml}</head>
<body>${bodyHtml}</body></html>`;

  const dom = new JSDOM(html, { runScripts: 'outside-only', url: 'https://example.test/projects' });
  dom.window.eval(source);
  dom.window.document.dispatchEvent(new dom.window.Event('DOMContentLoaded'));
  return dom.window.document;
}

const LOGO_META = '<meta name="branding-logo" content="/branding/logo?v=abc">';
const HEADER = '<div id="header"><h1><span class="current-project">Demo</span></h1></div>';

test('inserts the logo before the page title', () => {
  const document = run(LOGO_META, HEADER);
  const link = document.querySelector('#header h1 > a.branding-logo');

  assert.ok(link, 'link is inserted');
  assert.equal(link.getAttribute('href'), '/');
  assert.equal(link.querySelector('img').getAttribute('src'), '/branding/logo?v=abc');
});

test('uses the link target and label from the meta tags', () => {
  const head =
    LOGO_META +
    '<meta name="branding-logo-link" content="https://intranet.example.test/" data-label="Intranet">';
  const document = run(head, HEADER);
  const link = document.querySelector('a.branding-logo');

  assert.equal(link.getAttribute('href'), 'https://intranet.example.test/');
  assert.equal(link.getAttribute('aria-label'), 'Intranet');
});

test('opens the logo in a new tab when asked to', () => {
  const head = LOGO_META + '<meta name="branding-logo-link-target" content="_blank">';
  const document = run(head, HEADER);
  const link = document.querySelector('a.branding-logo');

  assert.equal(link.getAttribute('target'), '_blank');
  assert.equal(link.getAttribute('rel'), 'noopener');
});

test('adds the dark logo as a picture source', () => {
  const head = LOGO_META + '<meta name="branding-logo-dark" content="/branding/logo_dark?v=def">';
  const document = run(head, HEADER);
  const picture = document.querySelector('a.branding-logo picture');
  const source = picture && picture.querySelector('source');

  assert.ok(picture, 'picture is used');
  assert.equal(source.getAttribute('srcset'), '/branding/logo_dark?v=def');
  assert.match(source.getAttribute('media'), /prefers-color-scheme/);
  assert.equal(picture.querySelector('img').getAttribute('src'), '/branding/logo?v=abc');
});

test('does nothing when the theme renders the logo itself', () => {
  const document = run(LOGO_META, HEADER, { theme: true });

  assert.equal(document.querySelector('.branding-logo'), null);
});

test('does nothing without a logo meta tag', () => {
  const document = run('', HEADER);

  assert.equal(document.querySelector('.branding-logo'), null);
});

test('inserts the mobile logo into the quick search', () => {
  const body = HEADER.replace('</div>', '</div>') + '<div id="quick-search"><form></form></div>';
  const document = run(LOGO_META, body);
  const mobile = document.querySelector('#quick-search > a.branding-logo-mobile');

  assert.ok(mobile, 'mobile logo is inserted');
  assert.ok(mobile.classList.contains('branding-logo'));
});

test('does not insert twice', () => {
  const document = run(LOGO_META, HEADER);
  document.dispatchEvent(new document.defaultView.Event('DOMContentLoaded'));
  assert.equal(document.querySelectorAll('#header .branding-logo').length, 1);
});
