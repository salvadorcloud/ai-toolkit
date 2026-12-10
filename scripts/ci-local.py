#!/usr/bin/env python3
"""ci-local.py - run a repository's GitHub Actions workflow here, as hosted CI would run it for a
pull request (TK-131, hardened by TK-132). `sct ci --local` is its entry point.

WHY THIS EXISTS. On 2026-10-23 the account's Actions budget ran out and GitHub refused to start
any job: "The job was not started because an Actions budget is preventing further use". The gates
themselves are shell commands any machine can run, so this runs them. It reads the workflow file
at the head being judged, never a copy of its commands, because a copy drifts from what CI checks
(G49, and the single-source rule).

WHAT IT JUDGES. A commit, never a working tree: <ref> (default HEAD), against the base branch
(default main) as `origin` has it. The base is fetched with your own credentials first; then
everything runs in throwaway clones of a local bare repository holding just the base, the head
and the tags. It refuses a head the base has moved past, because hosted CI would judge the merge.

THE FOUR LESSONS from the hand-run that landed #191 and #195, applied here:
  1. Every step runs under an EMPTY HOME, so the operator's overlay and global git config cannot
     make a gate pass. An empty HOME also has no user-site PyYAML, so the repository's pinned
     `.venv` goes first on PATH (this checkout's, else the main worktree's, else the toolkit's).
  2. The clones' `origin` is that local bare repository. An https fetch under an empty HOME has no
     credentials, so the workflow's own `git fetch origin <base>` must reach a local origin.
  3. Every job gets its own fresh clone. The docs-moved step's depth-1 base fetch cuts the history
     of the clone it runs in (TD-022, "CI re-shallows the base"); a gitleaks scan in
     that clone would then see "the pull request's commits" as nearly the whole history.
  4. gitleaks scans the pull request's commits only (`--no-merges --first-parent base..head`).
     Whole-history gitleaks always reports the two recorded placeholders (TD-024, the weekly
     scheduled run), so it is not a pull-request check.

HOW EACH STEP IS TREATED.
  run:   GitHub's expressions are substituted for a pull_request event, the workflow, job and
         step `env:` applied, and the script run as GitHub runs it on Linux:
         `bash --noprofile --norc -eo pipefail`, from the job's clone.
  uses:  actions/checkout becomes the fresh clone, honouring `fetch-depth` (GitHub's default 1).
         gitleaks/gitleaks-action becomes `gitleaks detect` over the pull request's commits, in
         that job's own clone; gitleaks must be installed. actions/setup-python becomes a fresh
         venv from this machine's python3, first on PATH for the rest of that job, so `pip`
         resolves as it does on a runner; it is recorded `local`, naming the version used and
         the version asked for, and never counts as a pass. Any other action cannot be
         reproduced here, so it FAILS: a step that did not run cannot pass.
  if:    `github.event_name == '<e>'` and `!=`, alone or joined by && or ||, are evaluated. A
         condition that cannot be evaluated FAILS the step rather than guessing.
  Each step prints pass, FAIL, skip or local. A skip (a false `if:`) and a local stand-in never
  count as a pass. The run
  exits 0 only when every applicable step passed and at least one ran.

WHERE IT DEPARTS FROM HOSTED CI, stated so the record can be read for what it is:
  - Machine: this one (macOS or Linux), with its own git, bash, python3 and gitleaks, not
    ubuntu-latest. The environment is cut down to PATH, locale, TMPDIR and user names; PATH keeps
    only entries outside your home directory, plus the pinned venv.
  - The head: CI checks out refs/pull/N/merge. Because a head behind its base is refused, the
    merge's tree is the head's tree, so the head itself is checked out.
  - Secrets: SENSITIVE_TOKENS is the token list derived on this machine by
    `check-public-ready.sh --emit-tokens`, so the public-readiness step takes its `--strict`
    branch, never weaker than CI. With no list here the run refuses to start. GITHUB_TOKEN and
    any other secret are empty and named in the record.
  - After a failing step the job's later steps still run, so one run names every failure; on
    GitHub they would not run. The result is FAIL either way.
  - Events: pull_request by default. `--event push` simulates a push of the head to the base
    branch, taking the pushed range to be base..head. Schedule is not simulated.

THE RECORD. `<git common dir>/sct-ci-local/<full sha>.txt`, never tracked, also printed. Its last
line is `RESULT PASS` or `RESULT FAIL`. sc-land-pr section 2a reads it, and only with the
operator's explicit override for that pull request (TK-132).

Usage: ci-local.py [--base main] [--title TITLE] [--workflow PATH] [--job NAME ...]
                   [--event pull_request|push] [--keep] [REF]
Exit 0 every applicable step passed, 1 a step failed, 2 cannot run.
"""
import argparse, hashlib, os, platform, re, shutil, subprocess, sys, tempfile, time

HERE = os.path.dirname(os.path.abspath(__file__))
SCT_HOME = os.path.dirname(HERE)


def die(msg, code=2):
    print("ci-local: %s" % msg, file=sys.stderr)
    sys.exit(code)


def run(cmd, cwd=None, env=None, check=True):
    r = subprocess.run(cmd, cwd=cwd, env=env, capture_output=True, text=True)
    if check and r.returncode != 0:
        die("%s failed: %s" % (" ".join(cmd[:4]), (r.stderr or r.stdout).strip()[-400:]))
    return r


def git(*args, cwd=None, env=None, check=True):
    return run(["git"] + list(args), cwd=cwd, env=env, check=check).stdout.strip()


# ---------------------------------------------------------------- environment
def find_venv(root):
    """The pinned venv: this checkout's, else its main worktree's, else the toolkit's own (or the
    toolkit's main worktree's, when the toolkit runs from a worktree)."""
    cands = []
    for top in (root, SCT_HOME):
        cands.append(os.path.join(top, ".venv"))
        common = git("rev-parse", "--path-format=absolute", "--git-common-dir", cwd=top, check=False)
        if common and os.path.basename(common) == ".git":
            cands.append(os.path.join(os.path.dirname(common), ".venv"))
    for c in cands:
        if os.access(os.path.join(c, "bin", "python3"), os.X_OK):
            return c
    return None


def sandbox_env(home, venv):
    real_home = os.path.realpath(os.path.expanduser("~"))
    keep = []
    for p in os.environ.get("PATH", "").split(os.pathsep):
        rp = os.path.realpath(p) if p else ""
        if not rp or rp == real_home or rp.startswith(real_home + os.sep):
            continue
        keep.append(p)
    if venv:
        keep.insert(0, os.path.join(venv, "bin"))
    env = {"PATH": os.pathsep.join(keep), "HOME": home, "CI": "true", "SCT_CI_LOCAL": "1"}
    for k in ("LANG", "LC_ALL", "LC_CTYPE", "TERM", "TMPDIR", "USER", "LOGNAME", "SHELL"):
        if k in os.environ:
            env[k] = os.environ[k]
    # No system or global git config can reach a gate either; CI has neither of the operator's.
    env["GIT_CONFIG_NOSYSTEM"] = "1"
    return env


def ensure_yaml(venv):
    try:
        import yaml  # noqa: F401
        return
    except ImportError:
        pass
    py = os.path.join(venv, "bin", "python3") if venv else None
    # A venv's python3 is a symlink to the base interpreter, so compare prefixes, not binaries.
    in_venv = venv and os.path.realpath(sys.prefix) == os.path.realpath(venv)
    if py and not in_venv and not os.environ.get("SCT_CI_LOCAL_REEXEC"):
        os.environ["SCT_CI_LOCAL_REEXEC"] = "1"
        os.execv(py, [py, os.path.abspath(__file__)] + sys.argv[1:])
    die("pyyaml is not importable here or in a pinned .venv; run `bash scripts/setup-venv.sh`")


# ---------------------------------------------------------------- expressions and conditions
EXPR = re.compile(r"\$\{\{\s*(.*?)\s*\}\}")
LOCAL_SECRETS = {"SENSITIVE_TOKENS"}   # secrets this machine can provide, never weaker than CI


def expand(text, ctx, secrets, notes):
    """Substitute expressions. Returns (text, unknown expressions)."""
    unknown = []

    def one(m):
        key = m.group(1)
        if key in ctx:
            return ctx[key]
        if key.startswith("secrets."):
            name = key[len("secrets."):]
            if name in secrets:
                return secrets[name]
            notes.add("secret %s is empty here" % name)
            return ""
        unknown.append(key)
        return ""
    return EXPR.sub(one, str(text)), unknown


def condition(expr, event):
    """True, False, or None when it cannot be evaluated here."""
    if expr is None:
        return True
    if isinstance(expr, bool):
        return expr
    e = EXPR.sub(lambda m: m.group(1), str(expr)).strip()

    def atom(a):
        a = a.strip()
        m = re.fullmatch(r"github\.event_name\s*(==|!=)\s*'([^']*)'", a)
        if not m:
            return None
        return (event == m.group(2)) if m.group(1) == "==" else (event != m.group(2))
    if "&&" in e and "||" in e:
        return None
    parts, op = (e.split("&&"), all) if "&&" in e else (e.split("||"), any)
    vals = [atom(p) for p in parts]
    if None in vals:
        return None
    return op(vals)


# ---------------------------------------------------------------- the local origin and clones
def make_origin(src, path, base, base_sha, head_name, sha, env):
    """A bare repository holding only the base, the head and the tags, like the forge would."""
    git("clone", "--bare", "--quiet", src, path, env=env)
    for ref in git("for-each-ref", "--format=%(refname)", "refs/heads", "refs/remotes", cwd=path, env=env).splitlines():
        git("update-ref", "-d", ref, cwd=path, env=env)
    git("update-ref", "refs/heads/" + base, base_sha, cwd=path, env=env)
    git("update-ref", "refs/heads/" + head_name, sha, cwd=path, env=env)
    git("symbolic-ref", "HEAD", "refs/heads/" + base, cwd=path, env=env)


def checkout(origin, ws, head_name, sha, depth, env):
    git("-c", "init.defaultBranch=main", "init", "--quiet", ws, env=env)
    git("remote", "add", "origin", "file://" + origin, cwd=ws, env=env)
    if depth == 0:
        git("fetch", "--quiet", "--prune", "origin", "+refs/heads/*:refs/remotes/origin/*",
            "+refs/tags/*:refs/tags/*", cwd=ws, env=env)
    else:
        git("fetch", "--quiet", "--no-tags", "--depth=%d" % depth, "origin",
            "+refs/heads/%s:refs/remotes/origin/%s" % (head_name, head_name), cwd=ws, env=env)
    git("checkout", "--quiet", "--detach", sha, cwd=ws, env=env)


# ---------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(prog="sct ci --local")
    ap.add_argument("ref", nargs="?", default="HEAD")
    ap.add_argument("--base", default="main")
    ap.add_argument("--title", default="")
    ap.add_argument("--workflow", default=".github/workflows/ci.yml")
    ap.add_argument("--job", action="append", default=[])
    ap.add_argument("--event", default="pull_request", choices=["pull_request", "push"])
    ap.add_argument("--keep", action="store_true", help="keep the scratch clones and print where")
    a = ap.parse_args()

    root = git("rev-parse", "--show-toplevel")
    venv = find_venv(root)
    ensure_yaml(venv)
    import yaml

    sha = git("rev-parse", "--verify", "--quiet", a.ref + "^{commit}", cwd=root, check=False)
    if not sha:
        die("no commit %s to judge" % a.ref)
    notes = set()
    if not venv:
        notes.add("no pinned .venv found: python3 on the cut-down PATH")
    if sha == git("rev-parse", "HEAD", cwd=root) and git("status", "--porcelain", "--untracked-files=no", cwd=root):
        notes.add("the checkout has uncommitted changes; they are not judged, the commit is")

    # The base, fetched with the caller's own credentials; the clones then read it locally.
    if subprocess.run(["git", "fetch", "--quiet", "origin", a.base], cwd=root, capture_output=True).returncode != 0:
        notes.add("could not fetch origin/%s; judged against the copy this machine already had" % a.base)
    base_sha = git("rev-parse", "--verify", "--quiet", "refs/remotes/origin/%s^{commit}" % a.base, cwd=root, check=False)
    if not base_sha:
        die("no origin/%s to judge against" % a.base)
    if subprocess.run(["git", "merge-base", "--is-ancestor", base_sha, sha], cwd=root).returncode != 0:
        die("origin/%s has moved past %s; hosted CI would judge the merge, so merge origin/%s in first"
            % (a.base, sha[:7], a.base))

    if not a.title:
        a.title = git("log", "-1", "--format=%s", sha, cwd=root)
    head_name = git("rev-parse", "--abbrev-ref", a.ref, cwd=root, check=False)
    if not head_name or head_name == "HEAD" or head_name == a.base:
        head_name = "sct-ci-local/head"

    r = run(["git", "show", "%s:%s" % (sha, a.workflow)], cwd=root, check=False)
    if r.returncode != 0:
        die("no workflow %s at %s" % (a.workflow, sha[:7]))
    wf_text = r.stdout
    wf = yaml.safe_load(wf_text)
    if not isinstance(wf, dict) or not isinstance(wf.get("jobs"), dict):
        die("%s at %s has no jobs" % (a.workflow, sha[:7]))
    jobs = wf["jobs"]
    names = a.job or list(jobs)
    for n in names:
        if n not in jobs:
            die("no job %s in %s (jobs: %s)" % (n, a.workflow, ", ".join(jobs)))

    tmp = tempfile.mkdtemp(prefix="sct-ci-local-")
    try:
        return judge(a, root, tmp, venv, sha, base_sha, head_name, wf, wf_text, jobs, names, notes, yaml)
    finally:
        if a.keep:
            print("scratch kept: %s" % tmp, file=sys.stderr)
        else:
            shutil.rmtree(tmp, ignore_errors=True)


def judge(a, root, tmp, venv, sha, base_sha, head_name, wf, wf_text, jobs, names, notes, yaml):
    home = os.path.join(tmp, "home"); os.makedirs(home)
    runner_temp = os.path.join(tmp, "runner-temp"); os.makedirs(runner_temp)
    env0 = sandbox_env(home, venv)

    # Secrets the workflow asks for. SENSITIVE_TOKENS is derived here or the run refuses.
    secrets = {}
    asked = yaml.safe_dump([wf.get("env") or {}] + [jobs[n] for n in names])
    if "secrets.SENSITIVE_TOKENS" in asked:
        tf = os.path.join(tmp, "tokens.txt")
        rc = subprocess.run(["bash", os.path.join(SCT_HOME, "scripts", "check-public-ready.sh"),
                             "--emit-tokens", tf], cwd=root).returncode
        if rc != 0:
            die("no sensitive-token list on this machine, so the public-readiness step would take "
                "its degraded branch, weaker than hosted CI; refusing to run (provide SCT_TOKENS_FILE)")
        with open(tf) as fh:
            secrets["SENSITIVE_TOKENS"] = fh.read().rstrip("\n")
        os.remove(tf)

    pr = a.event == "pull_request"
    origin = os.path.join(tmp, "origin.git")
    make_origin(root, origin, a.base, base_sha, head_name, sha, env0)

    ctx = {
        "github.event_name": a.event,
        "github.base_ref": a.base if pr else "",
        "github.head_ref": head_name if pr else "",
        "github.ref": "refs/pull/local/merge" if pr else "refs/heads/" + a.base,
        "github.sha": sha,
        "github.event.pull_request.title": a.title if pr else "",
        "runner.temp": runner_temp,
    }
    wf_env = wf.get("env") or {}
    lines, fails, passed = [], 0, 0
    started = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())

    def report(state, label, why=""):
        line = "%-5s %s%s" % (state, label, ("  (%s)" % why) if why else "")
        lines.append(line)
        print(line, flush=True)

    for jname in names:
        job = jobs[jname] or {}
        jc = condition(job.get("if"), a.event)
        if jc is False:
            report("skip", "%s (whole job)" % jname, "if: %s" % job.get("if"))
            continue
        if jc is None:
            report("FAIL", "%s (whole job)" % jname, "job condition cannot be evaluated here: %s" % job.get("if"))
            fails += 1
            continue
        ws = os.path.join(tmp, "jobs", jname)
        os.makedirs(ws)
        have_clone = False
        job_env = job.get("env") or {}
        job_path = None
        for i, st in enumerate(job.get("steps") or [], 1):
            label = "%s / %s" % (jname, st.get("name") or st.get("uses") or ("step %d" % i))
            c = condition(st.get("if"), a.event)
            if c is False:
                report("skip", label, "if: %s" % st.get("if"))
                continue
            if c is None:
                report("FAIL", label, "condition cannot be evaluated here: %s" % st.get("if"))
                fails += 1
                continue

            if "uses" in st:
                action = str(st["uses"]).split("@")[0]
                with_ = st.get("with") or {}
                if action == "actions/checkout":
                    extra = sorted(set(with_) - {"fetch-depth"})
                    if extra:
                        report("FAIL", label, "checkout inputs not reproduced here: %s" % ", ".join(extra))
                        fails += 1
                        continue
                    depth = int(with_.get("fetch-depth", 1))
                    checkout(origin, ws, head_name, sha, depth, env0)
                    have_clone = True
                    report("pass", label, "fresh clone at %s, fetch-depth %d, origin is local" % (sha[:7], depth))
                    passed += 1
                    continue
                if action == "gitleaks/gitleaks-action":
                    if not have_clone:
                        report("FAIL", label, "no checkout in this job to scan")
                        fails += 1
                        continue
                    gl = shutil.which("gitleaks", path=env0["PATH"])
                    if not gl:
                        report("FAIL", label, "gitleaks is not installed")
                        fails += 1
                        continue
                    opts = "--no-merges --first-parent %s..%s" % (base_sha, sha)
                    r = subprocess.run([gl, "detect", "--source", ws, "--no-banner", "--redact",
                                        "--log-opts=" + opts], cwd=ws, env=env0, capture_output=True, text=True)
                    why = "gitleaks detect over the %s commits, %s..%s, in this job's own clone" % (
                        "pull request's" if pr else "pushed", base_sha[:7], sha[:7])
                    if r.returncode == 0:
                        report("pass", label, why); passed += 1
                    else:
                        report("FAIL", label, why); fails += 1
                        print((r.stdout + r.stderr)[-2000:], file=sys.stderr)
                    continue
                if action == "actions/setup-python":
                    # A runner gets an interpreter with pip on PATH from this action. Failing it
                    # would fail every workflow that installs with pip, a failure hosted CI never
                    # has; a fresh venv supplies the same contract for the rest of this job. The
                    # version may differ from the one asked for, so this is recorded `local`,
                    # never `pass`: the interpreter is a stand-in, not the one CI installs.
                    want = str(with_.get("python-version") or "unstated")
                    vdir = os.path.join(tmp, "venvs", re.sub(r"[^A-Za-z0-9_.-]", "_", jname))
                    r = subprocess.run([sys.executable, "-m", "venv", vdir], env=env0,
                                       capture_output=True, text=True)
                    if r.returncode != 0:
                        report("FAIL", label, "could not create a venv to stand in for it")
                        fails += 1
                        print((r.stdout + r.stderr)[-2000:], file=sys.stderr)
                        continue
                    job_path = os.path.join(vdir, "bin")
                    report("local", label, "fresh venv on Python %s first on PATH for this job; workflow asks for %s"
                           % (platform.python_version(), want))
                    continue
                report("FAIL", label, "uses: %s cannot be reproduced here, so it cannot pass" % action)
                fails += 1
                continue

            if "run" not in st:
                report("FAIL", label, "neither run: nor uses:")
                fails += 1
                continue
            shell = st.get("shell") or job.get("defaults", {}).get("run", {}).get("shell") or "bash"
            if shell != "bash":
                report("FAIL", label, "shell %s is not reproduced here" % shell)
                fails += 1
                continue
            script, unknown = expand(st["run"], ctx, secrets, notes)
            env = dict(env0)
            env.update({"GITHUB_EVENT_NAME": a.event, "GITHUB_BASE_REF": ctx["github.base_ref"],
                        "GITHUB_HEAD_REF": ctx["github.head_ref"], "GITHUB_REF": ctx["github.ref"],
                        "GITHUB_SHA": sha, "GITHUB_WORKSPACE": ws, "RUNNER_TEMP": runner_temp})
            for scope in (wf_env, job_env, st.get("env") or {}):
                for k, v in scope.items():
                    env[str(k)], u = expand(v, ctx, secrets, notes)
                    unknown += u
            if job_path:
                env["PATH"] = job_path + os.pathsep + env.get("PATH", "")
            if unknown:
                report("FAIL", label, "expression not known here: %s" % ", ".join(sorted(set(unknown))))
                fails += 1
                continue
            cwd = os.path.join(ws, st["working-directory"]) if st.get("working-directory") else ws
            sf = os.path.join(tmp, "step-%s-%d.sh" % (jname, i))
            with open(sf, "w") as fh:
                fh.write(script)
            print("  ... %s" % label, file=sys.stderr, flush=True)
            r = subprocess.run(["bash", "--noprofile", "--norc", "-eo", "pipefail", sf],
                               cwd=cwd, env=env, capture_output=True, text=True)
            os.remove(sf)
            if r.returncode == 0:
                report("pass", label); passed += 1
            else:
                report("FAIL", label, "exit %d" % r.returncode); fails += 1
                tail = (r.stdout + r.stderr).strip().splitlines()[-15:]
                print("\n".join("    " + t for t in tail), file=sys.stderr)

    digest = hashlib.sha256(wf_text.encode()).hexdigest()[:16]
    head = [
        "ci-local record (TK-131, TK-132)",
        "head      %s" % sha,
        "base      origin/%s at %s" % (a.base, base_sha),
        "event     %s" % (("pull_request titled %r" % a.title) if pr else "push to " + a.base),
        "workflow  %s at the head, sha256:%s" % (a.workflow, digest),
        "jobs      %s" % ", ".join(names),
        "runner    a fresh clone per job, empty HOME, local origin, %s" % (
            "pinned .venv first on PATH" if venv else "no pinned .venv"),
        "secrets   %s" % ("SENSITIVE_TOKENS derived on this machine (public readiness runs --strict)"
                          if "SENSITIVE_TOKENS" in secrets else "none provided"),
        "started   %s" % started,
    ]
    head += ["note      %s" % n for n in sorted(notes)]
    skips = sum(1 for l in lines if l.startswith("skip"))
    result = "PASS" if fails == 0 and passed > 0 else "FAIL"
    text = "\n".join(head + [""] + lines + ["", "%d passed, %d failed, %d skipped (a skip is not a pass)"
                                            % (passed, fails, skips), "RESULT %s" % result]) + "\n"

    common = git("rev-parse", "--path-format=absolute", "--git-common-dir", cwd=root)
    outdir = os.path.join(common, "sct-ci-local")
    os.makedirs(outdir, exist_ok=True)
    rec = os.path.join(outdir, sha + ".txt")
    with open(rec, "w") as fh:
        fh.write(text)
    print("")
    sys.stdout.write(text)
    print("record: %s" % rec)
    return 0 if result == "PASS" else 1


if __name__ == "__main__":
    sys.exit(main())
