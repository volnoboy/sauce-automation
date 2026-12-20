import { test as base } from '@playwright/test';
import {HomePage} from "../pages/HomePage";
import {LoginPage} from "../pages/LoginPage";

export interface PageFixtures {
    loginPage: LoginPage;
    homePage: HomePage;
}


export const test = base.extend<PageFixtures>({
    loginPage: async ({page}, use) => use(new LoginPage(page)),
    homePage: async ({page}, use) => use(new HomePage(page)),
});