IllumiNick: new static site

What this is
A plain HTML and CSS site that replaces the WordPress front end. No theme, no plugins, no build step. All fonts are bundled, so no page makes a request to Google.

Files
- index.html: homepage, with Howling Bear 3D as the featured card and Howling Bear below it
- games/index.html: page about both games
- howling-bear/index.html: the game itself (one self-contained file)
- howling-bear-3d/index.html: the 3D game (add ?river=12 to the address to open a given river)
- howling-bear-3d/three-0.170.0.module.min.js: the 3D library it uses (three.js, MIT licence, unmodified)
- howling-bear-3d/cover.jpg: its preview picture for cards and shared links
- assets/style.css: site styling (DM Sans)
- assets/howling-bear-fonts.css: both games' fonts (Caveat Brush, Barlow)
- assets/fonts: all font files (woff2)

Links use root paths (/games/, /howling-bear/, /howling-bear-3d/), so the site must sit at the top of the domain. The game keeps its current address, illuminick.co.uk/howling-bear/.

Not in this repo yet
Any other pages or tools from the old WordPress site (the Automation Tribunal, for example). Each would need a file at its current address, or a redirect, or it will disappear when the site is switched.

Going live
Every push to main is copied to netnerd over SSH by .github/workflows/deploy.yml, once the NETNERD_ secrets are set in the repo. It adds and replaces files and never deletes any, so the WordPress files stay. To remove a page from the live site, delete it in cPanel as well.
To run it by hand: Actions, Copy site to netnerd, Run workflow. Without the secrets, upload everything except README.md to the web root instead.
Afterwards, check /, /games/, /howling-bear/ and /howling-bear-3d/ on a phone.
Keep the WordPress files and database until the new site has run cleanly for a while.
