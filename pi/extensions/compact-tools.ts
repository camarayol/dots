import {
	type ExtensionAPI,
	formatReadLineRange,
	type Theme,
	type ToolRenderers,
} from "@earendil-works/pi-coding-agent";
import { type Component, Text, truncateToWidth, visibleWidth, wrapTextWithAnsi } from "@earendil-works/pi-tui";

type Context = Parameters<NonNullable<ToolRenderers["renderCall"]>>[2];
type Result = Parameters<NonNullable<ToolRenderers["renderResult"]>>[0];
type Row = {
	name: string;
	context: Context;
	theme: Theme;
	args: Record<string, unknown>;
	result?: Result;
	startedAt?: number;
	nativeState: Record<string, unknown>;
	nativeCall?: Component;
	nativeCallFallback?: boolean;
	nativeResult?: Component;
};
const CONFIG = {
	rowKey: Symbol("compact-tools.row"),
	emptyComponent: { render: () => [], invalidate() {} } satisfies Component,
	layout: {
		indent: " ",
		// Fullscreen's transient scrollbar overlays the final column without reducing render width.
		rightGutter: 2,
		summaryMaxWidth: 80,
		summaryWidthRatio: 0.6,
	},
	fileTools: new Set(["read", "edit", "write"]) as ReadonlySet<string>,
	refreshIntervalMs: 100,
} as const;

/** Integer milliseconds under 100ms, then tenths of a second (e.g. 0.1s, 12.3s). */
export function formatDuration(ms: number): string {
	const value = Math.max(0, Math.round(ms));
	// Round to the displayed precision rather than truncating binary float noise.
	return value < 100 ? `${value}ms` : `${(Math.round(value / 100) / 10).toFixed(1)}s`;
}

function singleLine(value: unknown): string {
	if (typeof value !== "string") return "";
	// Arguments are untrusted terminal input: do not let commands inject control codes.
	return value
		.replace(/\x1b\[[0-?]*[ -/]*[@-~]/g, "")
		.replace(/[\x00-\x1f\x7f-\x9f]/g, " ")
		.replace(/\s+/g, " ")
		.trim();
}

export function summaryFor(name: string, args: Record<string, unknown>): string {
	const shell = /(?:^|[_.])(?:bash|powershell|pwsh)$/.test(name);
	const value = shell
		? args.command
		: (args.file_path ?? args.path ?? args.filename ?? args.command ?? args.query ?? args.action ?? args.url);
	return singleLine(value) + (name === "read" ? formatReadLineRange(args.offset, args.limit) : "");
}

export function resultSummary(
	name: string,
	args: Record<string, unknown>,
	result: Result | undefined,
	isError: boolean,
): string {
	if (!result) return "";
	if (isError) return "error";
	const leaf = name.split(/[_.]/).pop();
	if (leaf === "write" && typeof args.content === "string") {
		const count = args.content.replace(/\n$/, "").split("\n").length;
		return `${count} ${count === 1 ? "line" : "lines"}`;
	}
	if (leaf === "edit") {
		const diff = (result.details as { diff?: unknown } | undefined)?.diff;
		if (typeof diff === "string") {
			let added = 0;
			let removed = 0;
			for (const line of diff.split("\n")) {
				if (line.startsWith("+") && !line.startsWith("+++")) added++;
				if (line.startsWith("-") && !line.startsWith("---")) removed++;
			}
			if (added || removed) return `+${added} / -${removed} lines`;
		}
	}
	return "";
}

/** Remove background SGR only; preserve native foregrounds, syntax highlighting and OSC links. */
export function withoutBackground(line: string): string {
	return line.replace(/\x1b\[([\d;]*)m/g, (_sequence, params: string) => {
		const codes = params.split(";");
		const kept: string[] = [];
		for (let i = 0; i < codes.length; i++) {
			const code = Number(codes[i]);
			if (code === 38 || code === 48 || code === 58) {
				const mode = Number(codes[i + 1]);
				const length = mode === 2 ? 5 : mode === 5 ? 3 : 2;
				// RGB/palette values can match SGR opcodes; consume each color as one unit.
				if (code !== 48) kept.push(...codes.slice(i, i + length));
				i += length - 1;
			} else if (!(code >= 40 && code <= 47) && !(code >= 100 && code <= 107) && code !== 49) {
				kept.push(codes[i]);
			}
		}
		return kept.length ? `\x1b[${kept.join(";")}m` : "";
	});
}

function nativeLines(component: Component | undefined, width: number): string[] {
	const { indent } = CONFIG.layout;
	if (!component || width <= indent.length) return [];
	const lines = component.render(width - indent.length).map(withoutBackground);
	// Only trim outer padding. Never collapse blank lines inside code/diffs/output.
	let start = 0;
	let end = lines.length;
	while (start < end && visibleWidth(lines[start].replace(/\s/g, "")) === 0) start++;
	while (end > start && visibleWidth(lines[end - 1].replace(/\s/g, "")) === 0) end--;
	return lines.slice(start, end).map((line) => indent + line);
}

function nativeContext(row: Row, lastComponent?: Component): Context {
	return {
		...row.context,
		state: row.nativeState,
		lastComponent,
		outputPad: 0,
		// Suppress only the built-in shell clock; other renderers keep their lifecycle context.
		...(/^(bash|powershell)$/.test(row.name) ? { executionStarted: false, durationMs: undefined } : {}),
	};
}

function fallbackCall(name: string, row: Row): Component {
	const args = Object.entries(row.args)
		.map(([key, value]) => `${key}: ${typeof value === "string" ? value : JSON.stringify(value, null, 2)}`)
		.join("\n");
	return new Text(`${row.theme.fg("accent", name)}\n${args}`, 0, 0);
}

function fallbackResult(result: Result): Component {
	const text = result.content
		.filter((block) => block.type === "text")
		.map((block) => block.text)
		.join("\n");
	return new Text(text, 0, 0);
}

function rightMetadata(row: Row, width: number, now: number): string {
	const { context, theme } = row;
	const duration =
		context.durationMs ?? (context.isPartial && row.startedAt !== undefined ? now - row.startedAt : undefined);
	const timer = duration === undefined ? "" : theme.fg("dim", formatDuration(duration));
	const result = context.isPartial ? "" : resultSummary(row.name, row.args, row.result, context.isError);
	const styledResult = result ? theme.fg(context.isError ? "error" : "dim", result) : "";
	const group = styledResult + (styledResult && timer ? "  " : "") + timer;
	// Prefer the clock on narrow screens. Never let metadata crowd out the entire title.
	return visibleWidth(group) <= width - 10 ? group : timer;
}

export function renderHeader(name: string, row: Row, width: number, now = Date.now(), nativeTitle?: string): string {
	if (width <= 0) return "";
	const { context, theme } = row;
	const { indent, summaryMaxWidth, summaryWidthRatio } = CONFIG.layout;
	const isError = context.isError;
	const icon = isError
		? theme.fg("error", "●") // ✗
		: !context.isPartial
			? theme.fg("success", "●") // ✓
			: context.executionStarted
				? theme.fg("warning", "●")
				: theme.fg("muted", "●");
	const right = rightMetadata(row, width, now);
	const available = Math.max(0, width - indent.length - (right ? visibleWidth(right) + 2 : 0));
	const title = `${icon} ${nativeTitle ?? theme.fg("accent", name)}`;
	const summaryWidth = Math.max(
		0,
		Math.min(summaryMaxWidth, Math.floor(width * summaryWidthRatio), available - visibleWidth(title) - 2),
	);
	// Truncate path + range together, then remove injected ANSI resets before applying the summary color.
	const summary =
		nativeTitle === undefined ? singleLine(truncateToWidth(summaryFor(name, row.args), summaryWidth, "…")) : "";
	const left = truncateToWidth(title + (summary ? `  ${theme.fg("muted", summary)}` : ""), available, "…");
	if (!right) return truncateToWidth(indent + left, width);
	const gap = Math.max(2, width - indent.length - visibleWidth(left) - visibleWidth(right));
	return truncateToWidth(indent + left + " ".repeat(gap) + right, width);
}

function highlightedTheme(theme: Theme): Theme {
	const highlighted = Object.create(theme) as Theme;
	highlighted.fg = (color, text) => theme.fg(color === "toolTitle" ? "accent" : color, text);
	return highlighted;
}

function expandedFileHeaderLines(row: Row, width: number, now: number): string[] {
	const { theme, name } = row;
	const { indent } = CONFIG.layout;
	const titleIndent = `${indent}  `;
	const summary = summaryFor(name, row.args);
	const right = rightMetadata(row, width, now);
	// Reserve the icon and metadata on the first line, keeping the compact colors/spacing.
	const titleWidth = width - titleIndent.length - (right ? visibleWidth(right) + 2 : 0);
	const title = theme.fg("accent", name);
	if (titleWidth < Math.max(2, visibleWidth(name))) {
		// On narrow screens give the full path its own lines rather than losing its first chunk.
		const paths = width > titleIndent.length && summary ? wrapTextWithAnsi(summary, width - titleIndent.length) : [];
		return [
			renderHeader(name, row, width, now, title),
			...paths.map((line) => titleIndent + theme.fg("muted", line)),
		];
	}
	const lines = wrapTextWithAnsi(title + (summary ? `  ${theme.fg("muted", summary)}` : ""), titleWidth);
	return [renderHeader(name, row, width, now, lines[0]), ...lines.slice(1).map((line) => titleIndent + line)];
}

function fileCallBodyLines(row: Row, width: number): string[] {
	// read's call component is title-only; its file content belongs to renderResult.
	if (row.name === "read") return [];
	const lines = nativeLines(row.nativeCall, width);
	// Pi's edit/write call layouts separate the entire title from the body with a blank line.
	// Find that boundary AFTER wrapping: a long title can occupy many visual lines.
	const separator = lines.findIndex((line) => visibleWidth(line.replace(/\s/g, "")) === 0);
	return separator < 0 ? [] : lines.slice(separator + 1);
}

function expandedCallLines(row: Row, width: number): string[] {
	const now = Date.now();
	if (CONFIG.fileTools.has(row.name) && !row.nativeCallFallback) {
		return [...expandedFileHeaderLines(row, width, now), ...fileCallBodyLines(row, width)];
	}
	const right = rightMetadata(row, width, now);
	const shell = /^(bash|powershell)$/.test(row.name);
	// Native shell headers contain only '$' / 'PS>'; reserve room for the explicit tool name.
	const shellPrefix = shell ? `${row.theme.fg("accent", row.name)}  ` : "";
	const { indent } = CONFIG.layout;
	const contentWidth = Math.max(
		1,
		width - indent.length - 2 - visibleWidth(shellPrefix) - (right ? visibleWidth(right) + 2 : 0),
	);
	const lines = nativeLines(row.nativeCall, contentWidth + indent.length);
	if (!lines.length) return [renderHeader(row.name, row, width, now)];
	// Reuse the native title as the header instead of stacking a second compact title above it.
	const first = renderHeader(row.name, row, width, now, shellPrefix + lines[0].slice(indent.length));
	return [first, ...lines.slice(1)];
}

export default function compactTools(pi: ExtensionAPI) {
	const active = new Map<string, () => void>();
	let timer: ReturnType<typeof setInterval> | undefined;
	pi.on("session_start", (_event, ctx) => {
		if (ctx.mode !== "tui" || timer !== undefined) return;
		timer = setInterval(() => {
			// Invalidation can synchronously refresh a row and update the active map.
			for (const invalidate of [...active.values()]) invalidate();
		}, CONFIG.refreshIntervalMs);
		timer.unref?.();
	});
	pi.on("session_shutdown", () => {
		if (timer !== undefined) clearInterval(timer);
		timer = undefined;
		active.clear();
	});
	pi.on("tool_execution_end", (event) => {
		active.delete(event.toolCallId);
	});

	pi.registerToolRenderer((name, next) => {
		// Display-only filter: tool execution, persisted results and independent todo UI are untouched.
		// Self-shell with no visible components also suppresses Pi's per-tool leading spacer.
		if (name === "todo") {
			return {
				renderShell: "self",
				renderCall: () => CONFIG.emptyComponent,
				renderResult: () => CONFIG.emptyComponent,
			};
		}
		const native = next();
		return {
			renderShell: "self",
			renderCall(args, theme, context) {
				let row = context.state[CONFIG.rowKey] as Row | undefined;
				if (!row) {
					row = { name, context, theme, args: {}, nativeState: {} };
					context.state[CONFIG.rowKey] = row;
				}
				row.context = context;
				row.theme = theme;
				// Streamed tool arguments are unknown; summaries only read their named fields.
				row.args = args && typeof args === "object" ? (args as Record<string, unknown>) : {};
				if (context.executionStarted && context.isPartial) {
					row.startedAt ??= Date.now();
					active.set(context.toolCallId, context.invalidate);
				} else {
					active.delete(context.toolCallId);
				}
				if (context.expanded) {
					try {
						const call = native?.renderCall?.(args, highlightedTheme(theme), nativeContext(row, row.nativeCall));
						row.nativeCallFallback = !call;
						row.nativeCall = call ?? fallbackCall(name, row);
					} catch {
						row.nativeCallFallback = true;
						row.nativeCall = fallbackCall(name, row);
					}
				}
				const current = row;
				return {
					render(width) {
						const contentWidth = Math.max(0, width - CONFIG.layout.rightGutter);
						return current.context.expanded
							? expandedCallLines(current, contentWidth)
							: [renderHeader(name, current, contentWidth)];
					},
					invalidate() {
						current.nativeCall?.invalidate();
					},
				};
			},
			renderResult(result, options, theme, context) {
				// Pi renders the call slot first, initializing the row-local state.
				const row = context.state[CONFIG.rowKey] as Row;
				row.result = result;
				row.context = context;
				row.theme = theme;
				if (!context.expanded) return CONFIG.emptyComponent;
				try {
					row.nativeResult =
						native?.renderResult?.(
							result,
							options,
							highlightedTheme(theme),
							nativeContext(row, row.nativeResult),
						) ?? fallbackResult(result);
				} catch {
					row.nativeResult = fallbackResult(result);
				}
				return {
					render: (width) => nativeLines(row.nativeResult, Math.max(0, width - CONFIG.layout.rightGutter)),
					invalidate() {
						row.nativeResult?.invalidate();
					},
				};
			},
		};
	});
}
