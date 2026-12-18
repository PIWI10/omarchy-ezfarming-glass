.pragma library

// Lecture prudente de etat.json (écrit par le mod Moisson) : tout est borné et typé,
// rien n'est interprété comme du texte riche.

var MAX_TEXTE = 160
var MAX_BUTIN = 6

function texte(v, max) {
  if (v === null || v === undefined) return ""
  var s = String(v)
  return s.length > (max || MAX_TEXTE) ? s.substring(0, max || MAX_TEXTE) + "…" : s
}

// Horodatage en millisecondes depuis 1970 (borné à l'an 5000 environ).
function horodatage(v) {
  var n = Number(v)
  return isFinite(n) ? Math.max(0, Math.min(1e14, Math.round(n))) : 0
}

function entier(v) {
  var n = Number(v)
  return isFinite(n) ? Math.max(0, Math.min(1e9, Math.round(n))) : 0
}

// Renvoie null si le contenu n'est pas un état Moisson lisible.
function lire(contenu) {
  if (!contenu || contenu.length > 20000) return null
  var d
  try { d = JSON.parse(contenu) } catch (e) { return null }
  if (!d || typeof d !== "object" || d.version !== 1) return null
  var butin = []
  if (Array.isArray(d.butin)) {
    for (var i = 0; i < d.butin.length && butin.length < MAX_BUTIN; i++) {
      var l = d.butin[i]
      if (l && typeof l === "object") butin.push({ nom: texte(l.nom, 48), n: entier(l.n) })
    }
  }
  return {
    actif: d.actif === true,
    maj: horodatage(d.maj),
    debut: horodatage(d.debut),
    serveur: texte(d.serveur, 64),
    etat: texte(d.etat, 16),
    recoltes: entier(d.recoltes),
    replantees: entier(d.replantees),
    aResemer: entier(d.aResemer),
    nonConfirmees: entier(d.nonConfirmees),
    refusees: entier(d.recoltesRefusees),
    cueillies: entier(d.cueillies),
    engrais: entier(d.engrais),
    parHeure: entier(d.recoltesParHeure),
    raison: texte(d.raison, 32),
    message: texte(d.message),
    shulkers: entier(d.shulkersRemplis),
    butin: butin
  }
}

// Le plus récent des deux fichiers possibles.
function plusRecent(a, b) {
  if (!a) return b
  if (!b) return a
  return b.maj > a.maj ? b : a
}

function duree(ms) {
  var s = Math.max(0, Math.floor(ms / 1000))
  var h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60)
  return h > 0 ? h + " h " + (m < 10 ? "0" : "") + m : m + " min"
}

// Historique des récoltes vu par le widget (échantillons {t, p}) → récoltes par tranche, des plus
// anciennes aux plus récentes : `n` tranches de `largeurMs` jusqu'à `maintenant`.
function activite(historique, maintenant, n, largeurMs) {
  var tranches = []
  for (var i = 0; i < n; i++) tranches.push(0)
  for (var j = 1; j < historique.length; j++) {
    var gain = historique[j].p - historique[j - 1].p
    if (gain <= 0) continue
    var age = maintenant - historique[j].t
    var k = n - 1 - Math.floor(age / largeurMs)
    if (k >= 0 && k < n) tranches[k] += gain
  }
  return tranches
}

function maximum(liste) {
  var m = 0
  for (var i = 0; i < liste.length; i++) m = Math.max(m, liste[i])
  return m
}
