// Справочники для выпадающих списков (предметы, преподаватели) с простым кэшем на время работы.
// Страницы редактирования сбрасывают кэш после сохранения.
import { shallowRef } from 'vue'
import { api } from '@/api'
import type { Subject, Teacher } from '@/types'

export const subjectsCache = shallowRef<Subject[] | null>(null)
export const teachersCache = shallowRef<Teacher[] | null>(null)

let subjectsLoad: Promise<Subject[]> | null = null
let teachersLoad: Promise<Teacher[]> | null = null

export function loadSubjects(force = false): Promise<Subject[]> {
  if (subjectsCache.value && !force) return Promise.resolve(subjectsCache.value)
  return (subjectsLoad ??= api.subjects
    .list()
    .then((list) => (subjectsCache.value = list))
    .finally(() => (subjectsLoad = null)))
}

export function loadTeachers(force = false): Promise<Teacher[]> {
  if (teachersCache.value && !force) return Promise.resolve(teachersCache.value)
  return (teachersLoad ??= api.teachers
    .list()
    .then((list) => (teachersCache.value = list))
    .finally(() => (teachersLoad = null)))
}

export function setSubjectsCache(list: Subject[]): void {
  subjectsCache.value = list
}

export function setTeachersCache(list: Teacher[]): void {
  teachersCache.value = list
}

// Обновляет справочники после сохранения: старые данные остаются на экране, пока в фоне
// загружаются свежие (раньше кэш обнулялся, и списки на миг показывались пустыми).
export function resetCatalog(): void {
  if (subjectsCache.value) void loadSubjects(true).catch(() => (subjectsCache.value = null))
  if (teachersCache.value) void loadTeachers(true).catch(() => (teachersCache.value = null))
}
