#!/bin/bash
# Self-test: setup -> reference solution -> validate for each question.
# usage: tests/run-selftest.sh "1 2 3 ..."   -> report in /root/report.txt, logs in /root/logs/
# Recommended order: "1 2 3 4 5 6 7 9 10 11 12 13 14 15 16 17 18 19 8 20"
cd "$(dirname "$0")/.." || exit 1
mkdir -p /root/logs
for N in $1; do
  D=$(ls -d Question-$N-* | head -1)
  echo "===== Q$N $D $(date +%T)" >> /root/report.txt
  timeout 600 bash $D/LabSetUp.bash > /root/logs/q$N-setup.log 2>&1; echo "setup_rc=$?" >> /root/report.txt
  timeout 600 bash tests/auto-solve.sh $N > /root/logs/q$N-solve.log 2>&1; echo "solve_rc=$?" >> /root/report.txt
  timeout 300 bash $D/validate.bash > /root/logs/q$N-validate.log 2>&1; echo "validate_rc=$?" >> /root/report.txt
  grep -E 'FAIL|Results' /root/logs/q$N-validate.log >> /root/report.txt
done
echo "===== DONE $1 $(date +%T)" >> /root/report.txt
