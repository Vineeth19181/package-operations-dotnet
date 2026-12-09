const { test, expect } = require('@playwright/test');
const AxeBuilder = require('@axe-core/playwright').default;
const mock = { items: [{trackingNumber:'DEMO-1002',facility:'HUB-B',status:'Exception',scannedAtUtc:'2026-01-15T09:06:00+00:00',exceptionReason:'Unreadable barcode'}],page:1,hasMore:false };
async function checkAxe(page) {
  const result = await new AxeBuilder({ page }).withTags(['wcag2a','wcag2aa','wcag21a','wcag21aa']).analyze();
  expect(result.violations).toEqual([]);
}
test('initial and populated results have no detectable axe violations', async ({page}) => {
  await page.route('**/api/scans?*', route => route.fulfill({json:mock}));
  await page.goto('/'); await checkAxe(page);
  await page.getByLabel('Scan status').selectOption('Exception');
  await page.getByRole('button',{name:'Search scans'}).click();
  await expect(page.getByRole('status')).toHaveText('1 scan events shown. Page 1.');
  await expect(page.getByRole('cell',{name:'Unreadable barcode'})).toBeVisible();
  await checkAxe(page);
});
test('keyboard skip link and accessible validation', async ({page}) => {
  await page.goto('/'); await page.keyboard.press('Tab');
  await expect(page.getByRole('link',{name:'Skip to main content'})).toBeFocused();
  await page.keyboard.press('Enter'); await expect(page.locator('main')).toBeFocused();
  await page.getByLabel('Tracking number (optional)').fill('invalid!');
  await page.getByRole('button',{name:'Search scans'}).click();
  await expect(page.getByLabel('Tracking number (optional)')).toBeFocused();
  await expect(page.getByLabel('Tracking number (optional)')).toHaveAttribute('aria-invalid','true');
  await checkAxe(page);
});
test('failed request announces an error', async ({page}) => {
  await page.route('**/api/scans?*', route => route.fulfill({status:503,body:'Unavailable'}));
  await page.goto('/'); await page.getByRole('button',{name:'Search scans'}).click();
  await expect(page.getByRole('alert')).toHaveText('Unable to load scan results. Please try again.');
});
test('API rejects invalid filters before opening database', async ({request}) => {
  const response = await request.get('/api/scans?tracking=invalid%21&page=0');
  expect(response.status()).toBe(400);
  expect((await response.json()).errors).toHaveProperty('tracking');
});
