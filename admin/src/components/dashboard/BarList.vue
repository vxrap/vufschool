<script setup lang="ts">
import { computed } from 'vue'
import type { BarItem } from './types'

// Горизонтальные полоски «название — значение». Цвет полоски — один на ряд (бирюзовый),
// «выбывшие» (отказ, спам) — нейтральные серые. Текст — цветами текста, не данных.
const props = withDefaults(defineProps<{ items: BarItem[]; showShare?: boolean; caption: string }>(), {
  showShare: false,
})

const max = computed(() => Math.max(1, ...props.items.map((item) => item.value)))
const total = computed(() => props.items.reduce((sum, item) => sum + item.value, 0))

function width(value: number): string {
  return value > 0 ? `${Math.max((value / max.value) * 100, 1.5)}%` : '0%'
}

function share(value: number): string {
  return total.value ? `${Math.round((value / total.value) * 100)}%` : '0%'
}
</script>

<template>
  <table class="bars">
    <caption class="sr-only">{{ caption }}</caption>
    <tbody>
      <tr v-for="item in items" :key="item.key" class="bars__row" :class="{ 'is-muted': item.muted }">
        <th scope="row" class="bars__label">
          <RouterLink v-if="item.to" :to="item.to">{{ item.label }}</RouterLink>
          <template v-else>{{ item.label }}</template>
        </th>
        <td class="bars__track">
          <span class="bars__fill" :style="{ width: width(item.value) }" />
        </td>
        <td class="bars__value tabular">
          <b>{{ item.value }}</b>
          <span v-if="showShare" class="bars__share">{{ share(item.value) }}</span>
        </td>
      </tr>
    </tbody>
  </table>
</template>

<style scoped>
.bars {
  width: 100%;
  border-collapse: collapse;
}

.bars__row + .bars__row th,
.bars__row + .bars__row td {
  padding-top: 10px;
}

.bars__label {
  width: 38%;
  padding-right: 12px;
  text-align: left;
  font-weight: 500;
  font-size: 14.5px;
  color: var(--text);
  vertical-align: middle;
  overflow-wrap: anywhere;
}

.bars__label a {
  color: inherit;
  text-decoration: none;
}

.bars__label a:hover {
  color: var(--teal);
  text-decoration: underline;
}

.bars__track {
  vertical-align: middle;
}

.bars__fill {
  display: block;
  height: 12px;
  border-radius: 0 4px 4px 0;
  background: var(--teal);
}

.is-muted .bars__fill {
  background: #8a9a9f;
}

.bars__value {
  width: 1%;
  padding-left: 12px;
  white-space: nowrap;
  text-align: right;
  vertical-align: middle;
  font-size: 14px;
}

.bars__value b {
  font-weight: 700;
  color: var(--ink);
}

.bars__share {
  display: inline-block;
  min-width: 3.2em;
  margin-left: 6px;
  color: var(--faint);
  font-size: 13px;
}
</style>
