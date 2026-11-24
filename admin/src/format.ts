// Форматирование дат, чисел и слов для интерфейса. Время показывается в часовом поясе браузера.

const pad = (n: number) => String(n).padStart(2, '0')

function toDate(value: string | Date | null | undefined): Date | null {
  if (!value) return null
  const date = value instanceof Date ? value : new Date(value)
  return Number.isNaN(date.getTime()) ? null : date
}

function sameDay(a: Date, b: Date): boolean {
  return a.getFullYear() === b.getFullYear() && a.getMonth() === b.getMonth() && a.getDate() === b.getDate()
}

const timeFmt = new Intl.DateTimeFormat('ru-RU', { hour: '2-digit', minute: '2-digit' })
const dayMonthFmt = new Intl.DateTimeFormat('ru-RU', { day: 'numeric', month: 'long' })
const dayMonthYearFmt = new Intl.DateTimeFormat('ru-RU', { day: 'numeric', month: 'long', year: 'numeric' })
const shortFmt = new Intl.DateTimeFormat('ru-RU', { day: 'numeric', month: 'short' })
const weekdayFmt = new Intl.DateTimeFormat('ru-RU', { weekday: 'short' })
const numberFmt = new Intl.NumberFormat('ru-RU')

/** «24 ноября 2026, 14:05» (год — только если не текущий). */
export function formatDateTime(value: string | Date | null | undefined): string {
  const date = toDate(value)
  if (!date) return '—'
  const day = date.getFullYear() === new Date().getFullYear() ? dayMonthFmt : dayMonthYearFmt
  return `${day.format(date)}, ${timeFmt.format(date)}`
}

/** «24 ноября 2026». */
export function formatDate(value: string | Date | null | undefined): string {
  const date = toDate(value)
  return date ? dayMonthYearFmt.format(date) : '—'
}

/** «сегодня, 14:05», «вчера, 09:30», «24 ноября, 14:05». */
export function formatWhen(value: string | Date | null | undefined): string {
  const date = toDate(value)
  if (!date) return '—'
  const now = new Date()
  const yesterday = new Date(now)
  yesterday.setDate(now.getDate() - 1)
  if (sameDay(date, now)) return `сегодня, ${timeFmt.format(date)}`
  if (sameDay(date, yesterday)) return `вчера, ${timeFmt.format(date)}`
  return formatDateTime(date)
}

/** Для оси графика: «24 нояб.». Дата приходит как YYYY-MM-DD (без часового пояса). */
export function formatShortDay(isoDay: string): string {
  const date = parseDay(isoDay)
  return date ? shortFmt.format(date) : isoDay
}

export function formatDayLong(isoDay: string): string {
  const date = parseDay(isoDay)
  return date ? `${weekdayFmt.format(date)}, ${dayMonthFmt.format(date)}` : isoDay
}

function parseDay(isoDay: string): Date | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})/.exec(isoDay)
  return match ? new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3])) : null
}

export function formatNumber(value: number): string {
  return numberFmt.format(value)
}

/** plural(3, ['заявка', 'заявки', 'заявок']) → «заявки». */
export function plural(n: number, forms: readonly [string, string, string]): string {
  const mod10 = n % 10
  const mod100 = n % 100
  if (mod10 === 1 && mod100 !== 11) return forms[0]
  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return forms[1]
  return forms[2]
}

export function countLabel(n: number, forms: readonly [string, string, string]): string {
  return `${formatNumber(n)} ${plural(n, forms)}`
}

/** ISO-время с сервера → значение для <input type="datetime-local"> в местном времени. */
export function toLocalInput(value: string | null | undefined): string {
  const date = toDate(value)
  if (!date) return ''
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}T${pad(date.getHours())}:${pad(date.getMinutes())}`
}

/** «2026-11-25T18:00» → «2026-11-25T18:00:00+03:00» (ISO 8601 с местным смещением). */
export function fromLocalInput(value: string): string | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})/.exec(value)
  if (!match) return null
  const [, y, mo, d, h, mi] = match.map(Number) as [number, number, number, number, number, number]
  const date = new Date(y, mo - 1, d, h, mi)
  const offset = -date.getTimezoneOffset()
  const sign = offset >= 0 ? '+' : '-'
  const abs = Math.abs(offset)
  return (
    `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}` +
    `T${pad(date.getHours())}:${pad(date.getMinutes())}:00${sign}${pad(Math.floor(abs / 60))}:${pad(abs % 60)}`
  )
}

/** Инициалы для аватара: «Артём Филимонов» → «АФ». */
export function initials(name: string | null | undefined): string {
  const parts = (name ?? '').trim().split(/\s+/).filter(Boolean)
  return parts
    .slice(0, 2)
    .map((part) => part[0] ?? '')
    .join('')
    .toUpperCase()
}

/** Ссылка на публичный сайт. В разработке админка живёт на Vite (:5173), а сайт — на Rails (:3000). */
export function siteUrl(path = '/'): string {
  return import.meta.env.DEV ? `http://localhost:3000${path}` : path
}
