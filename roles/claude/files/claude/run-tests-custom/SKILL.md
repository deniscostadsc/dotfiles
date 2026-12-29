---
name: run-tests-custom
description: "Runs unit tests or end-to-end tests. ALWAYS use this when executing tests in this repository."
keywords: test, unit test, end-to-end test, e2e test, pytest, jest, verify, check
allowed-tools: Read, Bash(run-tests *) Bash(npx cypress run *) Bash(yarn --cwd client/* test-only *) Bash(python3 airflow/tests/dags/snapshot_airflow_dag_tests.py*)
---

# Run Tests

## Python tests (api/ and integrations/)

Use the `run-tests` command. **Always pass file paths as full relative paths from the repository root.**

```bash
run-tests <file_path> [<file_path>...] [--flags]
```

Examples:
```bash
run-tests api/billing/tests/test_foo.py
run-tests api/billing/tests/test_foo.py integrations/integrations/sync/tests/test_bar.py
run-tests api/billing/tests/test_foo.py --snapshot-update
```

## Other test types

- **Cypress**: `npx cypress run --project tests/cypress_e2e_tests --spec <FILE_PATH>`
- **Airflow snapshot**: `python3 airflow/tests/dags/snapshot_airflow_dag_tests.py`
- **Airflow unit**: `py-test-airflow <FILE_PATH_WITHOUT_AIRFLOW_PREFIX> -v`
- **Client JS**: `yarn --cwd client/<APP_NAME> test-only <FILE_PATH>`
