IllumiNick: new static site

What this is
A plain HTML and CSS site that replaces the WordPress front end. No theme, no plugins, no build step. All fonts are bundled, so no page makes a request to Google.

Files
- index.html: homepage, with Howling Bear as the featured card
- games/index.html: Howling Bear page
- howling-bear/index.html: the game itself (one self-contained file)
- assets/style.css: site styling (DM Sans)
- assets/howling-bear-fonts.css: the game's two fonts (Caveat Brush, Barlow)
- assets/fonts: all font files (woff2)

Links use root paths (/games/, /howling-bear/), so the site must sit at the top of the domain. The game keeps its current address, illuminick.co.uk/howling-bear/.

Not in this repo yet
Any other pages or tools from the old WordPress site (the Automation Tribunal, for example). Each would need a file at its current address, or a redirect, or it will disappear when the site is switched.

Going live (depends on the hosting)
1. Upload everything in this repo to the web root of illuminick.co.uk.
2. Check /, /games/ and /howling-bear/ on a phone.
3. Keep the WordPress files and database until the new site has run cleanly for a while.
