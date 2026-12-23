/**
 * WYCIWYG : on montre un élément de la page, on écrit, l'agent le lit en direct. Site en développement seulement.
 * Sans dépendance. Réglages facultatifs sur la balise script : data-url (adresse des commentaires ; par défaut
 * « retours » à côté de ce fichier) et data-csrf (jeton de l'application, renvoyé dans X-CSRF-Token).
 */
(() => {
  'use strict';
  if (window.wyciwyg) return; // script rejoué par une navigation sans rechargement
  window.wyciwyg = true;
  const { src, dataset } = document.currentScript;
  const URL_RETOURS = dataset.url || new URL('retours', src).href;
  const hote = document.createElement('div');
  hote.id = 'wyciwyg';
  hote.popover = 'manual'; // au-dessus de tout, quel que soit le z-index de la page
  const ombre = hote.attachShadow({ mode: 'open' });
  const styles = new CSSStyleSheet(); // une balise style serait refusée par une CSP stricte
  styles.replaceSync(`
    :host{all:initial!important}
    *{box-sizing:border-box}
    [hidden]{display:none!important}
    #bulle,#panneau{position:fixed;right:16px;bottom:16px;z-index:4;font:16px/1.4 system-ui,sans-serif;color:#1d1d1b}
    #bulle{display:grid;place-items:center;width:44px;height:44px;padding:0;border:2px solid #fff;border-radius:50%;background:#1d1d1b;color:#fff;cursor:pointer;box-shadow:0 2px 10px #0005}
    #panneau{width:min(340px,calc(100vw - 32px));padding:12px;background:#fff;border:1px solid #bbb;border-radius:10px;box-shadow:0 6px 30px #0004}
    #voile{position:fixed;inset:0;z-index:3;cursor:crosshair}
    #vise{position:fixed;z-index:1;border:2px solid #d6006c;background:#d6006c1a;pointer-events:none}
    #aide{position:fixed;top:8px;left:50%;transform:translateX(-50%);width:max-content;max-width:calc(100vw - 16px);padding:6px 12px;border-radius:6px;background:#1d1d1b;color:#fff;font:16px system-ui,sans-serif}
    #pret{position:fixed;right:72px;bottom:16px;z-index:2}
    #cible{display:block;margin:0 0 8px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
    textarea{width:100%;min-height:90px;padding:8px;border:1px solid #767676;border-radius:6px;background:#fff;color:inherit;font:inherit}
    #gestes{display:flex;gap:8px;margin-top:8px}
    #gestes button,#pret{min-height:44px;padding:0 12px;border:1px solid #1d1d1b;border-radius:6px;background:#fff;color:#1d1d1b;font:16px system-ui,sans-serif;cursor:pointer}
    #gestes #envoyer{margin-left:auto;background:#1d1d1b;color:#fff}
    button:focus-visible,textarea:focus-visible{outline:3px solid #d6006c;outline-offset:2px}
    #dit{margin:0}
    #dit:not(:empty){margin-top:8px}`);
  ombre.adoptedStyleSheets = [styles];
  ombre.innerHTML = `
  <button id="bulle" type="button" aria-label="Commenter cet écran" title="Commenter cet écran">
    <svg width="22" height="22" viewBox="0 0 24 24" fill="currentColor" aria-hidden="true"><path d="M20 2H4a2 2 0 0 0-2 2v18l4-4h14a2 2 0 0 0 2-2V4a2 2 0 0 0-2-2z"/></svg></button>
  <button id="pret" type="button" hidden>Modification prête : recharger</button>
  <div id="vise" hidden></div>
  <div id="voile" hidden><div id="aide">Cliquez sur l'élément à commenter. Échap : toute la page</div></div>
  <form id="panneau" hidden>
    <label id="cible" for="commentaire"></label>
    <textarea id="commentaire" maxlength="3000" required></textarea>
    <div id="gestes"><button id="fermer" type="button">Fermer</button><button id="viser" type="button">Viser</button><button id="envoyer">Envoyer</button></div>
    <p id="dit" role="status"></p>
  </form>`;
  const $ = (id) => ombre.getElementById(id);

  // Une fenêtre modale rend le reste de la page inerte : la bulle y entre avec elle. Elle revient aussi quand
  // l'application remplace le contenu de la page. Un popover déplacé se ferme : il est rouvert à chaque fois.
  function placer() {
    const parent = [...document.querySelectorAll('dialog:modal')].pop() || document.body;
    if (!parent || hote.parentElement === parent) return;
    parent.append(hote);
    hote.showPopover();
  }
  placer();
  new MutationObserver(placer).observe(document.documentElement, { subtree: true, childList: true, attributeFilter: ['open'] });
  // Les raccourcis clavier et les fermetures « au clic dehors » de la page ne doivent pas réagir à la bulle.
  for (const type of ['pointerdown', 'mousedown', 'click', 'keydown', 'keyup', 'keypress', 'input', 'focusin']) hote.addEventListener(type, (e) => e.stopPropagation());

  let cible = null;
  const lisible = (el) => (el?.innerText || el?.getAttribute('aria-label') || el?.getAttribute('alt') || el?.getAttribute('title') || '').trim().replace(/\s+/g, ' ').slice(0, 200);
  // Un champ de saisie se nomme par son étiquette, jamais par son contenu.
  const nommer = (el) => (el.matches('input,textarea,select') ? lisible(el.labels?.[0]) || el.name || el.type : lisible(el) || (el.parentElement && lisible(el.parentElement))) || 'Cet élément';
  const sous = (e) => document.elementsFromPoint(e.clientX, e.clientY).find((x) => x !== hote && x !== document.body && x !== document.documentElement) || null;
  function chemin(el) {
    const bouts = [];
    for (let e = el; e?.parentElement && e !== document.body; e = e.parentElement) {
      if (e.id) { bouts.unshift('#' + CSS.escape(e.id)); break; }
      bouts.unshift(`${e.localName}${[...e.classList].slice(0, 2).map((c) => '.' + CSS.escape(c)).join('')}:nth-child(${[...e.parentElement.children].indexOf(e) + 1})`);
    }
    return bouts.join('>');
  }
  // Un jeton présent dans l'adresse ne part pas avec le commentaire : son nom reste, sa valeur est masquée.
  const adresse = () => location.pathname + (location.search + location.hash).replace(/([^?&#=]+)=([^&#]*)/g,
    (tout, nom, valeur) => (/token|key$|secret|pass|auth|session|sig|jwt|csrf/i.test(nom) || valeur.length >= 24 ? `${nom}=…` : tout));
  function cadrer(el) {
    const r = el?.getBoundingClientRect();
    $('vise').hidden = !r;
    if (r) $('vise').style.cssText = `left:${r.left}px;top:${r.top}px;width:${r.width}px;height:${r.height}px`;
  }
  function viser() { $('bulle').hidden = $('panneau').hidden = true; $('voile').hidden = false; $('dit').textContent = ''; cadrer(null); }
  function ecrire(el) {
    cible = el;
    $('voile').hidden = true;
    $('panneau').hidden = false;
    cadrer(el);
    $('cible').textContent = el ? nommer(el) : 'Toute la page';
    $('commentaire').focus();
  }
  function fermer() { $('panneau').hidden = true; $('bulle').hidden = false; cadrer(null); $('bulle').focus(); }

  $('bulle').onclick = $('viser').onclick = viser;
  $('fermer').onclick = fermer;
  $('pret').onclick = () => location.reload();
  $('voile').onmousemove = (e) => cadrer(sous(e));
  $('voile').onclick = (e) => ecrire(sous(e));
  addEventListener('scroll', () => { if (!$('panneau').hidden) cadrer(cible); }, { capture: true, passive: true });
  addEventListener('keydown', (e) => {
    if (e.key !== 'Escape' || ($('voile').hidden && $('panneau').hidden)) return;
    e.preventDefault();
    e.stopImmediatePropagation();
    if ($('voile').hidden) fermer(); else ecrire(null);
  }, true);
  $('commentaire').onkeydown = (e) => { if (e.key === 'Enter' && (e.ctrlKey || e.metaKey)) { e.preventDefault(); if (!$('envoyer').disabled) $('panneau').requestSubmit(); } };
  $('panneau').onsubmit = async (e) => {
    e.preventDefault();
    $('envoyer').disabled = true;
    $('dit').textContent = '';
    try {
      const rep = await fetch(URL_RETOURS, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', ...(dataset.csrf && { 'X-CSRF-Token': dataset.csrf }) },
        body: JSON.stringify({ commentaire: $('commentaire').value, page: adresse(), element: cible ? chemin(cible) : '', texte: cible ? nommer(cible) : '', fenetre: `${innerWidth}x${innerHeight}` }),
      });
      const r = await rep.json();
      if (!r.ok) throw new Error(r.erreur || 'réponse inattendue');
      $('commentaire').value = '';
      $('dit').textContent = '✓ Envoyé';
    } catch (err) {
      $('dit').textContent = `Pas envoyé : ${err.message}`;
    }
    $('envoyer').disabled = false;
  };

  // Rechargement demandé par l'agent. Champ de la page touché ou commentaire commencé : un bouton, jamais d'office.
  const touches = new Set();
  document.addEventListener('input', (e) => { if (e.isTrusted && e.target !== hote) touches.add(e.target); }, true);
  const occupe = () => $('commentaire').value.trim() || [...touches].some((el) => el.isConnected && (el.value ?? el.textContent));
  let depart = null;
  async function surveiller() {
    if (!document.hidden) {
      try {
        const { signal } = await (await fetch(URL_RETOURS)).json();
        depart ??= signal;
        if (signal > depart) {
          if (!occupe()) { location.reload(); return; }
          $('pret').hidden = false;
        }
      } catch { /* serveur arrêté : nouvel essai au tour suivant */ }
    }
    setTimeout(surveiller, 3000);
  }
  surveiller();
})();
