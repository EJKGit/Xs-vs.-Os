# Xs and Os

A top-down 11-on-11 football game. Play the computer, or play a friend online with a room code.

## Put it online with Render
1. On GitHub, put everything in this folder in a new repository.
2. On Render, choose **New > Blueprint** and pick that repository. Render reads `render.yaml` and does the rest.
3. Open the link Render gives you. Send the same link to the other player.

A free Render server goes to sleep after 15 minutes with no players. The first visit after that takes about a minute.

## What is here
- `public/`: the game, ready for the browser
- `server.js`: sends the game to browsers and links two players by room code
- `game/`: the Godot 4.4 project. Import `game/project.godot` to change the game

## After changing the game
Export it from Godot for the web into `public/index.html` with **Thread Support** off, then compress the big file:
`gzip -9 public/index.wasm`

To play online from Godot instead of the browser, put your server's address in `SERVER` at the top of `game/scripts/online.gd`.
