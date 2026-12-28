# Xs and Os

A top-down 11-on-11 football game for Godot 4.4 or newer. Full games or single drives against the computer.

## Run it
1. Unzip the folder.
2. In Godot's Project Manager, choose **Import** and select `project.godot`.
3. Press **F5**. Press **I** at any time for instructions.

## Change it
- `scripts/team.gd`: skill points, what each point is worth, formations, colors
- `scripts/defense.gd`: the computer's lineups, speeds and play calling
- `scripts/game.gd`: score, clock, quarters, kicks and overtime for a full game
- `scripts/computer.gd`: the computer's plays and how good its team is
- `scripts/field.gd`: movement, blocking, passing, tackling and kicks. Tuning values are at the top
- `scripts/draw_screen.gd`: drawing plays, play types and blocking
- `scripts/team_screen.gd`: picking players and spending points
- `scripts/online.gd`: online games
- `scripts/main.gd`: menus, downs and the instructions
