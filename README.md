IllumiNick: new static site

What this is
A plain HTML and CSS site that replaces the WordPress front end. No theme, no plugins, no build step. DM Sans is bundled in assets/fonts, so pages make no requests to Google.

Files
- index.html: homepage, with Howling Bear as the featured card
- games/index.html: Howling Bear page
- assets/style.css: all styling
- assets/fonts: DM Sans 400 and 500 (woff2)

Links use root paths (/games/, /howling-bear/), so the site must sit at the top of the domain.

Still to add before it goes live
1. howling-bear/index.html: the game itself. The live game is at illuminick.co.uk/howling-bear/ today. Its source has to be copied here first, or the new site's Play button will lead to a missing page.
2. Any old pages and tools that should survive (the Automation Tribunal, for example). Each needs a file at its current address, or a redirect.

Going live (depends on the hosting)
1. Upload everything in this repo to the web root of illuminick.co.uk.
2. Check /, /games/ and /howling-bear/ on a phone.
3. Keep the WordPress files and database until the new site has run cleanly for a while.
