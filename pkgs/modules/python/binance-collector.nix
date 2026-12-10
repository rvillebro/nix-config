{
  lib,
  buildPythonApplication,
  hatchling,
  pytestCheckHook,
  aiohttp,
  polars,
  typer,
  python-slugify,
  pydantic,
  pytest-asyncio,
  binance-core,
  sd-notify,
  crypticSrc,
}:
buildPythonApplication rec {
  pname = "binance-collector";
  version = "1.0.0";
  pyproject = true;

  src = crypticSrc + "/apps/binance-collector-py";

  build-system = [hatchling];

  dependencies = [
    aiohttp
    polars
    typer
    python-slugify
    pydantic
    binance-core
    sd-notify
  ];

  nativeCheckInputs = [
    pytestCheckHook
    pytest-asyncio
  ];

  # Live tests hit Binance endpoints; the build sandbox has no network.
  disabledTestPaths = [
    "tests/integration/test_live_cli.py"
    "tests/integration/test_live_collectors.py"
  ];

  pythonImportsCheck = ["binance_collector"];

  meta = with lib; {
    description = "Binance data collector for crypto trading";
    license = licenses.mit;
    mainProgram = "binance-collector";
  };
}
