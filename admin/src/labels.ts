// Русские подписи для значений из моделей (Lead::STATUSES, GOALS, FORMATS, CONTACT_METHODS,
// SiteSetting::BENEFIT_ICONS, User::ROLES). Порядок ключей — как в моделях.
import type { ContactMethod, Goal, LeadStatus, LessonFormat, Role } from './types'

export const STATUS_LABELS: Record<LeadStatus, string> = {
  new: 'Новая',
  in_progress: 'В работе',
  trial: 'Пробное занятие',
  enrolled: 'Учится',
  declined: 'Отказ',
  spam: 'Спам',
}
export const STATUSES = Object.keys(STATUS_LABELS) as LeadStatus[]
/** «Открытые» на сервере: new, in_progress, trial. */
export const OPEN_STATUSES: LeadStatus[] = ['new', 'in_progress', 'trial']

export const GOAL_LABELS: Record<Goal, string> = {
  grades: 'Подтянуть оценки',
  new: 'Разобраться в новом предмете',
  oge: 'Подготовка к ОГЭ',
  olymp: 'Олимпиады',
}
export const GOALS = Object.keys(GOAL_LABELS) as Goal[]

export const FORMAT_LABELS: Record<LessonFormat, string> = {
  individual: 'Индивидуально',
  group: 'Мини-группа',
}
export const FORMATS = Object.keys(FORMAT_LABELS) as LessonFormat[]

export const CONTACT_LABELS: Record<ContactMethod, string> = {
  call: 'Позвонить',
  messenger: 'Написать в мессенджер',
}
export const CONTACT_METHODS = Object.keys(CONTACT_LABELS) as ContactMethod[]

export const GRADES = [5, 6, 7, 8, 9] as const

export const ROLE_LABELS: Record<Role, string> = {
  admin: 'Администратор',
  manager: 'Менеджер',
}

/** Иконки блока «Что получает родитель» (SiteSetting::BENEFIT_ICONS). */
export const BENEFIT_ICON_LABELS: Record<string, string> = {
  folder: 'Папка — материалы, кабинет',
  chat: 'Сообщение — обратная связь',
  cal: 'Календарь — расписание',
  screen: 'Экран — онлайн',
  users: 'Люди — группа',
  check: 'Галочка',
  star: 'Звезда',
}
export const BENEFIT_ICONS = Object.keys(BENEFIT_ICON_LABELS)

/** Поля заявки в событии «edit» ленты. */
export const LEAD_FIELD_LABELS: Record<string, string> = {
  grade: 'класс',
  subject_id: 'предмет',
  goal: 'цель',
  lesson_format: 'формат',
  name: 'имя',
  phone: 'телефон',
  contact_method: 'способ связи',
  status: 'статус',
  teacher_id: 'преподаватель',
  trial_at: 'пробное занятие',
}

export const UTM_LABELS: Record<string, string> = {
  utm_source: 'Источник',
  utm_medium: 'Канал',
  utm_campaign: 'Кампания',
  utm_content: 'Объявление',
  utm_term: 'Ключевое слово',
}

export function statusLabel(status: string): string {
  return STATUS_LABELS[status as LeadStatus] ?? status
}

export function goalLabel(goal: string | null | undefined): string {
  return goal ? (GOAL_LABELS[goal as Goal] ?? goal) : ''
}

export function formatLabel(format: string | null | undefined): string {
  return format ? (FORMAT_LABELS[format as LessonFormat] ?? format) : ''
}
