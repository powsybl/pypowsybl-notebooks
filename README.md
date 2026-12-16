# PyPowSyBl Notebooks

- Substation single line diagram notebook: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=single_line_diagram.ipynb)
- CGMES merging, load flow and PTDF calculation notebook: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=cgmes.ipynb)
- Network area diagram notebook: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=network_area_diagram.ipynb)
- Flow decomposition notebook: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=flow_decomposition_visualization_demo.ipynb)
- Network, load flow calculation, security analysis and sensitivity analysis: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=pypowsybl_lf_security_sensitivity_analysis.ipynb)
- Operator strategy notebook: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=operator_strategy.ipynb)
- Computation using Dynaflow: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=pypowsybl_dynaflow.ipynb)
- Dynamic simulation using Dynawo: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=pypowsybl_dynawo.ipynb)
- Sensitivity analysis and PTDF calculation: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=sensitivity_analysis.ipynb)
- Pypowsybl-Jupyter widgets notebooks
   - Introduction: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=pypowsybl_jupyter_widgets_demo.ipynb)
   - Custom profile (based on active power): [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=pypowsybl_jupyter_custom_profile_delta_p.ipynb)
   - Custom profile (based on voltage): [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=pypowsybl_jupyter_custom_profile_voltage.ipynb)
   - Custom profile (based on security analysis results): [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=pypowsybl_jupyter_custom_profile_security_analysis.ipynb)
   - Active power time series: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=pypowsybl_jupyter_time_series.ipynb)
- Network modifications in node/breaker topology notebook: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=network_modifications_node_breaker.ipynb)
- Open-RAO notebook: [![Binder](https://mybinder.org/badge_logo.svg)](https://mybinder.org/v2/gh/powsybl/pypowsybl-notebooks/main?labpath=open_rao.ipynb)

## Launching the notebooks locally
Prerequisites:
- Python 3.10+
- Jupyter Notebook or Jupyter Lab

Follow these steps:
- Clone this repository.
- Launch a terminal in the cloned repository.
- Run `pip install -r requirements.txt`.
- Launch jupyter notebook or jupyter lab.
- Open the desired notebook.
- Enjoy!

## Nightly smoke test with the pypowsybl snapshot
The `Snapshot CI` workflow (`.github/workflows/snapshot-ci.yml`) runs every notebook of this repository with the SNAPSHOT build of pypowsybl, every day at 05:00 UTC or on demand (`workflow_dispatch`, with an optional `pypowsybl_run_id` input to test against a specific pypowsybl run).
Notebooks are executed on Ubuntu (x64 and arm64), macOS (arm64) and Windows with Python 3.10.

The workflow does not rebuild pypowsybl: it downloads the `pypowsybl-wheel-<os>-cp310` artifacts of the `Snapshot CI` workflow of [powsybl/pypowsybl](https://github.com/powsybl/pypowsybl).
It runs only if the latest run of that workflow on `main` is successful and started less than 24 hours ago.
Otherwise the run ends green and the reason is written in the run summary, without any Slack message.

A Slack message is sent when at least one platform fails, or when the workflow is started manually.

Secrets:
- `SLACK_POWSYBL_WEBHOOK_URL`: webhook used for the Slack notification.
- `PYPOWSYBL_ARTIFACTS_TOKEN` (optional): read-only token for the Actions of `powsybl/pypowsybl`, used to find the run and download the wheels if the default `GITHUB_TOKEN` is refused.
