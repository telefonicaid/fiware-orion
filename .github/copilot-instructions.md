# Copilot instructions for fiware-orion

-   The code analysed by SonarQube lives in `src/` (C++14).
-   Validate every change from the repository root. Unit tests (they also build the broker) need a MongoDB server in
    `localhost:27017`:
    -   `docker run -d --rm --network host mongo:8.0`
    -   `docker run --rm --network host -v $(pwd):/opt/fiware-orion telefonicaiot/fiware-orion:ci build -miqts unit`
-   Check license headers and code style with
    `docker run --rm -v $(pwd):/opt/fiware-orion telefonicaiot/fiware-orion:ci build -ts compliance`.
-   Follow the code style guidelines in `doc/manuals/devel/contribution_guidelines.md`.
-   Keep the existing license header at the top of every source file.

## Fixing SonarQube issues

Issues labelled `sonarqube` are generated from SonarQube and list the findings of a single rule.

-   Fix only the findings listed in the issue, without changing the behaviour of the code.
-   Avoid unrelated refactors or formatting changes, so the pull request stays easy to review.
-   If a finding looks like a false positive, or fixing it would change behaviour, leave it as it is and explain why in
    the pull request description.
-   Do not edit the hidden `<!-- sonar-... -->` markers in the issue.
