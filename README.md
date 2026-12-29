# HEGA Hello

Un programme Haskell écrit une cartouche Game Boy de 32 Kio. Sur la console,
le programme SM83 copie une tuile en mémoire vidéo et dessine un damier fixe.

## Lancer

Avec GHC et Cabal, depuis le dossier contenant ce fichier, exécute
`cabal run --offline hega-hello`. Ouvre ensuite `hello.gb` dans un émulateur.
Les seules bibliothèques externes aux trois paquets sont base et bytestring,
livrées avec GHC. Aucun assembleur externe ni fichier graphique à installer.

Sous Windows, .\build.cmd construit la ROM. Pour la lancer aussi, utilise
`.\build.cmd play`. Le lanceur cherche SameBoy dans GBLab. Tu peux définir
HEGA_EMULATOR avec le chemin complet de ton émulateur. HEGA_GHC_BIN et
HEGA_CABAL_BIN désignent les dossiers des outils si la détection échoue.

## Trois fichiers à lire

1. [Main.hs](hello/app/Main.hs) dessine la tuile, décrit les instructions
   et demande une cartouche. Pars de main, puis lis start et checkerboard.
2. [SM83.hs](hega-sm83/src/SM83.hs) traduit les instructions en octets.
   La première passe relève les adresses des étiquettes. La seconde calcule
   les destinations des sauts.
3. [GameBoy.hs](hega-gb/src/GameBoy.hs) place l'entrée à $0100, le programme
   à $0150 et la tuile à $4000, puis calcule les deux sommes de contrôle.

L'exécutable utilise les deux bibliothèques. hega-gb utilise aussi hega-sm83.
Cette version réduit l'assembleur aux instructions du damier et utilise des
listes de Line. Les emplacements sont fixes.

## Un premier changement

Dans Main.hs, remplace ldA 0xE4 par ldA 0x1B et relance. Les nuances du damier
s'inversent. Les deux bibliothèques restent inchangées.

SHA-256 de la ROM initiale, identique à l'exemple HEGA d'origine

    ad2a0d17c87b15ae5d230c575d4fee626d83566375748b11ec6bbc56c24229de
