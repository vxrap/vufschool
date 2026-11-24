// Единая обёртка над fetch для /api/admin.
// - cookie сессии httpOnly, поэтому credentials: 'same-origin';
// - CSRF-токен хранится только в памяти и уходит заголовком X-CSRF-Token в каждом изменяющем запросе;
// - 422 с code: "csrf" → токен перезапрашивается (GET /api/admin/session) и запрос повторяется один раз;
// - 401 → обработчик из router.ts уводит на страницу входа.
import type {
  Dashboard,
  FaqInput,
  FaqItem,
  Lead,
  LeadChanges,
  LeadFilters,
  LeadsPage,
  LegalPage,
  PageSlug,
  ProfileInput,
  Review,
  ReviewInput,
  SessionPayload,
  Settings,
  SettingsPatch,
  Subject,
  SubjectInput,
  Teacher,
  TeacherInput,
  TestNotificationResult,
  User,
  UserCreateInput,
  UserUpdateInput,
} from './types'

export type FieldErrors = Record<string, string[]>

export class ApiError extends Error {
  readonly status: number
  readonly code: string | undefined
  readonly fieldErrors: FieldErrors

  constructor(status: number, message: string, fieldErrors: FieldErrors = {}, code?: string) {
    super(message)
    this.name = 'ApiError'
    this.status = status
    this.code = code
    this.fieldErrors = fieldErrors
  }
}

type Method = 'GET' | 'POST' | 'PATCH' | 'DELETE'
type QueryValue = string | number | boolean | null | undefined
export type Query = { [key: string]: QueryValue }

interface RequestOptions {
  method?: Method
  /** Объект уходит как JSON, FormData — как multipart (Content-Type ставит браузер). */
  body?: unknown
  query?: Query
  signal?: AbortSignal
  /** Не уводить на страницу входа при 401: вход, проверка сессии. */
  allowUnauthorized?: boolean
  /** Фоновый запрос (опрос новых заявок): сервер не продлевает по нему сессию. */
  background?: boolean
}

const BASE = '/api/admin'

const STATUS_MESSAGES: Record<number, string> = {
  400: 'Не хватает данных в запросе.',
  401: 'Нужно войти в админку.',
  403: 'Это действие недоступно для вашей роли.',
  404: 'Не найдено — возможно, запись уже удалили.',
  413: 'Файл слишком большой.',
  422: 'Проверьте данные.',
  429: 'Слишком много запросов. Подождите немного и попробуйте снова.',
}

let csrfToken = ''
let csrfRefresh: Promise<SessionPayload> | null = null
let unauthorizedHandler: (() => void) | null = null
/** Кто вошёл в этой вкладке: если сессия браузера сменилась (вход под другим пользователем
 *  в соседней вкладке), запросы этой вкладки не повторяются от чужого имени. */
let expectedUserId: number | null = null

export function setExpectedUser(id: number | null): void {
  expectedUserId = id
}

export function onUnauthorized(handler: () => void): void {
  unauthorizedHandler = handler
}

export function buildQuery(query: Query = {}): string {
  const params = new URLSearchParams()
  for (const [key, value] of Object.entries(query)) {
    if (value === undefined || value === null || value === '') continue
    params.set(key, String(value))
  }
  const text = params.toString()
  return text ? `?${text}` : ''
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value)
}

async function readJson(response: Response): Promise<unknown> {
  if (!(response.headers.get('Content-Type') ?? '').includes('json')) return null
  try {
    return await response.json()
  } catch {
    return null
  }
}

function isAbort(error: unknown): boolean {
  return error instanceof DOMException && error.name === 'AbortError'
}

async function request<T>(path: string, options: RequestOptions = {}, retried = false): Promise<T> {
  const method = options.method ?? 'GET'
  const headers: Record<string, string> = { Accept: 'application/json' }
  if (options.background) headers['X-Background-Request'] = '1'
  let body: BodyInit | undefined
  if (options.body instanceof FormData) {
    body = options.body
  } else if (options.body !== undefined) {
    headers['Content-Type'] = 'application/json'
    body = JSON.stringify(options.body)
  }
  if (method !== 'GET') {
    if (!csrfToken) await refreshCsrfToken()
    headers['X-CSRF-Token'] = csrfToken
  }

  let response: Response
  try {
    response = await fetch(BASE + path + buildQuery(options.query), {
      method,
      headers,
      body,
      credentials: 'same-origin',
      signal: options.signal,
    })
  } catch (error) {
    if (isAbort(error)) throw error
    throw new ApiError(0, 'Нет связи с сервером. Проверьте интернет и попробуйте ещё раз.')
  }

  if (response.status === 204) return undefined as T
  const data = await readJson(response)
  if (response.ok) {
    // Сервер присылает новый CSRF-токен, когда меняет сессию (вход, выход, смена пароля).
    if (isRecord(data) && typeof data.csrf_token === 'string' && data.csrf_token) csrfToken = data.csrf_token
    return data as T
  }

  const payload = isRecord(data) ? data : {}
  const code = typeof payload.code === 'string' ? payload.code : undefined
  if (response.status === 422 && code === 'csrf' && !retried) {
    const session = await refreshCsrfToken()
    if (expectedUserId !== null && session.user?.id !== expectedUserId) {
      unauthorizedHandler?.()
      throw new ApiError(401, 'Сеанс в этом браузере сменился. Войдите снова.')
    }
    return request<T>(path, options, true)
  }
  if (response.status === 401 && !options.allowUnauthorized) unauthorizedHandler?.()

  const message =
    typeof payload.error === 'string' && payload.error
      ? payload.error
      : (STATUS_MESSAGES[response.status] ?? `Ошибка сервера (${response.status}). Попробуйте ещё раз.`)
  const fieldErrors = isRecord(payload.errors) ? (payload.errors as FieldErrors) : {}
  throw new ApiError(response.status, message, fieldErrors, code)
}

/** GET /session: свежий CSRF-токен и текущий пользователь. Параллельные вызовы склеиваются. */
export function refreshCsrfToken(): Promise<SessionPayload> {
  csrfRefresh ??= request<SessionPayload>('/session', { allowUnauthorized: true })
    .then((session) => {
      csrfToken = session.csrf_token
      return session
    })
    .finally(() => {
      csrfRefresh = null
    })
  return csrfRefresh
}

export function errorMessage(error: unknown, fallback = 'Что-то пошло не так. Попробуйте ещё раз.'): string {
  if (error instanceof ApiError) return error.message
  if (error instanceof Error && error.message) return error.message
  return fallback
}

export function fieldErrorsOf(error: unknown): FieldErrors {
  return error instanceof ApiError ? error.fieldErrors : {}
}

export { isAbort }

/* ---------- Эндпоинты ---------- */

const send = <T>(method: Method, path: string, body?: unknown) => request<T>(path, { method, body })

export const api = {
  session: {
    get: () => refreshCsrfToken(),
    async login(email_address: string, password: string): Promise<User> {
      const session = await request<SessionPayload>('/session', {
        method: 'POST',
        body: { email_address, password },
        allowUnauthorized: true,
      })
      csrfToken = session.csrf_token // при входе сессия сбрасывается — старый токен больше не действует
      if (!session.user) throw new ApiError(401, 'Не удалось войти')
      return session.user
    },
    async logout(): Promise<void> {
      const session = await request<SessionPayload>('/session', { method: 'DELETE', allowUnauthorized: true })
      csrfToken = session.csrf_token
    },
  },

  dashboard: () => request<Dashboard>('/dashboard'),

  leads: {
    list: (filters: LeadFilters, signal?: AbortSignal, background = false) =>
      request<LeadsPage>('/leads', { query: { ...filters }, signal, background }),
    /** Обычная ссылка на скачивание (не fetch): браузер сам пришлёт cookie. */
    exportUrl: (filters: LeadFilters) => `${BASE}/leads/export${buildQuery({ ...filters, page: undefined })}`,
    get: (id: number) => request<{ lead: Lead }>(`/leads/${id}`).then((r) => r.lead),
    update: (id: number, lead: LeadChanges) =>
      send<{ lead: Lead }>('PATCH', `/leads/${id}`, { lead }).then((r) => r.lead),
    destroy: (id: number) => send<void>('DELETE', `/leads/${id}`),
    addNote: (id: number, body: string) =>
      send<{ lead: Lead }>('POST', `/leads/${id}/notes`, { body }).then((r) => r.lead),
  },

  teachers: {
    list: () => request<{ teachers: Teacher[] }>('/teachers').then((r) => r.teachers),
    get: (id: number) => request<{ teacher: Teacher }>(`/teachers/${id}`).then((r) => r.teacher),
    create: (teacher: TeacherInput) =>
      send<{ teacher: Teacher }>('POST', '/teachers', { teacher }).then((r) => r.teacher),
    update: (id: number, teacher: Partial<TeacherInput>) =>
      send<{ teacher: Teacher }>('PATCH', `/teachers/${id}`, { teacher }).then((r) => r.teacher),
    destroy: (id: number) => send<void>('DELETE', `/teachers/${id}`),
    reorder: (ids: number[]) =>
      send<{ teachers: Teacher[] }>('PATCH', '/teachers/reorder', { ids }).then((r) => r.teachers),
    uploadPhoto(id: number, file: File): Promise<Teacher> {
      const form = new FormData()
      form.append('photo', file, file.name)
      return send<{ teacher: Teacher }>('POST', `/teachers/${id}/photo`, form).then((r) => r.teacher)
    },
    deletePhoto: (id: number) =>
      send<{ teacher: Teacher }>('DELETE', `/teachers/${id}/photo`).then((r) => r.teacher),
  },

  subjects: {
    list: () => request<{ subjects: Subject[] }>('/subjects').then((r) => r.subjects),
    get: (id: number) => request<{ subject: Subject }>(`/subjects/${id}`).then((r) => r.subject),
    create: (subject: SubjectInput) =>
      send<{ subject: Subject }>('POST', '/subjects', { subject }).then((r) => r.subject),
    update: (id: number, subject: Partial<SubjectInput>) =>
      send<{ subject: Subject }>('PATCH', `/subjects/${id}`, { subject }).then((r) => r.subject),
    destroy: (id: number) => send<void>('DELETE', `/subjects/${id}`),
    reorder: (ids: number[]) =>
      send<{ subjects: Subject[] }>('PATCH', '/subjects/reorder', { ids }).then((r) => r.subjects),
  },

  reviews: {
    list: () => request<{ reviews: Review[] }>('/reviews').then((r) => r.reviews),
    create: (review: ReviewInput) =>
      send<{ review: Review }>('POST', '/reviews', { review }).then((r) => r.review),
    update: (id: number, review: Partial<ReviewInput>) =>
      send<{ review: Review }>('PATCH', `/reviews/${id}`, { review }).then((r) => r.review),
    destroy: (id: number) => send<void>('DELETE', `/reviews/${id}`),
    reorder: (ids: number[]) =>
      send<{ reviews: Review[] }>('PATCH', '/reviews/reorder', { ids }).then((r) => r.reviews),
  },

  faq: {
    list: () => request<{ faq_items: FaqItem[] }>('/faq_items').then((r) => r.faq_items),
    create: (faq_item: FaqInput) =>
      send<{ faq_item: FaqItem }>('POST', '/faq_items', { faq_item }).then((r) => r.faq_item),
    update: (id: number, faq_item: Partial<FaqInput>) =>
      send<{ faq_item: FaqItem }>('PATCH', `/faq_items/${id}`, { faq_item }).then((r) => r.faq_item),
    destroy: (id: number) => send<void>('DELETE', `/faq_items/${id}`),
    reorder: (ids: number[]) =>
      send<{ faq_items: FaqItem[] }>('PATCH', '/faq_items/reorder', { ids }).then((r) => r.faq_items),
  },

  pages: {
    list: () => request<{ pages: LegalPage[] }>('/pages').then((r) => r.pages),
    get: (slug: PageSlug) => request<{ page: LegalPage }>(`/pages/${slug}`).then((r) => r.page),
    update: (slug: PageSlug, page: Pick<LegalPage, 'title' | 'body'>) =>
      send<{ page: LegalPage }>('PATCH', `/pages/${slug}`, { page }).then((r) => r.page),
  },

  settings: {
    get: () => request<{ settings: Settings }>('/settings').then((r) => r.settings),
    update: (settings: SettingsPatch) =>
      send<{ settings: Settings }>('PATCH', '/settings', { settings }).then((r) => r.settings),
    testNotification: () => send<TestNotificationResult>('POST', '/settings/test_notification'),
  },

  users: {
    list: () => request<{ users: User[] }>('/users').then((r) => r.users),
    create: (user: UserCreateInput) => send<{ user: User }>('POST', '/users', { user }).then((r) => r.user),
    update: (id: number, user: UserUpdateInput) =>
      send<{ user: User }>('PATCH', `/users/${id}`, { user }).then((r) => r.user),
    destroy: (id: number) => send<void>('DELETE', `/users/${id}`),
  },

  profile: {
    get: () => request<{ user: User }>('/profile').then((r) => r.user),
    update: (user: ProfileInput) => send<{ user: User }>('PATCH', '/profile', { user }).then((r) => r.user),
  },
}
