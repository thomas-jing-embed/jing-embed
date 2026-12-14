# ============================================================================
# ARCHIVÉ le 2026-12-14 (passe code, question Q8 — option b : archivage avec note).
# PÉRIMÉ : le repo public https://github.com/thomas-jing-embed/jing-embed existe et
# la branche main est déjà poussée ; ce script re-pousserait origin et poserait un tag
# v0.2.0 obsolète (les releases v0.2.1/v0.2.2 existent). NE PAS L'EXÉCUTER.
# Conservé pour l'historique sous docs/deploy/archive/ — voir README.md adjacent.
# ============================================================================
# push-public.ps1 — publication du repo public (usage : .\scripts\push-public.ps1 <url-repo-github>)
#
# Prérequis (côté Thomas) : compte GitHub + repo PUBLIC vide nommé jing-embed,
# créé SANS README, SANS .gitignore, SANS licence (tout est déjà dans le dépôt).
# L'URL attendue est de la forme https://github.com/<pseudo>/jing-embed.git
#
# Ce que fait ce script :
#   1. attache l'origin (remplace un éventuel ancien origin) ;
#   2. pousse master ;
#   3. pose le tag v0.2.0 et le pousse.
# La CI (.github/workflows/release.yml) se déclenche alors sur le tag : jobs
# build-test (tests), build-gpu (profil gpu), nginx-e2e (proxy réel) puis release
# (jpackage 3 OS + SHA-256) — à surveiller sur l'onglet Actions du repo.
param(
    [Parameter(Mandatory = $true)][string]$Url
)

$ErrorActionPreference = 'Stop'

if ($Url -notmatch '^https://github\.com/[\w.-]+/jing-embed(\.git)?$') {
    throw "URL inattendue : $Url (attendu https://github.com/<pseudo>/jing-embed[.git])"
}
$branch = (git branch --show-current).Trim()
if (-not $branch) {
    throw 'Branche courante introuvable.'
}
$tagExiste = [bool](git tag -l 'v0.2.0')

git remote remove origin 2>$null
git remote add origin $Url
git push -u origin $branch
if (-not $tagExiste) {
    git tag v0.2.0
}
git push origin v0.2.0

Write-Host "Public : $branch + tag v0.2.0 poussés. Surveiller Actions > build (build-test, build-gpu, nginx-e2e, release)."
