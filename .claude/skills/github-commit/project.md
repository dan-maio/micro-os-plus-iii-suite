# Commit — µOS++ IIIe Suite Rules

The rules of the `github-commit` skill that are specific to this
project. They extend `SKILL.md`, and take precedence where they differ.

## Which Repository

- A commit of the suite contains only the files of the suite (the
  Markdown files, `package.json`, `.gitmodules`, `.claude/`, `.github/`,
  and `maintenance/`), or only the updated submodule pointers; never
  both in the same commit.
- A change to a file inside a submodule is committed in that submodule
  (`git -C <path> ...`), with the conventions of that repository
  (for the core, `rtos/.claude/skills/github-commit/project.md`, which
  also lists the `CHANGELOG.md` rule and the tests to run), and only
  with the approval of the user. Check `git -C <path> status` and the
  current branch first.
- The commit of the pointers is made last, after the commits of the
  submodules, with a subject such as `update submodules`, and a body
  that lists, for each submodule, the old and the new short hash and
  the subject of each commit that moved in. It records a set of commits
  that were tested together (see "Tests" in
  `.github/skills/project.md`); say in the body which tests were run.
- A change to the port contract is committed in the core and in each
  implemented port (each with its own message, which says which commits
  of the other repositories it needs), and the pointer commit follows.

## Issues

- A GitHub issue is **not** mandatory for a commit of the suite; this
  replaces the rule of `SKILL.md` (Procedure 2, "Commits without an
  Issue"). Most commits of the suite have none. Do not ask for an issue
  number, and do not offer to create an issue; the user does not have to
  decide it explicitly. A commit without an issue has the usual subject,
  has no `Fixes` trailer, and has no issue comment.
- A commit of the suite that fixes an issue of the suite, which the user
  mentioned, refers to it, and the closing comment is added to that
  issue only when the user asks for it (and not when the user says
  "no gh"), as in `SKILL.md`.
- The issues of the components are closed by the commits of the
  components, in their repositories; the pointer commit of the suite
  does not close them (do not use `Fixes #N` there, since the number
  would refer to the suite issues).

## Files Not to Commit

See "Files Not to Commit" in `.github/skills/project.md`; in particular,
a submodule that shows as modified is staged only when the user says so.

## Message Length

Messages are usually short: the subject alone is enough for a small or
obvious change, and one or two lines of body are enough for most others.
Only a large commit (many files, a change of behaviour, or decisions that
are not obvious from the diff) needs a longer text; do not pad the body
to look thorough. This replaces the "usually three short paragraphs"
guidance of `SKILL.md`, and the requirement of a body for a fix applies
only to a fix that is not obvious from its subject. Do not state in the
body what was not checked as if it were verified.
