#!/usr/bin/env bash
set -euo pipefail

echo "==> [1/4] Pushing to ctrl-primary and ctrl-backup..."
for ctrl in ctrl-primary ctrl-backup; do
  incus file push /home/deploy/forca/controller/server.js "$ctrl/opt/forca/controller/server.js"
  incus file push /home/deploy/forca/controller/incus.js "$ctrl/opt/forca/controller/incus.js"
  incus file push /home/deploy/forca/controller/test_metrics_timeseries.js "$ctrl/opt/forca/controller/test_metrics_timeseries.js"
  incus file push /home/deploy/forca/web-client/public/ops.html "$ctrl/opt/forca/web-client/public/ops.html"
  incus file push /home/deploy/forca/web-client/public/ops.js "$ctrl/opt/forca/web-client/public/ops.js"
  incus file push /home/deploy/forca/web-client/public/ops.css "$ctrl/opt/forca/web-client/public/ops.css"
  incus file push /home/deploy/forca/web-client/public/game.js "$ctrl/opt/forca/web-client/public/game.js"
  incus file push /home/deploy/forca/web-client/public/lobby.js "$ctrl/opt/forca/web-client/public/lobby.js"
  incus file push /home/deploy/forca/web-client/public/monitor.js "$ctrl/opt/forca/web-client/public/monitor.js"
  incus file push /home/deploy/forca/web-client/public/index.html "$ctrl/opt/forca/web-client/public/index.html"
  incus file push /home/deploy/forca/web-client/public/monitor.html "$ctrl/opt/forca/web-client/public/monitor.html"
  incus exec "$ctrl" -- systemctl restart controller
done

echo "==> [2/4] Pushing game-server updates to game nodes..."
for node in game-node-1 game-node-2 game-node-3; do
  if incus info "$node" 2>/dev/null | grep -qi "Status: RUNNING"; then
    echo "  -> Atualizando $node..."
    incus file push /home/deploy/forca/game-server/server.js "$node/opt/forca/game-server/server.js"
    incus exec "$node" -- systemctl restart "game-server@4001" "game-server@4002" || true
  fi
done

# O bloco do Caddy (login, rotas publicas) nao e mais reescrito daqui: ele vive no Caddyfile da VPS.

echo "==> [3/4] Atualizando enhanced-auto-heal-daemon no host..."
if systemctl is-active forca-auto-heal >/dev/null 2>&1; then
  systemctl restart forca-auto-heal
  echo "  -> forca-auto-heal daemon reiniciado."
fi

echo "==> [4/4] Verificando status dos serviços:"
sleep 2
incus exec ctrl-primary -- systemctl is-active controller
incus exec ctrl-backup -- systemctl is-active controller

echo "==> Deploy de resiliência, segurança e observabilidade concluído com sucesso!"
