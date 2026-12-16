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
  assert.equal(link.querySelector('img.branding-logo-img-light').getAttribute('src'), '/branding/logo?v=abc');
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

test('adds the dark logo as a second image', () => {
  const head = LOGO_META + '<meta name="branding-logo-dark" content="/branding/logo_dark?v=def">';
  const document = run(head, HEADER);
  const light = document.querySelector('a.branding-logo img.branding-logo-img-light');
  const dark = document.querySelector('a.branding-logo img.branding-logo-img-dark');

  assert.ok(light, 'light image present');
  assert.ok(dark, 'dark image present');
  assert.equal(light.getAttribute('src'), '/branding/logo?v=abc');
  assert.equal(dark.getAttribute('src'), '/branding/logo_dark?v=def');
});

test('inserts a text logo when there is no image', () => {
  const head =
    '<meta name="branding-logo-text" content="Synora">' +
    '<meta name="branding-logo-text-color" content="#1e293b">' +
    '<meta name="branding-logo-first-letter-color" content="#dc2626">';
  const document = run(head, HEADER);
  const link = document.querySelector('#header h1 > a.branding-logo');
  const text = link && link.querySelector('.branding-logo-text');

  assert.ok(text, 'text logo is inserted');
  assert.equal(text.querySelector('.branding-logo-first-letter').textContent, 'S');
  assert.equal(text.querySelector('.branding-logo-rest').textContent, 'ynora');
  assert.equal(text.style.color, 'rgb(30, 41, 59)');
  assert.equal(text.querySelector('.branding-logo-first-letter').style.color, 'rgb(220, 38, 38)');
});

test('marks the logo as centered when asked to', () => {
  const head = LOGO_META + '<meta name="branding-logo-position" content="center">';
  const document = run(head, HEADER);

  assert.ok(document.querySelector('a.branding-logo.branding-logo-center'));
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
  const body = HEADER + '<div id="quick-search"><form></form></div>';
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

test('switches the browser colour when the dark mode class is set', () => {
  const head = '<meta name="theme-color" content="#1e293b" data-branding-dark="#0f172a">';
  const dom = new JSDOM(`<!DOCTYPE html><html><head>${head}</head><body>${HEADER}</body></html>`, {
    runScripts: 'outside-only',
    url: 'https://example.test/projects'
  });
  dom.window.eval(source);
  dom.window.document.dispatchEvent(new dom.window.Event('DOMContentLoaded'));

  const meta = dom.window.document.querySelector('meta[name="theme-color"]');
  const light = meta.getAttribute('content');

  dom.window.document.documentElement.classList.add('dark-mode');
  dom.window.document.dispatchEvent(new dom.window.Event('redmine:color-scheme'));
  const dark = meta.getAttribute('content');

  assert.equal(light, '#1e293b');
  assert.equal(dark, '#0f172a');

  dom.window.document.documentElement.classList.remove('dark-mode');
  dom.window.document.dispatchEvent(new dom.window.Event('redmine:color-scheme'));
  assert.equal(meta.getAttribute('content'), light);
});
