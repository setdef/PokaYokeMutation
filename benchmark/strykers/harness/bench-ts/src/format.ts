export function formatBytes(bytes: number): string {
  if (bytes < 1024) {
    return `${bytes} B`;
  }
  if (bytes < 1024 * 1024) {
    return `${(bytes / 1024).toFixed(1)} KiB`;
  }
  if (bytes < 1024 * 1024 * 1024) {
    return `${(bytes / (1024 * 1024)).toFixed(1)} MiB`;
  }
  return `${(bytes / (1024 * 1024 * 1024)).toFixed(1)} GiB`;
}

export function formatPercent(count: number, total: number): string {
  if (total === 0) {
    return "0.0%";
  }
  return `${((count * 100) / total).toFixed(1)}%`;
}

export function formatSeconds(seconds: number): string {
  if (seconds < 1) {
    return `${(seconds * 1000).toFixed(0)} ms`;
  }
  return `${seconds.toFixed(2)} s`;
}

export function bar(count: number, most: number, width: number): string {
  if (most === 0) {
    return "";
  }
  return "#".repeat(Math.round((count / most) * width));
}

export function formatDuration(totalSeconds: number): string {
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = totalSeconds % 60;
  if (hours > 0) {
    return `${hours}h ${String(minutes).padStart(2, "0")}m ${String(seconds).padStart(2, "0")}s`;
  }
  if (minutes > 0) {
    return `${minutes}m ${String(seconds).padStart(2, "0")}s`;
  }
  return `${seconds}s`;
}

export function markdownCell(text: string): string {
  return text.replaceAll("|", "\\|");
}

export function padLeft(text: string, width: number): string {
  return text.padStart(width);
}

export function padRight(text: string, width: number): string {
  return text.padEnd(width);
}

export function csvField(text: string): string {
  if (/[",\n]/.test(text)) {
    return `"${text.replaceAll('"', '""')}"`;
  }
  return text;
}
