import {BasePage} from "./BasePage";
import {Locator, Page} from "@playwright/test";

export class HomePage extends BasePage {

    readonly header: Locator;
    readonly password: Locator;
    readonly loginButton: Locator;

    constructor(page: Page) {
        super(page);
        this.header = page.locator('.app_logo');
    }




}