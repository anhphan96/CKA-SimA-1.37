---
kind: tutorial

title: 'CKA Simulator A (Kubernetes 1.37) - 20 Exam Questions With Auto-Grading'

description: |
  Practice the CKA exam on a real kubeadm cluster (1 control plane + 2 workers):
  17 questions plus 3 preview questions modeled after the Killer.sh CKA Simulator A,
  each with an automatic checker and a step-by-step solution.

categories:
  - kubernetes

tagz:
  - cka
  - kubeadm
  - certification

createdAt: 2026-12-25
updatedAt: 2026-12-27

playground:
  name: k8s-omni

  startupFiles:
    - path: /root/.ssh/config
      mode: "600"
      owner: "0:0"
      machines: [cplane-01]
      content: |
        Host *
          StrictHostKeyChecking no
          UserKnownHostsFile /dev/null
          LogLevel ERROR

  machines:
    - name: dev-machine
    - name: cplane-01
      users:
        - name: root
          default: true
          welcome: "CKA Simulator A - run 'cka status' to see the lab progress."
        - name: laborant
    - name: node-01
      users:
        - name: root
          default: true
        - name: laborant
    - name: node-02
      users:
        - name: root
          default: true
        - name: laborant

  tabs:
    - machine: cplane-01
    - machine: node-01
    - machine: node-02

tasks:
  init_cplane_sshkey:
    init: true
    machine: cplane-01
    timeout_seconds: 60
    run: |
      # fresh root key for this playground; the public part is served once to the workers
      mkdir -p /root/.ssh && chmod 700 /root/.ssh
      [ -f /root/.ssh/id_ed25519 ] || ssh-keygen -q -t ed25519 -N '' -C cka-lab -f /root/.ssh/id_ed25519
      mkdir -p /tmp/cka-pub && cp /root/.ssh/id_ed25519.pub /tmp/cka-pub/key.pub
      setsid nohup python3 -m http.server 8765 --directory /tmp/cka-pub >/dev/null 2>&1 < /dev/null &
      sleep 1

  init_node1_ssh:
    init: true
    machine: node-01
    needs:
      - init_cplane_sshkey
    timeout_seconds: 120
    run: |
      mkdir -p /root/.ssh && chmod 700 /root/.ssh
      curl -fsS --retry 30 --retry-delay 2 --retry-all-errors http://cplane-01:8765/key.pub >> /root/.ssh/authorized_keys
      chmod 600 /root/.ssh/authorized_keys

  init_node2_ssh:
    init: true
    machine: node-02
    needs:
      - init_cplane_sshkey
    timeout_seconds: 120
    run: |
      mkdir -p /root/.ssh && chmod 700 /root/.ssh
      curl -fsS --retry 30 --retry-delay 2 --retry-all-errors http://cplane-01:8765/key.pub >> /root/.ssh/authorized_keys
      chmod 600 /root/.ssh/authorized_keys

  init_cluster_ready:
    init: true
    machine: cplane-01
    needs:
      - init_node1_ssh
      - init_node2_ssh
    timeout_seconds: 900
    run: |
      pkill -f 'http.server 8765' || true; rm -rf /tmp/cka-pub
      mkdir -p /root/.kube
      until [ -f /etc/kubernetes/admin.conf ]; do sleep 2; done
      [ -f /root/.kube/config ] || cp /etc/kubernetes/admin.conf /root/.kube/config
      export KUBECONFIG=/root/.kube/config
      # wait for the control plane + both workers to be Ready
      until [ "$(kubectl get nodes --no-headers 2>/dev/null | awk '$2=="Ready"' | wc -l)" -ge 3 ]; do sleep 5; done
      kubectl -n kube-system wait --for=condition=Ready pod -l k8s-app=kube-dns --timeout=300s
      ssh -nT node-01 true && ssh -nT node-02 true

  init_cka_repo:
    init: true
    machine: cplane-01
    needs:
      - init_cluster_ready
    timeout_seconds: 300
    run: |
      rm -rf /root/CKA-SimA-1.37
      git clone --depth 1 https://github.com/anhphan96/CKA-SimA-1.37.git /root/CKA-SimA-1.37
      chmod +x /root/CKA-SimA-1.37/scripts/* /root/CKA-SimA-1.37/*/*.bash
      ln -sf /root/CKA-SimA-1.37/scripts/cka /usr/local/bin/cka
      cka help >/dev/null
      # prompt: show the question that is set up, and warn while a question is still being prepared
      grep -q __cka_prompt /root/.bashrc 2>/dev/null || cat >> /root/.bashrc <<'EOS'
      __cka_prompt() { local b; b=$(cat /root/.cka-sima/busy 2>/dev/null) && kill -0 "${b%% *}" 2>/dev/null && printf '\033[33m[cka] Question %s is still being set up - wait before you start (cka status)\033[0m\n' "${b##* }"; }
      PROMPT_COMMAND="__cka_prompt${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
      PS1='[Q$(cat /root/.cka-sima/current 2>/dev/null || echo -)] '"$PS1"
      EOS

  init_helm:
    init: true
    machine: cplane-01
    timeout_seconds: 180
    run: |
      if ! command -v helm >/dev/null; then
        case "$(uname -m)" in aarch64|arm64) A=arm64;; *) A=amd64;; esac
        curl -fsSL --retry 3 "https://get.helm.sh/helm-v3.17.3-linux-$A.tar.gz" | tar xz -C /tmp
        install -m 0755 "/tmp/linux-$A/helm" /usr/local/bin/helm
      fi
      helm version --short

  init_q01:
    init: true
    machine: cplane-01
    needs:
      - init_cka_repo
      - init_helm
    timeout_seconds: 900
    run: |
      HOME=/root KUBECONFIG=/root/.kube/config cka goto 1

  verify_q1:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-1
    hintcheck: |
      if [ -f /root/.cka-sima/check-1.log ]; then
        echo "Last check of Question 1:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-1.log | head -6
      fi

  next_q1:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 1 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 1 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "1" ] && [ "$IN" = "NEXT" ]; then
        cka check 1 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 1 -lt 20 ]; then cka goto $((1 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q2:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-2
    hintcheck: |
      if [ -f /root/.cka-sima/check-2.log ]; then
        echo "Last check of Question 2:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-2.log | head -6
      fi

  next_q2:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 2 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 2 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "2" ] && [ "$IN" = "NEXT" ]; then
        cka check 2 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 2 -lt 20 ]; then cka goto $((2 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q3:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-3
    hintcheck: |
      if [ -f /root/.cka-sima/check-3.log ]; then
        echo "Last check of Question 3:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-3.log | head -6
      fi

  next_q3:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 3 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 3 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "3" ] && [ "$IN" = "NEXT" ]; then
        cka check 3 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 3 -lt 20 ]; then cka goto $((3 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q4:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-4
    hintcheck: |
      if [ -f /root/.cka-sima/check-4.log ]; then
        echo "Last check of Question 4:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-4.log | head -6
      fi

  next_q4:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 4 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 4 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "4" ] && [ "$IN" = "NEXT" ]; then
        cka check 4 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 4 -lt 20 ]; then cka goto $((4 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q5:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-5
    hintcheck: |
      if [ -f /root/.cka-sima/check-5.log ]; then
        echo "Last check of Question 5:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-5.log | head -6
      fi

  next_q5:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 5 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 5 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "5" ] && [ "$IN" = "NEXT" ]; then
        cka check 5 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 5 -lt 20 ]; then cka goto $((5 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q6:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-6
    hintcheck: |
      if [ -f /root/.cka-sima/check-6.log ]; then
        echo "Last check of Question 6:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-6.log | head -6
      fi

  next_q6:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 6 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 6 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "6" ] && [ "$IN" = "NEXT" ]; then
        cka check 6 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 6 -lt 20 ]; then cka goto $((6 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q7:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-7
    hintcheck: |
      if [ -f /root/.cka-sima/check-7.log ]; then
        echo "Last check of Question 7:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-7.log | head -6
      fi

  next_q7:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 7 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 7 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "7" ] && [ "$IN" = "NEXT" ]; then
        cka check 7 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 7 -lt 20 ]; then cka goto $((7 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q8:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-8
    hintcheck: |
      if [ -f /root/.cka-sima/check-8.log ]; then
        echo "Last check of Question 8:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-8.log | head -6
      fi

  next_q8:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 8 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 8 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "8" ] && [ "$IN" = "NEXT" ]; then
        cka check 8 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 8 -lt 20 ]; then cka goto $((8 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q9:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-9
    hintcheck: |
      if [ -f /root/.cka-sima/check-9.log ]; then
        echo "Last check of Question 9:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-9.log | head -6
      fi

  next_q9:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 9 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 9 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "9" ] && [ "$IN" = "NEXT" ]; then
        cka check 9 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 9 -lt 20 ]; then cka goto $((9 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q10:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-10
    hintcheck: |
      if [ -f /root/.cka-sima/check-10.log ]; then
        echo "Last check of Question 10:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-10.log | head -6
      fi

  next_q10:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 10 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 10 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "10" ] && [ "$IN" = "NEXT" ]; then
        cka check 10 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 10 -lt 20 ]; then cka goto $((10 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q11:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-11
    hintcheck: |
      if [ -f /root/.cka-sima/check-11.log ]; then
        echo "Last check of Question 11:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-11.log | head -6
      fi

  next_q11:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 11 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 11 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "11" ] && [ "$IN" = "NEXT" ]; then
        cka check 11 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 11 -lt 20 ]; then cka goto $((11 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q12:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-12
    hintcheck: |
      if [ -f /root/.cka-sima/check-12.log ]; then
        echo "Last check of Question 12:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-12.log | head -6
      fi

  next_q12:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 12 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 12 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "12" ] && [ "$IN" = "NEXT" ]; then
        cka check 12 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 12 -lt 20 ]; then cka goto $((12 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q13:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-13
    hintcheck: |
      if [ -f /root/.cka-sima/check-13.log ]; then
        echo "Last check of Question 13:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-13.log | head -6
      fi

  next_q13:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 13 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 13 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "13" ] && [ "$IN" = "NEXT" ]; then
        cka check 13 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 13 -lt 20 ]; then cka goto $((13 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q14:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-14
    hintcheck: |
      if [ -f /root/.cka-sima/check-14.log ]; then
        echo "Last check of Question 14:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-14.log | head -6
      fi

  next_q14:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 14 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 14 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "14" ] && [ "$IN" = "NEXT" ]; then
        cka check 14 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 14 -lt 20 ]; then cka goto $((14 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q15:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-15
    hintcheck: |
      if [ -f /root/.cka-sima/check-15.log ]; then
        echo "Last check of Question 15:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-15.log | head -6
      fi

  next_q15:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 15 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 15 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "15" ] && [ "$IN" = "NEXT" ]; then
        cka check 15 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 15 -lt 20 ]; then cka goto $((15 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q16:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-16
    hintcheck: |
      if [ -f /root/.cka-sima/check-16.log ]; then
        echo "Last check of Question 16:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-16.log | head -6
      fi

  next_q16:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 16 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 16 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "16" ] && [ "$IN" = "NEXT" ]; then
        cka check 16 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 16 -lt 20 ]; then cka goto $((16 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q17:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-17
    hintcheck: |
      if [ -f /root/.cka-sima/check-17.log ]; then
        echo "Last check of Question 17:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-17.log | head -6
      fi

  next_q17:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 17 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 17 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "17" ] && [ "$IN" = "NEXT" ]; then
        cka check 17 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 17 -lt 20 ]; then cka goto $((17 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q18:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-18
    hintcheck: |
      if [ -f /root/.cka-sima/check-18.log ]; then
        echo "Last check of Question 18:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-18.log | head -6
      fi

  next_q18:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 18 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 18 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "18" ] && [ "$IN" = "NEXT" ]; then
        cka check 18 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 18 -lt 20 ]; then cka goto $((18 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q19:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-19
    hintcheck: |
      if [ -f /root/.cka-sima/check-19.log ]; then
        echo "Last check of Question 19:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-19.log | head -6
      fi

  next_q19:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 19 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 19 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "19" ] && [ "$IN" = "NEXT" ]; then
        cka check 19 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 19 -lt 20 ]; then cka goto $((19 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi

  verify_q20:
    machine: cplane-01
    timeout_seconds: 15
    run: |
      test -f /root/.cka-sima/passed-20
    hintcheck: |
      if [ -f /root/.cka-sima/check-20.log ]; then
        echo "Last check of Question 20:"
        grep -E 'FAIL|Results' /root/.cka-sima/check-20.log | head -6
      fi

  next_q20:
    machine: cplane-01
    timeout_seconds: 1500
    run: |
      export HOME=/root KUBECONFIG=/root/.kube/config
      CUR=$(cat /root/.cka-sima/current 2>/dev/null || true)
      case "$CUR" in ''|*[!0-9]*) CUR=0 ;; esac
      # the examiner runs this task again and again until it succeeds
      IN=$(echo "x(.input)" | tr -d ' ' | tr a-z A-Z)
      case "$IN" in
        NEXT|SKIP) ;;
        *)
          # a later question was started (SKIP/NEXT further down the page): this one counts as skipped
          if [ "$CUR" -gt 20 ]; then echo "Skipped: the session is on Question $CUR"; exit 0; fi
          echo "Waiting for NEXT or SKIP"; exit 1 ;;
      esac
      if [ "$CUR" -gt 20 ]; then
        echo "The session is already on Question $CUR - nothing to do."
        exit 0
      fi
      if [ "$CUR" = "20" ] && [ "$IN" = "NEXT" ]; then
        cka check 20 >/dev/null 2>&1 || true
      fi
      # clean the question that is set up now (this one or an earlier one) and set up the next one
      if [ 20 -lt 20 ]; then cka goto $((20 + 1)); elif [ "$CUR" -gt 0 ]; then cka cleanup "$CUR"; fi
---
Bộ đề luyện thi **CKA** gồm **17 câu chính + 3 câu Preview**, dựng lại theo *Killer.sh CKA Simulator A (Kubernetes 1.37)*.
Bạn làm bài trên một cluster **kubeadm** thật. Nguồn: [github.com/anhphan96/CKA-SimA-1.37](https://github.com/anhphan96/CKA-SimA-1.37).

- `cplane-01`: control plane, nơi làm bài (đăng nhập `root`)
- `node-01`: worker
- `node-02`: worker (Question 8 gỡ node này khỏi cluster)

Các hostname trong đề gốc của Simulator được đổi thành tên máy ở bảng trên. Các đường dẫn `/course/...` giữ nguyên.

## Cách làm bài

Mỗi lúc chỉ **một câu** được dựng trên cluster. Khi playground khởi động xong, Question 1 đã sẵn sàng.

1. Làm bài trong tab **cplane-01**. Từ đó có thể `ssh node-01` và `ssh node-02`.
2. Muốn biết mình làm đúng chưa thì chạy `cka check N`: lệnh in PASS/FAIL từng tiêu chí. Câu đạt được đánh dấu ✅ ngay.
3. Chuyển câu bằng ô nhập ở cuối mỗi câu:
   - `NEXT`: chấm câu hiện tại, **dọn sạch môi trường** của câu đó, rồi dựng câu tiếp theo.
   - `SKIP`: bỏ qua không chấm, dọn môi trường rồi dựng câu tiếp theo.

   Việc dọn và dựng câu mới mất từ vài giây đến vài phút. Ô nhập chuyển sang trạng thái hoàn thành khi câu mới đã sẵn sàng.

Lệnh hỗ trợ trên `cplane-01`:

```bash
cka status      # câu đang dựng + các câu đã PASS
cka check 5     # chấm câu 5
cka goto 5      # dọn câu hiện tại, dựng câu 5
cka question 5  # in lại đề câu 5
```

::remark-box
---
kind: warning
---
- Khi chuyển câu, mọi thứ bạn tạo cho câu cũ đều bị xóa. Hãy chấm (`NEXT` hoặc `cka check N`) trước khi chuyển.
- Một câu đã được đánh dấu ✅ thì giữ nguyên ✅, kể cả khi bạn quay lại làm câu đó lần nữa.
- Playground dùng **flannel**, vốn không thực thi NetworkPolicy. Ở Question 15, phần kiểm tra kết nối bị chặn sẽ được bỏ qua.
::

## Question 1: Contexts

You're asked to extract the following information from kubeconfig file `/course/1/kubeconfig`:

**Task**

1. Write all kubeconfig context names into `/course/1/contexts`, one per line
2. Write the name of the current context into `/course/1/current-context`
3. Write the `client-certificate` of user `account-0027` base64-decoded into `/course/1/cert`

Documentation: [configure-access-multiple-clusters](https://kubernetes.io/docs/tasks/access-application-cluster/configure-access-multiple-clusters/), [organize-cluster-access-kubeconfig](https://kubernetes.io/docs/concepts/configuration/organize-cluster-access-kubeconfig/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
diff <(kubectl \
  --kubeconfig /course/1/kubeconfig config get-contexts \
  -o name) /course/1/contexts && echo contexts OK
diff <(kubectl \
  --kubeconfig /course/1/kubeconfig config current-context) /course/1/current-context \
  && echo current OK
# a readable certificate (not base64 text)
openssl x509 -in /course/1/cert -noout -subject
```
::

::simple-task
---
:tasks: tasks
:name: verify_q1
---
#active
Chưa chấm. Chạy `cka check 1` hoặc nhập `NEXT` bên dưới.

#completed
Question 1 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q1
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 1 sẽ bị dọn sạch, sau đó Question 2 được dựng.

#completed
Đã dọn Question 1. Question 2 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 1
---

```bash
# 1. All context names
kubectl --kubeconfig /course/1/kubeconfig config get-contexts
kubectl --kubeconfig /course/1/kubeconfig config get-contexts \
  -o name > /course/1/contexts

# 2. Current context
kubectl --kubeconfig /course/1/kubeconfig config current-context \
  > /course/1/current-context

# 3. Client certificate of account-0027 (base64-decoded)
kubectl --kubeconfig /course/1/kubeconfig config view --raw \
  -o jsonpath='{.users[?(@.name=="account-0027@internal")].user.client-certificate-data}' \
  | base64 -d > /course/1/cert

cat /course/1/contexts /course/1/current-context
openssl x509 -in /course/1/cert -noout -subject
```
::

## Question 2: CRD, Helm, cert-manager

Install `cert-manager` using Helm in Namespace `cert-manager`.

Then configure and create a ClusterIssuer resource:

**Task**

1. Create Namespace `cert-manager`
2. Install Helm chart `jetstack/cert-manager` (with `crds.enabled=true`) into the new Namespace. The Helm Release should be called `cert-manager`
3. Update the ClusterIssuer resource in `/course/2/cluster-issuer.yaml` to include `crlDistributionPoints: ["http://example.com/crl"]` under `spec.selfSigned`
4. Create the ClusterIssuer resource from `/course/2/cluster-issuer.yaml`

Note: It is not required for `cert-manager` to issue real certificates.

Installing the Helm Chart and the ClusterIssuer resource as requested is enough

Documentation: [docs](https://helm.sh/docs/), [custom-resources](https://kubernetes.io/docs/concepts/extend-kubernetes/api-extension/custom-resources/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# release cert-manager, STATUS deployed
helm -n cert-manager ls
kubectl -n cert-manager get pods                 # all Running
# CRDs installed by the chart
kubectl get crd | grep cert-manager.io
# http://example.com/crl
kubectl get clusterissuer -o yaml | grep -A2 crlDistributionPoints
```
::

::simple-task
---
:tasks: tasks
:name: verify_q2
---
#active
Chưa chấm. Chạy `cka check 2` hoặc nhập `NEXT` bên dưới.

#completed
Question 2 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q2
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 2 sẽ bị dọn sạch, sau đó Question 3 được dựng.

#completed
Đã dọn Question 2. Question 3 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 2
---

```bash
kubectl create ns cert-manager

helm repo list
helm search repo jetstack
helm -n cert-manager install cert-manager jetstack/cert-manager \
  --set crds.enabled=true
helm -n cert-manager ls
kubectl -n cert-manager get pod
kubectl get crd | grep cert-manager

# Which fields exist?
kubectl explain clusterissuer.spec.selfSigned

cat > /course/2/cluster-issuer.yaml <<'EOF'
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: course-issuer
spec:
  selfSigned:
    crlDistributionPoints:
    - http://example.com/crl
EOF

# wait until the webhook is ready, otherwise apply may be rejected
kubectl -n cert-manager wait deploy --all \
  --for=condition=Available --timeout=180s
kubectl apply -f /course/2/cluster-issuer.yaml
kubectl get clusterissuer
```
::

## Question 3: Scale down StatefulSet

There are two Pods named `o3db-*` in Namespace `project-h800`.

The Project H800 management asked you to scale these down to one replica to save resources.

Documentation: [statefulset](https://kubernetes.io/docs/concepts/workloads/controllers/statefulset/), [scale-stateful-set](https://kubernetes.io/docs/tasks/run-application/scale-stateful-set/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
kubectl -n project-h800 get sts                  # o3db READY 1/1
kubectl -n project-h800 get pods | grep o3db     # one Pod only
```
::

::simple-task
---
:tasks: tasks
:name: verify_q3
---
#active
Chưa chấm. Chạy `cka check 3` hoặc nhập `NEXT` bên dưới.

#completed
Question 3 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q3
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 3 sẽ bị dọn sạch, sau đó Question 4 được dựng.

#completed
Đã dọn Question 3. Question 4 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 3
---

```bash
kubectl -n project-h800 get pod | grep o3db
# find the owner
kubectl -n project-h800 get deploy,ds,sts | grep o3db
kubectl -n project-h800 get pod --show-labels | grep o3db

kubectl -n project-h800 scale sts o3db --replicas 1
kubectl -n project-h800 get sts o3db
```
::

## Question 4: Find Pods first to be terminated

Check all available Pods in the Namespace `project-c13` and find the names of those that would probably be terminated first if the nodes run out of resources (cpu or memory).

Write the Pod names into `/course/4/pods-terminated-first.txt` (one per line).

Documentation: [pod-qos](https://kubernetes.io/docs/concepts/workloads/pods/pod-qos/), [node-pressure-eviction](https://kubernetes.io/docs/concepts/scheduling-eviction/node-pressure-eviction/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
kubectl -n project-c13 get pods \
  -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass
# exactly the BestEffort Pods
cat /course/4/pods-terminated-first.txt
```
::

::simple-task
---
:tasks: tasks
:name: verify_q4
---
#active
Chưa chấm. Chạy `cka check 4` hoặc nhập `NEXT` bên dưới.

#completed
Question 4 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q4
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 4 sẽ bị dọn sạch, sau đó Question 5 được dựng.

#completed
Đã dọn Question 4. Question 5 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 4
---

```bash
# Manual: look for Pods without resource requests
kubectl -n project-c13 describe pod | grep -A 3 -E 'Requests|^Name:'

# jsonpath: resources per Pod
kubectl -n project-c13 get pod \
  -o jsonpath="{range .items[*]} {.metadata.name}{.spec.containers[*].resources}{'\n'}"

# or QoS class -> BestEffort Pods are evicted first
kubectl -n project-c13 get pod \
  -o jsonpath="{range .items[*]}{.metadata.name} {.status.qosClass}{'\n'}"

kubectl -n project-c13 get pod \
  -o jsonpath="{range .items[*]}{.metadata.name} {.status.qosClass}{'\n'}" \
  | awk '$2=="BestEffort"{print $1}' \
    > /course/4/pods-terminated-first.txt
cat /course/4/pods-terminated-first.txt
```
::

## Question 5: Kustomize configure HPA Autoscaler

Previously the application `api-gateway` used some external autoscaler which should now be replaced with a HorizontalPodAutoscaler (HPA).

The application has been deployed to Namespaces `api-gateway-staging` and `api-gateway-prod` like this:

```bash
kubectl kustomize /course/5/api-gateway/staging | kubectl apply -f -
kubectl kustomize /course/5/api-gateway/prod | kubectl apply -f -
```

Using the Kustomize config at `/course/5/api-gateway` do the following:

**Task**

1. Remove the ConfigMap `horizontal-scaling-config` completely
2. Add HPA named `api-gateway` for the Deployment `api-gateway` with min **2** and max **4 replicas**. It should scale at **50%** average CPU utilisation
3. In prod the HPA should have max **6 replicas**
4. Apply your changes for staging and prod so they're reflected in the cluster

Documentation: [horizontal-pod-autoscale](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/), [kustomization](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
kubectl kustomize /course/5/api-gateway/staging | grep \
  -A12 'kind: HorizontalPodAutoscaler'
# prod: max 6
kubectl kustomize /course/5/api-gateway/prod | grep \
  -E 'maxReplicas|minReplicas'
# HPA api-gateway 2-4, no horizontal-scaling-config
kubectl -n api-gateway-staging get hpa,cm
# HPA api-gateway 2-6, no horizontal-scaling-config
kubectl -n api-gateway-prod get hpa,cm
```
::

::simple-task
---
:tasks: tasks
:name: verify_q5
---
#active
Chưa chấm. Chạy `cka check 5` hoặc nhập `NEXT` bên dưới.

#completed
Question 5 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q5
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 5 sẽ bị dọn sạch, sau đó Question 6 được dựng.

#completed
Đã dọn Question 5. Question 6 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 5
---

```bash
cd /course/5/api-gateway || exit
# namespace: NAMESPACE_REPLACE, debug only
kubectl kustomize base
kubectl kustomize staging
kubectl kustomize prod

# Step 1: remove the ConfigMap from base/api-gateway.yaml,
# staging/api-gateway.yaml
# AND prod/api-gateway.yaml (overlays patch it -> build error
# otherwise)
vim base/api-gateway.yaml staging/api-gateway.yaml prod/api-gateway.yaml

# Step 2: add the HPA to base/api-gateway.yaml
cat >> base/api-gateway.yaml <<'EOF'
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: api-gateway
  minReplicas: 2
  maxReplicas: 4
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 50
EOF

# Step 3: prod patch -> maxReplicas 6 (add to prod/api-gateway.yaml)
cat >> prod/api-gateway.yaml <<'EOF'
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: api-gateway
spec:
  maxReplicas: 6
EOF

kubectl kustomize staging | grep maxReplicas -B5
kubectl kustomize prod | grep maxReplicas -B5

# Step 4: apply
kubectl kustomize staging | kubectl diff -f -
kubectl kustomize staging | kubectl apply -f -
kubectl kustomize prod | kubectl apply -f -

# Kustomize keeps no state -> remote ConfigMaps must be deleted
# manually
kubectl -n api-gateway-staging delete cm horizontal-scaling-config
kubectl -n api-gateway-prod delete cm horizontal-scaling-config
kubectl -n api-gateway-staging get hpa,cm
kubectl -n api-gateway-prod get hpa,cm
```
::

## Question 6: Storage, PV, PVC, Pod volume

**Task**

1. Create a new PersistentVolume named `safari-pv`. It should have a capacity of **2Gi**, accessMode `ReadWriteOnce`, hostPath `/Volumes/Data` and no storageClassName defined.
2. Next create a new PersistentVolumeClaim in Namespace `project-t230` named `safari-pvc`. It should request **2Gi** storage, accessMode `ReadWriteOnce` and should not define a storageClassName. The PVC should be bound to the PV correctly.
3. Finally create a new Deployment `safari` in Namespace `project-t230` which mounts that volume at `/tmp/safari-data`. The Pods of that Deployment should be of image `httpd:2-alpine`.

Documentation: [persistent-volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/), [configure-persistent-volume-storage](https://kubernetes.io/docs/tasks/configure-pod-container/configure-persistent-volume-storage/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# 2Gi RWO Bound to project-t230/safari-pvc, no StorageClass
kubectl get pv safari-pv
kubectl -n project-t230 get pvc safari-pvc       # Bound
kubectl -n project-t230 get deploy safari        # READY 1/1
kubectl -n project-t230 get deploy safari -o yaml | grep -B2 \
  -A2 '/tmp/safari-data'
```
::

::simple-task
---
:tasks: tasks
:name: verify_q6
---
#active
Chưa chấm. Chạy `cka check 6` hoặc nhập `NEXT` bên dưới.

#completed
Question 6 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q6
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 6 sẽ bị dọn sạch, sau đó Question 7 được dựng.

#completed
Đã dọn Question 6. Question 7 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 6
---

```bash
cat > 6_pv.yaml <<'EOF'
kind: PersistentVolume
apiVersion: v1
metadata:
  name: safari-pv
spec:
  capacity:
    storage: 2Gi
  accessModes:
  - ReadWriteOnce
  hostPath:
    path: "/Volumes/Data"
EOF
kubectl create -f 6_pv.yaml

cat > 6_pvc.yaml <<'EOF'
kind: PersistentVolumeClaim
apiVersion: v1
metadata:
  name: safari-pvc
  namespace: project-t230
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 2Gi
EOF
kubectl create -f 6_pvc.yaml
kubectl -n project-t230 get pv,pvc      # both Bound

kubectl -n project-t230 create deploy safari \
  --image=httpd:2-alpine --dry-run=client -o yaml > 6_dep.yaml
# add to the Pod spec:
#   volumes:
#   - name: data
#     persistentVolumeClaim:
#       claimName: safari-pvc
# add to the container:
#   volumeMounts:
#   - name: data
#     mountPath: /tmp/safari-data
vim 6_dep.yaml
kubectl create -f 6_dep.yaml
kubectl -n project-t230 describe pod -l app=safari | grep \
  -A2 Mounts:
```
::

## Question 7: Node and Pod Resource Usage

The `metrics-server` has been installed in the cluster.

Write two bash scripts which use kubectl:

**Task**

1. Script `/course/7/node.sh` should show resource usage of nodes
2. Script `/course/7/pod.sh` should show resource usage of Pods and their containers

Documentation: [resource-usage-monitoring](https://kubernetes.io/docs/tasks/debug/debug-cluster/resource-usage-monitoring/), [quick-reference](https://kubernetes.io/docs/reference/kubectl/quick-reference/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# kubectl top node output
bash /course/7/node.sh
# Pods with their containers (kubectl top pod --containers)
bash /course/7/pod.sh
```
::

::simple-task
---
:tasks: tasks
:name: verify_q7
---
#active
Chưa chấm. Chạy `cka check 7` hoặc nhập `NEXT` bên dưới.

#completed
Question 7 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q7
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 7 sẽ bị dọn sạch, sau đó Question 8 được dựng.

#completed
Đã dọn Question 7. Question 8 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 7
---

```bash
kubectl top -h
kubectl top node
kubectl top pod -h        # --containers

# use full command names, not aliases
echo 'kubectl top node' > /course/7/node.sh
echo 'kubectl top pod --containers=true' > /course/7/pod.sh

bash /course/7/node.sh
bash /course/7/pod.sh
```
::

## Question 8: Update Kubernetes Version and join cluster

Your coworker notified you that node `node-02` is running an older Kubernetes version and is not even part of the cluster yet.

**Task**

1. Update the node's Kubernetes to the exact version of the controlplane
2. Add the node to the cluster using kubeadm

Note: You can connect to the worker node using: `ssh node-02`

Documentation: [kubeadm-upgrade](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-upgrade/), [kubeadm-join](https://kubernetes.io/docs/reference/setup-tools/kubeadm/kubeadm-join/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# the worker is Ready with the controlplane's version
kubectl get nodes -o wide
ssh node-02 'kubelet --version; kubeadm version -o short'
```
::

::simple-task
---
:tasks: tasks
:name: verify_q8
---
#active
Chưa chấm. Chạy `cka check 8` hoặc nhập `NEXT` bên dưới.

#completed
Question 8 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q8
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 8 sẽ bị dọn sạch, sau đó Question 9 được dựng.

#completed
Đã dọn Question 8. Question 9 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 8
---

```bash
# controlplane version, e.g. v1.3x.y
kubectl get node

ssh node-02
kubectl version --client; kubelet --version; kubeadm version
# fails: node is not part of the cluster yet
kubeadm upgrade node

# A) kubelet/kubectl installed from the pkgs.k8s.io apt repo (real
# exam):
apt-get update
# pick the exact controlplane version
apt-cache madison kubelet
apt-mark unhold kubelet kubectl
apt-get install -y kubelet=<VERSION> kubectl=<VERSION>
apt-mark hold kubelet kubectl

# B) if apt does not manage the binaries (kubelet not from a .deb),
# download them:
# or simply: V=v1.3x.y (controlplane version)
V=$(kubectl version -o json 2>/dev/null | grep -m1 gitVersion)
V=v1.3x.y
curl \
  -fsSLo /tmp/kubelet https://dl.k8s.io/release/$V/bin/linux/amd64/kubelet
curl \
  -fsSLo /tmp/kubectl https://dl.k8s.io/release/$V/bin/linux/amd64/kubectl
install -m 0755 /tmp/kubelet "$(command -v kubelet)"
install -m 0755 /tmp/kubectl "$(command -v kubectl)"

systemctl daemon-reload && systemctl restart kubelet
kubelet --version
exit

# on cplane-01: create a join command
kubeadm token create --print-join-command

# on node-02: run the printed command
ssh node-02
kubeadm join ...                       # paste the printed command
# (if it complains: kubeadm reset -f, then join again)
exit

kubectl get node                       # node-02 Ready, same version
```
::

## Question 9: Contact K8s API from inside Pod

There is ServiceAccount `secret-reader` in Namespace `project-swan`.

**Task**

1. Create a Pod of image `nginx:1-alpine` named `api-contact` which uses this ServiceAccount.
2. Exec into the Pod and use curl to manually query all Secrets from the Kubernetes API.
3. Write the result into file `/course/9/result.json`.

Documentation: [access-api-from-pod](https://kubernetes.io/docs/tasks/run-application/access-api-from-pod/), [configure-service-account](https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# secret-reader
kubectl -n project-swan get pod api-contact \
  -o jsonpath='{.spec.serviceAccountName}'; echo
# a SecretList from the API
head -c 300 /course/9/result.json
grep -c '"kind": "SecretList"' /course/9/result.json
```
::

::simple-task
---
:tasks: tasks
:name: verify_q9
---
#active
Chưa chấm. Chạy `cka check 9` hoặc nhập `NEXT` bên dưới.

#completed
Question 9 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q9
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 9 sẽ bị dọn sạch, sau đó Question 10 được dựng.

#completed
Đã dọn Question 9. Question 10 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 9
---

```bash
kubectl run api-contact --image=nginx:1-alpine --dry-run=client \
  -o yaml > 9.yaml
# add:  metadata.namespace: project-swan
#       spec.serviceAccountName: secret-reader
vim 9.yaml
kubectl apply -f 9.yaml

kubectl -n project-swan exec api-contact -it -- sh
  # 403 system:anonymous
  curl -k https://kubernetes.default
  TOKEN=$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)
  curl -k https://kubernetes.default/api/v1/secrets \
    -H "Authorization: Bearer ${TOKEN}"
  # without -k:
  CACERT=/var/run/secrets/kubernetes.io/serviceaccount/ca.crt
  curl \
    --cacert ${CACERT} https://kubernetes.default/api/v1/secrets \
    -H "Authorization: Bearer ${TOKEN}" > result.json
  exit

kubectl -n project-swan exec api-contact -- cat result.json \
  > /course/9/result.json
kubectl auth can-i list secret \
  --as system:serviceaccount:project-swan:secret-reader
```
::

## Question 10: RBAC ServiceAccount Role RoleBinding

**Task**

Create a new ServiceAccount `processor` in Namespace `project-hamster`.

Create a Role and RoleBinding, both named `processor` as well.

These should allow the new SA to only create Secrets and ConfigMaps in that Namespace.

Documentation: [rbac](https://kubernetes.io/docs/reference/access-authn-authz/rbac/), [configure-service-account](https://kubernetes.io/docs/tasks/configure-pod-container/configure-service-account/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# yes
kubectl -n project-hamster auth can-i create secret \
  --as system:serviceaccount:project-hamster:processor
# yes
kubectl -n project-hamster auth can-i create configmap \
  --as system:serviceaccount:project-hamster:processor
# no
kubectl -n project-hamster auth can-i get secret \
  --as system:serviceaccount:project-hamster:processor
# no
kubectl -n project-hamster auth can-i create pod \
  --as system:serviceaccount:project-hamster:processor
```
::

::simple-task
---
:tasks: tasks
:name: verify_q10
---
#active
Chưa chấm. Chạy `cka check 10` hoặc nhập `NEXT` bên dưới.

#completed
Question 10 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q10
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 10 sẽ bị dọn sạch, sau đó Question 11 được dựng.

#completed
Đã dọn Question 10. Question 11 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 10
---

```bash
kubectl -n project-hamster create sa processor
kubectl -n project-hamster create role processor --verb=create \
  --resource=secret --resource=configmap
kubectl -n project-hamster create rolebinding processor \
  --role processor --serviceaccount project-hamster:processor

SA=system:serviceaccount:project-hamster:processor
# yes
kubectl -n project-hamster auth can-i create secret    --as $SA
# yes
kubectl -n project-hamster auth can-i create configmap --as $SA
# no
kubectl -n project-hamster auth can-i create pod       --as $SA
# no
kubectl -n project-hamster auth can-i delete secret    --as $SA
# no
kubectl -n project-hamster auth can-i get configmap    --as $SA
```
::

## Question 11: DaemonSet on all Nodes

**Task**

Use Namespace `project-tiger` for the following.

Create a DaemonSet named `ds-important` with image `httpd:2-alpine` and labels `id=ds-important` and `uuid=18426a0b-5f59-4e10-923f-c0e078e82462`.

The Pods it creates should request **10 millicore** cpu and **10 mebibyte** memory.

The Pods of that DaemonSet should run on all nodes, also controlplanes.

Documentation: [daemonset](https://kubernetes.io/docs/concepts/workloads/controllers/daemonset/), [taint-and-toleration](https://kubernetes.io/docs/concepts/scheduling-eviction/taint-and-toleration/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# DESIRED = READY = number of nodes
kubectl -n project-tiger get ds ds-important
# one Pod on every node, controlplane too
kubectl -n project-tiger get pods -l id=ds-important -o wide
kubectl -n project-tiger get ds ds-important \
  -o jsonpath='{.spec.template.spec.containers[0].resources}'; echo
```
::

::simple-task
---
:tasks: tasks
:name: verify_q11
---
#active
Chưa chấm. Chạy `cka check 11` hoặc nhập `NEXT` bên dưới.

#completed
Question 11 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q11
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 11 sẽ bị dọn sạch, sau đó Question 12 được dựng.

#completed
Đã dọn Question 11. Question 12 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 11
---

```bash
kubectl -n project-tiger create deployment \
  --image=httpd:2-alpine ds-important --dry-run=client -o yaml \
  > 11.yaml
cat > 11.yaml <<'EOF'
apiVersion: apps/v1
kind: DaemonSet
metadata:
  labels:
    id: ds-important
    uuid: 18426a0b-5f59-4e10-923f-c0e078e82462
  name: ds-important
  namespace: project-tiger
spec:
  selector:
    matchLabels:
      id: ds-important
      uuid: 18426a0b-5f59-4e10-923f-c0e078e82462
  template:
    metadata:
      labels:
        id: ds-important
        uuid: 18426a0b-5f59-4e10-923f-c0e078e82462
    spec:
      containers:
      - image: httpd:2-alpine
        name: ds-important
        resources:
          requests:
            cpu: 10m
            memory: 10Mi
      tolerations:
      - effect: NoSchedule
        key: node-role.kubernetes.io/control-plane
EOF
kubectl create -f 11.yaml
kubectl -n project-tiger get ds
kubectl -n project-tiger get pod -l id=ds-important -o wide
```
::

## Question 12: Deployment on all Nodes

Implement the following in Namespace `project-tiger`:

**Task**

1. Create a Deployment named `deploy-important` with **3 replicas**
2. The Deployment and its Pods should have label `id=very-important`
3. First container named `container1` with image `nginx:1-alpine`
4. Second container named `container2` with image `registry.k8s.io/pause:3.10`
5. There should only ever be one Pod of that Deployment running on one worker node, use `topologyKey: kubernetes.io/hostname` for this

Note: this cluster has two worker nodes (`node-01`, `node-02`), so the expected result is 2/3 Ready and one Pod Pending.

Documentation: [inter-pod-affinity-and-anti-affinity](https://kubernetes.io/docs/concepts/scheduling-eviction/assign-pod-node/#inter-pod-affinity-and-anti-affinity), [topology-spread-constraints](https://kubernetes.io/docs/concepts/scheduling-eviction/topology-spread-constraints/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# 2/3 READY with two workers
kubectl -n project-tiger get deploy deploy-important
# one Pod per worker, the third Pending
kubectl -n project-tiger get pods -l id=very-important -o wide
kubectl -n project-tiger get deploy deploy-important \
  -o jsonpath='{.spec.template.spec.containers[*].name}'; echo
```
::

::simple-task
---
:tasks: tasks
:name: verify_q12
---
#active
Chưa chấm. Chạy `cka check 12` hoặc nhập `NEXT` bên dưới.

#completed
Question 12 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q12
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 12 sẽ bị dọn sạch, sau đó Question 13 được dựng.

#completed
Đã dọn Question 12. Question 13 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 12
---

```bash
kubectl -n project-tiger create deployment \
  --image=nginx:1-alpine deploy-important --dry-run=client -o yaml \
  > 12.yaml
cat > 12.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  labels:
    id: very-important
  name: deploy-important
  namespace: project-tiger
spec:
  replicas: 3
  selector:
    matchLabels:
      id: very-important
  template:
    metadata:
      labels:
        id: very-important
    spec:
      containers:
      - image: nginx:1-alpine
        name: container1
      - image: registry.k8s.io/pause:3.10
        name: container2
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
          - labelSelector:
              matchExpressions:
              - key: id
                operator: In
                values:
                - very-important
            topologyKey: kubernetes.io/hostname
      # alternative instead of affinity:
      # topologySpreadConstraints:
      # - maxSkew: 1
      #   topologyKey: kubernetes.io/hostname
      #   whenUnsatisfiable: DoNotSchedule
      #   labelSelector:
      #     matchLabels:
      #       id: very-important
EOF
kubectl create -f 12.yaml
kubectl -n project-tiger get deploy -l id=very-important
kubectl -n project-tiger get pod -o wide -l id=very-important
kubectl -n project-tiger describe pod -l id=very-important \
  | grep FailedScheduling
```
::

## Question 13: Gateway API Ingress

The team from Project r500 wants to replace their Ingress (`networking.k8s.io`) with a Gateway API (`gateway.networking.k8s.io`) solution.

The old Ingress is available at `/course/13/ingress.yaml`.

Perform the following in Namespace `project-r500` and for the already existing Gateway:

**Task**

1. Create a new HTTPRoute named `traffic-director` which replicates the routes from the old Ingress
2. Extend the new HTTPRoute with path `/auto` which forwards to mobile backend if the User-Agent is exactly mobile and to desktop backend otherwise

The existing Gateway is reachable at `http://r500.gateway:30080` which means your implementation should work for these commands:

```bash
curl r500.gateway:30080/desktop
curl r500.gateway:30080/mobile
curl r500.gateway:30080/auto -H "User-Agent: mobile"
curl r500.gateway:30080/auto
```

Documentation: [gateway](https://kubernetes.io/docs/concepts/services-networking/gateway/), [httproute](https://gateway-api.sigs.k8s.io/reference/spec/#httproute)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
kubectl -n project-r500 get httproute traffic-director
curl -s r500.gateway:30080/desktop
curl -s r500.gateway:30080/mobile
# mobile backend
curl -s r500.gateway:30080/auto -H "User-Agent: mobile"
# desktop backend
curl -s r500.gateway:30080/auto
```
::

::simple-task
---
:tasks: tasks
:name: verify_q13
---
#active
Chưa chấm. Chạy `cka check 13` hoặc nhập `NEXT` bên dưới.

#completed
Question 13 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q13
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 13 sẽ bị dọn sạch, sau đó Question 14 được dựng.

#completed
Đã dọn Question 13. Question 14 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 13
---

```bash
kubectl get crd | grep gateway
kubectl get gateway -A
kubectl get gatewayclass
kubectl -n project-r500 get gateway main -o yaml
curl r500.gateway:30080          # 404, no routes yet
cat /course/13/ingress.yaml

cat > 13.yaml <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: traffic-director
  namespace: project-r500
spec:
  parentRefs:
    - name: main
  hostnames:
    - "r500.gateway"
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /desktop
      backendRefs:
        - name: web-desktop
          port: 80
    - matches:
        - path:
            type: PathPrefix
            value: /mobile
      backendRefs:
        - name: web-mobile
          port: 80
    # /auto + header (path AND header in the SAME match entry)
    - matches:
        - path:
            type: PathPrefix
            value: /auto
          headers:
          - type: Exact
            name: user-agent
            value: mobile
      backendRefs:
        - name: web-mobile
          port: 80
    # /auto catch-all -> desktop
    - matches:
        - path:
            type: PathPrefix
            value: /auto
      backendRefs:
        - name: web-desktop
          port: 80
EOF
kubectl apply -f 13.yaml

curl r500.gateway:30080/desktop                  # Web Desktop App
curl r500.gateway:30080/mobile                   # Web Mobile App
# Web Mobile App
curl r500.gateway:30080/auto -H "User-Agent: mobile"
curl r500.gateway:30080/auto                     # Web Desktop App
```
::

## Question 14: Check how long certificates are valid

Perform some tasks on cluster certificates:

**Task**

1. Check how long the `kube-apiserver` server certificate is valid using openssl or cfssl. Write the expiration date into `/course/14/expiration`. Run the kubeadm command to list the expiration dates and confirm both methods show the same one
2. Write the kubeadm command that would renew the `kube-apiserver` certificate into `/course/14/kubeadm-renew-certs.sh`

Documentation: [kubeadm-certs](https://kubernetes.io/docs/tasks/administer-cluster/kubeadm/kubeadm-certs/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
openssl x509 -noout -enddate -in /etc/kubernetes/pki/apiserver.crt
kubeadm certs check-expiration | grep apiserver
cat /course/14/expiration                        # same date
# kubeadm certs renew apiserver
cat /course/14/kubeadm-renew-certs.sh
```
::

::simple-task
---
:tasks: tasks
:name: verify_q14
---
#active
Chưa chấm. Chạy `cka check 14` hoặc nhập `NEXT` bên dưới.

#completed
Question 14 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q14
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 14 sẽ bị dọn sạch, sau đó Question 15 được dựng.

#completed
Đã dọn Question 14. Question 15 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 14
---

```bash
find /etc/kubernetes/pki | grep apiserver
openssl x509 -noout -text -in /etc/kubernetes/pki/apiserver.crt \
  | grep Validity -A2
#   Not After : Oct 29 14:19:27 2026 GMT
openssl x509 -noout -enddate -in /etc/kubernetes/pki/apiserver.crt \
  | cut -d= -f2 > /course/14/expiration
cat /course/14/expiration

kubeadm certs check-expiration | grep apiserver   # same date

echo "kubeadm certs renew apiserver" \
  > /course/14/kubeadm-renew-certs.sh
```
::

## Question 15: NetworkPolicy

There was a security incident where an intruder was able to access the whole cluster from a single hacked backend Pod.

**Task**

To prevent this create a NetworkPolicy called `np-backend` in Namespace `project-snake`.

It should allow the `backend-*` Pods only to:

1. Connect to `db1-*` Pods on port **1111**
2. Connect to `db2-*` Pods on port **2222**

Use the app Pod labels in your policy.

Note: All Pods in the Namespace run plain Nginx images.

This allows simple connectivity tests like:

```bash
kubectl -n project-snake exec POD_NAME -- curl POD_IP:PORT
```

Note: For example, connections from `backend-*` Pods to `vault-*` Pods on port **3333** should no longer work

Note: this playground uses flannel, which does not enforce NetworkPolicies.

The checker verifies the policy itself; the "vault is blocked" connectivity test is skipped.

Documentation: [network-policies](https://kubernetes.io/docs/concepts/services-networking/network-policies/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
kubectl -n project-snake get pods -o wide -L app
kubectl -n project-snake describe netpol np-backend
# from a backend Pod: db1:1111 and db2:2222 work, vault:3333 must
# time out
kubectl -n project-snake exec <backend-pod> -- curl -s -m 2 \
  <db1-ip>:1111
kubectl -n project-snake exec <backend-pod> -- curl -s -m 2 \
  <vault-ip>:3333
```
::

::simple-task
---
:tasks: tasks
:name: verify_q15
---
#active
Chưa chấm. Chạy `cka check 15` hoặc nhập `NEXT` bên dưới.

#completed
Question 15 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q15
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 15 sẽ bị dọn sạch, sau đó Question 16 được dựng.

#completed
Đã dọn Question 15. Question 16 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 15
---

```bash
kubectl -n project-snake get pod -L app -o wide
DB1=$(kubectl -n project-snake get pod db1-0 \
  -o jsonpath='{.status.podIP}')
DB2=$(kubectl -n project-snake get pod db2-0 \
  -o jsonpath='{.status.podIP}')
VAULT=$(kubectl -n project-snake get pod vault-0 \
  -o jsonpath='{.status.podIP}')
# database one
kubectl -n project-snake exec backend-0 -- curl -s "$DB1":1111
# vault secret storage
kubectl -n project-snake exec backend-0 -- curl -s "$VAULT":3333

cat > 15_np.yaml <<'EOF'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: np-backend
  namespace: project-snake
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
    - Egress
  egress:
    - to:                       # rule 1: db1 AND 1111
      - podSelector:
          matchLabels:
            app: db1
      ports:
      - protocol: TCP
        port: 1111
    - to:                       # rule 2: db2 AND 2222
      - podSelector:
          matchLabels:
            app: db2
      ports:
      - protocol: TCP
        port: 2222
EOF
# WRONG: one rule with both podSelectors and both ports -> (db1 OR
# db2) AND (1111 OR 2222)
kubectl create -f 15_np.yaml
kubectl -n project-snake describe networkpolicy np-backend

# works
kubectl -n project-snake exec backend-0 -- curl -s -m 3 "$DB1":1111
# works
kubectl -n project-snake exec backend-0 -- curl -s -m 3 "$DB2":2222
# timeout
kubectl -n project-snake exec backend-0 -- curl -s \
  -m 3 "$VAULT":3333
```
::

## Question 16: Update CoreDNS Configuration

The CoreDNS configuration in the cluster needs to be updated:

**Task**

1. Make a backup of the existing configuration YAML and store it at `/course/16/coredns_backup.yaml`. You should be able to fast recover from the backup
2. Update the CoreDNS configuration in the cluster so that `SERVICE.NAMESPACE.custom-domain` resolves the same as `SERVICE.NAMESPACE.cluster.local` (in addition to it)

Test your configuration for example from a Pod with `busybox:1` image.

These commands should result in an IP address:

```bash
nslookup kubernetes.default.svc.cluster.local
nslookup kubernetes.default.svc.custom-domain
```

Documentation: [dns-custom-nameservers](https://kubernetes.io/docs/tasks/administer-cluster/dns-custom-nameservers/), [dns-pod-service](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
ls -la /course/16/coredns_backup.yaml
kubectl -n kube-system get cm coredns -o yaml | grep custom-domain
kubectl run dns-test --rm -it --restart=Never --image=busybox:1 \
  -- nslookup kubernetes.default.svc.custom-domain
```
::

::simple-task
---
:tasks: tasks
:name: verify_q16
---
#active
Chưa chấm. Chạy `cka check 16` hoặc nhập `NEXT` bên dưới.

#completed
Question 16 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q16
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 16 sẽ bị dọn sạch, sau đó Question 17 được dựng.

#completed
Đã dọn Question 16. Question 17 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 16
---

```bash
kubectl -n kube-system get deploy,pod | grep coredns
kubectl -n kube-system get cm coredns -o yaml \
  > /course/16/coredns_backup.yaml

kubectl -n kube-system edit cm coredns
#   kubernetes cluster.local in-addr.arpa ip6.arpa {
# ->
#   kubernetes custom-domain cluster.local in-addr.arpa ip6.arpa {

kubectl -n kube-system rollout restart deploy coredns
# Running, no errors
kubectl -n kube-system get pod | grep coredns

kubectl run bb --image=busybox:1 -- sh -c 'sleep 1d'
kubectl exec -it bb -- nslookup kubernetes.default.svc.custom-domain
kubectl exec -it bb -- nslookup kubernetes.default.svc.cluster.local
kubectl delete pod bb --force --grace-period=0

# Recover from backup if needed:
#   kubectl diff -f /course/16/coredns_backup.yaml
# kubectl delete -f /course/16/coredns_backup.yaml && kubectl apply
# -f /course/16/coredns_backup.yaml
#   kubectl -n kube-system rollout restart deploy coredns
```
::

## Question 17: Find Container of Pod and check info

**Task**

In Namespace `project-tiger` create a Pod named `tigers-reunite` of image `httpd:2-alpine` with labels `pod=container` and `container=pod`.

Find out on which node the Pod is scheduled.

Ssh into that node and find the containerd container belonging to that Pod.

Using command crictl:

1. Write the ID of the container and the `info.runtimeType` into `/course/17/pod-container.txt` (on the controlplane)
2. Write the logs of the container into `/course/17/pod-container.log` (on the controlplane)

Note: You can connect to the worker node using: `ssh node-01` / `ssh node-02`

Documentation: [crictl](https://kubernetes.io/docs/tasks/debug/debug-cluster/crictl/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# the node it runs on
kubectl -n project-tiger get pod tigers-reunite -o wide
# <container-id> io.containerd.runc.v2
cat /course/17/pod-container.txt
ssh <node> crictl ps --name tigers-reunite       # same container ID
head -3 /course/17/pod-container.log
```
::

::simple-task
---
:tasks: tasks
:name: verify_q17
---
#active
Chưa chấm. Chạy `cka check 17` hoặc nhập `NEXT` bên dưới.

#completed
Question 17 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q17
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 17 sẽ bị dọn sạch, sau đó Question 18 được dựng.

#completed
Đã dọn Question 17. Question 18 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 17
---

```bash
kubectl -n project-tiger run tigers-reunite --image=httpd:2-alpine \
  --labels "pod=container,container=pod"
# -> NODE, e.g. node-01
kubectl -n project-tiger get pod tigers-reunite -o wide

ssh node-01
# container ID, e.g. ba62e5d465ff0
crictl ps | grep tigers-reunite
# "io.containerd.runc.v2"
crictl inspect ba62e5d465ff0 | grep runtimeType
crictl logs ba62e5d465ff0
exit

# on the controlplane:
echo "ba62e5d465ff0 io.containerd.runc.v2" \
  > /course/17/pod-container.txt
ssh node-01 'crictl logs ba62e5d465ff0' \
  &> /course/17/pod-container.log
cat /course/17/pod-container.txt /course/17/pod-container.log
```
::

## Preview Questions

Ba câu dưới đây là phần Preview của Simulator, không thuộc 17 câu chính.

## Question 18: ETCD Information (Preview 1)

The cluster admin asked you to find out the following information about etcd running on the controlplane:

**Task**

1. Server private key location
2. Server certificate expiration date
3. Is client certificate authentication enabled

Write this information into `/course/p1/etcd-info.txt`

Documentation: [configure-upgrade-etcd](https://kubernetes.io/docs/tasks/administer-cluster/configure-upgrade-etcd/), [certificates](https://kubernetes.io/docs/setup/best-practices/certificates/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
cat /course/p1/etcd-info.txt
grep \
  -E 'key-file|client-cert-auth' /etc/kubernetes/manifests/etcd.yaml
openssl x509 -noout -enddate -in /etc/kubernetes/pki/etcd/server.crt
```
::

::simple-task
---
:tasks: tasks
:name: verify_q18
---
#active
Chưa chấm. Chạy `cka check 18` hoặc nhập `NEXT` bên dưới.

#completed
Question 18 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q18
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 18 sẽ bị dọn sạch, sau đó Question 19 được dựng.

#completed
Đã dọn Question 18. Question 19 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 18
---

```bash
kubectl -n kube-system get pod | grep etcd           # static Pod
ls /etc/kubernetes/manifests/
grep -E \
  -- '--(key-file|cert-file|client-cert-auth)=' /etc/kubernetes/manifests/etcd.yaml
#   --cert-file=/etc/kubernetes/pki/etcd/server.crt
#   --client-cert-auth=true
#   --key-file=/etc/kubernetes/pki/etcd/server.key

openssl x509 -noout -text -in /etc/kubernetes/pki/etcd/server.crt \
  | grep Validity -A2

cat > /course/p1/etcd-info.txt <<EOF
Server private key location: /etc/kubernetes/pki/etcd/server.key
Server certificate expiration date: $(openssl x509 -noout -enddate -in /etc/kubernetes/pki/etcd/server.crt | cut -d= -f2)
Is client certificate authentication enabled: yes
EOF
cat /course/p1/etcd-info.txt
```
::

## Question 19: Kube-Proxy iptables (Preview 2)

You're asked to confirm that `kube-proxy` is running correctly.

For this perform the following in Namespace `project-hamster`:

**Task**

1. Create Pod `p2-pod` with image `nginx:1-alpine`
2. Create Service `p2-service` which exposes the Pod internally in the cluster on port **3000->80**
3. Write the iptables rules of the controlplane node belonging to the created Service `p2-service` into file `/course/p2/iptables.txt`
4. Delete the Service and confirm that the iptables rules are gone again

Documentation: [service](https://kubernetes.io/docs/concepts/services-networking/service/), [kube-proxy](https://kubernetes.io/docs/reference/command-line-tools-reference/kube-proxy/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# KUBE-SVC / KUBE-SEP rules of p2-service
cat /course/p2/iptables.txt
# must be gone (step 4)
kubectl -n project-hamster get svc p2-service
# 0 after deleting the Service
iptables-save | grep -c p2-service
```
::

::simple-task
---
:tasks: tasks
:name: verify_q19
---
#active
Chưa chấm. Chạy `cka check 19` hoặc nhập `NEXT` bên dưới.

#completed
Question 19 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q19
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 19 sẽ bị dọn sạch, sau đó Question 20 được dựng.

#completed
Đã dọn Question 19. Question 20 đã sẵn sàng, kéo xuống để làm tiếp.
::

::hint-box
---
:summary: Lời giải Question 19
---

```bash
kubectl -n project-hamster run p2-pod --image=nginx:1-alpine
kubectl -n project-hamster expose pod p2-pod --name p2-service \
  --port 3000 --target-port 80
kubectl -n project-hamster get pod,svc,endpointslice -o wide

crictl ps | grep kube-proxy
crictl logs "$(crictl ps --name kube-proxy -q | head -1)" 2>&1 \
  | grep -i proxier
iptables-save | grep p2-service
iptables-save | grep p2-service > /course/p2/iptables.txt
kubectl -n project-hamster delete svc p2-service
iptables-save | grep p2-service          # nothing anymore
```
::

## Question 20: Change Service CIDR (Preview 3)

**Task**

1. Create a Pod named `check-ip` in Namespace `default` using image `httpd:2-alpine`
2. Expose it on port **80** as a ClusterIP Service named `check-ip-service`. Remember/output the IP of that Service
3. Change the Service CIDR to `11.96.0.0/12` for the cluster
4. Create a second Service named `check-ip-service2` pointing to the same Pod

Note: The second Service should get an IP address from the new CIDR range

Documentation: [extend-service-ip-ranges](https://kubernetes.io/docs/tasks/network/extend-service-ip-ranges/), [service](https://kubernetes.io/docs/concepts/services-networking/service/)

::hint-box
---
:summary: Tự kiểm tra như khi đi thi (không có lệnh chấm)
---
Trong phòng thi không có `cka check`: tự xác nhận bằng các lệnh này trước khi chuyển câu.

```bash
# service2 IP inside 11.96.0.0/12
kubectl get svc check-ip-service check-ip-service2
grep service-cluster-ip-range /etc/kubernetes/manifests/kube-apiserver.yaml /etc/kubernetes/manifests/kube-controller-manager.yaml
# newer clusters: ServiceCIDR objects
kubectl get servicecidr 2>/dev/null
```
::

::simple-task
---
:tasks: tasks
:name: verify_q20
---
#active
Chưa chấm. Chạy `cka check 20` hoặc nhập `NEXT` bên dưới.

#completed
Question 20 đạt! ✅
::

::user-input-task
---
:tasks: tasks
:name: next_q20
:validateRegex: ^[ ]*([Nn][Ee][Xx][Tt]|[Ss][Kk][Ii][Pp])[ ]*$
---
#active
Nhập `NEXT` (chấm rồi chuyển câu) hoặc `SKIP` (bỏ qua). Môi trường của Question 20 sẽ bị dọn sạch, sau đó bài thi kết thúc.

#completed
Đã dọn Question 20. Bạn đã làm hết 20 câu.
::

::hint-box
---
:summary: Lời giải Question 20
---

```bash
kubectl run check-ip --image=httpd:2-alpine
kubectl expose pod check-ip --name check-ip-service --port 80
kubectl get svc check-ip-service           # e.g. 10.97.6.41

vim /etc/kubernetes/manifests/kube-apiserver.yaml
#   - --service-cluster-ip-range=11.96.0.0/12
# wait for kube-apiserver restart
watch crictl ps
vim /etc/kubernetes/manifests/kube-controller-manager.yaml
#   - --service-cluster-ip-range=11.96.0.0/12

kubectl get servicecidr
cat <<'EOF' | kubectl apply -f -
apiVersion: networking.k8s.io/v1
kind: ServiceCIDR
metadata:
  name: svc-cidr-new
spec:
  cidrs:
  - 11.96.0.0/12
EOF
# stays Terminating while old IPs exist
kubectl delete servicecidr kubernetes --wait=false
kubectl get servicecidr

kubectl expose pod check-ip --name check-ip-service2 --port 80
# check-ip-service2 -> 11.x.x.x
kubectl get svc
```
::
