// PM2 config: one entry per app. Copy to ~/apps/ecosystem.config.js and change names, paths and ports.
// Each app listens on 127.0.0.1 only, on its own port; Nginx sends each domain to the right port.
// max_memory_restart restarts an app that leaks memory, so it can't slow the others down.
module.exports = {
  apps: [
    {
      name: 'shop-api',
      cwd: '/home/deploy/apps/shop-api',
      script: 'server.js',
      env: { NODE_ENV: 'production', PORT: 3001 },
      max_memory_restart: '400M'
    },
    {
      name: 'dashboard',
      cwd: '/home/deploy/apps/dashboard',
      script: 'npm',
      args: 'start',
      env: { NODE_ENV: 'production', PORT: 3002 },
      max_memory_restart: '600M'
    }
  ]
};
