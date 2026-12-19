export function formatFileSize(bytes?: number | null): string {
  if (!bytes || !Number.isFinite(bytes) || bytes <= 0) return '—';
  if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  if (bytes >= 1024) return `${Math.round(bytes / 1024)} KB`;
  return `${bytes} B`;
}

export function formatDownloads(count?: number | null): string {
  const n = count || 0;
  if (n >= 1_000_000) return `${(n / 1_000_000).toFixed(1)}M`;
  if (n >= 1_000) return `${(n / 1_000).toFixed(1)}K`;
  return String(n);
}

export function formatAndroidVersion(minSdk?: number | null): string {
  switch (minSdk) {
    case 21:
      return 'Android 5.0+';
    case 23:
      return 'Android 6.0+';
    case 24:
      return 'Android 7.0+';
    case 26:
      return 'Android 8.0+';
    case 28:
      return 'Android 9.0+';
    case 29:
      return 'Android 10+';
    case 30:
      return 'Android 11+';
    case 31:
      return 'Android 12+';
    default:
      return 'Android 7.0+';
  }
}

export function normalizePhoneDisplay(raw: string): string {
  const digits = raw.replace(/\D/g, '');
  let local = digits;
  if (local.startsWith('251')) local = local.slice(3);
  if (local.startsWith('0')) local = local.slice(1);
  local = local.slice(0, 9);
  const p1 = local.slice(0, 3);
  const p2 = local.slice(3, 6);
  const p3 = local.slice(6, 9);
  return [p1, p2, p3].filter(Boolean).join(' ');
}

export function normalizePhoneE164(raw: string): string {
  const digits = raw.replace(/\D/g, '');
  if (digits.startsWith('251') && digits.length === 12) return `+${digits}`;
  if (digits.startsWith('0') && digits.length === 10) return `+251${digits.slice(1)}`;
  if (digits.length === 9) return `+251${digits}`;
  return raw.trim();
}

export async function computeFileSha256(file: File): Promise<string> {
  const buf = await file.arrayBuffer();
  const hashBuffer = await crypto.subtle.digest('SHA-256', buf);
  return Array.from(new Uint8Array(hashBuffer))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

export function fileToDataUrl(file: File): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(String(reader.result || ''));
    reader.onerror = () => reject(new Error('Failed to read image file'));
    reader.readAsDataURL(file);
  });
}

export const ABI_LABELS: Record<string, string> = {
  'arm64-v8a': '64-bit (Modern phones)',
  'armeabi-v7a': '32-bit (Older phones)',
  x86_64: 'x86_64 (Emulator)',
  universal: 'Universal (All devices)',
};
