<script setup lang="ts">
import { computed, onMounted, shallowRef } from 'vue'
import { RouterLink } from 'vue-router'
import { api } from '@/api'
import BarList from '@/components/dashboard/BarList.vue'
import DailyChart from '@/components/dashboard/DailyChart.vue'
import type { BarItem } from '@/components/dashboard/types'
import AppIcon from '@/components/ui/AppIcon.vue'
import EmptyState from '@/components/ui/EmptyState.vue'
import PageHeader from '@/components/ui/PageHeader.vue'
import PageState from '@/components/ui/PageState.vue'
import StatusBadge from '@/components/ui/StatusBadge.vue'
import { auth, isAdmin } from '@/composables/auth'
import { useLoad } from '@/composables/forms'
import { formatNumber, formatWhen } from '@/format'
import { goalLabel, STATUS_LABELS, STATUSES } from '@/labels'
import type { Dashboard } from '@/types'

const data = shallowRef<Dashboard | null>(null)
const { loading, error: loadError, run: reload } = useLoad(
  () => api.dashboard(),
  (value) => (data.value = value),
)
onMounted(reload)

const greeting = computed(() => {
  const hour = new Date().getHours()
  const part = hour < 5 ? 'Доброй ночи' : hour < 12 ? 'Доброе утро' : hour < 18 ? 'Добрый день' : 'Добрый вечер'
  const name = auth.user?.name?.split(/\s+/)[0]
  return name ? `${part}, ${name}` : part
})

const tiles = computed(() => {
  const counts = data.value?.counts
  if (!counts) return []
  return [
    { key: 'new', label: 'Новые — ждут ответа', value: counts.new, to: { name: 'leads', query: { status: 'new' } }, accent: true },
    { key: 'today', label: 'Сегодня', value: counts.today },
    { key: 'week', label: 'За 7 дней', value: counts.week },
    { key: 'month', label: 'За 30 дней', value: counts.month },
    { key: 'total', label: 'Всего заявок', value: counts.total, to: { name: 'leads' } },
  ]
})

// Воронка: этапы по порядку, «выбывшие» — серым.
const funnel = computed<BarItem[]>(() =>
  STATUSES.map((status) => ({
    key: status,
    label: STATUS_LABELS[status],
    value: data.value?.by_status[status] ?? 0,
    muted: status === 'declined' || status === 'spam',
    to: { name: 'leads', query: { status } },
  })),
)

const subjects = computed<BarItem[]>(() =>
  Object.entries(data.value?.by_subject ?? {})
    .sort((a, b) => b[1] - a[1])
    .map(([name, value]) => ({ key: name, label: name, value })),
)

const checklist = computed(() => data.value?.checklist ?? [])
const doneCount = computed(() => checklist.value.filter((item) => item.done).length)

// Уведомления и счётчик Метрики настраивает только администратор.
const ADMIN_ITEMS = new Set(['notifications', 'metrika'])
function managerCannot(key: string): boolean {
  return !isAdmin.value && ADMIN_ITEMS.has(key)
}
</script>

<template>
  <div class="page">
    <PageHeader title="Сводка" :sub="`${greeting}! Вот что происходит с заявками и сайтом.`" />

    <PageState :loading="loading" :error="loadError" :lines="8" @retry="reload">
      <template v-if="data">
        <section class="tiles" aria-label="Заявки в цифрах">
          <component
            :is="tile.to ? RouterLink : 'div'"
            v-for="tile in tiles"
            :key="tile.key"
            :to="tile.to"
            class="tile"
            :class="{ 'tile--accent': tile.accent && tile.value > 0, 'tile--link': tile.to }"
          >
            <span class="tile__label">{{ tile.label }}</span>
            <span class="tile__value">{{ formatNumber(tile.value) }}</span>
            <AppIcon v-if="tile.to" name="arrow-right" :size="18" class="tile__go" />
          </component>
        </section>

        <div class="dash">
          <section class="card dash__chart" aria-labelledby="h-daily">
            <div class="card__head">
              <div>
                <h2 id="h-daily" class="card__title">Заявки за 30 дней</h2>
                <p class="card__sub">По дням, включая сегодня.</p>
              </div>
            </div>
            <DailyChart :days="data.daily" />
          </section>

          <section class="card" aria-labelledby="h-checklist">
            <div class="card__head">
              <div>
                <h2 id="h-checklist" class="card__title">Перед запуском</h2>
                <p class="card__sub">Готово {{ doneCount }} из {{ checklist.length }}.</p>
              </div>
            </div>
            <div class="progress" aria-hidden="true">
              <span
                class="progress__fill"
                :style="{ width: `${checklist.length ? (doneCount / checklist.length) * 100 : 0}%` }"
              />
            </div>
            <ul class="checklist">
              <li v-for="item in checklist" :key="item.key" class="checklist__item" :class="{ 'is-done': item.done }">
                <AppIcon :name="item.done ? 'check-circle' : 'circle'" class="checklist__icon" />
                <span class="sr-only">{{ item.done ? 'Готово:' : 'Не готово:' }}</span>
                <span class="checklist__text">
                  <span v-if="managerCannot(item.key)">{{ item.label }}</span>
                  <RouterLink v-else :to="item.link">{{ item.label }}</RouterLink>
                  <small v-if="managerCannot(item.key) && !item.done">настраивает администратор</small>
                </span>
              </li>
            </ul>
          </section>

          <section class="card" aria-labelledby="h-funnel">
            <div class="card__head">
              <div>
                <h2 id="h-funnel" class="card__title">Заявки по статусам</h2>
                <p class="card__sub">Все заявки: от новых до «Учится». Отказ и спам — серым.</p>
              </div>
            </div>
            <BarList :items="funnel" caption="Заявки по статусам" show-share />
          </section>

          <section class="card" aria-labelledby="h-subjects">
            <div class="card__head">
              <div>
                <h2 id="h-subjects" class="card__title">Предметы за 30 дней</h2>
                <p class="card__sub">Сколько заявок пришло по каждому предмету.</p>
              </div>
            </div>
            <BarList v-if="subjects.length" :items="subjects" caption="Заявки по предметам за 30 дней" />
            <EmptyState v-else compact icon="book" title="Пока пусто" text="За последние 30 дней заявок с предметом не было." />
          </section>

          <section class="card dash__recent" aria-labelledby="h-recent">
            <div class="card__head">
              <div>
                <h2 id="h-recent" class="card__title">Последние заявки</h2>
              </div>
              <RouterLink :to="{ name: 'leads' }" class="btn btn--quiet btn--sm">Все заявки<AppIcon name="arrow-right" :size="18" /></RouterLink>
            </div>
            <ul v-if="data.recent.length" class="recent">
              <li v-for="lead in data.recent" :key="lead.id" class="recent__item">
                <RouterLink :to="{ name: 'lead', params: { id: lead.id } }" class="recent__link">
                  <span class="recent__main">
                    <b>{{ lead.name }}</b>
                    <span class="recent__meta">
                      {{ [lead.grade ? `${lead.grade} класс` : '', lead.subject_name, goalLabel(lead.goal)].filter(Boolean).join(' · ') || 'Без деталей' }}
                    </span>
                  </span>
                  <span class="recent__side">
                    <StatusBadge :status="lead.status" />
                    <time class="recent__time" :datetime="lead.created_at">{{ formatWhen(lead.created_at) }}</time>
                  </span>
                </RouterLink>
              </li>
            </ul>
            <EmptyState
              v-else
              compact
              title="Заявок пока нет"
              text="Как только родитель отправит форму на сайте, заявка появится здесь."
            />
          </section>
        </div>
      </template>
    </PageState>
  </div>
</template>

<style scoped>
.tiles {
  display: grid;
  grid-template-columns: repeat(5, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 16px;
}

.tile {
  position: relative;
  display: flex;
  flex-direction: column;
  gap: 6px;
  padding: 16px 18px;
  border: 1px solid var(--line);
  border-radius: var(--r);
  background: #fff;
  color: var(--text);
  text-decoration: none;
}

.tile--link:hover {
  border-color: var(--teal);
  color: var(--text);
}

.tile--accent {
  background: var(--sun-50);
  border-color: #f0d77a;
}

.tile--accent:hover {
  border-color: var(--sun-2);
}

.tile__label {
  font-size: 13.5px;
  color: var(--muted);
  padding-right: 18px;
}

.tile__value {
  font-family: var(--f-display);
  font-size: 30px;
  font-weight: 700;
  line-height: 1.1;
  color: var(--ink);
}

.tile__go {
  position: absolute;
  right: 14px;
  top: 16px;
  color: var(--faint);
}

.dash {
  display: grid;
  grid-template-columns: minmax(0, 1.6fr) minmax(0, 1fr);
  gap: 16px;
  align-items: start;
}

.dash__recent {
  grid-column: 1 / -1;
}

.progress {
  height: 6px;
  margin: -6px 0 14px;
  border-radius: 999px;
  background: var(--teal-50);
  overflow: hidden;
}

.progress__fill {
  display: block;
  height: 100%;
  border-radius: 999px;
  background: var(--teal);
}

.checklist {
  display: flex;
  flex-direction: column;
  gap: 10px;
}

.checklist__item {
  display: grid;
  grid-template-columns: 22px 1fr;
  gap: 10px;
  align-items: start;
  font-size: 14.5px;
}

.checklist__icon {
  color: var(--line-2);
  margin-top: 1px;
}

.checklist__item.is-done .checklist__icon {
  color: var(--ok);
}

.checklist__text {
  display: flex;
  flex-direction: column;
}

.checklist__text a {
  font-weight: 500;
}

.checklist__item.is-done .checklist__text a,
.checklist__item.is-done .checklist__text > span {
  color: var(--muted);
}

.checklist__text small {
  font-size: 12.5px;
  color: var(--faint);
}

.recent {
  display: flex;
  flex-direction: column;
  margin: -6px -10px;
}

.recent__link {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px 16px;
  padding: 10px;
  border-radius: 10px;
  color: var(--text);
  text-decoration: none;
}

.recent__link:hover {
  background: var(--soft);
  color: var(--text);
}

.recent__item + .recent__item .recent__link {
  border-top: 1px solid var(--line);
  border-radius: 0 0 10px 10px;
}

.recent__main {
  display: flex;
  flex-direction: column;
  min-width: 0;
}

.recent__main b {
  font-weight: 600;
  color: var(--ink);
}

.recent__meta {
  font-size: 13.5px;
  color: var(--muted);
}

.recent__side {
  display: flex;
  align-items: center;
  gap: 12px;
  flex: none;
}

.recent__time {
  min-width: 8.5em;
  text-align: right;
  font-size: 13px;
  color: var(--muted);
}

@media (max-width: 1100px) {
  .tiles {
    grid-template-columns: repeat(3, minmax(0, 1fr));
  }

  .dash {
    grid-template-columns: minmax(0, 1fr);
  }
}

@media (max-width: 560px) {
  .tiles {
    grid-template-columns: repeat(2, minmax(0, 1fr));
    gap: 8px;
  }

  .tiles > :first-child {
    grid-column: 1 / -1;
  }

  .tile {
    padding: 12px 14px;
  }

  .tile__value {
    font-size: 24px;
  }

  .recent__link {
    flex-direction: column;
    align-items: flex-start;
  }

  .recent__side {
    flex-wrap: wrap;
  }

  .recent__time {
    min-width: 0;
    text-align: left;
  }
}
</style>
