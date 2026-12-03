# maxxin.

A habits, tasks and self-improvement app with a small private circle. This is a front-end demo: one `index.html`, no build step.

## What works
- Make a profile from scratch, pick your first patterns, tick tasks, plan your evening, style your companion
- Voice notes up to 1 minute (needs https, which Cloudflare gives you)
- Light / dark mode and a highlight colour
- Add to Home Screen on iPhone (Share → Add to Home Screen)

## What is demo-only
- Everything is saved in the browser on that one device (localStorage). Friends, their drops and Apple Health numbers are sample data.
- Real accounts, friends seeing each other's drops, push notifications and home-screen widgets need a backend and, for widgets, an App Store app.

## Put it on GitHub
1. Create a new repository on github.com (for example `drops`).
2. Upload these files (Add file → Upload files), or:
   ```
   git init
   git add .
   git commit -m "maxxin demo"
   git branch -M main
   git remote add origin https://github.com/YOUR-NAME/drops.git
   git push -u origin main
   ```

## Publish on Cloudflare Pages
1. Cloudflare dashboard → Workers & Pages → Create → Pages → Connect to Git.
2. Pick the `drops` repository.
3. Framework preset: **None**. Build command: leave empty. Output directory: `/`.
4. Deploy. You get a `https://drops-xxx.pages.dev` address; every push to `main` redeploys.

To reset the demo on a phone: profile → settings → hold the reset button for 2 seconds.
