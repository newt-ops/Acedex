import { DEFAULT_API_URL } from './constants';

const ACCESS_TOKEN_KEY = 'acedex_web_access_token';
const REFRESH_TOKEN_KEY = 'acedex_web_refresh_token';
const USER_PROFILE_KEY = 'acedex_web_user';

export type WebUserRole = 'student' | 'beta_tester' | 'content_manager' | 'admin' | 'super_admin';

export interface WebAuthUser {
  id: string;
  acedexId?: string;
  phone?: string;
  email?: string;
  displayName: string;
  avatarUrl?: string;
  grade?: number;
  stream?: 'natural' | 'social' | null;
  role: WebUserRole;
  roles?: WebUserRole[];
  status: 'active' | 'suspended' | 'pending_deletion';
}

export interface WebAuthTokens {
  accessToken: string;
  refreshToken: string;
  expiresIn?: number;
}

export function getStoredWebTokens(): { accessToken: string | null; refreshToken: string | null } {
  if (typeof window === 'undefined') return { accessToken: null, refreshToken: null };
  return {
    accessToken: localStorage.getItem(ACCESS_TOKEN_KEY),
    refreshToken: localStorage.getItem(REFRESH_TOKEN_KEY),
  };
}

export function setStoredWebSession(user: WebAuthUser | null, tokens: WebAuthTokens | null): void {
  if (typeof window === 'undefined') return;
  if (tokens) {
    localStorage.setItem(ACCESS_TOKEN_KEY, tokens.accessToken);
    localStorage.setItem(REFRESH_TOKEN_KEY, tokens.refreshToken);
  } else {
    localStorage.removeItem(ACCESS_TOKEN_KEY);
    localStorage.removeItem(REFRESH_TOKEN_KEY);
  }
  if (user) {
    localStorage.setItem(USER_PROFILE_KEY, JSON.stringify(user));
  } else {
    localStorage.removeItem(USER_PROFILE_KEY);
  }
}

export function getStoredWebUser(): WebAuthUser | null {
  if (typeof window === 'undefined') return null;
  try {
    const raw = localStorage.getItem(USER_PROFILE_KEY);
    return raw ? (JSON.parse(raw) as WebAuthUser) : null;
  } catch {
    return null;
  }
}

function getApiBase(): string {
  if (typeof window !== 'undefined') {
    const saved = localStorage.getItem('acedex_api_url');
    if (saved) return saved.replace(/\/+$/, '');
  }
  return DEFAULT_API_URL.replace(/\/+$/, '');
}

let refreshPromise: Promise<string | null> | null = null;

async function tryRefreshAccessToken(): Promise<string | null> {
  if (refreshPromise) return refreshPromise;
  refreshPromise = (async () => {
    const { refreshToken } = getStoredWebTokens();
    if (!refreshToken) return null;
    try {
      const res = await fetch(`${getApiBase()}/api/v1/auth/refresh`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ refreshToken }),
      });
      if (!res.ok) {
        setStoredWebSession(null, null);
        return null;
      }
      const json = await res.json();
      const data = json?.data ?? json;
      const newAccess: string | undefined = data?.tokens?.accessToken ?? data?.accessToken;
      const newRefresh: string | undefined = data?.tokens?.refreshToken ?? data?.refreshToken;
      if (!newAccess) {
        setStoredWebSession(null, null);
        return null;
      }
      const currentUser = data?.user ?? getStoredWebUser();
      setStoredWebSession(currentUser, {
        accessToken: newAccess,
        refreshToken: newRefresh || refreshToken,
      });
      return newAccess;
    } catch {
      return null;
    } finally {
      refreshPromise = null;
    }
  })();
  return refreshPromise;
}

export async function webRequest<T>(
  endpoint: string,
  options: RequestInit & { auth?: boolean; retry?: boolean } = {}
): Promise<T> {
  const { auth = false, retry = true, headers: extraHeaders, ...rest } = options;
  const headers: Record<string, string> = {
    'Content-Type': 'application/json',
    ...(extraHeaders as Record<string, string>),
  };

  if (auth) {
    const { accessToken } = getStoredWebTokens();
    if (accessToken) {
      headers.Authorization = `Bearer ${accessToken}`;
    }
  }

  const res = await fetch(`${getApiBase()}${endpoint}`, {
    ...rest,
    headers,
  });

  if (res.status === 401 && auth && retry) {
    const refreshed = await tryRefreshAccessToken();
    if (refreshed) {
      return webRequest<T>(endpoint, { ...options, retry: false });
    }
  }

  const json = await res.json().catch(() => ({}));
  if (!res.ok) {
    const message =
      json?.error?.message || json?.message || `Request failed (${res.status})`;
    throw new Error(message);
  }
  return (json.data !== undefined ? json.data : json) as T;
}

export interface StoreArtifactItem {
  abi: 'arm64-v8a' | 'armeabi-v7a' | 'x86_64' | 'universal';
  downloadUrl: string;
  storageProvider: 'r2' | 'external_url';
  objectKey?: string;
  fileSizeBytes: number;
  sha256?: string;
}

export interface StoreScreenshotItem {
  url: string;
  publicId?: string;
  caption?: string;
  order: number;
}

export interface StoreReleaseItem {
  id: string;
  appId: string;
  appSlug: string;
  versionName: string;
  versionCode: number;
  channel: 'production' | 'beta' | 'internal';
  releaseNotes: string;
  status: 'draft' | 'published' | 'halted' | 'archived';
  forceUpdate: boolean;
  minSupportedVersionCode: number | null;
  rolloutPercent: number;
  artifacts: StoreArtifactItem[];
  downloadCount: number;
  publishedAt?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface StoreAppItem {
  id: string;
  slug: string;
  name: string;
  shortDescription: string;
  fullDescription: string;
  packageName: string;
  category: string;
  developerName: string;
  supportEmail?: string;
  privacyUrl?: string;
  termsUrl?: string;
  websiteUrl?: string;
  iconUrl?: string;
  iconPublicId?: string;
  bannerUrl?: string;
  bannerPublicId?: string;
  screenshots: StoreScreenshotItem[];
  tags: string[];
  minAndroidSdk: number;
  status: 'draft' | 'published' | 'unlisted';
  isFeatured: boolean;
  downloadCount: number;
  ratingAverage: number;
  ratingCount: number;
  ratingDistribution: Record<string, number>;
  latestReleaseId?: string | null;
  latestRelease?: StoreReleaseItem | null;
  createdAt: string;
  updatedAt: string;
}

export interface StoreReviewItem {
  id: string;
  appId: string;
  appSlug: string;
  userId?: string;
  authorName: string;
  rating: number;
  title?: string;
  comment: string;
  appVersionName?: string;
  status: 'published' | 'hidden';
  adminReply?: string;
  adminRepliedAt?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface StoreAnalyticsData {
  totalDownloads: number;
  last30DaysDownloads: number;
  last7DaysDownloads: number;
  dailyDownloads: Array<{ date: string; count: number }>;
  abiBreakdown: Array<{ abi: string; count: number }>;
  versionBreakdown: Array<{ versionCode: number; versionName: string; count: number }>;
  sourceBreakdown: Array<{ source: string; count: number }>;
}

export const webApi = {
  getBaseUrl: getApiBase,

  buildDownloadUrl(slug: string, releaseId: string, abi?: string): string {
    const q = new URLSearchParams();
    if (abi) q.set('abi', abi);
    q.set('source', 'web_store');
    return `${getApiBase()}/api/v1/store/apps/${slug}/releases/${releaseId}/download?${q.toString()}`;
  },

  // ── Auth (Phone + PIN) ─────────────────────────────────────────────────────
  loginPhone(phone: string, pin: string) {
    return webRequest<{ user: WebAuthUser; tokens: WebAuthTokens }>('/api/v1/auth/login-phone', {
      method: 'POST',
      body: JSON.stringify({ phone, pin }),
    });
  },
  getMe() {
    return webRequest<WebAuthUser>('/api/v1/auth/me', { auth: true });
  },
  logout(refreshToken?: string | null) {
    return webRequest('/api/v1/auth/logout', {
      method: 'POST',
      body: JSON.stringify({ refreshToken: refreshToken || undefined }),
    }).catch(() => undefined);
  },

  // ── Public Store ───────────────────────────────────────────────────────────
  listStoreApps(category?: string) {
    const qs = category && category !== 'ALL' ? `?category=${encodeURIComponent(category)}` : '';
    return webRequest<StoreAppItem[]>(`/api/v1/store/apps${qs}`);
  },
  getStoreApp(slug: string) {
    return webRequest<{ app: StoreAppItem; releases: StoreReleaseItem[] }>(
      `/api/v1/store/apps/${encodeURIComponent(slug)}`
    );
  },
  listStoreReviews(slug: string, page = 1) {
    return webRequest<{ reviews: StoreReviewItem[]; total: number; page: number; totalPages: number }>(
      `/api/v1/store/apps/${encodeURIComponent(slug)}/reviews?page=${page}&limit=20`
    );
  },
  submitStoreReview(
    slug: string,
    payload: { rating: number; title?: string; comment: string; appVersionName?: string }
  ) {
    return webRequest<StoreReviewItem>(
      `/api/v1/store/apps/${encodeURIComponent(slug)}/reviews`,
      { method: 'POST', auth: true, body: JSON.stringify(payload) }
    );
  },

  // ── Cloudflare R2 Image Upload (JWT) ───────────────────────────────────────
  uploadImage(payload: {
    dataUrl: string;
    scope: 'store_icon' | 'store_banner' | 'store_screenshot' | 'general';
    contextRef?: string;
  }) {
    return webRequest<{ url: string; publicId: string; folder: string }>(
      '/api/v1/media/upload',
      { method: 'POST', auth: true, body: JSON.stringify(payload) }
    );
  },

  // ── Admin Console APIs (JWT + admin/super_admin) ───────────────────────────
  getAdminDashboard() {
    return webRequest<any>('/api/v1/admin/dashboard', { auth: true });
  },
  getStorageStatus() {
    return webRequest<{ r2Configured: boolean }>('/api/v1/admin/store/storage-status', {
      auth: true,
    });
  },
  presignApkUpload(payload: {
    appSlug: string;
    versionCode: number;
    versionName?: string;
    abi: string;
    filename: string;
    contentType?: string;
  }) {
    return webRequest<{
      uploadUrl: string;
      publicUrl: string;
      objectKey: string;
      expiresInSeconds: number;
    }>('/api/v1/admin/store/uploads/presign-apk', {
      method: 'POST',
      auth: true,
      body: JSON.stringify(payload),
    });
  },
  listAdminApps() {
    return webRequest<StoreAppItem[]>('/api/v1/admin/store/apps', { auth: true });
  },
  getAdminAppDetail(idOrSlug: string) {
    return webRequest<{ app: StoreAppItem; releases: StoreReleaseItem[] }>(
      `/api/v1/admin/store/apps/${encodeURIComponent(idOrSlug)}`,
      { auth: true }
    );
  },
  createAdminApp(payload: Record<string, any>) {
    return webRequest<StoreAppItem>('/api/v1/admin/store/apps', {
      method: 'POST',
      auth: true,
      body: JSON.stringify(payload),
    });
  },
  updateAdminApp(idOrSlug: string, payload: Record<string, any>) {
    return webRequest<StoreAppItem>(
      `/api/v1/admin/store/apps/${encodeURIComponent(idOrSlug)}`,
      { method: 'PATCH', auth: true, body: JSON.stringify(payload) }
    );
  },
  deleteAdminApp(idOrSlug: string) {
    return webRequest(`/api/v1/admin/store/apps/${encodeURIComponent(idOrSlug)}`, {
      method: 'DELETE',
      auth: true,
    });
  },
  createRelease(appIdOrSlug: string, payload: Record<string, any>) {
    return webRequest<StoreReleaseItem>(
      `/api/v1/admin/store/apps/${encodeURIComponent(appIdOrSlug)}/releases`,
      { method: 'POST', auth: true, body: JSON.stringify(payload) }
    );
  },
  updateRelease(appIdOrSlug: string, releaseId: string, payload: Record<string, any>) {
    return webRequest<StoreReleaseItem>(
      `/api/v1/admin/store/apps/${encodeURIComponent(appIdOrSlug)}/releases/${releaseId}`,
      { method: 'PATCH', auth: true, body: JSON.stringify(payload) }
    );
  },
  publishRelease(appIdOrSlug: string, releaseId: string) {
    return webRequest<StoreReleaseItem>(
      `/api/v1/admin/store/apps/${encodeURIComponent(appIdOrSlug)}/releases/${releaseId}/publish`,
      { method: 'POST', auth: true }
    );
  },
  haltRelease(appIdOrSlug: string, releaseId: string) {
    return webRequest<StoreReleaseItem>(
      `/api/v1/admin/store/apps/${encodeURIComponent(appIdOrSlug)}/releases/${releaseId}/halt`,
      { method: 'POST', auth: true }
    );
  },
  deleteRelease(appIdOrSlug: string, releaseId: string) {
    return webRequest(
      `/api/v1/admin/store/apps/${encodeURIComponent(appIdOrSlug)}/releases/${releaseId}`,
      { method: 'DELETE', auth: true }
    );
  },
  listAdminReviews(appIdOrSlug: string) {
    return webRequest<StoreReviewItem[]>(
      `/api/v1/admin/store/apps/${encodeURIComponent(appIdOrSlug)}/reviews`,
      { auth: true }
    );
  },
  moderateReview(reviewId: string, payload: { status?: 'published' | 'hidden'; adminReply?: string }) {
    return webRequest<StoreReviewItem>(`/api/v1/admin/store/reviews/${reviewId}`, {
      method: 'PATCH',
      auth: true,
      body: JSON.stringify(payload),
    });
  },
  deleteReview(reviewId: string) {
    return webRequest(`/api/v1/admin/store/reviews/${reviewId}`, {
      method: 'DELETE',
      auth: true,
    });
  },
  getAppAnalytics(appIdOrSlug: string) {
    return webRequest<StoreAnalyticsData>(
      `/api/v1/admin/store/apps/${encodeURIComponent(appIdOrSlug)}/analytics`,
      { auth: true }
    );
  },
  listStudents(
    params: {
      search?: string;
      grade?: number;
      stream?: string;
      status?: string;
      role?: string;
      page?: number;
      limit?: number;
    } = {}
  ) {
    const q = new URLSearchParams();
    if (params.search) q.set('search', params.search);
    if (params.grade) q.set('grade', String(params.grade));
    if (params.stream) q.set('stream', params.stream);
    if (params.status) q.set('status', params.status);
    if (params.role && params.role !== 'all') q.set('role', params.role);
    q.set('page', String(params.page || 1));
    q.set('limit', String(params.limit || 20));
    return webRequest<any>(`/api/v1/admin/students?${q.toString()}`, { auth: true });
  },
  updateStudentStatus(studentId: string, status: 'active' | 'suspended') {
    return webRequest(`/api/v1/admin/students/${studentId}/status`, {
      method: 'PATCH',
      auth: true,
      body: JSON.stringify({ status }),
    });
  },
  updateStudentRole(
    studentId: string,
    payload: WebUserRole | { role?: WebUserRole; roles?: WebUserRole[] }
  ) {
    const body = typeof payload === 'string' ? { role: payload } : payload;
    return webRequest<any>(`/api/v1/admin/students/${studentId}/role`, {
      method: 'PATCH',
      auth: true,
      body: JSON.stringify(body),
    });
  },
  getAdsConfig() {
    return webRequest<any>('/api/v1/admin/ads/config', { auth: true });
  },
  updateAdsConfig(payload: Record<string, any>) {
    return webRequest<any>('/api/v1/admin/ads/config', {
      method: 'PUT',
      auth: true,
      body: JSON.stringify(payload),
    });
  },
  getAdsAnalytics() {
    return webRequest<any>('/api/v1/admin/ads/analytics', { auth: true });
  },
  getAdsSessions(page = 1, limit = 20) {
    return webRequest<any>(`/api/v1/admin/ads/sessions?page=${page}&limit=${limit}`, {
      auth: true,
    });
  },
  listAuditLogs(page = 1) {
    return webRequest<any>(`/api/v1/admin/audit-logs?page=${page}&limit=25`, { auth: true });
  },
  getAdminOverview(days: 7 | 30 | 90 = 30) {
    return webRequest<AdminErpOverview>(`/api/v1/admin/overview?days=${days}`, { auth: true });
  },
  uploadMedia(dataUrl: string, scope: string, contextRef?: string) {
    return webRequest<{ url: string; publicId: string; folder: string; format?: string; bytes?: number }>(
      '/api/v1/media/upload',
      {
        method: 'POST',
        auth: true,
        body: JSON.stringify({ dataUrl, scope, contextRef }),
      }
    );
  },
  async listPublicCredits(): Promise<CreditEntry[]> {
    const res = await webRequest<{ items?: CreditEntry[] }>('/api/v1/credits', { auth: false });
    return res?.items || [];
  },
  async listAdminCredits(): Promise<CreditEntry[]> {
    const res = await webRequest<{ items?: CreditEntry[] }>('/api/v1/admin/credits', { auth: true });
    return res?.items || [];
  },
  async createCredit(payload: Partial<CreditEntry>): Promise<CreditEntry> {
    const res = await webRequest<{ item: CreditEntry }>('/api/v1/admin/credits', {
      method: 'POST',
      auth: true,
      body: JSON.stringify(payload),
    });
    return res.item;
  },
  async updateCredit(id: string, payload: Partial<CreditEntry>): Promise<CreditEntry> {
    const res = await webRequest<{ item: CreditEntry }>(`/api/v1/admin/credits/${id}`, {
      method: 'PATCH',
      auth: true,
      body: JSON.stringify(payload),
    });
    return res.item;
  },
  deleteCredit(id: string) {
    return webRequest<{ deleted: boolean; id: string }>(`/api/v1/admin/credits/${id}`, {
      method: 'DELETE',
      auth: true,
    });
  },
  async reorderCredits(ids: string[]): Promise<CreditEntry[]> {
    const res = await webRequest<{ items?: CreditEntry[] }>('/api/v1/admin/credits/reorder', {
      method: 'POST',
      auth: true,
      body: JSON.stringify({ ids }),
    });
    return res?.items || [];
  },
  async listAdminAvatarPresets(gender?: 'male' | 'female'): Promise<AvatarPreset[]> {
    const q = gender ? `?gender=${gender}` : '';
    const res = await webRequest<{ items?: AvatarPreset[] }>(`/api/v1/admin/avatar-presets${q}`, {
      auth: true,
    });
    return res?.items || [];
  },
  async createAvatarPreset(payload: Partial<AvatarPreset>): Promise<AvatarPreset> {
    const res = await webRequest<{ item: AvatarPreset }>('/api/v1/admin/avatar-presets', {
      method: 'POST',
      auth: true,
      body: JSON.stringify(payload),
    });
    return res.item;
  },
  async updateAvatarPreset(id: string, payload: Partial<AvatarPreset>): Promise<AvatarPreset> {
    const res = await webRequest<{ item: AvatarPreset }>(`/api/v1/admin/avatar-presets/${id}`, {
      method: 'PATCH',
      auth: true,
      body: JSON.stringify(payload),
    });
    return res.item;
  },
  deleteAvatarPreset(id: string) {
    return webRequest<{ deleted: boolean; id: string }>(`/api/v1/admin/avatar-presets/${id}`, {
      method: 'DELETE',
      auth: true,
    });
  },
};

export interface AvatarPreset {
  id: string;
  label: string;
  gender: 'male' | 'female';
  imageUrl: string;
  imagePublicId: string | null;
  sortOrder: number;
  isActive: boolean;
  updatedAt?: string | null;
}

export interface CreditEntry {
  id: string;
  name: string;
  initials: string;
  role: string;
  scope: string;
  tags: string[];
  category: 'team' | 'beta_tester';
  avatarUrl: string | null;
  avatarPublicId: string | null;
  isFounder: boolean;
  isBetaTester: boolean;
  sortOrder: number;
  isActive: boolean;
  updatedAt?: string | null;
}

export interface AdminErpOverview {
  periodDays: 7 | 30 | 90;
  generatedAt: string;
  users: {
    total: number;
    active: number;
    suspended: number;
    betaTesters: number;
    admins: number;
    newInPeriod: number;
    prevPeriodNew: number;
    deltaPct: number;
  };
  downloads: {
    total: number;
    inPeriod: number;
    prevPeriod: number;
    deltaPct: number;
  };
  assessments: {
    totalTaken: number;
    totalPassed: number;
    passRate: number;
    averageScore: number;
    inPeriod: number;
    prevPeriod: number;
    deltaPct: number;
  };
  mockExams: {
    totalPublished: number;
    totalAttempts: number;
    passRate: number;
    unlockedCount: number;
  };
  curriculum: {
    totalUnits: number;
    publishedUnits: number;
    draftUnits: number;
    totalQuestions: number;
    totalTopicModules: number;
  };
  ads: {
    enabled: boolean;
    totalStarted: number;
    totalCompleted: number;
    completionRate: number;
    inPeriod: number;
    prevPeriod: number;
    deltaPct: number;
    estimatedEcpmUsd: number;
    estimatedRevenueInPeriodUsd: number;
    estimatedTotalRevenueUsd: number;
    byPlatform: { android: number; ios: number };
    byRewardType: { streakRepair: number; examAccess: number; offlinePack: number };
  };
  economy: {
    totalIssued: number;
    totalSpent: number;
    netCirculation: number;
    txCountInPeriod: number;
  };
  challenges: {
    activeCount: number;
    totalCount: number;
  };
  reviews: {
    total: number;
    averageRating: number;
    positive: number;
    neutral: number;
    negative: number;
  };
  queues: {
    draftApps: number;
    draftUnits: number;
    missingPrivacyApps: number;
    pendingQuestions: number;
    pendingNotes: number;
  };
  system: {
    api: 'online';
    database: 'connected';
    r2Configured: boolean;
    adsEnabled: boolean;
  };
  distributions: {
    streams: Array<{ name: string; value: number }>;
    grades: Array<{ name: string; value: number }>;
    subjects: Array<{
      subjectCode: string;
      attempts: number;
      passRate: number;
      avgScore: number;
    }>;
  };
  series: Array<{
    date: string;
    label: string;
    signups: number;
    downloads: number;
    assessments: number;
    mockAttempts: number;
    adsCompleted: number;
  }>;
  apps: Array<{
    id: string;
    slug: string;
    name: string;
    packageName: string;
    iconUrl: string | null;
    status: 'draft' | 'published' | 'archived';
    downloadCount: number;
    ratingAverage: number;
    ratingCount: number;
    releaseCount: number;
    latestVersion: string | null;
    hasPrivacyUrl: boolean;
    completenessPct: number;
    updatedAt: string | null;
  }>;
  recentAuditLogs: Array<{
    id: string;
    action: string;
    resource: string;
    actor: string;
    timestamp: string;
  }>;
}
