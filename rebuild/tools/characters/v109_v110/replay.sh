#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Prior V106 and V108 native artifacts are the existing verified source-only study.
# Recreate them with prior V106–V108 report/replay instructions before this script
# if the parent path is absent.
test -f ../scrap-v106/v106-rescue-panels.blend
test -f ../scrap-v106/v108-fitted-collar-thighs.blend
blender -b -t 2 -P build_v109.py >v109.log 2>&1
! grep -q Traceback v109.log
blender -b -t 2 -P diagnose_v109.py >locality.log 2>&1
! grep -q Traceback locality.log
blender -b -t 2 -P refine_v110.py >v110.log 2>&1
! grep -q Traceback v110.log
blender -b -t 2 -P audit_reopen_v109_v110.py >audit.log 2>&1
! grep -q Traceback audit.log
blender -b -t 2 -P render_review.py -- v109-semantic-rescue-helmet.blend v109 front,quarter,head,pose24
blender -b -t 2 -P render_review.py -- v110-swept-shoulder-collar.blend v110 front,quarter,head,pose24
