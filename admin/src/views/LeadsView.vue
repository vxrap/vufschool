<script setup lang="ts">
import { computed, onBeforeUnmount, onMounted, ref, shallowRef, watch } from 'vue'
import { useRoute, useRouter, type LocationQueryValue } from 'vue-router'
import { api } from '@/api'
import AppButton from '@/components/ui/AppButton.vue'
import AppIcon from '@/components/ui/AppIcon.vue'
import AppPagination from '@/components/ui/AppPagination.vue'
import EmptyState from '@/components/ui/EmptyState.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import SelectInput from '@/components/ui/SelectInput.vue'
import StatusBadge from '@/components/ui/StatusBadge.vue'
import TextInput from '@/components/ui/TextInput.vue'
import { loadSubjects, loadTeachers, subjectsCache, teachersCache } from '@/composables/catalog'
import { useLoad } from '@/composables/forms'
import { newLeadsCount } from '@/composables/newLeads'
import { countLabel, formatWhen, formatDateTime } from '@/format'
import { CONTACT_LABELS, GRADES, OPEN_STATUSES, STATUS_LABELS, STATUSES, formatLabel, goalLabel } from '@/labels'
import { rememberLeadsQuery } from '@/navigation'
import type { Lead, LeadFilters, LeadsPage } from '@/types'

const PER_PAGE = 25
const FILTER_KEYS = ['status', 'q', 'subject_id', 'teacher_id', 'grade', 'from', 'to'] as const
type FilterKey = (typeof FILTER_KEYS)[number]

const route = useRoute()
const router = useRouter()

function str(value: LocationQueryValue | LocationQueryValue[] | undefined): string {
  const first = Array.isArray(value) ? value[0] : value
  return typeof first === 'string' ? first : ''
}

// Фильтры живут в адресе: ссылкой можно поделиться, «назад» из карточки возвращает тот же список.
const filters = computed(() => {
  const out = {} as Record<FilterKey, string>
  for (const key of FILTER_KEYS) out[key] = str(route.query[key])
  return out
})
const pageNumber = computed(() => Math.max(1, Number.parseInt(str(route.query.page), 10) || 1))

const apiFilters = computed<LeadFilters>(() => ({
  ...Object.fromEntries(Object.entries(filters.value).filter(([, value]) => value !== '')),
  page: pageNumber.value,
  per: PER_PAGE,
}))

const exportHref = computed(() => api.leads.exportUrl({ ...apiFilters.value, per: undefined }))

function setQuery(patch: Partial<Record<FilterKey | 'page', string | number | undefined>>) {
  if (route.name !== 'leads') return // отложенный поиск не должен перебить уход в карточку
  const merged: Record<string, string | number | undefined> = { ...filters.value, page: undefined, ...patch }
  const query: Record<string, string> = {}
  for (const [key, value] of Object.entries(merged)) {
    if (value === undefined || value === '') continue
    if (key === 'page' && Number(value) <= 1) continue
    query[key] = String(value)
  }
  void router.replace({ name: 'leads', query })
}

/* ---------- Загрузка ---------- */

const data = shallowRef<LeadsPage | null>(null)
const { loading, error: loadError, run: reload } = useLoad(
  (signal) => api.leads.list(apiFilters.value, signal),
  (value) => {
    data.value = value
    newLeadsCount.value = value.status_counts.new ?? 0
  },
)

watch(
  () => route.query,
  (query) => {
    if (route.name !== 'leads') return
    rememberLeadsQuery(query)
    void reload()
  },
  { immediate: true },
)

onMounted(() => {
  // Справочники для фильтров; ошибка не мешает работе со списком.
  void loadSubjects().catch(() => undefined)
  void loadTeachers().catch(() => undefined)
})

/* ---------- Поиск с задержкой ---------- */

const search = ref(filters.value.q)
let searchTimer: ReturnType<typeof setTimeout> | undefined

watch(
  () => filters.value.q,
  (q) => {
    if (q !== search.value.trim()) search.value = q
  },
)

watch(search, (value) => {
  clearTimeout(searchTimer)
  searchTimer = setTimeout(() => {
    if (value.trim() !== filters.value.q) setQuery({ q: value.trim() })
  }, 400)
})

function submitSearch() {
  clearTimeout(searchTimer)
  setQuery({ q: search.value.trim() })
}

onBeforeUnmount(() => clearTimeout(searchTimer))

/* ---------- Фильтры ---------- */

const filtersOpen = ref(false)

const subjectOptions = computed(() => [
  { value: '', label: 'Все предметы' },
  ...(subjectsCache.value ?? []).map((s) => ({ value: String(s.id), label: s.name })),
])
const teacherOptions = computed(() => [
  { value: '', label: 'Все преподаватели' },
  ...(teachersCache.value ?? []).map((t) => ({ value: String(t.id), label: t.name })),
])
const gradeOptions = [{ value: '', label: 'Все классы' }, ...GRADES.map((g) => ({ value: String(g), label: `${g} класс` }))]

const extraFilterCount = computed(
  () => (['subject_id', 'teacher_id', 'grade', 'from', 'to'] as const).filter((key) => filters.value[key]).length,
)
const anyFilter = computed(() => FILTER_KEYS.some((key) => filters.value[key]))

function filterModel(key: Exclude<FilterKey, 'status' | 'q'>) {
  return computed({
    get: () => filters.value[key],
    set: (value: string) => setQuery({ [key]: value }),
  })
}
const subjectFilter = filterModel('subject_id')
const teacherFilter = filterModel('teacher_id')
const gradeFilter = filterModel('grade')
const fromFilter = filterModel('from')
const toFilter = filterModel('to')

function resetFilters() {
  clearTimeout(searchTimer)
  search.value = ''
  void router.replace({ name: 'leads', query: {} })
}

/* ---------- Вкладки статусов ---------- */

const tabs = computed(() => {
  const counts = data.value?.status_counts ?? {}
  const all = STATUSES.reduce((sum, s) => sum + (counts[s] ?? 0), 0)
  const open = OPEN_STATUSES.reduce((sum, s) => sum + (counts[s] ?? 0), 0)
  return [
    { key: '', label: 'Все', count: all },
    { key: 'open', label: 'Открытые', count: open },
    ...STATUSES.map((s) => ({ key: s, label: STATUS_LABELS[s], count: counts[s] ?? 0 })),
  ]
})

function tabQuery(key: string) {
  const query: Record<string, string> = {}
  for (const k of FILTER_KEYS) if (k !== 'status' && filters.value[k]) query[k] = filters.value[k]
  if (key) query.status = key
  return { name: 'leads', query }
}

/* ---------- Строки ---------- */

const leads = computed(() => data.value?.leads ?? [])
const meta = computed(() => data.value?.meta)
const rangeText = computed(() => {
  const m = meta.value
  if (!m || !m.total) return ''
  const from = (m.page - 1) * m.per + 1
  const to = Math.min(m.total, m.page * m.per)
  return `${from}–${to} из ${countLabel(m.total, ['заявки', 'заявок', 'заявок'])}`
})

function details(lead: Lead): string {
  return [lead.grade ? `${lead.grade} класс` : '', lead.subject_name].filter(Boolean).join(' · ')
}

function purpose(lead: Lead): string {
  return [goalLabel(lead.goal), formatLabel(lead.lesson_format)].filter(Boolean).join(' · ')
}

function tel(lead: Lead): string {
  return `tel:+${lead.phone}`
}

function openLead(lead: Lead, event: MouseEvent) {
  if ((event.target as HTMLElement).closest('a, button')) return
  if (event.ctrlKey || event.metaKey) {
    window.open(router.resolve({ name: 'lead', params: { id: lead.id } }).href, '_blank')
    return
  }
  void router.push({ name: 'lead', params: { id: lead.id } })
}

function changePage(page: number) {
  setQuery({ ...filters.value, page })
  window.scrollTo({ top: 0, behavior: 'smooth' })
}
</script>

<template>
  <div class="page">
    <PageHeader title="Заявки" sub="Заявки с формы записи на сайте. Новые сверху.">
      <AppButton :href="exportHref" icon="download" variant="ghost" download>Выгрузить CSV</AppButton>
    </PageHeader>

    <nav class="tabs" aria-label="Статус заявок">
      <RouterLink
        v-for="tab in tabs"
        :key="tab.key || 'all'"
        :to="tabQuery(tab.key)"
        replace
        class="tab"
        :class="{ 'is-active': filters.status === tab.key }"
        :aria-current="filters.status === tab.key ? 'true' : undefined"
      >
        {{ tab.label }}<span class="tab__count tabular">{{ tab.count }}</span>
      </RouterLink>
    </nav>

    <section class="filters card" aria-label="Поиск и фильтры">
      <form class="filters__search" role="search" @submit.prevent="submitSearch">
        <TextInput
          v-model="search"
          type="search"
          icon="search"
          placeholder="Имя или телефон"
          autocomplete="off"
          :spellcheck="false"
          aria-label="Поиск по имени или телефону"
        />
        <button
          type="button"
          class="btn btn--ghost filters__toggle"
          :aria-expanded="filtersOpen"
          aria-controls="lead-filters"
          @click="filtersOpen = !filtersOpen"
        >
          <AppIcon name="filter" :size="18" />Фильтры
          <span v-if="extraFilterCount" class="filters__badge">{{ extraFilterCount }}</span>
        </button>
      </form>
      <div id="lead-filters" class="filters__grid" :class="{ 'is-open': filtersOpen }">
        <SelectInput v-model="subjectFilter" label="Предмет" :options="subjectOptions" compact />
        <SelectInput v-model="teacherFilter" label="Преподаватель" :options="teacherOptions" compact />
        <SelectInput v-model="gradeFilter" label="Класс" :options="gradeOptions" compact />
        <TextInput v-model="fromFilter" label="С даты" type="date" />
        <TextInput v-model="toFilter" label="По дату" type="date" />
      </div>
      <div v-if="anyFilter" class="filters__reset">
        <button type="button" class="btn btn--quiet btn--sm" @click="resetFilters">
          <AppIcon name="close" :size="16" />Сбросить фильтры
        </button>
      </div>
    </section>

    <PageState :loading="loading && !data" :error="data ? '' : loadError" :lines="10" @retry="reload">
      <div v-if="loadError && data" class="note note--danger list-error" role="alert">
        <AppIcon name="alert" />
        <span>Не удалось обновить список: {{ loadError }}</span>
        <button type="button" class="btn btn--quiet btn--sm" @click="reload">Повторить</button>
      </div>

      <div class="results" :class="{ 'is-stale': loading }" :aria-busy="loading">
        <EmptyState
          v-if="!leads.length && anyFilter"
          icon="search"
          title="Ничего не нашли"
          text="Попробуйте убрать часть фильтров или изменить запрос."
        >
          <AppButton variant="ghost" icon="close" @click="resetFilters">Сбросить фильтры</AppButton>
        </EmptyState>
        <EmptyState
          v-else-if="!leads.length"
          title="Заявок пока нет"
          text="Когда родитель отправит форму записи на сайте, заявка появится здесь, а в меню загорится счётчик новых."
        />

        <template v-else>
          <p class="results__range muted small" aria-live="polite">{{ rangeText }}</p>

          <!-- Компьютер: таблица -->
          <div class="table-wrap leads-table">
            <table class="table">
              <caption class="sr-only">Список заявок</caption>
              <thead>
                <tr>
                  <th scope="col">Заявка</th>
                  <th scope="col">Родитель</th>
                  <th scope="col">Класс, предмет</th>
                  <th scope="col">Цель, формат</th>
                  <th scope="col">Статус</th>
                  <th scope="col">Преподаватель</th>
                </tr>
              </thead>
              <tbody>
                <tr v-for="lead in leads" :key="lead.id" class="lead-row" @click="openLead(lead, $event)">
                  <td class="nowrap">
                    <span class="lead-row__id tabular">№{{ lead.id }}</span>
                    <time class="lead-row__date" :datetime="lead.created_at">{{ formatWhen(lead.created_at) }}</time>
                  </td>
                  <td>
                    <RouterLink :to="{ name: 'lead', params: { id: lead.id } }" class="lead-row__name">{{ lead.name }}</RouterLink>
                    <a :href="tel(lead)" class="lead-row__phone tabular">{{ lead.phone_display }}</a>
                    <span class="lead-row__contact">
                      <AppIcon :name="lead.contact_method === 'call' ? 'phone' : 'chat'" :size="14" />
                      {{ CONTACT_LABELS[lead.contact_method] }}
                    </span>
                  </td>
                  <td>{{ details(lead) || '—' }}</td>
                  <td class="muted">{{ purpose(lead) || '—' }}</td>
                  <td><StatusBadge :status="lead.status" /></td>
                  <td>
                    <span v-if="lead.teacher_name">{{ lead.teacher_name }}</span>
                    <span v-else class="muted">—</span>
                    <span v-if="lead.trial_at" class="lead-row__trial">
                      <AppIcon name="cal" :size="14" />{{ formatDateTime(lead.trial_at) }}
                    </span>
                  </td>
                </tr>
              </tbody>
            </table>
          </div>

          <!-- Телефон: карточки -->
          <ul class="lcards">
            <li v-for="lead in leads" :key="lead.id" class="lcard">
              <div class="lcard__top">
                <StatusBadge :status="lead.status" />
                <time class="lcard__date" :datetime="lead.created_at">{{ formatWhen(lead.created_at) }}</time>
              </div>
              <RouterLink :to="{ name: 'lead', params: { id: lead.id } }" class="lcard__name">
                {{ lead.name }}
                <span class="sr-only">, заявка №{{ lead.id }}</span>
              </RouterLink>
              <p v-if="details(lead) || purpose(lead)" class="lcard__meta">
                {{ [details(lead), purpose(lead)].filter(Boolean).join(' · ') }}
              </p>
              <p v-if="lead.teacher_name || lead.trial_at" class="lcard__meta">
                <template v-if="lead.teacher_name">{{ lead.teacher_name }}</template>
                <template v-if="lead.teacher_name && lead.trial_at"> · </template>
                <template v-if="lead.trial_at">пробное {{ formatDateTime(lead.trial_at) }}</template>
              </p>
              <div class="lcard__actions">
                <a :href="tel(lead)" class="lcard__phone tabular">
                  <AppIcon name="phone" :size="18" />{{ lead.phone_display }}
                </a>
                <span class="lcard__contact">{{ lead.contact_method === 'call' ? 'просит позвонить' : 'просит написать' }}</span>
              </div>
            </li>
          </ul>

          <AppPagination v-if="meta" class="results__pager" :page="meta.page" :pages="meta.pages" @change="changePage" />
        </template>
      </div>
    </PageState>
  </div>
</template>

<style scoped>
.tabs {
  display: flex;
  gap: 6px;
  margin: 0 -32px 14px;
  padding: 2px 32px 6px;
  overflow-x: auto;
  scrollbar-width: thin;
  -webkit-overflow-scrolling: touch;
}

.tab {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  flex: none;
  min-height: 38px;
  padding: 0 14px;
  border: 1.5px solid var(--line);
  border-radius: 999px;
  background: #fff;
  color: var(--text);
  font-size: 14.5px;
  font-weight: 500;
  text-decoration: none;
  white-space: nowrap;
}

.tab:hover {
  border-color: var(--teal);
  color: var(--ink);
}

.tab.is-active {
  background: var(--teal);
  border-color: var(--teal);
  color: #fff;
}

.tab__count {
  min-width: 20px;
  padding: 1px 7px;
  border-radius: 999px;
  background: var(--soft);
  color: var(--muted);
  font-size: 12.5px;
  font-weight: 600;
  text-align: center;
}

.tab.is-active .tab__count {
  background: rgba(255, 255, 255, 0.2);
  color: #fff;
}

.filters {
  display: flex;
  flex-direction: column;
  gap: 12px;
  margin-bottom: 16px;
  padding: 14px 16px;
}

.filters__search {
  display: flex;
  gap: 8px;
}

.filters__search > :first-child {
  flex: 1;
}

.filters__toggle {
  display: none;
}

.filters__badge {
  display: grid;
  place-items: center;
  min-width: 20px;
  height: 20px;
  padding: 0 6px;
  border-radius: 999px;
  background: var(--sun);
  color: var(--ink);
  font-size: 12px;
  font-weight: 700;
}

.filters__grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr)) repeat(2, minmax(0, 0.8fr));
  gap: 12px;
}

.filters__reset {
  display: flex;
  justify-content: flex-end;
  margin-top: -4px;
}

.list-error {
  align-items: center;
  margin-bottom: 12px;
}

.list-error span {
  flex: 1;
}

.results {
  transition: opacity 0.15s;
}

.results.is-stale {
  opacity: 0.55;
}

.results__range {
  margin-bottom: 8px;
}

.results__pager {
  margin-top: 18px;
}

/* Таблица */
.lead-row {
  cursor: pointer;
}

.lead-row:hover td {
  background: var(--soft-2);
}

.lead-row__id {
  display: block;
  font-weight: 600;
  color: var(--ink);
}

.lead-row__date {
  display: block;
  font-size: 13px;
  color: var(--muted);
}

.lead-row__name {
  display: block;
  font-weight: 600;
  color: var(--ink);
  text-decoration: none;
}

.lead-row__name:hover {
  color: var(--teal);
  text-decoration: underline;
}

.lead-row__phone {
  display: inline-block;
  margin-top: 2px;
  color: var(--teal);
  text-decoration: none;
  white-space: nowrap;
}

.lead-row__phone:hover {
  text-decoration: underline;
}

.lead-row__contact,
.lead-row__trial {
  display: flex;
  align-items: center;
  gap: 5px;
  margin-top: 2px;
  font-size: 12.5px;
  color: var(--muted);
}

/* Карточки (телефон) */
.lcards {
  display: none;
  flex-direction: column;
  gap: 10px;
}

.lcard {
  position: relative;
  display: flex;
  flex-direction: column;
  gap: 6px;
  padding: 14px 16px;
  border: 1px solid var(--line);
  border-radius: 14px;
  background: #fff;
}

.lcard:has(.lcard__name:hover) {
  border-color: var(--teal);
}

.lcard__top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
}

.lcard__date {
  font-size: 13px;
  color: var(--muted);
}

.lcard__name {
  font-family: var(--f-display);
  font-size: 18px;
  font-weight: 700;
  color: var(--ink);
  text-decoration: none;
  overflow-wrap: anywhere;
}

/* Вся карточка — ссылка на заявку; телефон — отдельная ссылка поверх. */
.lcard__name::after {
  content: '';
  position: absolute;
  inset: 0;
  border-radius: 14px;
}

.lcard__name:focus-visible {
  outline: none;
}

.lcard__name:focus-visible::after {
  outline: 3px solid var(--teal);
  outline-offset: 2px;
}

.lcard__meta {
  font-size: 14px;
  color: var(--muted);
}

.lcard__actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 6px 12px;
  margin-top: 4px;
}

.lcard__phone {
  position: relative;
  z-index: 1;
  display: inline-flex;
  align-items: center;
  gap: 8px;
  min-height: 44px;
  padding: 0 14px;
  border-radius: 10px;
  background: var(--teal-50);
  color: var(--teal-2);
  font-weight: 600;
  text-decoration: none;
}

.lcard__phone:active {
  background: #cfe8e3;
}

.lcard__contact {
  font-size: 13px;
  color: var(--muted);
}

@media (max-width: 1100px) {
  .filters__grid {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }
}

@media (max-width: 900px) {
  .leads-table {
    display: none;
  }

  .lcards {
    display: flex;
  }
}

@media (max-width: 640px) {
  .tabs {
    margin: 0 -16px 12px;
    padding: 2px 16px 6px;
  }

  .filters {
    padding: 12px;
  }

  .filters__toggle {
    display: inline-flex;
  }

  .filters__grid {
    display: none;
    grid-template-columns: minmax(0, 1fr) minmax(0, 1fr);
  }

  .filters__grid.is-open {
    display: grid;
  }

  .filters__grid > :nth-child(-n + 2) {
    grid-column: 1 / -1;
  }
}
</style>
