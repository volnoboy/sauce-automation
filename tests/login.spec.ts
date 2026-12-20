import { expect } from '@playwright/test';
import { test } from '../fixtures/pages';

test.describe('Home page', { tag: ['@ui', '@home'] }, () => {

  test.beforeEach(async ({ page }) => {
    await page.goto('https://www.saucedemo.com/')
  });


test('Login page has title', async ({ loginPage }) => {
  await expect(loginPage.page).toHaveTitle('Swag Labs');
});


test('Login', async ({ loginPage, homePage }) => {
  await loginPage.fillUsername('standard_user');
  await loginPage.fillPassword('secret_sauce');
  await loginPage.clickLoginButton()

  await expect(homePage.header).toHaveText('Swag Labs');
});
});