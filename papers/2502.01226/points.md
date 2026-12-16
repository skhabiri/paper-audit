- **D1.1** [blocking] resolved: C4 setup check "stdout must end in `Done`" could never be met (time report follows `Done`). A1 replaces it with an exact-`Done`-line test; on the L2 files 481/487 `.out` pass (the 6 that fail are cut-off runs). Fixed.
- **D1.2** [advisory] noted: LB/UB logged as `0.0`/`20.0`. A2 compares them as numbers (and SigmaY, ints, Oracle); all 485 L2 headers pass. Fixed.
- **D1.3** [advisory] noted: `run_one.sh` uses a macOS venv and BSD `time -l`. A3 adds `work/run_one_linux.sh`; GNU `time -v` exits 137 on SIGKILL (checked in a container). Fixed.
- **D1.4** [advisory] noted: the device was not logged. A4 adds a per-run `.device` file read with the same interpreter and env (`DiscretePriorGPBandit.py:136-139`). Fixed.
- **D1.5** [advisory] noted: cite `plot/scaling.py:101` changed to :102 by A6 (checked). Fixed.
- **D1.6** [advisory] noted: retries overwrote the first attempt's files. A5 keeps them as `.try1` (ignored by `plot/utils.py:120`, which reads only `.log`). Fixed.
- **D2.1** [advisory] open: A5 does not separate a resume after a wave stop (no `.exit`, or exit 143) from a kill retry, so such seeds could be dropped as failed. This is not outcome-dependent and only lowers N_eff. Suggest calling these "resumes" and keeping their files as `.stop<k>`.
- **D2.2** [advisory] open: A5's "`Killed` line" never appears in `.out` under A3 (GNU time writes "Command terminated by signal 9"). Exit 137 suffices, so no change is needed.
Negotiation: data round 1
