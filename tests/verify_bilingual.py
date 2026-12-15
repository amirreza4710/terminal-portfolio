#!/usr/bin/env python3
"""Playwright verification for bilingual social links, RTL switching, and prompt formatting."""

import argparse
import functools
import http.server
import os
import sys
import threading
from pathlib import Path
from playwright.sync_api import sync_playwright


REPO_ROOT = Path(__file__).resolve().parent.parent


class QuietHandler(http.server.SimpleHTTPRequestHandler):
    def log_message(self, format, *args):
        pass


def start_static_server(directory: Path):
    handler = functools.partial(QuietHandler, directory=str(directory))
    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler)
    port = server.server_address[1]
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    return server, f"http://127.0.0.1:{port}"


def run_terminal_cmd(page, cmd: str):
    inp = page.locator("#terminalInput")
    inp.fill(cmd)
    inp.press("Enter")


def verify_entry_point(browser, base_url: str, entry: str, screenshot_dir: Path | None):
    context = browser.new_context(viewport={"width": 1280, "height": 800})
    page = context.new_page()
    errors = []
    page.on("pageerror", lambda err: errors.append(f"pageerror: {err}"))
    page.on(
        "console",
        lambda msg: errors.append(f"console.error: {msg.text}")
        if msg.type == "error"
        else None,
    )

    # 1. Load entry point and wait for boot to finish
    page.goto(f"{base_url}/{entry}", wait_until="domcontentloaded")
    page.locator('[data-boot-role="hint"]').wait_for(state="visible", timeout=10000)

    # 2. Verify single tilde in prompt (EN)
    en_prompt = page.locator("#promptText").inner_text()
    assert en_prompt.count("~") == 1, f"[{entry}] Expected 1 '~' in EN prompt, got: {en_prompt!r}"
    assert "amirreza@vibe-coder" in en_prompt, f"[{entry}] Unexpected EN prompt: {en_prompt!r}"

    # 3. Verify EN boot lines
    boot_en = page.evaluate(
        """() => Array.from(document.querySelectorAll('[data-boot-role]')).map(el => ({
            role: el.dataset.bootRole,
            text: el.textContent,
            dir: el.dir,
            styleDir: el.style.direction,
            align: el.style.textAlign,
        }))"""
    )
    assert len(boot_en) == 3, f"[{entry}] Expected 3 boot lines, got {len(boot_en)}"
    roles_en = {item["role"]: item for item in boot_en}
    assert roles_en["login"]["text"].startswith("Last login:"), roles_en["login"]
    assert "Welcome to Vibe Coder" in roles_en["welcome"]["text"], roles_en["welcome"]
    assert 'Type "help"' in roles_en["hint"]["text"], roles_en["hint"]
    for item in boot_en:
        assert item["dir"] == "ltr" and item["styleDir"] == "ltr" and item["align"] == "left", item

    # 4. Run an English echo command to verify direction isolation later
    run_terminal_cmd(page, "echo Hello world.")
    echo_line = page.locator(".output-line", has_text="Hello world.").last
    echo_line.wait_for(state="visible")

    # 5. Run `social` in EN
    run_terminal_cmd(page, "social")
    en_grid = page.locator("#terminalOutput .help-grid").last
    en_grid.wait_for(state="visible")
    en_social = en_grid.evaluate(
        """grid => ({
            dir: grid.style.direction,
            align: grid.style.textAlign,
            items: Array.from(grid.querySelectorAll('.help-item')).map(item => ({
                label: item.querySelector('.help-cmd')?.textContent,
                href: item.querySelector('a')?.getAttribute('href'),
                linkDir: item.querySelector('a')?.getAttribute('dir'),
                text: item.querySelector('a')?.textContent,
            })),
        })"""
    )
    assert en_social["dir"] == "ltr" and en_social["align"] == "left", en_social
    assert len(en_social["items"]) == 3, f"[{entry}] Expected 3 EN social links, got: {en_social}"
    assert [i["label"] for i in en_social["items"]] == ["Email", "Telegram", "GitHub"], en_social
    assert all(i["linkDir"] == "ltr" for i in en_social["items"]), en_social

    # Verify command history prompt also has single tilde
    hist_prompt = page.locator(".cmd-history-line").last.locator(".prompt-part").first.inner_text()
    assert hist_prompt.count("~") == 1, f"[{entry}] Expected 1 '~' in history prompt, got: {hist_prompt!r}"

    if screenshot_dir and entry == "index.html":
        page.screenshot(path=str(screenshot_dir / "en-social.png"))

    # 6. Switch to Persian via #langFa
    page.locator("#langFa").click()

    doc_state_fa = page.evaluate(
        """() => ({
            docDir: document.documentElement.dir,
            docLang: document.documentElement.lang,
            bodyLang: document.body.dataset.lang,
        })"""
    )
    assert doc_state_fa == {"docDir": "rtl", "docLang": "fa", "bodyLang": "fa"}, doc_state_fa

    fa_prompt = page.locator("#promptText").inner_text()
    assert fa_prompt.count("~") == 1, f"[{entry}] Expected 1 '~' in FA prompt, got: {fa_prompt!r}"
    assert "امیررضا@وایب‌کدر" in fa_prompt, f"[{entry}] Unexpected FA prompt: {fa_prompt!r}"

    # 7. Verify boot lines re-localized to Persian with RTL alignment and no English suffix
    boot_fa = page.evaluate(
        """() => Array.from(document.querySelectorAll('[data-boot-role]')).map(el => ({
            role: el.dataset.bootRole,
            text: el.textContent,
            dir: el.dir,
            styleDir: el.style.direction,
            align: el.style.textAlign,
        }))"""
    )
    roles_fa = {item["role"]: item for item in boot_fa}
    assert roles_fa["login"]["text"].startswith("آخرین ورود:"), roles_fa["login"]
    assert "from 127.0.0.1" not in roles_fa["login"]["text"], roles_fa["login"]
    assert "خوش آمدید" in roles_fa["welcome"]["text"], roles_fa["welcome"]
    assert "برای دیدن دستورات" in roles_fa["hint"]["text"], roles_fa["hint"]
    for item in boot_fa:
        assert item["dir"] == "rtl" and item["styleDir"] == "rtl" and item["align"] == "right", item

    # 8. Verify earlier English echo line kept its LTR direction (no flipped punctuation)
    echo_dir = echo_line.evaluate(
        """el => ({ dir: el.dir, styleDir: el.style.direction, align: el.style.textAlign })"""
    )
    assert echo_dir == {"dir": "ltr", "styleDir": "ltr", "align": "left"}, echo_dir

    # 9. Run `social` in Persian
    run_terminal_cmd(page, "social")
    fa_grid = page.locator("#terminalOutput .help-grid").last
    fa_grid.wait_for(state="visible")
    fa_social = fa_grid.evaluate(
        """grid => ({
            dir: grid.style.direction,
            align: grid.style.textAlign,
            items: Array.from(grid.querySelectorAll('.help-item')).map(item => ({
                label: item.querySelector('.help-cmd')?.textContent,
                href: item.querySelector('a')?.getAttribute('href'),
                linkDir: item.querySelector('a')?.getAttribute('dir'),
                text: item.querySelector('a')?.textContent,
            })),
        })"""
    )
    assert fa_social["dir"] == "rtl" and fa_social["align"] == "right", fa_social
    assert len(fa_social["items"]) == 3, f"[{entry}] Expected 3 FA social links, got: {fa_social}"
    assert [i["label"] for i in fa_social["items"]] == ["ایمیل", "تلگرام", "گیت‌هاب"], fa_social
    assert all(i["linkDir"] == "ltr" for i in fa_social["items"]), fa_social
    assert fa_social["items"][0]["href"].startswith("mailto:"), fa_social["items"][0]

    if screenshot_dir and entry == "index.html":
        page.screenshot(path=str(screenshot_dir / "fa-social.png"))

    # 10. Switch back to English via #langEn
    page.locator("#langEn").click()
    doc_state_en_back = page.evaluate(
        """() => ({
            docDir: document.documentElement.dir,
            docLang: document.documentElement.lang,
            bodyLang: document.body.dataset.lang,
        })"""
    )
    assert doc_state_en_back == {"docDir": "ltr", "docLang": "en", "bodyLang": "en"}, doc_state_en_back

    boot_en_back = page.evaluate(
        """() => Array.from(document.querySelectorAll('[data-boot-role]')).map(el => ({
            role: el.dataset.bootRole,
            text: el.textContent,
            dir: el.dir,
            styleDir: el.style.direction,
            align: el.style.textAlign,
        }))"""
    )
    roles_en_back = {item["role"]: item for item in boot_en_back}
    assert roles_en_back["login"]["text"].startswith("Last login:"), roles_en_back["login"]
    assert "Welcome to Vibe Coder" in roles_en_back["welcome"]["text"], roles_en_back["welcome"]
    assert 'Type "help"' in roles_en_back["hint"]["text"], roles_en_back["hint"]
    for item in boot_en_back:
        assert item["dir"] == "ltr" and item["styleDir"] == "ltr" and item["align"] == "left", item

    en_prompt_back = page.locator("#promptText").inner_text()
    assert en_prompt_back.count("~") == 1, f"[{entry}] Expected 1 '~' after toggling back to EN: {en_prompt_back!r}"

    # 11. Edge case: toggle to FA before ASCII boot finishes
    early_page = context.new_page()
    early_page.on("pageerror", lambda err: errors.append(f"early pageerror: {err}"))
    early_page.goto(f"{base_url}/{entry}", wait_until="domcontentloaded")
    early_page.locator("#langFa").click()
    early_page.locator('[data-boot-role="hint"]').wait_for(state="visible", timeout=10000)
    early_boot = early_page.evaluate(
        """() => Array.from(document.querySelectorAll('[data-boot-role]')).map(el => ({
            role: el.dataset.bootRole,
            text: el.textContent,
            dir: el.dir,
            styleDir: el.style.direction,
            align: el.style.textAlign,
        }))"""
    )
    assert len(early_boot) == 3, early_boot
    for item in early_boot:
        assert item["dir"] == "rtl" and item["styleDir"] == "rtl" and item["align"] == "right", item
        assert "Last login" not in item["text"] and "from 127.0.0.1" not in item["text"], item

    assert not errors, f"[{entry}] Browser errors encountered: {errors}"
    context.close()
    print(f"PASS: {entry}")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--screenshots", type=Path, default=None, help="Directory to save verification screenshots")
    args = parser.parse_args()

    if args.screenshots:
        args.screenshots.mkdir(parents=True, exist_ok=True)

    server, base_url = start_static_server(REPO_ROOT)
    try:
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            try:
                for entry in ("index.html", "portfolio.html"):
                    verify_entry_point(browser, base_url, entry, args.screenshots)
            finally:
                browser.close()
    finally:
        server.shutdown()


if __name__ == "__main__":
    main()
