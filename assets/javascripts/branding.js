/*
 * Branding – setzt das Logo vor den Seitentitel im Kopf.
 *
 * Bild-Logo aus <meta name="branding-logo"> (dunkle Variante aus
 * <meta name="branding-logo-dark">), Text-Logo aus
 * <meta name="branding-logo-text">. Themes, die das Logo selbst darstellen,
 * setzen data-branding-logo="theme" an <html> – dann tut dieses Script nichts.
 */
(function () {
  'use strict';

  function meta(name) {
    return document.querySelector('meta[name="' + name + '"]');
  }

  // Ziel des Logos: <meta name="branding-logo-link"> (Admin-Vorgabe bzw.
  // Benutzereinstellung), sonst Redmines Link zur Hauptseite
  function linkTarget() {
    var link = meta('branding-logo-link');
    if (link && link.content) {
      return { href: link.content, label: link.getAttribute('data-label') || '' };
    }
    var home = document.querySelector('#top-menu a.home');
    return { href: home ? home.href : '/', label: home ? home.textContent.trim() : '' };
  }

  function openInNewTab() {
    var target = meta('branding-logo-link-target');
    return !!target && target.content === '_blank';
  }

  function centerPosition() {
    var position = meta('branding-logo-position');
    return !!position && position.content === 'center';
  }

  function imageLogo(lightUrl, darkUrl) {
    var fragment = document.createDocumentFragment();
    var light = document.createElement('img');
    light.src = lightUrl;
    light.alt = '';
    light.className = 'branding-logo-img branding-logo-img-light';
    fragment.appendChild(light);

    if (darkUrl) {
      var dark = document.createElement('img');
      dark.src = darkUrl;
      dark.alt = '';
      dark.className = 'branding-logo-img branding-logo-img-dark';
      fragment.appendChild(dark);
    }
    return fragment;
  }

  function textLogo() {
    var metaText = meta('branding-logo-text');
    if (!metaText || !metaText.content) {
      return null;
    }

    var text = metaText.content;
    var color = meta('branding-logo-text-color');
    var firstColor = meta('branding-logo-first-letter-color');

    var wrapper = document.createElement('span');
    wrapper.className = 'branding-logo-text';
    if (color && color.content) {
      wrapper.style.color = color.content;
    }

    var first = document.createElement('span');
    first.className = 'branding-logo-first-letter';
    first.textContent = text.slice(0, 1);
    if (firstColor && firstColor.content) {
      first.style.color = firstColor.content;
    }

    var rest = document.createElement('span');
    rest.className = 'branding-logo-rest';
    rest.textContent = text.slice(1);

    wrapper.appendChild(first);
    wrapper.appendChild(rest);
    return wrapper;
  }

  function createLogo(className) {
    var logoMeta = meta('branding-logo');
    var content;
    var isImage = !!(logoMeta && logoMeta.content);

    if (isImage) {
      var darkMeta = meta('branding-logo-dark');
      content = imageLogo(logoMeta.content, darkMeta ? darkMeta.content : null);
    } else {
      content = textLogo();
      if (!content) {
        return null;
      }
    }

    var target = linkTarget();
    var link = document.createElement('a');
    link.className = className + (centerPosition() ? ' branding-logo-center' : '');
    link.href = target.href;
    if (target.label) {
      link.setAttribute('aria-label', target.label);
    }
    if (openInNewTab()) {
      link.setAttribute('target', '_blank');
      link.setAttribute('rel', 'noopener');
    }

    var image = isImage ? content.querySelector('img') : null;
    if (image) {
      image.addEventListener('error', function () {
        link.remove();
      });
    }

    link.appendChild(content);
    return link;
  }

  // Desktop: im Seitentitel vor Brotkrumen/Projektnamen.
  // Mobil blendet Redmine den Seitentitel aus; dort steht ein zweites Logo
  // vor der Projektauswahl (#quick-search). branding.css zeigt je Breite eins.
  function insertLogo() {
    if (document.documentElement.getAttribute('data-branding-logo') === 'theme') {
      return;
    }

    var header = document.getElementById('header');
    if (!header || header.querySelector('.branding-logo')) {
      return;
    }

    var title = header.querySelector('h1');
    var desktop = createLogo('branding-logo');
    if (desktop) {
      if (title) {
        title.insertBefore(desktop, title.firstChild);
      } else {
        header.insertBefore(desktop, header.firstChild);
      }
    }

    var quickSearch = document.getElementById('quick-search');
    var mobile = createLogo('branding-logo branding-logo-mobile');
    if (quickSearch && mobile) {
      quickSearch.insertBefore(mobile, quickSearch.firstChild);
    }
  }

  // --- Browserleiste (theme-color) auch beim Dunkelmodus-Schalter ----------
  // Das helle Meta trägt die dunkle Farbe als data-branding-dark; hier wird
  // ausgetauscht, sobald html.dark-mode gesetzt oder entfernt wird – so
  // reagiert die Farbe auch auf eine Erweiterung, die nur die Klasse setzt.
  function isDarkScheme() {
    if (document.documentElement.classList.contains('dark-mode')) {
      return true;
    }
    return !!(window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches);
  }

  function applyThemeColor() {
    var colorMeta = document.querySelector('meta[name="theme-color"][data-branding-dark]');
    if (!colorMeta) {
      return;
    }
    var dark = isDarkScheme();
    var value = dark ? colorMeta.getAttribute('data-branding-dark') : colorMeta.getAttribute('data-branding-light');
    if (value) {
      colorMeta.setAttribute('content', value);
    }
  }

  function watchThemeColor() {
    var colorMeta = document.querySelector('meta[name="theme-color"][data-branding-dark]');
    if (!colorMeta) {
      return;
    }
    colorMeta.setAttribute('data-branding-light', colorMeta.content);
    applyThemeColor();

    if (window.matchMedia) {
      var media = window.matchMedia('(prefers-color-scheme: dark)');
      if (media.addEventListener) {
        media.addEventListener('change', applyThemeColor);
      }
    }
    document.addEventListener('redmine:color-scheme', applyThemeColor);
    if (window.MutationObserver) {
      new MutationObserver(applyThemeColor).observe(document.documentElement, {
        attributes: true,
        attributeFilter: ['class']
      });
    }
  }

  function start() {
    insertLogo();
    watchThemeColor();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', start);
  } else {
    start();
  }
})();
