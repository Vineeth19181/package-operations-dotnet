const { defineConfig } = require('@playwright/test');
module.exports = defineConfig({
  testDir: '.', testMatch: '**/*.spec.js',
  use: { baseURL: 'http://127.0.0.1:5080', browserName: 'chromium' },
  webServer: { command: 'dotnet run --project ../src/PackageOperations --no-launch-profile --urls http://127.0.0.1:5080', url: 'http://127.0.0.1:5080', reuseExistingServer: !process.env.CI, timeout: 120000 }
});
