// Формы ответов API админки (см. backend/app/serializers/admin_json.rb).

export type Role = 'admin' | 'manager'

export interface User {
  id: number
  email_address: string
  name: string
  role: Role
  active: boolean
  last_sign_in_at: string | null
  created_at: string
}

export interface SessionPayload {
  user: User | null
  csrf_token: string
}

/* ---------- Заявки ---------- */

export type LeadStatus = 'new' | 'in_progress' | 'trial' | 'enrolled' | 'declined' | 'spam'
export type Goal = 'grades' | 'new' | 'oge' | 'olymp'
export type LessonFormat = 'individual' | 'group'
export type ContactMethod = 'call' | 'messenger'
export type LeadEventKind = 'created' | 'status' | 'teacher' | 'trial' | 'edit' | 'note'

export interface LeadEventData {
  from?: string | null
  to?: string | null
  fields?: string[]
}

export interface LeadEvent {
  id: number
  kind: LeadEventKind
  body: string
  data: LeadEventData | null
  created_at: string
  user_name: string | null
}

export interface Lead {
  id: number
  grade: number | null
  subject_id: number | null
  subject_name: string
  goal: Goal | null
  lesson_format: LessonFormat | null
  name: string
  phone: string
  phone_display: string
  contact_method: ContactMethod
  status: LeadStatus
  teacher_id: number | null
  teacher_name: string | null
  trial_at: string | null
  consent_at: string | null
  utm: Record<string, string> | null
  referrer: string | null
  created_at: string
  updated_at: string
  events?: LeadEvent[]
}

/** Поля, которые можно менять из карточки (Lead::EDITABLE). */
export type LeadChanges = Partial<
  Pick<
    Lead,
    | 'grade'
    | 'subject_id'
    | 'goal'
    | 'lesson_format'
    | 'name'
    | 'phone'
    | 'contact_method'
    | 'status'
    | 'teacher_id'
    | 'trial_at'
  >
>

export interface PageMeta {
  page: number
  per: number
  total: number
  pages: number
}

export type StatusCounts = Partial<Record<LeadStatus, number>>

export interface LeadFilters {
  status?: string
  q?: string
  subject_id?: string
  teacher_id?: string
  grade?: string
  from?: string
  to?: string
  page?: number
  per?: number
}

export interface LeadsPage {
  leads: Lead[]
  meta: PageMeta
  status_counts: StatusCounts
}

/* ---------- Сводка ---------- */

export interface ChecklistItem {
  key: string
  label: string
  done: boolean
  link: string
}

export interface Dashboard {
  counts: { new: number; today: number; week: number; month: number; total: number }
  by_status: StatusCounts
  by_subject: Record<string, number>
  daily: { date: string; count: number }[]
  recent: Lead[]
  checklist: ChecklistItem[]
}

/* ---------- Контент ---------- */

export interface TeacherPhoto {
  card: string
  thumb: string
  original: string
}

export interface TitledText {
  title: string
  text: string
}

export interface Teacher {
  id: number
  name: string
  short_name: string
  initials: string
  highlights: string[]
  details_label: string
  details: TitledText[]
  position: number
  published: boolean
  updated_at: string
  subject_ids: number[]
  photo: TeacherPhoto | null
}

export type TeacherInput = Pick<
  Teacher,
  'name' | 'short_name' | 'initials' | 'highlights' | 'details_label' | 'details' | 'published' | 'subject_ids'
>

export interface Subject {
  id: number
  key: string
  name: string
  tab_label: string
  accusative: string
  school_note: string
  topics: string[]
  position: number
  published: boolean
  updated_at: string
  teacher_ids: number[]
}

export type SubjectInput = Pick<
  Subject,
  'key' | 'name' | 'tab_label' | 'accusative' | 'school_note' | 'topics' | 'published' | 'teacher_ids'
>

export interface Review {
  id: number
  author_name: string
  author_caption: string
  body: string
  rating: number
  example: boolean
  position: number
  published: boolean
  updated_at: string
}

export type ReviewInput = Pick<Review, 'author_name' | 'author_caption' | 'body' | 'rating' | 'example' | 'published'>

export interface FaqItem {
  id: number
  question: string
  answer: string
  position: number
  published: boolean
  updated_at: string
}

export type FaqInput = Pick<FaqItem, 'question' | 'answer' | 'published'>

export type PageSlug = 'privacy' | 'offer'

export interface LegalPage {
  slug: PageSlug
  title: string
  body: string
  updated_at: string | null
  filled: boolean
  url: string
}

/* ---------- Настройки сайта ---------- */

export interface PriceRow {
  label: string
  individual: string
  group: string
}

export interface Credential {
  title: string
  caption: string
}

export interface GoalCard {
  tag: string
  title: string
  text: string
  goal: string
}

export interface Benefit {
  icon: string
  title: string
  text: string
}

export interface Settings {
  phone: string
  phone_note: string
  telegram_url: string
  max_url: string
  vk_url: string
  email: string
  legal_name: string
  inn: string
  ogrn: string
  price_individual: number
  price_group: number
  price_from: boolean
  lesson_duration: string
  group_size: string
  price_included: string[]
  price_rows: PriceRow[]
  price_note: string
  hero_eyebrow: string
  hero_title: string
  hero_lead: string
  picker_title: string
  platforms: string
  credentials: Credential[]
  goals: GoalCard[]
  steps: TitledText[]
  benefits: Benefit[]
  signup_title: string
  signup_text: string
  signup_steps: string[]
  footer_text: string
  seo_title: string
  seo_description: string
  yandex_metrika_id: string
  telegram_chat_ids: string
  notify_emails: string
  telegram_bot_token_set: boolean
  telegram_bot_token_from_env: boolean
  updated_at: string
}

export type SettingsField = Exclude<
  keyof Settings,
  'telegram_bot_token_set' | 'telegram_bot_token_from_env' | 'updated_at'
>

export type SettingsPatch = Partial<Pick<Settings, SettingsField>> & {
  telegram_bot_token?: string
  clear_telegram_bot_token?: boolean
}

export interface TestNotificationResult {
  ok: boolean
  results: { chat_id: string | null; ok: boolean; error?: string }[]
}

/* ---------- Пользователи ---------- */

export interface UserCreateInput {
  email_address: string
  name: string
  role: Role
  password: string
}

export interface UserUpdateInput {
  name?: string
  role?: Role
  active?: boolean
  password?: string
}

export interface ProfileInput {
  name?: string
  password?: string
  current_password?: string
}
