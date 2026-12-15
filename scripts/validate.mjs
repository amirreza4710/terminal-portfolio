import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const repoRoot = path.resolve(__dirname, "..");

const REQUIRED_IDS = ["terminalOutput", "terminalInput", "langToggle", "dock"];
const TEXT_FILES_TO_CHECK = [
    "index.html",
    "README.md",
    "AGENTS.md",
    ".github/workflows/ci.yml",
    "scripts/validate.mjs",
];

const errors = [];

function recordError(checkName, message) {
    errors.push(`[${checkName}] ${message}`);
}

function getLineNumber(text, index) {
    let line = 1;
    for (let i = 0; i < index; i += 1) {
        if (text.charCodeAt(i) === 0x0a) {
            line += 1;
        }
    }
    return line;
}

function extractBalancedBlocks(html, tagName) {
    const tokenRegex = new RegExp(
        `<${tagName}(?:\\s+([^>]*))?>|<\\/${tagName}\\s*>`,
        "gi",
    );
    const blocks = [];
    let openTag = null;
    for (
        let match = tokenRegex.exec(html);
        match !== null;
        match = tokenRegex.exec(html)
    ) {
        const raw = match[0];
        const isClosing = raw.startsWith("</");
        const line = getLineNumber(html, match.index);

        if (!isClosing) {
            if (openTag !== null) {
                recordError(
                    "html-structure",
                    `Nested or unclosed <${tagName}> tag at index.html:${line} (previous opened at line ${openTag.line}).`,
                );
                return blocks;
            }
            openTag = {
                attrs: match[1] ?? "",
                contentStart: match.index + raw.length,
                line,
            };
        } else {
            if (openTag === null) {
                recordError(
                    "html-structure",
                    `Unexpected closing </${tagName}> tag without matching opening tag at index.html:${line}.`,
                );
                return blocks;
            }
            blocks.push({
                attrs: openTag.attrs,
                content: html.slice(openTag.contentStart, match.index),
                startLine: openTag.line,
            });
            openTag = null;
        }
    }

    if (openTag !== null) {
        recordError(
            "html-structure",
            `Unclosed <${tagName}> tag opened at index.html:${openTag.line}.`,
        );
    }

    return blocks;
}

function validateCssBraces(css, startLine, blockIndex) {
    let depth = 0;
    let line = startLine;
    let inComment = false;
    let quote = null;

    for (let i = 0; i < css.length; i += 1) {
        const ch = css[i];
        const next = css[i + 1];

        if (ch === "\n") {
            line += 1;
        }

        if (inComment) {
            if (ch === "*" && next === "/") {
                inComment = false;
                i += 1;
            }
            continue;
        }

        if (quote !== null) {
            if (ch === "\\") {
                if (next === "\n") {
                    line += 1;
                }
                i += 1;
            } else if (ch === quote) {
                quote = null;
            }
            continue;
        }

        if (ch === "/" && next === "*") {
            inComment = true;
            i += 1;
            continue;
        }

        if (ch === '"' || ch === "'") {
            quote = ch;
            continue;
        }

        if (ch === "{") {
            depth += 1;
        } else if (ch === "}") {
            depth -= 1;
            if (depth < 0) {
                recordError(
                    "css-braces",
                    `Unmatched closing '}' in <style> block #${blockIndex + 1} at index.html:${line}.`,
                );
                return;
            }
        }
    }

    if (inComment) {
        recordError(
            "css-braces",
            `Unclosed CSS comment in <style> block #${blockIndex + 1} (starts at index.html:${startLine}).`,
        );
    }

    if (quote !== null) {
        recordError(
            "css-braces",
            `Unclosed CSS string literal in <style> block #${blockIndex + 1} (starts at index.html:${startLine}).`,
        );
    }

    if (depth !== 0) {
        recordError(
            "css-braces",
            `Unbalanced CSS braces in <style> block #${blockIndex + 1} (starts at index.html:${startLine}): ${depth} unclosed '{'.`,
        );
    }
}

function validateInlineScripts(scriptBlocks) {
    const inlineBlocks = scriptBlocks.filter(
        (block) => !/\bsrc\s*=/i.test(block.attrs),
    );

    if (inlineBlocks.length === 0) {
        recordError(
            "js-syntax",
            "Expected at least one inline <script> block in index.html.",
        );
        return;
    }

    const tempDir = fs.mkdtempSync(
        path.join(os.tmpdir(), "terminal-portfolio-validate-"),
    );

    try {
        inlineBlocks.forEach((block, idx) => {
            const isModule = /\btype\s*=\s*["']?module["']?/i.test(block.attrs);
            const ext = isModule ? ".mjs" : ".js";
            const tempFile = path.join(
                tempDir,
                `inline-script-${idx + 1}${ext}`,
            );
            const linePadding = "\n".repeat(Math.max(0, block.startLine - 1));
            fs.writeFileSync(
                tempFile,
                `${linePadding}${block.content}`,
                "utf8",
            );

            const result = spawnSync(process.execPath, ["--check", tempFile], {
                encoding: "utf8",
            });

            if (result.error) {
                recordError(
                    "js-syntax",
                    `Failed to execute node --check for <script> block #${idx + 1}: ${result.error.message}`,
                );
                return;
            }

            if (result.status !== 0) {
                const details = (result.stderr || result.stdout || "").trim();
                recordError(
                    "js-syntax",
                    `Syntax check failed for inline <script> block #${idx + 1} (index.html:${block.startLine}):\n${details}`,
                );
            }
        });
    } finally {
        fs.rmSync(tempDir, { recursive: true, force: true });
    }
}

function validateIndexHtml() {
    const indexPath = path.join(repoRoot, "index.html");
    if (!fs.existsSync(indexPath)) {
        recordError("html-structure", "Missing index.html at repository root.");
        return;
    }

    const html = fs.readFileSync(indexPath, "utf8");

    if (!/^\uFEFF?\s*<!DOCTYPE html>/i.test(html)) {
        recordError(
            "html-structure",
            "index.html must begin with a <!DOCTYPE html> declaration.",
        );
    }

    const styleBlocks = extractBalancedBlocks(html, "style");
    if (styleBlocks.length === 0) {
        recordError(
            "html-structure",
            "Expected at least one <style> block in index.html.",
        );
    }

    styleBlocks.forEach((block, idx) => {
        validateCssBraces(block.content, block.startLine, idx);
    });

    for (const id of REQUIRED_IDS) {
        const idPattern = new RegExp(`\\bid\\s*=\\s*(?:"${id}"|'${id}')`);
        if (!idPattern.test(html)) {
            recordError(
                "html-structure",
                `Required element ID "#${id}" not found in index.html.`,
            );
        }
    }

    const scriptBlocks = extractBalancedBlocks(html, "script");
    validateInlineScripts(scriptBlocks);
}

function validateControlBytes() {
    for (const relPath of TEXT_FILES_TO_CHECK) {
        const fullPath = path.join(repoRoot, relPath);
        if (!fs.existsSync(fullPath)) {
            continue;
        }

        const buffer = fs.readFileSync(fullPath);
        let line = 1;
        let column = 1;
        const findings = [];

        for (let i = 0; i < buffer.length; i += 1) {
            const byte = buffer[i];
            if (byte === 0x0a) {
                line += 1;
                column = 1;
                continue;
            }
            if (byte === 0x0d || byte === 0x09) {
                column += 1;
                continue;
            }

            if (byte < 0x20 || byte === 0x7f) {
                const hex = `0x${byte.toString(16).padStart(2, "0")}`;
                findings.push(`${relPath}:${line}:${column} (${hex})`);
            }

            column += 1;
        }

        if (findings.length > 0) {
            const preview = findings.slice(0, 10).join(", ");
            const suffix =
                findings.length > 10
                    ? ` (and ${findings.length - 10} more)`
                    : "";
            recordError(
                "control-bytes",
                `Found stray non-printable control byte(s) in ${relPath}: ${preview}${suffix}`,
            );
        }
    }
}

function main() {
    validateIndexHtml();
    validateControlBytes();

    if (errors.length > 0) {
        console.error(`Validation failed with ${errors.length} error(s):\n`);
        for (const err of errors) {
            console.error(`- ${err}`);
        }
        process.exit(1);
    }

    console.log("All validation checks passed:");
    console.log(
        "  - HTML structure (<!DOCTYPE html>, balanced <style>/<script> tags, required IDs)",
    );
    console.log("  - CSS brace balance");
    console.log("  - Inline JavaScript syntax (node --check)");
    console.log("  - Repository text files free of stray control bytes");
}

main();
