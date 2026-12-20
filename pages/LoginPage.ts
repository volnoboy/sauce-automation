import {BasePage} from "./BasePage";
import {Locator, Page} from "@playwright/test";

export class LoginPage extends BasePage {

    readonly username: Locator;
    readonly password: Locator;
    readonly loginButton: Locator;

    constructor(page: Page) {
        super(page);
        this.username = page.locator('#user-name');
        this.password = page.locator('#password');
        this.loginButton = page.locator('#login-button')
    }

    async fillUsername(userEmail: string): Promise<void> {
        await this.username.fill(userEmail);
    }

    async fillPassword(password: string): Promise<void> {
        await this.password.fill(password);
    }

    async clickLoginButton(): Promise<void> {
        await this.loginButton.click()
    }


}