{
  lib,
  buildPythonPackage,
  pytestCheckHook,
  hatchling,
  aiohttp,
  pytest-asyncio,
  binanceCollectorSrc,
}:
buildPythonPackage rec {
  pname = "binance-core";
  version = "0.1.0";
  pyproject = true;

  # Unpack the whole workspace: the pytest config lives in its root pyproject.toml,
  # which also deselects the live Binance tests (the sandbox has no network).
  src = binanceCollectorSrc;
  sourceRoot = "${src.name}/packages/binance-core";
  build-system = [hatchling];

  dependencies = [aiohttp];

  nativeCheckInputs = [
    pytestCheckHook
    pytest-asyncio
  ];

  pythonImportsCheck = ["binance_core"];

  meta = with lib; {
    description = "Core utilities for Binance trading";
    license = licenses.mit;
    maintainers = [];
  };
}
