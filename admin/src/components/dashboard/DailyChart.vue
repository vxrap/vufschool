<script setup lang="ts">
import { computed, ref } from 'vue'
import { countLabel, formatDayLong, formatShortDay, plural } from '@/format'

// Столбики «заявки по дням»: один ряд — один цвет (бирюзовый), тонкие столбики со скруглённым верхом,
// волосяные линии сетки, подсказка по наведению и с клавиатуры (← →), таблица как запасной вид.
const props = defineProps<{ days: { date: string; count: number }[] }>()

const LEADS = ['заявка', 'заявки', 'заявок'] as const

const max = computed(() => Math.max(0, ...props.days.map((d) => d.count)))
const total = computed(() => props.days.reduce((sum, d) => sum + d.count, 0))

// «Круглые» деления оси: шаг 1, 2, 5 × 10ⁿ, не больше 4–5 делений.
const ticks = computed(() => {
  const top = Math.max(max.value, 1)
  const rough = top / 4
  const power = 10 ** Math.floor(Math.log10(Math.max(rough, 1)))
  const step = [1, 2, 5, 10].map((m) => m * power).find((s) => s >= rough) ?? power * 10
  const niceStep = Math.max(1, step)
  const count = Math.ceil(top / niceStep)
  return Array.from({ length: count + 1 }, (_, i) => i * niceStep)
})
const scaleMax = computed(() => ticks.value[ticks.value.length - 1] ?? 1)

const active = ref<number | null>(null)
const showTable = ref(false)

function heightOf(count: number): string {
  return `${(count / scaleMax.value) * 100}%`
}

// Подписи под осью: первый, каждый 7-й и последний день (часть скрывается на узком экране).
function axisLabel(index: number): { text: string; minor: boolean } | null {
  const last = props.days.length - 1
  if (index === 0 || index === last) return { text: formatShortDay(props.days[index]?.date ?? ''), minor: false }
  if (index % 7 === 0 && last - index > 3) return { text: formatShortDay(props.days[index]?.date ?? ''), minor: index % 14 !== 0 }
  return null
}

const activeDay = computed(() => (active.value === null ? null : (props.days[active.value] ?? null)))
const readout = computed(() =>
  activeDay.value ? `${formatDayLong(activeDay.value.date)}: ${countLabel(activeDay.value.count, LEADS)}` : '',
)
const tooltipLeft = computed(() =>
  active.value === null ? '0%' : `${((active.value + 0.5) / Math.max(props.days.length, 1)) * 100}%`,
)
const tooltipAlign = computed(() => {
  if (active.value === null) return 'center'
  const ratio = (active.value + 0.5) / props.days.length
  return ratio < 0.15 ? 'start' : ratio > 0.85 ? 'end' : 'center'
})

function onKeydown(event: KeyboardEvent) {
  const last = props.days.length - 1
  if (last < 0) return
  const current = active.value ?? last
  let next: number | null = null
  if (event.key === 'ArrowLeft') next = Math.max(0, current - 1)
  else if (event.key === 'ArrowRight') next = Math.min(last, current + 1)
  else if (event.key === 'Home') next = 0
  else if (event.key === 'End') next = last
  else if (event.key === 'Escape') active.value = null
  if (next !== null) {
    event.preventDefault()
    active.value = next
  }
}

const summary = computed(
  () =>
    `Заявки по дням за последние ${props.days.length} дней: всего ${countLabel(total.value, LEADS)}, ` +
    `больше всего за день — ${max.value}. Стрелки влево и вправо показывают отдельные дни.`,
)
</script>

<template>
  <div class="daily">
    <div class="daily__bar">
      <p class="daily__total">
        <b>{{ total }}</b> {{ plural(total, LEADS) }} за 30 дней
      </p>
      <button type="button" class="btn btn--quiet btn--sm" :aria-pressed="showTable" @click="showTable = !showTable">
        {{ showTable ? 'Показать график' : 'Показать таблицей' }}
      </button>
    </div>

    <div v-if="showTable" class="daily__table table-wrap">
      <table class="table">
        <caption class="sr-only">Заявки по дням</caption>
        <thead>
          <tr><th scope="col">День</th><th scope="col">Заявок</th></tr>
        </thead>
        <tbody>
          <tr v-for="day in [...days].reverse()" :key="day.date">
            <td>{{ formatDayLong(day.date) }}</td>
            <td class="tabular">{{ day.count }}</td>
          </tr>
        </tbody>
      </table>
    </div>

    <div
      v-else
      class="chart"
      tabindex="0"
      role="group"
      :aria-label="summary"
      @keydown="onKeydown"
      @pointerleave="active = null"
      @blur="active = null"
    >
      <div class="chart__plot">
        <div class="chart__grid" aria-hidden="true">
          <div v-for="tick in ticks" :key="tick" class="chart__tick" :style="{ bottom: heightOf(tick) }">
            <span class="chart__tick-label tabular">{{ tick }}</span>
          </div>
        </div>
        <div class="chart__cols" aria-hidden="true">
          <div
            v-for="(day, index) in days"
            :key="day.date"
            class="chart__col"
            :class="{ 'is-active': active === index }"
            @pointerenter="active = index"
          >
            <span v-if="day.count > 0" class="chart__bar" :style="{ height: heightOf(day.count) }" />
          </div>
        </div>
        <div
          v-if="activeDay"
          class="chart__tip"
          :class="`chart__tip--${tooltipAlign}`"
          :style="{ left: tooltipLeft }"
          aria-hidden="true"
        >
          <b class="tabular">{{ activeDay.count }}</b>
          <span>{{ formatDayLong(activeDay.date) }}</span>
        </div>
      </div>
      <div class="chart__axis" aria-hidden="true">
        <span v-for="(day, index) in days" :key="day.date" class="chart__axis-cell">
          <template v-if="axisLabel(index)">
            <span class="chart__axis-label" :class="{ 'is-minor': axisLabel(index)?.minor, 'is-end': index === days.length - 1 }">
              {{ axisLabel(index)?.text }}
            </span>
          </template>
        </span>
      </div>
      <p class="sr-only" aria-live="polite">{{ readout }}</p>
    </div>
  </div>
</template>

<style scoped>
.daily__bar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 14px;
}

.daily__total {
  color: var(--muted);
  font-size: 14px;
}

.daily__total b {
  font-family: var(--f-display);
  font-size: 22px;
  font-weight: 700;
  color: var(--ink);
  margin-right: 2px;
}

.daily__table {
  max-height: 320px;
  overflow-y: auto;
}

.chart {
  --axis-w: 28px;
  position: relative;
  border-radius: 10px;
  outline-offset: 4px;
}

.chart__plot {
  position: relative;
  height: 180px;
  margin-left: var(--axis-w);
  margin-top: 8px;
}

.chart__grid {
  position: absolute;
  inset: 0;
}

.chart__tick {
  position: absolute;
  left: 0;
  right: 0;
  height: 0;
  border-top: 1px solid var(--line);
}

.chart__tick:first-child {
  border-top-color: var(--line-2);
}

.chart__tick-label {
  position: absolute;
  right: calc(100% + 8px);
  top: -8px;
  font-size: 12px;
  line-height: 1;
  color: var(--faint);
}

.chart__cols {
  position: absolute;
  inset: 0;
  display: flex;
  align-items: flex-end;
}

.chart__col {
  position: relative;
  flex: 1 1 0;
  height: 100%;
  display: flex;
  align-items: flex-end;
  justify-content: center;
}

.chart__col.is-active {
  background: rgba(12, 107, 103, 0.06);
}

.chart__bar {
  display: block;
  width: min(24px, 64%);
  min-height: 2px;
  border-radius: 4px 4px 0 0;
  background: var(--teal);
  transition: background-color 0.12s;
}

.chart__col.is-active .chart__bar {
  background: var(--teal-2);
}

.chart__tip {
  position: absolute;
  bottom: calc(100% + 6px);
  transform: translateX(-50%);
  display: flex;
  flex-direction: column;
  gap: 2px;
  padding: 7px 10px;
  border-radius: 10px;
  background: var(--ink);
  color: rgba(255, 255, 255, 0.78);
  font-size: 12.5px;
  white-space: nowrap;
  pointer-events: none;
  box-shadow: var(--sh-s);
  z-index: 2;
}

.chart__tip--start {
  transform: translateX(-12px);
}

.chart__tip--end {
  transform: translateX(calc(-100% + 12px));
}

.chart__tip b {
  font-family: var(--f-display);
  font-size: 17px;
  font-weight: 700;
  color: #fff;
}

.chart__axis {
  display: flex;
  margin-left: var(--axis-w);
  height: 22px;
}

.chart__axis-cell {
  position: relative;
  flex: 1 1 0;
}

.chart__axis-label {
  position: absolute;
  top: 6px;
  left: 50%;
  transform: translateX(-50%);
  font-size: 12px;
  color: var(--faint);
  white-space: nowrap;
}

.chart__axis-cell:first-child .chart__axis-label {
  left: 0;
  transform: none;
}

.chart__axis-label.is-end {
  left: auto;
  right: 0;
  transform: none;
}

@media (max-width: 560px) {
  .chart__axis-label.is-minor {
    display: none;
  }

  .chart__plot {
    height: 150px;
  }
}
</style>
