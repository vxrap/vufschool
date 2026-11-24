<script setup lang="ts">
import { computed } from 'vue'
import AppIcon from './AppIcon.vue'

const props = defineProps<{ page: number; pages: number }>()
const emit = defineEmits<{ change: [page: number] }>()

// 1 … 4 5 [6] 7 8 … 20
const items = computed<(number | '…')[]>(() => {
  const { page, pages } = props
  if (pages <= 7) return Array.from({ length: pages }, (_, i) => i + 1)
  const set = new Set([1, pages, page - 1, page, page + 1])
  const sorted = [...set].filter((n) => n >= 1 && n <= pages).sort((a, b) => a - b)
  const out: (number | '…')[] = []
  sorted.forEach((n, i) => {
    const prev = sorted[i - 1]
    if (prev !== undefined && n - prev > 1) out.push('…')
    out.push(n)
  })
  return out
})

function go(page: number) {
  if (page >= 1 && page <= props.pages && page !== props.page) emit('change', page)
}
</script>

<template>
  <nav v-if="pages > 1" class="pager" aria-label="Страницы">
    <button type="button" class="pager__btn" :disabled="page <= 1" aria-label="Предыдущая страница" @click="go(page - 1)">
      <AppIcon name="chevron-left" :size="18" />
    </button>
    <ul class="pager__list">
      <li v-for="(item, index) in items" :key="index">
        <span v-if="item === '…'" class="pager__gap" aria-hidden="true">…</span>
        <button
          v-else
          type="button"
          class="pager__btn"
          :class="{ 'is-current': item === page }"
          :aria-current="item === page ? 'page' : undefined"
          :aria-label="`Страница ${item}`"
          @click="go(item)"
        >
          {{ item }}
        </button>
      </li>
    </ul>
    <span class="pager__compact tabular">{{ page }} из {{ pages }}</span>
    <button type="button" class="pager__btn" :disabled="page >= pages" aria-label="Следующая страница" @click="go(page + 1)">
      <AppIcon name="chevron-right" :size="18" />
    </button>
  </nav>
</template>

<style scoped>
.pager {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 6px;
}

.pager__list {
  display: flex;
  gap: 4px;
}

.pager__btn {
  display: grid;
  place-items: center;
  min-width: 40px;
  height: 40px;
  padding: 0 8px;
  border: 1.5px solid var(--line);
  border-radius: 10px;
  background: #fff;
  font-weight: 600;
  font-size: 14.5px;
  color: var(--ink);
  font-variant-numeric: tabular-nums;
}

.pager__btn:hover:not(:disabled):not(.is-current) {
  border-color: var(--teal);
  color: var(--teal);
}

.pager__btn.is-current {
  background: var(--teal);
  border-color: var(--teal);
  color: #fff;
}

.pager__btn:disabled {
  opacity: 0.4;
  cursor: default;
}

.pager__gap {
  display: grid;
  place-items: center;
  width: 24px;
  height: 40px;
  color: var(--muted);
}

.pager__compact {
  display: none;
  padding: 0 10px;
  font-weight: 600;
  color: var(--ink);
}

@media (max-width: 560px) {
  .pager__list {
    display: none;
  }

  .pager__compact {
    display: block;
  }

  .pager__btn {
    min-width: 44px;
    height: 44px;
  }
}
</style>
