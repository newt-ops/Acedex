import crypto from 'crypto';
import { env } from '../../../config/env';
import { AppError } from '../../../common/errors/app-error';
import { PresignApkUploadInput } from '@acedex/contracts';

export interface PresignedApkUpload {
  uploadUrl: string;
  publicUrl: string;
  objectKey: string;
  expiresInSeconds: number;
}

export interface PutObjectInput {
  objectKey: string;
  body: Buffer;
  contentType: string;
  cacheControl?: string;
}

function sha256Hex(value: Buffer | string): string {
  return crypto.createHash('sha256').update(value).digest('hex');
}

function hmac(key: Buffer | string, value: string): Buffer {
  return crypto.createHmac('sha256', key).update(value, 'utf8').digest();
}

function encodeRfc3986(str: string): string {
  return encodeURIComponent(str).replace(
    /[!'()*]/g,
    (c) => `%${c.charCodeAt(0).toString(16).toUpperCase()}`
  );
}

function buildCanonicalUri(bucket: string, objectKey: string): string {
  const cleanKey = objectKey.replace(/^\/+/, '');
  return `/${encodeRfc3986(bucket)}/${cleanKey
    .split('/')
    .map(encodeRfc3986)
    .join('/')}`;
}

function deriveSigningKey(secretAccessKey: string, dateStamp: string, region = 'auto', service = 's3'): Buffer {
  const kDate = hmac(`AWS4${secretAccessKey}`, dateStamp);
  const kRegion = hmac(kDate, region);
  const kService = hmac(kRegion, service);
  return hmac(kService, 'aws4_request');
}

/**
 * Zero-dependency S3 Signature V4 client & presigner for Cloudflare R2.
 * Handles both direct server uploads (images/avatars) and browser presigned PUT uploads (APKs).
 */
export class R2StorageService {
  public static isConfigured(): boolean {
    return Boolean(
      env.R2_ACCOUNT_ID &&
        env.R2_ACCESS_KEY_ID &&
        env.R2_SECRET_ACCESS_KEY &&
        env.R2_BUCKET_NAME &&
        env.R2_PUBLIC_BASE_URL
    );
  }

  public static getRootPrefix(): string {
    return (env.R2_ROOT_PREFIX || 'acedex').replace(/^\/+|\/+$/g, '').trim() || 'acedex';
  }

  private static getCredentials() {
    if (!this.isConfigured()) {
      throw new AppError(
        'Cloudflare R2 storage is not configured on the server. Configure R2_* environment variables.',
        503,
        'R2_STORAGE_UNAVAILABLE'
      );
    }
    const accountId = env.R2_ACCOUNT_ID!.trim();
    return {
      accountId,
      accessKeyId: env.R2_ACCESS_KEY_ID!.trim(),
      secretAccessKey: env.R2_SECRET_ACCESS_KEY!.trim(),
      bucket: env.R2_BUCKET_NAME!.trim(),
      publicBase: env.R2_PUBLIC_BASE_URL!.trim().replace(/\/+$/, ''),
      host: `${accountId}.r2.cloudflarestorage.com`,
    };
  }

  public static buildPublicUrl(objectKey: string): string {
    const { publicBase } = this.getCredentials();
    return `${publicBase}/${objectKey.replace(/^\/+/, '')}`;
  }

  public static async putObject(input: PutObjectInput): Promise<{ url: string; objectKey: string }> {
    const { accessKeyId, secretAccessKey, bucket, publicBase, host } = this.getCredentials();
    const cleanKey = input.objectKey.replace(/^\/+/, '');
    const canonicalUri = buildCanonicalUri(bucket, cleanKey);
    const payloadHash = sha256Hex(input.body);

    const now = new Date();
    const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, '');
    const dateStamp = amzDate.slice(0, 8);
    const credentialScope = `${dateStamp}/auto/s3/aws4_request`;

    const headersToSign: Array<[string, string]> = [
      ['content-type', input.contentType],
      ['host', host],
      ['x-amz-content-sha256', payloadHash],
      ['x-amz-date', amzDate],
    ];
    if (input.cacheControl) {
      headersToSign.unshift(['cache-control', input.cacheControl]);
    }
    headersToSign.sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0));

    const canonicalHeaders = headersToSign.map(([k, v]) => `${k}:${v}\n`).join('');
    const signedHeaders = headersToSign.map(([k]) => k).join(';');

    const canonicalRequest = [
      'PUT',
      canonicalUri,
      '',
      canonicalHeaders,
      signedHeaders,
      payloadHash,
    ].join('\n');

    const stringToSign = [
      'AWS4-HMAC-SHA256',
      amzDate,
      credentialScope,
      sha256Hex(canonicalRequest),
    ].join('\n');

    const signingKey = deriveSigningKey(secretAccessKey, dateStamp);
    const signature = crypto
      .createHmac('sha256', signingKey)
      .update(stringToSign, 'utf8')
      .digest('hex');

    const authorization =
      `AWS4-HMAC-SHA256 Credential=${accessKeyId}/${credentialScope}, ` +
      `SignedHeaders=${signedHeaders}, Signature=${signature}`;

    const requestHeaders: Record<string, string> = {
      'Content-Type': input.contentType,
      'x-amz-content-sha256': payloadHash,
      'x-amz-date': amzDate,
      Authorization: authorization,
    };
    if (input.cacheControl) {
      requestHeaders['Cache-Control'] = input.cacheControl;
    }

    const res = await fetch(`https://${host}${canonicalUri}`, {
      method: 'PUT',
      headers: requestHeaders,
      body: new Uint8Array(input.body),
    });

    if (!res.ok) {
      const text = await res.text().catch(() => '');
      throw new AppError(
        `R2 upload failed (${res.status}): ${text.slice(0, 200)}`,
        502,
        'R2_UPLOAD_FAILED'
      );
    }

    return {
      url: `${publicBase}/${cleanKey}`,
      objectKey: cleanKey,
    };
  }

  public static async deleteObject(objectKey: string): Promise<boolean> {
    const { accessKeyId, secretAccessKey, bucket, host } = this.getCredentials();
    const cleanKey = objectKey.replace(/^\/+/, '');
    const canonicalUri = buildCanonicalUri(bucket, cleanKey);
    const payloadHash = sha256Hex('');

    const now = new Date();
    const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, '');
    const dateStamp = amzDate.slice(0, 8);
    const credentialScope = `${dateStamp}/auto/s3/aws4_request`;

    const canonicalHeaders =
      `host:${host}\n` +
      `x-amz-content-sha256:${payloadHash}\n` +
      `x-amz-date:${amzDate}\n`;
    const signedHeaders = 'host;x-amz-content-sha256;x-amz-date';

    const canonicalRequest = [
      'DELETE',
      canonicalUri,
      '',
      canonicalHeaders,
      signedHeaders,
      payloadHash,
    ].join('\n');

    const stringToSign = [
      'AWS4-HMAC-SHA256',
      amzDate,
      credentialScope,
      sha256Hex(canonicalRequest),
    ].join('\n');

    const signingKey = deriveSigningKey(secretAccessKey, dateStamp);
    const signature = crypto
      .createHmac('sha256', signingKey)
      .update(stringToSign, 'utf8')
      .digest('hex');

    const authorization =
      `AWS4-HMAC-SHA256 Credential=${accessKeyId}/${credentialScope}, ` +
      `SignedHeaders=${signedHeaders}, Signature=${signature}`;

    const res = await fetch(`https://${host}${canonicalUri}`, {
      method: 'DELETE',
      headers: {
        'x-amz-content-sha256': payloadHash,
        'x-amz-date': amzDate,
        Authorization: authorization,
      },
    });

    return res.ok || res.status === 404;
  }

  public static async createPresignedApkUpload(
    input: PresignApkUploadInput
  ): Promise<PresignedApkUpload> {
    const { accessKeyId, secretAccessKey, bucket, publicBase, host } = this.getCredentials();
    const root = this.getRootPrefix();

    const safeSlug = input.appSlug.replace(/[^a-z0-9-]/g, '') || 'app';
    const rawVersion = (input.versionName || `${input.versionCode}`)
      .trim()
      .replace(/^v/i, '')
      .replace(/[^a-zA-Z0-9._-]/g, '');
    const safeVersion = rawVersion || String(input.versionCode);
    const safeAbi = (input.abi || 'universal').replace(/[^a-zA-Z0-9_-]/g, '');
    const cleanFilename = `${safeSlug}-v${safeVersion}-${safeAbi}.apk`;
    const objectKey = `${root}/store/${safeSlug}/releases/v${input.versionCode}/${safeAbi}/${cleanFilename}`;
    const expiresInSeconds = 900; // 15 minutes

    const now = new Date();
    const amzDate = now.toISOString().replace(/[:-]|\.\d{3}/g, '');
    const dateStamp = amzDate.slice(0, 8);
    const credentialScope = `${dateStamp}/auto/s3/aws4_request`;
    const canonicalUri = buildCanonicalUri(bucket, objectKey);

    const queryParams: Array<[string, string]> = [
      ['X-Amz-Algorithm', 'AWS4-HMAC-SHA256'],
      ['X-Amz-Credential', `${accessKeyId}/${credentialScope}`],
      ['X-Amz-Date', amzDate],
      ['X-Amz-Expires', String(expiresInSeconds)],
      ['X-Amz-SignedHeaders', 'host'],
    ];
    queryParams.sort(([a], [b]) => (a < b ? -1 : a > b ? 1 : 0));
    const canonicalQueryString = queryParams
      .map(([k, v]) => `${encodeRfc3986(k)}=${encodeRfc3986(v)}`)
      .join('&');

    const canonicalRequest = [
      'PUT',
      canonicalUri,
      canonicalQueryString,
      `host:${host}\n`,
      'host',
      'UNSIGNED-PAYLOAD',
    ].join('\n');

    const stringToSign = [
      'AWS4-HMAC-SHA256',
      amzDate,
      credentialScope,
      sha256Hex(canonicalRequest),
    ].join('\n');

    const signingKey = deriveSigningKey(secretAccessKey, dateStamp);
    const signature = crypto
      .createHmac('sha256', signingKey)
      .update(stringToSign, 'utf8')
      .digest('hex');

    return {
      uploadUrl: `https://${host}${canonicalUri}?${canonicalQueryString}&X-Amz-Signature=${signature}`,
      publicUrl: `${publicBase}/${objectKey}`,
      objectKey,
      expiresInSeconds,
    };
  }
}
