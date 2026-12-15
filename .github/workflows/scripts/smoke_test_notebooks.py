#!/usr/bin/env python3
import json
import os
import sys
import tempfile
from pathlib import Path

CELL_TIMEOUT = 900
KERNEL_NAME = "smoke-test-python"


def run_notebook(
    notebook_path,
    notebook_index,
    notebook_count,
    temp_dir,
    nbformat,
    execute,
    AsyncKernelManager,
    KernelSpecManager,
):
    notebook_name = notebook_path.name
    print(f"[{notebook_index}/{notebook_count}] Running {notebook_name}", flush=True)
    jupyter_dir = temp_dir / str(notebook_index)
    kernel_spec_dir = jupyter_dir / "kernels" / KERNEL_NAME

    try:
        kernel_spec_dir.mkdir(parents=True)
        kernel_spec = {
            "argv": [sys.executable, "-m", "ipykernel_launcher", "-f", "{connection_file}"],
            "display_name": "Python (notebook smoke test)",
            "language": "python",
        }
        (kernel_spec_dir / "kernel.json").write_text(json.dumps(kernel_spec), encoding="utf-8")

        notebook = nbformat.read(notebook_path, as_version=4)
        for cell in notebook.cells:
            if cell.cell_type == "code":
                cell.outputs = []
                cell.execution_count = None

        kernel_spec_manager = KernelSpecManager(kernel_dirs=[str(jupyter_dir / "kernels")])
        kernel_manager = AsyncKernelManager(
            kernel_name=KERNEL_NAME,
            kernel_spec_manager=kernel_spec_manager,
        )
        execute(
            notebook,
            cwd=os.getcwd(),
            km=kernel_manager,
            timeout=CELL_TIMEOUT,
            kernel_name=KERNEL_NAME,
            allow_errors=True,
            skip_cells_with_tag="",
        )

        cell_errors = [
            (cell_number, output)
            for cell_number, cell in enumerate(notebook.cells, start=1)
            if cell.cell_type == "code"
            for output in cell.get("outputs", [])
            if output.get("output_type") == "error"
        ]
        for cell_number, output in cell_errors:
            print(
                f"FAIL: {notebook_name}: cell {cell_number}: "
                f"{output.get('ename', 'Error')}: {output.get('evalue', '')}",
                file=sys.stderr,
            )

        if cell_errors:
            return False
        print(f"PASS: {notebook_name}")
        return True
    except Exception as error:
        print(f"FAIL: {notebook_name}: {type(error).__name__}: {error}", file=sys.stderr)
        return False


def main():
    notebooks = sorted(path for path in Path.cwd().glob("*.ipynb") if path.is_file())
    if not notebooks:
        print("FAIL: no root-level notebooks found", file=sys.stderr)
        return 1

    try:
        import nbformat
        from jupyter_client import AsyncKernelManager
        from jupyter_client.kernelspec import KernelSpecManager
        from nbclient import execute
    except ImportError as error:
        print(f"FAIL: notebook execution dependency unavailable: {error}", file=sys.stderr)
        return 1

    passed = 0
    failed = 0
    with tempfile.TemporaryDirectory() as temporary_directory:
        temp_dir = Path(temporary_directory)
        for notebook_index, notebook_path in enumerate(notebooks, start=1):
            if run_notebook(
                notebook_path,
                notebook_index,
                len(notebooks),
                temp_dir,
                nbformat,
                execute,
                AsyncKernelManager,
                KernelSpecManager,
            ):
                passed += 1
            else:
                failed += 1

    print(f"Notebook smoke test summary: {passed} passed, {failed} failed out of {len(notebooks)}")
    github_env = os.environ.get("GITHUB_ENV")
    if github_env:
        with open(github_env, "a", encoding="utf-8") as environment_file:
            environment_file.write(f"NOTEBOOKS_PASSED={passed}\n")
            environment_file.write(f"NOTEBOOKS_TOTAL={len(notebooks)}\n")

    return int(failed > 0)


if __name__ == "__main__":
    sys.exit(main())