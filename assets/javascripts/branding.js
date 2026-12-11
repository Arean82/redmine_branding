/*
 * Branding – setzt das Logo vor den Seitentitel im Kopf.
 *
 * Adresse aus <meta name="branding-logo">, die dunkle Variante aus
 * <meta name="branding-logo-dark"> (vom Plugin ausgegeben). Themes, die das
 * Logo selbst darstellen, setzen data-branding-logo="theme" an <html> –
 * dann tut dieses Script nichts.
 */
(function () {
  'use strict';

  // Ziel des Logos: <meta name="branding-logo-link"> (Admin-Vorgabe bzw.
  // Benutzereinstellung), sonst Redmines Link zur Hauptseite
  function linkTarget() {
    var meta = document.querySelector('meta[name="branding-logo-link"]');
    if (meta && meta.content) {
      return { href: meta.content, label: meta.getAttribute('data-label') || '' };
    }
    var home = document.querySelector('#top-menu a.home');
    return { href: home ? home.href : '/', label: home ? home.textContent.trim() : '' };
  }

  function openInNewTab() {
    var meta = document.querySelector('meta[name="branding-logo-link-target"]');
    return !!meta && meta.content === '_blank';
  }

  // Hell/Dunkel ohne Skript: <picture> mit prefers-color-scheme
  function logoImage(url, darkUrl) {
    var image = document.createElement('img');
    image.src = url;
    image.alt = '';

    if (!darkUrl) {
      return image;
    }

    var picture = document.createElement('picture');
    var source = document.createElement('source');
    source.srcset = darkUrl;
    source.media = '(prefers-color-scheme: dark)';
    picture.appendChild(source);
    picture.appendChild(image);
    return picture;
  }

  function createLogo(url, darkUrl, className) {
    var target = linkTarget();
    var link = document.createElement('a');
    link.className = className;
    link.href = target.href;
    if (target.label) {
      link.setAttribute('aria-label', target.label);
    }
    if (openInNewTab()) {
      link.setAttribute('target', '_blank');
      link.setAttribute('rel', 'noopener');
    }

    var image = logoImage(url, darkUrl);
    image.addEventListener('error', function () {
      link.remove();
    });
    link.appendChild(image);
    return link;
  }

  // Desktop: im Seitentitel vor Brotkrumen/Projektnamen.
  // Mobil blendet Redmine den Seitentitel aus; dort steht ein zweites Logo
  // vor der Projektauswahl (#quick-search). branding.css zeigt je Breite eins.
  function insertLogo() {
    if (document.documentElement.getAttribute('data-branding-logo') === 'theme') {
      return;
    }

    var meta = document.querySelector('meta[name="branding-logo"]');
    var darkMeta = document.querySelector('meta[name="branding-logo-dark"]');
    var header = document.getElementById('header');
    if (!meta || !meta.content || !header || header.querySelector('.branding-logo')) {
      return;
    }

    var darkUrl = darkMeta ? darkMeta.content : null;
    var title = header.querySelector('h1');
    if (title) {
      title.insertBefore(createLogo(meta.content, darkUrl, 'branding-logo'), title.firstChild);
    } else {
      header.insertBefore(createLogo(meta.content, darkUrl, 'branding-logo'), header.firstChild);
    }

    var quickSearch = document.getElementById('quick-search');
    if (quickSearch) {
      quickSearch.insertBefore(createLogo(meta.content, darkUrl, 'branding-logo branding-logo-mobile'), quickSearch.firstChild);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', insertLogo);
  } else {
    insertLogo();
  }
})();
