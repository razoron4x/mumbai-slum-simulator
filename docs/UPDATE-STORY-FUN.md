# Story, street events and come-back rewards

Syntax-checked (stylua) and linted (selene) only. Nothing here has run in Studio yet.

## Test list (owner or Studio chat commands)

| Command / action | What should happen |
|---|---|
| New save, talk to Dhoom Dada | New intro lines; a Dada one-liner toast after each mission step |
| Finish mission 11 or 16 | "Chapter complete" card appears after the dialogue closes |
| Finish mission 16 | Objective and star point to Butler Bhatt (Chapter 3) |
| `/demo gala 4`, close the choice by rejoining | Butler Bhatt or Seth offers the three endings again |
| `/demo gala 3`, leave, talk to Bouncer Bhim | Puts you back inside with the right objective |
| `/demo event samosa` | Giant samosa drops; bites pay; disappears when eaten |
| `/demo event rain` | 36 coins fall; one is the 1,500 lucky drop |
| `/demo event cow` | Sigma Cow walks across the plaza; "Pay respect" once each |
| `/demo tiffin` | Orange chip under the minimap says OPEN TIFFIN, tap to claim |
| `/demo today` | Today card opens |

Things to eyeball: chip position on phone screens, samosa and cow facing and height, whether anything
in the plaza blocks the cow's path (z = -16, x from -46 to 46).
