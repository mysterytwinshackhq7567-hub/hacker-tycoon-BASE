# Mobile and release acceptance — 2026-12-25
Baseline main UI blob fec5cd9db494b887ec843f53b489e97e18aa3133; WorldBuilder blob 27b486facbdb2354116e46ab69d91280cde8255d. PR #19 open at inspection; not certified.
Executed JS arithmetic reproducing fitHUD: compact = h<550 or w<500; scale=max(.1,min(1,(w-24)/340,(h-(compact?64:200)-(compact?76:24))/326)).
Viewport results (width,height,scale): 320,568,.870588; 390,844,1; 568,320,.552147; 844,390,.766871; 1280,720,1; 500,550,1; 499,550,1; 500,549,1. All eight modeled ledger tops exceed travel button bottom. This excludes GUI insets and native controls.
QA-M01 Visual/UI: minimum 10px constraint scales to 5.52px at 568x320; readability risk. QA-M02 Visual/UI: bottom-left toggle/ledger may overlap native movement controls. QA-M03 Visual/UI: verify orientation transitions and compact threshold; entering compact resets expanded=false.
QA-P01 Visual/World: multiple decorative loops and shadow-enabled lights; measure frame time before/after patio. QA-P02 Gameplay/Customers: measure NPC movement update cost and cleanup at full occupancy; no measured performance claims.
Acceptance scenarios (all runtime pending):
- M1: Studio device emulator at all eight viewports; enter, open/close ledger, walk, jump, interact with each station. Pass if controls accessible and all text readable, no clipping or overlap.
- M2: rotate portrait/landscape while ledger open; repeat at threshold sizes; verify travel button, hint, scroll and ledger state.
- M3: hire all five roles; trigger longest notices, scroll to end, verify values and scroll resets only when text changes.
- M4: respawn inside tavern; verify HUD singleton, return/enter, stock refund and attribute consistency.
- P1: record 60s frame times and instance counts in Hacker Tycoon, empty tavern, full occupancy, all staff and patio; compare same device/settings; proposed target p95 <=33.3ms on target mobile hardware, not a contractual requirement.
- P2: repeat 10 enter/return cycles and 20 customer departures; compare instance counts after cleanup and inspect warnings; no unbounded growth.
- R1: restart Studio; verify original Hacker Tycoon, enter via button/chat, all four recipes, cash, upgrades, furniture, patio, five staff, same-server rejoin. Production DataStore disabled.
- R2: two-player Studio session; second user cannot take ownership or serve owner orders; document known owner reservation after departure.
- R3: compare exact main and Eureka receipt heads before runtime; record Studio version, commit, device, observed outcomes and screenshots. Receipt alone is not runtime.
Release gate: no confirmed blocker, high severity defect or untested core path may be labeled passed. QA artifacts only; production fixes owned by existing teams. No Studio execution or device measurement this round.
