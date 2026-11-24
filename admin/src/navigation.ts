import type { LocationQuery, RouteLocationRaw } from 'vue-router'

/** Куда вернуться после входа: только внутренние пути админки (без //host и без /login). */
export function safeRedirect(value: unknown): RouteLocationRaw {
  if (typeof value === 'string' && value.startsWith('/') && !value.startsWith('//') && !value.startsWith('/login')) {
    return value
  }
  return { name: 'dashboard' }
}

/** Последние фильтры списка заявок — чтобы «← Заявки» из карточки возвращал туда же. */
let leadsQuery: LocationQuery = {}

export function rememberLeadsQuery(query: LocationQuery): void {
  leadsQuery = { ...query }
}

export function lastLeadsQuery(): LocationQuery {
  return leadsQuery
}

/** После выхода фильтры (в том числе поиск по имени или телефону) не переживают сессию. */
export function forgetLeadsQuery(): void {
  leadsQuery = {}
}
