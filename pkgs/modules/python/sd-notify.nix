{
  lib,
  buildPythonPackage,
  pytestCheckHook,
  hatchling,
  pytest-asyncio,
  binanceCollectorSrc,
}:
buildPythonPackage rec {
  pname = "sd-notify";
  version = "0.1.0";
  pyproject = true;

  # Unpack the whole workspace: the pytest config lives in its root pyproject.toml,
  # which also deselects the live Binance tests (the sandbox has no network).
  src = binanceCollectorSrc;
  sourceRoot = "${src.name}/packages/sd-notify";

  build-system = [hatchling];

  nativeCheckInputs = [
    pytest-asyncio
    pytestCheckHook
  ];

  pythonImportsCheck = ["sd_notify"];

  meta = with lib; {
    description = "Systemd Notifier and Watchdog helper";
    license = licenses.mit;
    maintainers = [];
  };
}
