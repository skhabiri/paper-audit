2026-12-15T09:32:00Z [script] L3a_rule started
2026-12-15T09:33:29Z [script] L3a_rule finished: L3_rule.md written
2026-12-15T09:33:29Z [script] negotiation draft started
2026-12-15T09:34:27Z [script] rule review draft round 1: changes
2026-12-15T09:34:27Z [script] rule_revise round 1 started
2026-12-15T09:35:07Z [script] rule_revise round 1 finished: rule_response.md written
2026-12-15T09:35:23Z [script] rule review draft round 2: accept
2026-12-15T09:35:24Z [script] L2_reproduce started
2026-12-15T09:35:31Z [L2] started; reading code, setting up uv
2026-12-15T09:36:53Z [L2] uv project work/ created (torch 2.15 cpu, numba 0.68); code_8b34e6a, code_858dc43, code_52b7bbf extracted; note 858dc43 tree == 52b7bbf tree (git diff empty)
2026-12-15T09:38:26Z [L2] wrapper hk.py works for 8b34e6a and 52b7bbf. Findings: reference models need adapters (stale import, deleted integrated_* methods); seq reference forward nll uses transposed alpha index in integral (verified numerically, work/check_seq_nll.py)
2026-12-15T09:39:20Z [L2] run.sh quick start
2026-12-15T09:39:24Z [L2 c1] 8b34e6a N=100 seed=0 exit=0
2026-12-15T09:39:28Z [L2 c1] 8b34e6a N=1000 seed=0 exit=0
2026-12-15T09:39:32Z [L2 c1] 52b7bbf N=100 seed=0 exit=0
2026-12-15T09:39:37Z [L2 c1] 52b7bbf N=1000 seed=0 exit=0
2026-12-15T09:39:40Z [L2] quick OK (C1 cells N=100,1000, both commits, ~1-2 s each; seq loop ~0.2 s per 1e3 events so N=1e6 est ~4 min per pass). Starting full C1 in background
2026-12-15T09:39:45Z [L2 c1] 8b34e6a N=100 seed=1 exit=0
2026-12-15T09:39:49Z [L2 c1] 8b34e6a N=100 seed=2 exit=0
2026-12-15T09:39:56Z [L2 c1] 8b34e6a N=100 seed=3 exit=0
2026-12-15T09:40:01Z [L2 c1] 8b34e6a N=100 seed=4 exit=0
2026-12-15T09:40:08Z [L2 c1] 8b34e6a N=1000 seed=1 exit=0
2026-12-15T09:40:14Z [L2 c1] 8b34e6a N=1000 seed=2 exit=0
2026-12-15T09:40:21Z [L2 c1] 8b34e6a N=1000 seed=3 exit=0
2026-12-15T09:40:26Z [L2 c1] 8b34e6a N=1000 seed=4 exit=0
2026-12-15T09:40:38Z [L2 c1] 8b34e6a N=3000 seed=0 exit=0
2026-12-15T09:40:45Z [L2 c1] 8b34e6a N=3000 seed=1 exit=0
2026-12-15T09:40:53Z [L2 c1] 8b34e6a N=3000 seed=2 exit=0
2026-12-15T09:41:02Z [L2 c1] 8b34e6a N=10000 seed=0 exit=0
2026-12-15T09:41:10Z [L2 c1] 8b34e6a N=10000 seed=1 exit=0
2026-12-15T09:41:18Z [L2 c1] 8b34e6a N=10000 seed=2 exit=0
2026-12-15T09:41:27Z [L2 c1] 8b34e6a N=10000 seed=3 exit=0
2026-12-15T09:41:35Z [L2 c1] 8b34e6a N=10000 seed=4 exit=0
2026-12-15T09:42:19Z [L2 c1] 8b34e6a N=100000 seed=0 exit=0
2026-12-15T09:43:03Z [L2 c1] 8b34e6a N=100000 seed=1 exit=0
2026-12-15T09:43:46Z [L2 c1] 8b34e6a N=100000 seed=2 exit=0
2026-12-15T09:50:45Z [L2 c1] 8b34e6a N=1000000 seed=0 exit=0
2026-12-15T09:50:51Z [L2 c1] 52b7bbf N=100 seed=1 exit=0
2026-12-15T09:50:55Z [L2 c1] 52b7bbf N=100 seed=2 exit=0
2026-12-15T09:50:59Z [L2 c1] 52b7bbf N=100 seed=3 exit=0
2026-12-15T09:51:03Z [L2 c1] 52b7bbf N=100 seed=4 exit=0
2026-12-15T09:51:08Z [L2 c1] 52b7bbf N=1000 seed=1 exit=0
2026-12-15T09:51:12Z [L2 c1] 52b7bbf N=1000 seed=2 exit=0
2026-12-15T09:51:17Z [L2 c1] 52b7bbf N=1000 seed=3 exit=0
2026-12-15T09:51:22Z [L2 c1] 52b7bbf N=1000 seed=4 exit=0
2026-12-15T09:51:29Z [L2 c1] 52b7bbf N=3000 seed=0 exit=0
2026-12-15T09:51:36Z [L2 c1] 52b7bbf N=3000 seed=1 exit=0
2026-12-15T09:51:43Z [L2 c1] 52b7bbf N=3000 seed=2 exit=0
2026-12-15T09:51:52Z [L2 c1] 52b7bbf N=10000 seed=0 exit=0
2026-12-15T09:52:01Z [L2 c1] 52b7bbf N=10000 seed=1 exit=0
2026-12-15T09:52:09Z [L2 c1] 52b7bbf N=10000 seed=2 exit=0
2026-12-15T09:52:17Z [L2 c1] 52b7bbf N=10000 seed=3 exit=0
2026-12-15T09:52:25Z [L2 c1] 52b7bbf N=10000 seed=4 exit=0
2026-12-15T09:53:10Z [L2 c1] 52b7bbf N=100000 seed=0 exit=0
2026-12-15T09:53:53Z [L2 c1] 52b7bbf N=100000 seed=1 exit=0
2026-12-15T09:54:36Z [L2 c1] 52b7bbf N=100000 seed=2 exit=0
2026-12-15T10:01:08Z [L2 c1] 52b7bbf N=1000000 seed=0 exit=0
2026-12-15T10:02:15Z [L2] C1 full finished: 44 cells (2 commits x 22), all exit 0. Starting C2 timing (alone, 8 threads)
2026-12-15T10:02:19Z [L2 c2] 52b7bbf scan_manual N=1024 exit=1 4s
2026-12-15T10:02:22Z [L2 c2] 52b7bbf scan_manual_hs N=1024 exit=1 3s
2026-12-15T10:02:26Z [L2 c2] 52b7bbf scan_autograd N=1024 exit=1 3s
2026-12-15T10:02:29Z [L2 c2] 52b7bbf seq N=1024 exit=1 3s
2026-12-15T10:02:32Z [L2 c2] 52b7bbf naive N=1024 exit=1 3s
2026-12-15T10:02:35Z [L2 c2] 8b34e6a scan_manual N=1024 exit=1 3s
2026-12-15T10:02:38Z [L2 c2] 8b34e6a scan_manual_hs N=1024 exit=1 3s
2026-12-15T10:02:41Z [L2 c2] 8b34e6a scan_autograd N=1024 exit=1 3s
2026-12-15T10:02:44Z [L2 c2] 8b34e6a seq N=1024 exit=1 3s
2026-12-15T10:02:47Z [L2 c2] 8b34e6a naive N=1024 exit=1 3s
2026-12-15T10:03:19Z [L2 c2] first c2 launch failed (make_seq hard-coded M=10, AssertionError); fixed in hk.py/c2_cell.py; relaunching. Failed log in logs/c2_*
2026-12-15T10:03:28Z [L2 c2] 52b7bbf scan_manual N=1024 exit=0 5s
2026-12-15T10:03:32Z [L2 c2] 52b7bbf scan_manual N=4096 exit=0 4s
2026-12-15T10:03:38Z [L2 c2] 52b7bbf scan_manual N=16384 exit=0 6s
2026-12-15T10:03:52Z [L2 c2] 52b7bbf scan_manual N=65536 exit=0 14s
2026-12-15T10:03:57Z [L2 c2] 52b7bbf scan_manual_hs N=1024 exit=0 5s
2026-12-15T10:04:02Z [L2 c2] 52b7bbf scan_manual_hs N=4096 exit=0 5s
2026-12-15T10:04:10Z [L2 c2] 52b7bbf scan_manual_hs N=16384 exit=0 8s
2026-12-15T10:04:28Z [L2 c2] 52b7bbf scan_manual_hs N=65536 exit=0 18s
2026-12-15T10:04:34Z [L2 c2] 52b7bbf scan_autograd N=1024 exit=0 6s
2026-12-15T10:04:43Z [L2 c2] 52b7bbf scan_autograd N=4096 exit=0 9s
2026-12-15T10:05:04Z [L2 c2] 52b7bbf scan_autograd N=16384 exit=0 21s
2026-12-15T10:06:13Z [L2 c2] 52b7bbf scan_autograd N=65536 exit=0 69s
2026-12-15T10:06:20Z [L2 c2] 52b7bbf seq N=1024 exit=0 8s
2026-12-15T10:06:38Z [L2 c2] 52b7bbf seq N=4096 exit=0 18s
2026-12-15T10:07:34Z [L2 c2] 52b7bbf seq N=16384 exit=0 56s
2026-12-15T10:10:58Z [L2 c2] 52b7bbf seq N=65536 exit=0 204s
2026-12-15T10:11:03Z [L2 c2] 52b7bbf naive N=1024 exit=0 5s
2026-12-15T10:11:06Z [L2 c2] 8b34e6a scan_manual N=1024 exit=0 3s
2026-12-15T10:11:11Z [L2 c2] 8b34e6a scan_manual N=4096 exit=0 5s
2026-12-15T10:11:17Z [L2 c2] 8b34e6a scan_manual N=16384 exit=0 6s
2026-12-15T10:11:30Z [L2 c2] 8b34e6a scan_manual N=65536 exit=0 14s
2026-12-15T10:11:35Z [L2 c2] 8b34e6a scan_manual_hs N=1024 exit=0 5s
2026-12-15T10:11:41Z [L2 c2] 8b34e6a scan_manual_hs N=4096 exit=0 5s
2026-12-15T10:11:49Z [L2 c2] 8b34e6a scan_manual_hs N=16384 exit=0 8s
2026-12-15T10:12:11Z [L2 c2] 8b34e6a scan_manual_hs N=65536 exit=0 22s
2026-12-15T10:12:15Z [L2 c2] 8b34e6a scan_autograd N=1024 exit=1 4s
2026-12-15T10:12:22Z [L2 c2] 8b34e6a seq N=1024 exit=0 7s
2026-12-15T10:12:38Z [L2 c2] 8b34e6a seq N=4096 exit=0 16s
2026-12-15T10:13:34Z [L2 c2] 8b34e6a seq N=16384 exit=0 56s
2026-12-15T10:17:03Z [L2 c2] 8b34e6a seq N=65536 exit=0 209s
2026-12-15T10:17:07Z [L2 c2] 8b34e6a naive N=1024 exit=0 5s
2026-12-15T10:20:20Z [L2 c2] driver done; 8b34e6a scan_autograd fails (in-place error in paper-era scan, log logs/c2_20261215T100322Z.log); naive N=4096 was skipped by over-conservative memory predictor, running it by hand (brief allows naive <= 2^12)
2026-12-15T10:20:44Z [L2 c2] naive N=4096 both commits done
2026-12-15T10:22:33Z [L2] L2_reproduce.md written; no background jobs running
2026-12-15T10:22:42Z [script] L2_reproduce finished: L2_reproduce.md written
2026-12-15T10:22:42Z [script] data_check round 1 started
2026-12-15T10:24:06Z [script] data_check round 1 finished: data_check.md written
2026-12-15T10:24:06Z [script] data check round 1: problems
2026-12-15T10:24:06Z [script] negotiation data started
2026-12-15T10:24:06Z [script] rule_revise round 0 started
2026-12-15T10:24:35Z [script] rule_revise round 0 finished: rule_response.md written
2026-12-15T10:24:35Z [script] data_check round 2 started
2026-12-15T10:25:22Z [script] data_check round 2 finished: data_check.md written
2026-12-15T10:25:22Z [script] data check round 2 (negotiation round 1): ok
2026-12-15T10:25:23Z [script] L3_test started
2026-12-15T10:26:57Z L3_test: building work/c1_l3.py, c2_l3.py, run_l3.sh (C1 cells rerun from scratch, C2 numba baseline)
2026-12-15T10:29:03Z [L3 c1] 8b34e6a N=100 seed=0 ts=1 exit=0
2026-12-15T10:29:06Z [L3 c1] 8b34e6a N=100 seed=1 ts=1 exit=0
2026-12-15T10:29:09Z [L3 c1] 8b34e6a N=1000 seed=0 ts=1 exit=0
2026-12-15T10:29:13Z [L3 c1] 8b34e6a N=1000 seed=1 ts=1 exit=0
2026-12-15T10:29:13Z [L3] C1 cells done, C2 start
2026-12-15T10:29:20Z [L3] C2 done
2026-12-15T10:29:23Z [L3] run_l3.sh quick finished -> /audit/papers/2604.01342/work/../results/20261215T102859Z_quick
2026-12-15T10:29:27Z L3 quick passed (results/20261215T102859Z_quick); starting full
2026-12-15T10:29:30Z [L3 c1] 8b34e6a N=100 seed=0 ts=1 exit=0
2026-12-15T10:29:34Z [L3 c1] 8b34e6a N=100 seed=1 ts=1 exit=0
2026-12-15T10:29:37Z [L3 c1] 8b34e6a N=100 seed=2 ts=1 exit=0
2026-12-15T10:29:40Z [L3 c1] 8b34e6a N=100 seed=3 ts=1 exit=0
2026-12-15T10:29:44Z [L3 c1] 8b34e6a N=100 seed=4 ts=1 exit=0
2026-12-15T10:29:47Z [L3 c1] 8b34e6a N=1000 seed=0 ts=1 exit=0
2026-12-15T10:29:52Z [L3 c1] 8b34e6a N=1000 seed=1 ts=1 exit=0
2026-12-15T10:29:57Z [L3 c1] 8b34e6a N=1000 seed=2 ts=1 exit=0
2026-12-15T10:30:02Z [L3 c1] 8b34e6a N=1000 seed=3 ts=1 exit=0
2026-12-15T10:30:07Z [L3 c1] 8b34e6a N=1000 seed=4 ts=1 exit=0
2026-12-15T10:30:14Z [L3 c1] 8b34e6a N=3000 seed=0 ts=1 exit=0
2026-12-15T10:30:21Z [L3 c1] 8b34e6a N=3000 seed=1 ts=1 exit=0
2026-12-15T10:30:29Z [L3 c1] 8b34e6a N=3000 seed=2 ts=1 exit=0
2026-12-15T10:30:38Z [L3 c1] 8b34e6a N=10000 seed=0 ts=1 exit=0
2026-12-15T10:30:46Z [L3 c1] 8b34e6a N=10000 seed=1 ts=1 exit=0
2026-12-15T10:30:55Z [L3 c1] 8b34e6a N=10000 seed=2 ts=1 exit=0
2026-12-15T10:31:04Z [L3 c1] 8b34e6a N=10000 seed=3 ts=1 exit=0
2026-12-15T10:31:12Z [L3 c1] 8b34e6a N=10000 seed=4 ts=1 exit=0
2026-12-15T10:32:02Z [L3 c1] 8b34e6a N=100000 seed=0 ts=1 exit=0
2026-12-15T10:32:46Z [L3 c1] 8b34e6a N=100000 seed=1 ts=1 exit=0
2026-12-15T10:33:30Z [L3 c1] 8b34e6a N=100000 seed=2 ts=1 exit=0
2026-12-15T10:40:40Z [L3 c1] 8b34e6a N=1000000 seed=0 ts=1 exit=0
2026-12-15T10:40:44Z [L3 c1] 52b7bbf N=100 seed=0 ts=1 exit=0
2026-12-15T10:40:47Z [L3 c1] 52b7bbf N=100 seed=1 ts=1 exit=0
2026-12-15T10:40:52Z [L3 c1] 52b7bbf N=100 seed=2 ts=1 exit=0
2026-12-15T10:40:56Z [L3 c1] 52b7bbf N=100 seed=3 ts=1 exit=0
2026-12-15T10:41:00Z [L3 c1] 52b7bbf N=100 seed=4 ts=1 exit=0
2026-12-15T10:41:04Z [L3 c1] 52b7bbf N=1000 seed=0 ts=1 exit=0
2026-12-15T10:41:09Z [L3 c1] 52b7bbf N=1000 seed=1 ts=1 exit=0
2026-12-15T10:41:14Z [L3 c1] 52b7bbf N=1000 seed=2 ts=1 exit=0
2026-12-15T10:41:19Z [L3 c1] 52b7bbf N=1000 seed=3 ts=1 exit=0
2026-12-15T10:41:24Z [L3 c1] 52b7bbf N=1000 seed=4 ts=1 exit=0
2026-12-15T10:41:31Z [L3 c1] 52b7bbf N=3000 seed=0 ts=1 exit=0
2026-12-15T10:41:39Z [L3 c1] 52b7bbf N=3000 seed=1 ts=1 exit=0
2026-12-15T10:41:46Z [L3 c1] 52b7bbf N=3000 seed=2 ts=1 exit=0
2026-12-15T10:41:56Z [L3 c1] 52b7bbf N=10000 seed=0 ts=1 exit=0
2026-12-15T10:42:05Z [L3 c1] 52b7bbf N=10000 seed=1 ts=1 exit=0
2026-12-15T10:42:13Z [L3 c1] 52b7bbf N=10000 seed=2 ts=1 exit=0
2026-12-15T10:42:22Z [L3 c1] 52b7bbf N=10000 seed=3 ts=1 exit=0
2026-12-15T10:42:30Z [L3 c1] 52b7bbf N=10000 seed=4 ts=1 exit=0
2026-12-15T10:43:14Z [L3 c1] 52b7bbf N=100000 seed=0 ts=1 exit=0
2026-12-15T10:43:58Z [L3 c1] 52b7bbf N=100000 seed=1 ts=1 exit=0
2026-12-15T10:44:43Z [L3 c1] 52b7bbf N=100000 seed=2 ts=1 exit=0
2026-12-15T10:51:16Z [L3 c1] 52b7bbf N=1000000 seed=0 ts=1 exit=0
2026-12-15T10:51:20Z [L3 c1] 8b34e6a N=100 seed=0 ts=100 exit=0
2026-12-15T10:51:25Z [L3 c1] 8b34e6a N=1000 seed=0 ts=100 exit=0
2026-12-15T10:51:33Z [L3 c1] 8b34e6a N=10000 seed=0 ts=100 exit=0
2026-12-15T10:51:37Z [L3 c1] 52b7bbf N=100 seed=0 ts=100 exit=0
2026-12-15T10:51:41Z [L3 c1] 52b7bbf N=1000 seed=0 ts=100 exit=0
2026-12-15T10:51:49Z [L3 c1] 52b7bbf N=10000 seed=0 ts=100 exit=0
2026-12-15T10:51:49Z [L3] C1 cells done, C2 start
2026-12-15T10:53:07Z [L3] C2 done
2026-12-15T10:53:10Z [L3] run_l3.sh full finished -> /audit/papers/2604.01342/work/../results/20261215T102927Z_full
2026-12-15T10:58:43Z L3_test.md written; no background jobs
2026-12-15T10:58:54Z [script] L3_test finished: L3_test.md written
