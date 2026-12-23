{
  lib,
  buildPythonApplication,
  hatchling,
  pytestCheckHook,
  aiohttp,
  typer,
  rich,
  pydantic,
  pytest-asyncio,
  binance-core,
  sd-notify,
  binanceCollectorSrc,
}:
buildPythonApplication rec {
  pname = "binance-collector";
  version = "1.0.0";
  pyproject = true;

  # Unpack the whole workspace: the pytest config lives in its root pyproject.toml,
  # which also deselects the live Binance tests (the sandbox has no network).
  src = binanceCollectorSrc;
  sourceRoot = "${src.name}/apps/binance-collector";

  build-system = [hatchling];

  dependencies = [
    aiohttp
    typer
    rich
    pydantic
    binance-core
    sd-notify
  ];

  nativeCheckInputs = [
    pytestCheckHook
    pytest-asyncio
  ];

  pythonImportsCheck = ["binance_collector"];

  meta = with lib; {
    description = "Binance data collector for crypto trading";
    license = licenses.mit;
    mainProgram = "binance-collector";
  };
}
