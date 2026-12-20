# dotfiles

Personal machine configuration, version controlled.

## Getting started

Once per machine, and all of it before the first commit from that machine: commits made
earlier are unsigned and show as `Unverified` on GitHub.

1.  **Clone and bootstrap.** Clone over HTTPS, because SSH needs a key that does not exist
    yet. Re-run `bootstrap.sh` after a `git pull` to apply changes.

    ```
    git clone https://github.com/jeffsmohan/dotfiles.git
    cd dotfiles
    ./bootstrap.sh
    ```

2.  **Set the values this repo deliberately does not carry.**

    ```
    git config --file ~/.config/git/config.local user.email <address>
    ```

3.  **Set up a key for signing and pushing.** One key per machine handles both jobs GitHub
    needs: signing commits and authenticating over SSH. It never leaves the machine, so it
    has to be made there.

    1.  Open [Secretive](https://github.com/maxgoedjen/secretive) (installed by
        bootstrap), which starts its agent, and create a key named `git` with
        **Authentication not required when Mac unlocked**. The name becomes the key
        comment, which is how the commands below pick it out once Secretive holds more
        than one key.
    2.  Open a new shell, where `SSH_AUTH_SOCK` points at the Secretive agent, and log in
        to GitHub. When it offers to upload an SSH key, skip it: it only knows the files
        in `~/.ssh`, and the next steps register the Secretive key.

        ```
        gh auth login
        gh auth refresh -h github.com -s admin:ssh_signing_key -s admin:public_key
        ```

    3.  Export the public key and register it with GitHub twice. GitHub keeps signing and
        authentication keys in separate lists and consults each only for its own purpose:
        one verifies commits, the other pushes them.

        ```
        ssh-add -L | grep git@secretive > ~/.ssh/id_secretive_git.pub
        # The title defaults to the key comment; if GitHub rejects it as non-ASCII, pass --title
        gh ssh-key add --type signing ~/.ssh/id_secretive_git.pub
        gh ssh-key add --type authentication ~/.ssh/id_secretive_git.pub
        ```

    4.  Sign commits with it:

        ```
        git config --file ~/.config/git/config.local user.signingkey ~/.ssh/id_secretive_git.pub
        ```

    5.  Move the clone off HTTPS, now that a key can authenticate:

        ```
        git remote set-url origin git@github.com:jeffsmohan/dotfiles.git
        ```

## Principles

**Every top-level directory is a [stow](https://www.gnu.org/software/stow/) package**, and
a file's path inside a package is its path relative to `$HOME`. So
`git/.config/git/ignore` deploys to `~/.config/git/ignore`, and the layout of this repo is
the documentation for where things go. `bootstrap.sh` deploys all of them;
`stow <package>` deploys one.

**Anything non-obvious gets an ADR.** The files record _what_ is configured and
[`docs/adr/`](docs/adr/) records _why_ — including the options that were rejected and what
would justify revisiting. They are short on purpose; `template.md` carries the budgets.
Start at [0000](docs/adr/0000-record-architecture-decisions.md). Read the relevant record
before changing something; add one when the reasoning would otherwise be lost.

**Preferences, not context.** These are the settings that should follow me to every
machine, work or personal. Anything that belongs to one employer, one project, or one
laptop — an email address, a credential, a path that only exists here — is layered on
locally on that machine and does not live in this repo.

**This repo is public.** That layering is what keeps it safe to be: tracked files pull in
a machine-local counterpart if one exists and carry on without it if not, so nothing
private ever has to be committed to make the setup work.

**The `Brewfile` installs this repo's dependencies, not the machine's.** It lists only
what tracked config here needs. Whatever else you install with `brew` is untouched.

**Formatting has one authority.** Editors, agents, and hand edits all disagree; pre-commit
settles it on the way in.
